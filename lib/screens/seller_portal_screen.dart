import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';
import 'auth_screen.dart';
import 'shop_details_screen.dart';
import 'shop_profile_form_screen.dart';

class SellerPortalScreen extends StatefulWidget {
  const SellerPortalScreen({super.key});

  @override
  State<SellerPortalScreen> createState() => _SellerPortalScreenState();
}

class _SellerPortalScreenState extends State<SellerPortalScreen> {
  List<Shop> _myShops = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMyShops());
  }

  Future<void> _loadMyShops() async {
    final state = context.read<AppState>();
    if (!state.isSignedIn) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final apiShops = await state.apiService.fetchMySellerShops();
      if (mounted) setState(() => _myShops = apiShops);
    } catch (e) {
      final uid = state.firebaseUser?.uid;
      final localOwned = state.shops.where((s) => s.ownerUid == uid).toList();
      if (mounted) {
        setState(() {
          _myShops = localOwned;
          _error = localOwned.isEmpty ? e.toString() : null;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleStatus(
    AppState state,
    Shop shop,
    ShopAvailabilityStatus nextStatus,
  ) async {
    try {
      await state.apiService.updateShopAvailability(
        shopId: shop.shopId,
        status: nextStatus,
        isPublished: nextStatus != ShopAvailabilityStatus.inactive,
      );
      await _loadMyShops();
      await state.refreshShopsFromApi();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!state.isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(state.t('sellerPortal'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.storefront_outlined, size: 46),
                const SizedBox(height: 12),
                Text(
                  'Sign in with your Seller account to create and manage your Shop Profile.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => const AuthScreen(
                          initialRegisterMode: true,
                          initialRole: 'seller',
                        ),
                      ),
                    );
                    if (ok == true) _loadMyShops();
                  },
                  child: const Text('Sign In / Register as Seller'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(state.t('sellerPortal'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(context).push<Shop>(
            MaterialPageRoute(
              builder: (_) => const ShopProfileFormScreen(),
            ),
          );
          if (created != null) _loadMyShops();
        },
        icon: const Icon(Icons.add_business_outlined),
        label: Text(state.t('createShopProfile')),
      ),
      body: RefreshIndicator(
        onRefresh: _loadMyShops,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shop Directory Presence',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create a shop profile with your category, product types, Hawassa location, and verified phone number — no product uploads required. Merchant verification is approved by the Web Admin Control System.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AffinColors.darkMuted
                            : AffinColors.lightMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AffinColors.rose),
                ),
              )
            else if (_myShops.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'You have not created a shop profile yet. Tap "Create Shop Profile" below to start.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AffinColors.darkMuted
                          : AffinColors.lightMuted,
                    ),
                  ),
                ),
              )
            else
              ..._myShops.map((shop) {
                final verified = isVerifiedMerchantShop(shop);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SafeNetworkImage(
                              url: shop.logoUrl,
                              fallbackLabel: shop.name,
                              width: 50,
                              height: 50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    shop.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${getShopCategoryLabel(shop.mainCategory)} · ${shop.neighborhood}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    verified
                                        ? 'Verified · ${Shop.availabilityToWire(shop.availabilityStatus).replaceAll('_', ' ').toUpperCase()}'
                                        : 'Pending Admin Verification',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: verified
                                          ? (isDark
                                              ? AffinColors.darkEmerald
                                              : AffinColors.emerald)
                                          : AffinColors.amber,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () async {
                                final updated =
                                    await Navigator.of(context).push<Shop>(
                                  MaterialPageRoute(
                                    builder: (_) => ShopProfileFormScreen(
                                      existingShop: shop,
                                    ),
                                  ),
                                );
                                if (updated != null) _loadMyShops();
                              },
                              child: const Text('Edit'),
                            ),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ShopDetailsScreen(shop: shop),
                                  ),
                                );
                              },
                              child: const Text('Preview'),
                            ),
                            if (shop.availabilityStatus !=
                                ShopAvailabilityStatus.active)
                              FilledButton.tonal(
                                onPressed: () => _toggleStatus(
                                  state,
                                  shop,
                                  ShopAvailabilityStatus.active,
                                ),
                                child: const Text('Activate'),
                              ),
                            if (shop.availabilityStatus ==
                                ShopAvailabilityStatus.active)
                              OutlinedButton(
                                onPressed: () => _toggleStatus(
                                  state,
                                  shop,
                                  ShopAvailabilityStatus.temporarilyClosed,
                                ),
                                child: const Text('Temp Close'),
                              ),
                            if (shop.availabilityStatus !=
                                ShopAvailabilityStatus.inactive)
                              OutlinedButton(
                                onPressed: () => _toggleStatus(
                                  state,
                                  shop,
                                  ShopAvailabilityStatus.inactive,
                                ),
                                child: const Text('Deactivate'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
