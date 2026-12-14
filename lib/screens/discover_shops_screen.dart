import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/shop_card.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';
import 'shop_details_screen.dart';

class DiscoverShopsScreen extends StatefulWidget {
  final String? initialCategory;

  const DiscoverShopsScreen({super.key, this.initialCategory});

  @override
  State<DiscoverShopsScreen> createState() => _DiscoverShopsScreenState();
}

class _DiscoverShopsScreenState extends State<DiscoverShopsScreen> {
  final _searchCtrl = TextEditingController();
  late String _selectedCategory;
  String _availability = 'all';
  String _sortBy = 'featured';
  int _visiblePages = 1;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? 'all';
  }

  @override
  void didUpdateWidget(covariant DiscoverShopsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory &&
        widget.initialCategory != null) {
      setState(() {
        _selectedCategory = widget.initialCategory!;
        _visiblePages = 1;
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showConnectModal(
    BuildContext context,
    AppState state,
    Shop shop,
  ) async {
    final phone = resolveShopCallablePhone(shop);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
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
                      ? '${state.t('callShop')} · ${phone.displayPhone}'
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final distances = state.distanceByShopId;

    final paginated = filterAndPaginateDiscoverShops(
      state.shops,
      searchQuery: _searchCtrl.text,
      category: _selectedCategory,
      location: state.selectedNeighborhood,
      availability: _availability,
      strictShopVerification: state.governanceConfig.strictShopVerification,
      sortBy: _sortBy,
      distanceByShopId: distances,
      page: 1,
      pageSize: _visiblePages * 10,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(state.t('discoverShopsTitle')),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort shops',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sortBy,
            onSelected: (val) => setState(() => _sortBy = val),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'featured', child: Text('Featured')),
              PopupMenuItem(value: 'nearest', child: Text('Nearest (GPS)')),
              PopupMenuItem(value: 'rating', child: Text('Top Rated')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshShopsFromApi,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() => _visiblePages = 1),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: state.t('discoverSearchHint'),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _visiblePages = 1);
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: Text(state.t('allShops')),
                    selected: _selectedCategory == 'all',
                    onSelected: (_) => setState(() {
                      _selectedCategory = 'all';
                      _visiblePages = 1;
                    }),
                  ),
                  const SizedBox(width: 8),
                  ...kShopDirectoryCategories.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.label),
                        selected: _selectedCategory == cat.slug,
                        onSelected: (_) => setState(() {
                          _selectedCategory = cat.slug;
                          _visiblePages = 1;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilterChip(
                  label: Text(state.t('openNow')),
                  selected: _availability == 'active',
                  onSelected: (val) => setState(() {
                    _availability = val ? 'active' : 'all';
                    _visiblePages = 1;
                  }),
                ),
                const SizedBox(width: 8),
                Text(
                  '${paginated.total} verified shop${paginated.total == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color:
                        isDark ? AffinColors.darkMuted : AffinColors.lightMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (paginated.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const Icon(Icons.storefront_outlined, size: 42),
                    const SizedBox(height: 12),
                    Text(
                      'No verified shops match your current filters.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        state.setNeighborhood('All Hawassa');
                        setState(() {
                          _selectedCategory = 'all';
                          _availability = 'all';
                          _visiblePages = 1;
                        });
                      },
                      child: const Text('Reset Filters'),
                    ),
                  ],
                ),
              )
            else ...[
              ...paginated.items.map(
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
                  onConnectOwner: () => _showConnectModal(context, state, shop),
                ),
              ),
              if (paginated.hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OutlinedButton(
                    onPressed: () => setState(() => _visiblePages += 1),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: Text(state.t('loadMore')),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
