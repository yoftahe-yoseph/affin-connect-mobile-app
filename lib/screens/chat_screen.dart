import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';

class ChatScreen extends StatefulWidget {
  final Shop shop;
  final String? existingThreadId;
  final String? buyerUidOverride;
  final String? buyerNameOverride;

  const ChatScreen({
    super.key,
    required this.shop,
    this.existingThreadId,
    this.buyerUidOverride,
    this.buyerNameOverride,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;
  bool _escalating = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _resolveThreadId(AppState state) {
    if (widget.existingThreadId != null &&
        widget.existingThreadId!.isNotEmpty) {
      return widget.existingThreadId!;
    }
    final buyerUid = widget.buyerUidOverride ?? state.firebaseUser?.uid ?? '';
    return buildShopChatThreadId(widget.shop.shopId, buyerUid);
  }

  Future<void> _sendMessage(AppState state) async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    final currentUid = state.firebaseUser?.uid;
    if (currentUid == null) return;

    final isOwnerViewing = currentUid == widget.shop.ownerUid;
    final buyerUid = widget.buyerUidOverride ?? currentUid;
    final buyerName = widget.buyerNameOverride ??
        state.userProfile?.displayName ??
        state.firebaseUser?.displayName ??
        'Affin Customer';

    if (!isOwnerViewing) {
      final guard = canStartShopChat(
        currentUid: currentUid,
        isSuspended: state.isSuspended,
        shop: widget.shop,
      );
      if (!guard.allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(guard.reason ?? 'Chat unavailable.')),
        );
        return;
      }
    }

    setState(() => _sending = true);
    try {
      await state.firestoreService.sendTradeChatMessage(
        threadId: _resolveThreadId(state),
        shop: widget.shop,
        senderUid: currentUid,
        senderName: state.userProfile?.displayName ??
            state.firebaseUser?.displayName ??
            'Member',
        senderRole: isOwnerViewing ? 'seller' : 'buyer',
        body: text,
        buyerUid: buyerUid,
        buyerName: buyerName,
      );
      _msgCtrl.clear();
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Message could not be sent: ${e.toString().replaceFirst('StateError: ', '')}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _requestAdminHelp(AppState state) async {
    final uid = state.firebaseUser?.uid;
    if (uid == null || _escalating) return;
    setState(() => _escalating = true);
    try {
      await state.firestoreService.requestAdminSupervision(
        threadId: _resolveThreadId(state),
        requesterUid: uid,
        reason: 'Requested mediation from mobile buyer-seller chat',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mediation request sent to the Web Admin Control System.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Send at least one message before escalating.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _escalating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentUid = state.firebaseUser?.uid;
    final threadId = _resolveThreadId(state);

    final isSelfChatAttempt =
        widget.existingThreadId == null && currentUid == widget.shop.ownerUid;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            SafeNetworkImage(
              url: widget.shop.logoUrl,
              fallbackLabel: widget.shop.name,
              width: 36,
              height: 36,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.shop.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    widget.shop.neighborhood,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AffinColors.darkMuted
                          : AffinColors.lightMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!isSelfChatAttempt && currentUid != null)
            IconButton(
              tooltip: state.t('requestAdminHelp'),
              onPressed: _escalating ? null : () => _requestAdminHelp(state),
              icon: const Icon(Icons.shield_outlined),
            ),
        ],
      ),
      body: isSelfChatAttempt
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.block_rounded,
                      size: 42,
                      color: AffinColors.amber,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.t('selfChatBlocked'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<TradeChatMessage>>(
                    stream: state.firestoreService.watchChatMessages(threadId),
                    builder: (context, snapshot) {
                      final messages = snapshot.data ?? const [];
                      if (messages.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Ask ${widget.shop.name} about available products, prices, or pickup options.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark
                                    ? AffinColors.darkMuted
                                    : AffinColors.lightMuted,
                              ),
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, idx) {
                          final msg = messages[idx];
                          final isMine = msg.senderUid == currentUid;
                          final isAdmin = msg.senderRole == 'admin';
                          return Align(
                            alignment: isAdmin
                                ? Alignment.center
                                : (isMine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: const BoxConstraints(maxWidth: 290),
                              decoration: BoxDecoration(
                                color: isAdmin
                                    ? AffinColors.amber.withValues(alpha: 0.16)
                                    : isMine
                                        ? (isDark
                                            ? AffinColors.darkEmerald
                                            : AffinColors.emerald)
                                        : (isDark
                                            ? AffinColors.darkSurface
                                            : AffinColors.lightSurface),
                                borderRadius: BorderRadius.circular(16),
                                border: isMine
                                    ? null
                                    : Border.all(
                                        color: isDark
                                            ? AffinColors.darkBorder
                                            : AffinColors.lightBorder,
                                      ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isAdmin)
                                    const Padding(
                                      padding: EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        'ADMIN MEDIATOR',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: AffinColors.amber,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    msg.body,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.35,
                                      color: isMine
                                          ? (isDark
                                              ? AffinColors.darkBg
                                              : Colors.white)
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AffinColors.darkSurface
                          : AffinColors.lightSurface,
                      border: Border(
                        top: BorderSide(
                          color: isDark
                              ? AffinColors.darkBorder
                              : AffinColors.lightBorder,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(state),
                            decoration: const InputDecoration(
                              hintText: 'Write a message...',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sending ? null : () => _sendMessage(state),
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
