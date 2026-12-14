import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final uid = state.firebaseUser?.uid;

    return Scaffold(
      appBar: AppBar(title: Text(state.t('messagesInbox'))),
      body: uid == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 44),
                    const SizedBox(height: 12),
                    Text(
                      'Sign in to view your buyer–seller conversations.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                        );
                      },
                      child: Text(state.t('signInRegister')),
                    ),
                  ],
                ),
              ),
            )
          : StreamBuilder<List<TradeChatThread>>(
              stream: state.firestoreService.watchUserChatThreads(uid),
              builder: (context, snapshot) {
                final threads = snapshot.data ?? const [];
                if (threads.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No conversations yet. Open any verified shop and tap "Chat with Owner".',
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

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: threads.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final thread = threads[idx];
                    final shop = state.findShopById(thread.shopId) ??
                        Shop(
                          shopId: thread.shopId,
                          ownerUid: thread.sellerUid,
                          name: thread.shopName,
                          slug: thread.shopId,
                          description: '',
                          logoUrl: '',
                          coverImageUrl: '',
                          phoneNumber: '',
                          neighborhood: 'Hawassa',
                          address: '',
                          createdAt: thread.createdAt,
                          updatedAt: thread.updatedAt,
                        );
                    final isEscalated =
                        thread.supervisionStatus == 'requested' ||
                            thread.supervisionStatus == 'active';

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                thread.shopName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isEscalated)
                              const Text(
                                'MEDIATION',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AffinColors.amber,
                                ),
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            thread.lastMessageText ?? 'Tap to open chat',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                shop: shop,
                                existingThreadId: thread.threadId,
                                buyerUidOverride: thread.buyerUid,
                                buyerNameOverride: thread.buyerName,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
