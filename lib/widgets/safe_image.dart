import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/affin_theme.dart';
import '../utils/shop_directory_utils.dart';

class SafeNetworkImage extends StatelessWidget {
  final String? url;
  final String fallbackLabel;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  const SafeNetworkImage({
    super.key,
    required this.url,
    required this.fallbackLabel,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  Widget _buildFallback(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final words = fallbackLabel.trim().split(RegExp(r'\s+'));
    final initials = words
        .take(2)
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0E3532) : AffinColors.lightMintTint,
        borderRadius: borderRadius,
      ),
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isDark ? AffinColors.darkEmerald : AffinColors.deepTeal,
              ),
            )
          : Icon(
              Icons.storefront_rounded,
              color: isDark ? AffinColors.darkEmerald : AffinColors.deepTeal,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolved = resolveAssetUri(url);
    if (resolved == null) return _buildFallback(context);

    Widget child;
    if (resolved.startsWith('data:image/')) {
      final commaIdx = resolved.indexOf(',');
      if (commaIdx > 0) {
        try {
          final bytes = base64Decode(resolved.substring(commaIdx + 1));
          child = Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _buildFallback(context),
          );
        } catch (_) {
          return _buildFallback(context);
        }
      } else {
        return _buildFallback(context);
      }
    } else {
      child = CachedNetworkImage(
        imageUrl: resolved,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => _buildFallback(context),
        errorWidget: (_, __, ___) => _buildFallback(context),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }
}
