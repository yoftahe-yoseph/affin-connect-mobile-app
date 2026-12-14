import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/affin_theme.dart';
import '../utils/hawassa_coordinates.dart';
import '../utils/shop_directory_utils.dart';
import 'safe_image.dart';

class ShopCard extends StatelessWidget {
  final Shop shop;
  final double? distanceKm;
  final String viewShopLabel;
  final String connectLabel;
  final String verifiedLabel;
  final String activeLabel;
  final String tempClosedLabel;
  final VoidCallback onViewShop;
  final VoidCallback onConnectOwner;

  const ShopCard({
    super.key,
    required this.shop,
    this.distanceKm,
    required this.viewShopLabel,
    required this.connectLabel,
    required this.verifiedLabel,
    required this.activeLabel,
    required this.tempClosedLabel,
    required this.onViewShop,
    required this.onConnectOwner,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isTempClosed =
        shop.availabilityStatus == ShopAvailabilityStatus.temporarilyClosed;
    final categoryLabel = getShopCategoryLabel(
      shop.traderType == 'coffee' ? 'coffee' : shop.mainCategory,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onViewShop,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SafeNetworkImage(
                    url: shop.logoUrl,
                    fallbackLabel: shop.name,
                    width: 56,
                    height: 56,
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
                                shop.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isVerifiedMerchantShop(shop)) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: isDark
                                    ? AffinColors.darkEmerald
                                    : AffinColors.emerald,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            categoryLabel,
                            shop.neighborhood,
                            if (distanceKm != null) formatDistanceLabel(distanceKm!),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AffinColors.darkMuted
                                : AffinColors.lightMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              isTempClosed ? tempClosedLabel : activeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isTempClosed
                                    ? AffinColors.amber
                                    : (isDark
                                        ? AffinColors.darkEmerald
                                        : AffinColors.emerald),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '★ ${shop.rating.toStringAsFixed(1)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (shop.productTypes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  shop.productTypes.take(4).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDark ? AffinColors.darkCyan : AffinColors.deepTeal,
                  ),
                ),
              ],
              if (shop.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  shop.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AffinColors.darkMuted : AffinColors.lightMuted,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onViewShop,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(viewShopLabel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: onConnectOwner,
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: Text(
                        connectLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
