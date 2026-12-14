import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_translations.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/hawassa_coordinates.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';
import '../widgets/shop_card.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';
import 'shop_details_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(String? categorySlug) onOpenDiscover;

  const HomeScreen({super.key, required this.onOpenDiscover});

  Future<void> _showConnectSheet(
    BuildContext context,
    AppState state,
    Shop shop,
  ) async {
    final phone = resolveShopCallablePhone(shop);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.name,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${shop.neighborhood}, ${shop.city}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: phone.callable
                      ? () async {
                          Navigator.of(ctx).pop();
                          await launchUrl(
                            Uri.parse(phone.telHref!),
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      : null,
                  icon: const Icon(Icons.call_rounded),
                  label: Text(
                    phone.callable
                        ? '${state.t('callShop')} (${phone.displayPhone})'
                        : state.t('phoneUnavailable'),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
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
                        SnackBar(content: Text(guard.reason ?? 'Chat blocked.')),
                      );
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatScreen(shop: shop)),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: Text(state.t('chatOwner')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showNeighborhoodPicker(
    BuildContext context,
    AppState state,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text(
              'Select Hawassa Neighborhood',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            ...kHawassaNeighborhoods.map(
              (area) => ListTile(
                title: Text(getLocalizedNeighborhood(area, state.language)),
                trailing: state.selectedNeighborhood == area
                    ? const Icon(Icons.check_rounded, color: AffinColors.emerald)
                    : null,
                onTap: () {
                  state.setNeighborhood(area);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gov = state.governanceConfig;
    final distances = state.distanceByShopId;

    final featuredShops = filterAndPaginateDiscoverShops(
      state.shops,
      location: state.selectedNeighborhood,
      strictShopVerification: gov.strictShopVerification,
      distanceByShopId: distances,
      page: 1,
      pageSize: 6,
    ).items;

    final activeProducts =
        state.products.where((p) => p.status == 'active').take(8).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/affin_logo.png',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.t('appName'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  state.t('tagline'),
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        isDark ? AffinColors.darkMuted : AffinColors.lightMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: state.t('themeMode'),
            onPressed: state.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshShopsFromApi,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (gov.maintenanceBanner.trim().isNotEmpty || gov.orderingPaused)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AffinColors.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AffinColors.amber.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.campaign_outlined,
                      color: AffinColors.amber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        gov.maintenanceBanner.trim().isNotEmpty
                            ? gov.maintenanceBanner
                            : state.t('orderingPausedNotice'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _showNeighborhoodPicker(context, state),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AffinColors.darkSurface
                            : AffinColors.lightSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AffinColors.darkBorder
                              : AffinColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: isDark
                                ? AffinColors.darkEmerald
                                : AffinColors.emerald,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              getLocalizedNeighborhood(
                                state.selectedNeighborhood,
                                state.language,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonalIcon(
                  onPressed: state.detectingLocation
                      ? null
                      : () async {
                          final msg = await state.detectGpsNeighborhood();
                          if (msg != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg)),
                            );
                          }
                        },
                  icon: state.detectingLocation
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, size: 16),
                  label: Text(state.t('useGps')),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF0F2D2E), Color(0xFF091B1E)]
                      : const [AffinColors.deepTeal, Color(0xFF0A4945)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: AffinColors.darkEmerald.withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.t('heroTitle'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    state.t('heroSubtitle'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => onOpenDiscover(null),
                    style: FilledButton.styleFrom(
                      backgroundColor: AffinColors.darkEmerald,
                      foregroundColor: AffinColors.darkBg,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(state.t('discoverShopsTitle')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              state.t('categories'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kShopDirectoryCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final cat = kShopDirectoryCategories[idx];
                  return ActionChip(
                    label: Text(cat.label),
                    onPressed: () => onOpenDiscover(cat.slug),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.coffee_rounded,
                          color: AffinColors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.t('coffeeHubTitle'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.t('coffeeHubSubtitle'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AffinColors.darkMuted
                            : AffinColors.lightMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => onOpenDiscover('coffee'),
                      child: Text(state.t('exploreCoffeeHub')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  state.t('featuredShops'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenDiscover(null),
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...featuredShops.map(
              (shop) => ShopCard(
                shop: shop,
                distanceKm: distances[shop.shopId],
                viewShopLabel: state.t('viewShop'),
                connectLabel: state.t('connectOwner'),
                verifiedLabel: state.t('verified'),
                activeLabel: state.t('active'),
                tempClosedLabel: state.t('tempClosed'),
                onViewShop: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ShopDetailsScreen(shop: shop),
                    ),
                  );
                },
                onConnectOwner: () => _showConnectSheet(context, state, shop),
              ),
            ),
            if (activeProducts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                state.t('popularProducts'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.78,
                ),
                itemCount: activeProducts.length,
                itemBuilder: (context, idx) {
                  final product = activeProducts[idx];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SafeNetworkImage(
                              url: product.imageUrl,
                              fallbackLabel: product.name,
                              width: double.infinity,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            product.shopName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AffinColors.darkMuted
                                  : AffinColors.lightMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formatEtb(product.price),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: isDark
                                      ? AffinColors.darkEmerald
                                      : AffinColors.emerald,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  state.addToCart(product);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added ${product.name}'),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AffinColors.darkEmerald
                                        : AffinColors.emerald,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: isDark
                                        ? AffinColors.darkBg
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
