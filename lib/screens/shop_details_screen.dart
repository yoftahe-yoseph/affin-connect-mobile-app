import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';

class ShopDetailsScreen extends StatelessWidget {
  final Shop shop;

  const ShopDetailsScreen({super.key, required this.shop});

  Future<void> _callShop(BuildContext context, ResolvedCallablePhone phone) async {
    if (!phone.callable || phone.telHref == null) return;
    final uri = Uri.parse(phone.telHref!);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open phone dialer for ${phone.displayPhone}.'),
        ),
      );
    }
  }

  Future<void> _openDirections(BuildContext context) async {
    final query = (shop.latitude != null && shop.longitude != null)
        ? '${shop.latitude},${shop.longitude}'
        : Uri.encodeComponent('${shop.name}, ${shop.neighborhood}, ${shop.city}');
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$query',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _shareShop() async {
    final url = buildShopShareUrl(shop.shopId);
    await Share.share(
      'Check out ${shop.name} (${shop.neighborhood}, ${shop.city}) on Affin Connect:\n$url',
      subject: shop.name,
    );
  }

  void _openChat(BuildContext context, AppState state) {
    final guard = canStartShopChat(
      currentUid: state.firebaseUser?.uid,
      isSuspended: state.isSuspended,
      shop: shop,
    );
    if (!guard.allowed) {
      if (guard.code == 'AUTH_REQUIRED') {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(guard.reason ?? 'Chat unavailable.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(shop: shop)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final liveShop = state.findShopById(shop.shopId) ?? shop;
    final phone = resolveShopCallablePhone(liveShop);
    final products = state.productsForShop(liveShop.shopId);
    final isTempClosed =
        liveShop.availabilityStatus == ShopAvailabilityStatus.temporarilyClosed;
    final categoryLabel = getShopCategoryLabel(
      liveShop.traderType == 'coffee' ? 'coffee' : liveShop.mainCategory,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(liveShop.name),
        actions: [
          IconButton(
            tooltip: state.t('shareShop'),
            onPressed: _shareShop,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SizedBox(
            height: 185,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SafeNetworkImage(
                  url: liveShop.coverImageUrl,
                  fallbackLabel: liveShop.name,
                  fit: BoxFit.cover,
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.65),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Row(
                    children: [
                      SafeNetworkImage(
                        url: liveShop.logoUrl,
                        fallbackLabel: liveShop.name,
                        width: 60,
                        height: 60,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    liveShop.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (isVerifiedMerchantShop(liveShop))
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: AffinColors.darkEmerald,
                                    size: 18,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$categoryLabel · ${liveShop.neighborhood}, ${liveShop.city}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isTempClosed
                          ? state.t('tempClosed')
                          : state.t('active'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isTempClosed
                            ? AffinColors.amber
                            : (isDark
                                ? AffinColors.darkEmerald
                                : AffinColors.emerald),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '★ ${liveShop.rating.toStringAsFixed(1)} (${liveShop.reviewCount})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (liveShop.operatingHours != null &&
                        liveShop.operatingHours!.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          liveShop.operatingHours!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AffinColors.darkMuted
                                : AffinColors.lightMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: phone.callable
                            ? () => _callShop(context, phone)
                            : null,
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: Text(
                          phone.callable
                              ? state.t('callShop')
                              : state.t('phoneUnavailable'),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openChat(context, state),
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                        label: Text(state.t('chatOwner')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  phone.callable
                      ? 'Verified contact: ${phone.displayPhone}'
                      : (phone.reason ?? 'Phone contact unavailable.'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AffinColors.darkMuted : AffinColors.lightMuted,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'About This Shop',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  liveShop.description,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                if (liveShop.productTypes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Products & Services Offered',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: liveShop.productTypes
                        .map(
                          (type) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AffinColors.darkSurface
                                  : AffinColors.lightSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark
                                    ? AffinColors.darkBorder
                                    : AffinColors.lightBorder,
                              ),
                            ),
                            child: Text(
                              type,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 18),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(
                      '${liveShop.neighborhood}, ${liveShop.city}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        if (liveShop.subCity != null &&
                            liveShop.subCity!.isNotEmpty)
                          liveShop.subCity!,
                        liveShop.address,
                        liveShop.region,
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                    trailing: TextButton(
                      onPressed: () => _openDirections(context),
                      child: Text(state.t('directions')),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (products.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.t('noProductsTitle'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            state.t('noProductsBody'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? AffinColors.darkMuted
                                  : AffinColors.lightMuted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Text(
                    'Listed Products (${products.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...products.map(
                    (p) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        leading: SafeNetworkImage(
                          url: p.imageUrl,
                          fallbackLabel: p.name,
                          width: 56,
                          height: 56,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          formatEtb(p.price),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AffinColors.darkEmerald
                                : AffinColors.emerald,
                          ),
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () {
                            state.addToCart(p);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Added ${p.name} to cart')),
                            );
                          },
                          child: const Text('Add'),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
