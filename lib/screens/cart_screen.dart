import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';
import 'auth_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String _fulfillment = 'delivery';
  final _promoCtrl = TextEditingController();
  String _appliedPromoInput = '';
  bool _placingOrder = false;

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(AppState state, CartTotals totals) async {
    if (state.governanceConfig.orderingPaused) return;
    if (state.cart.isEmpty) return;

    if (!state.isSignedIn) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      return;
    }

    if (totals.totalAmount > state.governanceConfig.maxOrderAmountEtb) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Order exceeds the platform cap of ${formatEtb(state.governanceConfig.maxOrderAmountEtb)}.',
          ),
        ),
      );
      return;
    }

    final firstItem = state.cart.first;
    final shop = state.findShopById(firstItem.product.shopId);
    if (shop == null) return;

    setState(() => _placingOrder = true);
    try {
      final pin = await state.firestoreService.submitOrder(
        customerUid: state.firebaseUser!.uid,
        customerName: state.userProfile?.displayName ??
            state.firebaseUser?.displayName ??
            'Customer',
        customerPhone: state.userProfile?.phoneNumber ?? '',
        shop: shop,
        items: state.cart,
        fulfillmentMethod: _fulfillment,
        neighborhood: state.selectedNeighborhood == 'All Hawassa'
            ? 'Piazza'
            : state.selectedNeighborhood,
        subtotal: totals.subtotal,
        discountAmount: totals.discountAmount,
        deliveryFee: totals.deliveryFee,
        totalAmount: totals.totalAmount,
        promoCode: totals.appliedPromo,
      );
      state.clearCart();
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Order Confirmed'),
            content: Text(
              'Your order with ${shop.name} was placed.\nDelivery verification PIN: $pin',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gov = state.governanceConfig;

    final totals = calculateMobileCartTotals(
      items: state.cart,
      fulfillmentMethod: _fulfillment,
      governanceConfig: gov,
      promoCode: _appliedPromoInput,
    );

    return Scaffold(
      appBar: AppBar(title: Text(state.t('cartTitle'))),
      body: state.cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_bag_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      state.t('cartEmpty'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (gov.orderingPaused)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AffinColors.rose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AffinColors.rose.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      state.t('orderingPausedNotice'),
                      style: const TextStyle(
                        color: AffinColors.rose,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ...state.cart.map(
                  (ci) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          SafeNetworkImage(
                            url: ci.product.imageUrl,
                            fallbackLabel: ci.product.name,
                            width: 56,
                            height: 56,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ci.product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  formatEtb(ci.product.price),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? AffinColors.darkEmerald
                                        : AffinColors.emerald,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => state.updateCartQuantity(
                              ci.product.productId,
                              ci.quantity - 1,
                            ),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '${ci.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          IconButton(
                            onPressed: () => state.updateCartQuantity(
                              ci.product.productId,
                              ci.quantity + 1,
                            ),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'delivery', label: Text('Delivery')),
                    ButtonSegment(value: 'pickup', label: Text('Shop Pickup')),
                  ],
                  selected: {_fulfillment},
                  onSelectionChanged: (v) =>
                      setState(() => _fulfillment = v.first),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Promo code (HAWASSA10, FREEDEL)',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () => setState(
                        () => _appliedPromoInput = _promoCtrl.text.trim(),
                      ),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
                if (totals.promoError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    totals.promoError!,
                    style: const TextStyle(
                      color: AffinColors.rose,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Subtotal',
                          value: formatEtb(totals.subtotal),
                        ),
                        if (totals.discountAmount > 0)
                          _SummaryRow(
                            label: 'Discount (${totals.appliedPromo})',
                            value: '-${formatEtb(totals.discountAmount)}',
                          ),
                        _SummaryRow(
                          label: 'Delivery Fee',
                          value: totals.deliveryFee == 0
                              ? 'Free'
                              : formatEtb(totals.deliveryFee),
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Total',
                          value: formatEtb(totals.totalAmount),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: (gov.orderingPaused || _placingOrder)
                      ? null
                      : () => _placeOrder(state, totals),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _placingOrder
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(state.t('placeOrder')),
                ),
              ],
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
