import '../config/app_config.dart';
import '../models/models.dart';

class ShopDirectoryCategory {
  final String slug;
  final String label;
  final List<String> aliases;

  const ShopDirectoryCategory({
    required this.slug,
    required this.label,
    required this.aliases,
  });
}

const List<ShopDirectoryCategory> kShopDirectoryCategories = [
  ShopDirectoryCategory(
    slug: 'coffee',
    label: 'Coffee Traders',
    aliases: ['coffee', 'coffee-traders', 'coffee-honey', 'roaster', 'roasters'],
  ),
  ShopDirectoryCategory(
    slug: 'electronics',
    label: 'Electronics',
    aliases: ['electronics', 'phones', 'mobile', 'tech', 'computers'],
  ),
  ShopDirectoryCategory(
    slug: 'clothing-fashion',
    label: 'Clothing',
    aliases: ['clothing-fashion', 'clothing', 'fashion', 'habesha', 'apparel'],
  ),
  ShopDirectoryCategory(
    slug: 'groceries',
    label: 'Groceries',
    aliases: ['groceries', 'food-spices', 'supermarket', 'spices', 'honey'],
  ),
  ShopDirectoryCategory(
    slug: 'beauty-cosmetics',
    label: 'Beauty',
    aliases: ['beauty-cosmetics', 'beauty', 'cosmetics', 'skincare'],
  ),
  ShopDirectoryCategory(
    slug: 'home-living',
    label: 'Home & Furniture',
    aliases: ['home-living', 'home', 'furniture', 'household', 'kitchenware'],
  ),
  ShopDirectoryCategory(
    slug: 'agriculture',
    label: 'Agriculture',
    aliases: ['agriculture', 'farming', 'produce', 'grains', 'seeds'],
  ),
  ShopDirectoryCategory(
    slug: 'other',
    label: 'Other',
    aliases: ['other', 'services', 'general', 'books'],
  ),
];

const int kMaxImageUploadDataUrlLength = 205000;

String formatEtb(num amount) {
  final safe = amount.isFinite ? amount.round().clamp(0, 999999999) : 0;
  final str = safe.toString();
  final formatted = str.replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return 'ETB $formatted';
}

String? resolveAssetUri(String? rawUrl, {String apiBaseUrl = AppConfig.apiBaseUrl}) {
  final clean = (rawUrl ?? '').trim();
  if (clean.isEmpty) return null;
  if (clean.startsWith('https://') ||
      clean.startsWith('http://') ||
      clean.startsWith('data:image/')) {
    return clean;
  }
  if (clean.startsWith('/')) {
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$base$clean';
  }
  return null;
}

class NormalizedPhone {
  final bool valid;
  final String e164;

  const NormalizedPhone({required this.valid, required this.e164});
}

NormalizedPhone normalizePhoneToE164(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return const NormalizedPhone(valid: false, e164: '');

  final cleaned = trimmed.replaceAll(RegExp(r'[\s\-().]'), '');
  var candidate = cleaned;

  if (candidate.startsWith('00')) {
    candidate = '+${candidate.substring(2)}';
  } else if (RegExp(r'^0[79]\d{8}$').hasMatch(candidate)) {
    candidate = '+251${candidate.substring(1)}';
  } else if (RegExp(r'^[79]\d{8}$').hasMatch(candidate)) {
    candidate = '+251$candidate';
  } else if (RegExp(r'^251[79]\d{8}$').hasMatch(candidate)) {
    candidate = '+$candidate';
  } else if (!candidate.startsWith('+') && RegExp(r'^\d{8,15}$').hasMatch(candidate)) {
    candidate = '+$candidate';
  }

  if (RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(candidate)) {
    return NormalizedPhone(valid: true, e164: candidate);
  }
  return const NormalizedPhone(valid: false, e164: '');
}

String formatDisplayPhoneNumber(String e164) {
  final clean = e164.trim();
  if (RegExp(r'^\+251[79]\d{8}$').hasMatch(clean)) {
    return '+251 ${clean.substring(4, 6)} ${clean.substring(6, 9)} ${clean.substring(9)}';
  }
  return clean;
}

class ResolvedCallablePhone {
  final bool callable;
  final String? e164;
  final String? telHref;
  final String? displayPhone;
  final String source; // 'business' | 'account' | 'none'
  final String? reason;

  const ResolvedCallablePhone({
    required this.callable,
    this.e164,
    this.telHref,
    this.displayPhone,
    required this.source,
    this.reason,
  });
}

ResolvedCallablePhone resolveShopCallablePhone(
  Shop? shop, {
  String? ownerRegisteredPhone,
}) {
  if (shop == null) {
    return const ResolvedCallablePhone(
      callable: false,
      source: 'none',
      reason: 'Shop contact phone is unavailable.',
    );
  }

  final useBusiness = shop.publishBusinessPhone &&
      (shop.businessPhoneNumber?.trim().isNotEmpty ?? false);
  final rawCandidate = useBusiness
      ? shop.businessPhoneNumber!.trim()
      : (shop.phoneNumber.trim().isNotEmpty
          ? shop.phoneNumber.trim()
          : (ownerRegisteredPhone ?? '').trim());

  if (rawCandidate.isEmpty) {
    return const ResolvedCallablePhone(
      callable: false,
      source: 'none',
      reason: 'This shop has not published a phone number yet.',
    );
  }

  final digitsOnly = rawCandidate.replaceAll(RegExp(r'\D'), '');
  if (RegExp(r'^0+$').hasMatch(digitsOnly) ||
      RegExp(r'^2510+$').hasMatch(digitsOnly)) {
    return const ResolvedCallablePhone(
      callable: false,
      source: 'none',
      reason: 'Shop phone number is invalid.',
    );
  }

  final normalized = normalizePhoneToE164(rawCandidate);
  if (!normalized.valid) {
    return const ResolvedCallablePhone(
      callable: false,
      source: 'none',
      reason: 'Shop phone number is not in a valid dialable format.',
    );
  }

  return ResolvedCallablePhone(
    callable: true,
    e164: normalized.e164,
    telHref: 'tel:${normalized.e164}',
    displayPhone: formatDisplayPhoneNumber(normalized.e164),
    source: useBusiness ? 'business' : 'account',
  );
}

bool isVerifiedMerchantShop(Shop shop) {
  if (shop.status != 'approved') return false;
  if (shop.verificationStatus != null &&
      shop.verificationStatus!.isNotEmpty &&
      shop.verificationStatus != 'approved') {
    return false;
  }
  return true;
}

String normalizeShopMainCategory(String? raw) {
  final clean = (raw ?? '').trim().toLowerCase();
  if (clean.isEmpty) return 'other';
  for (final cat in kShopDirectoryCategories) {
    if (cat.slug == clean || cat.aliases.contains(clean)) return cat.slug;
  }
  return 'other';
}

String getShopCategoryLabel(String? slug) {
  final normalized = normalizeShopMainCategory(slug);
  for (final cat in kShopDirectoryCategories) {
    if (cat.slug == normalized) return cat.label;
  }
  return 'Other';
}

bool isShopPubliclyDiscoverable(
  Shop shop, {
  bool strictShopVerification = true,
  bool includeTemporarilyClosed = true,
}) {
  if (shop.status == 'suspended') return false;
  if (strictShopVerification && !isVerifiedMerchantShop(shop)) return false;
  if (!shop.isPublished) return false;
  if (shop.availabilityStatus == ShopAvailabilityStatus.inactive) return false;
  if (!includeTemporarilyClosed &&
      shop.availabilityStatus == ShopAvailabilityStatus.temporarilyClosed) {
    return false;
  }
  return true;
}

List<String> sanitizeProductTypes(String raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final part in raw.split(RegExp(r'[,\n;]+'))) {
    var trimmed = part.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length > 60) trimmed = trimmed.substring(0, 60);
    if (trimmed.length < 2) continue;
    final key = trimmed.toLowerCase();
    if (seen.add(key)) {
      result.add(trimmed);
      if (result.length >= 12) break;
    }
  }
  return result;
}

class PaginatedShops {
  final List<Shop> items;
  final int total;
  final int page;
  final int pageSize;
  final bool hasMore;

  const PaginatedShops({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.hasMore,
  });
}

PaginatedShops filterAndPaginateDiscoverShops(
  List<Shop> shops, {
  String searchQuery = '',
  String category = 'all',
  String location = 'All Hawassa',
  String availability = 'all', // 'all' | 'active' | 'temporarily_closed'
  bool strictShopVerification = true,
  String sortBy = 'featured', // 'featured' | 'nearest' | 'rating'
  Map<String, double> distanceByShopId = const {},
  int page = 1,
  int pageSize = 12,
}) {
  final q = searchQuery.trim().toLowerCase();
  final normalizedCat =
      category != 'all' ? normalizeShopMainCategory(category) : 'all';
  final normalizedLoc = location.trim().toLowerCase();
  final filterLoc = normalizedLoc.isNotEmpty &&
      normalizedLoc != 'all' &&
      normalizedLoc != 'all hawassa';

  final filtered = shops.where((shop) {
    if (!isShopPubliclyDiscoverable(
      shop,
      strictShopVerification: strictShopVerification,
      includeTemporarilyClosed: availability != 'active',
    )) {
      return false;
    }

    if (availability == 'active' &&
        shop.availabilityStatus != ShopAvailabilityStatus.active) {
      return false;
    }
    if (availability == 'temporarily_closed' &&
        shop.availabilityStatus != ShopAvailabilityStatus.temporarilyClosed) {
      return false;
    }

    final shopCat = normalizeShopMainCategory(
      shop.traderType == 'coffee' ? 'coffee' : shop.mainCategory,
    );
    if (normalizedCat != 'all' && shopCat != normalizedCat) {
      return false;
    }

    if (filterLoc) {
      final locHaystack =
          '${shop.region} ${shop.city} ${shop.subCity ?? ''} ${shop.neighborhood} ${shop.address}'
              .toLowerCase();
      if (!locHaystack.contains(normalizedLoc)) return false;
    }

    if (q.isNotEmpty) {
      final haystack = [
        shop.name,
        shop.description,
        shopCat,
        getShopCategoryLabel(shopCat),
        shop.productTypes.join(' '),
        shop.neighborhood,
        shop.city,
        shop.address,
      ].join(' ').toLowerCase();
      if (!haystack.contains(q)) return false;
    }

    return true;
  }).toList();

  filtered.sort((a, b) {
    if (sortBy == 'nearest') {
      final da = distanceByShopId[a.shopId] ?? double.infinity;
      final db = distanceByShopId[b.shopId] ?? double.infinity;
      if (da != db) return da.compareTo(db);
    } else if (sortBy == 'rating') {
      if (b.rating != a.rating) return b.rating.compareTo(a.rating);
      return b.reviewCount.compareTo(a.reviewCount);
    } else {
      final aOpen = a.availabilityStatus == ShopAvailabilityStatus.active ? 1 : 0;
      final bOpen = b.availabilityStatus == ShopAvailabilityStatus.active ? 1 : 0;
      if (bOpen != aOpen) return bOpen.compareTo(aOpen);
      if (a.featured != b.featured) return b.featured ? 1 : -1;
      if (b.reviewCount != a.reviewCount) {
        return b.reviewCount.compareTo(a.reviewCount);
      }
    }
    return b.createdAt.compareTo(a.createdAt);
  });

  final safePageSize = pageSize.clamp(1, 50);
  final safePage = page < 1 ? 1 : page;
  final start = (safePage - 1) * safePageSize;
  final end = (start + safePageSize).clamp(0, filtered.length);
  final items = start >= filtered.length ? <Shop>[] : filtered.sublist(start, end);

  return PaginatedShops(
    items: items,
    total: filtered.length,
    page: safePage,
    pageSize: safePageSize,
    hasMore: end < filtered.length,
  );
}

class ChatGuardResult {
  final bool allowed;
  final String? code;
  final String? reason;

  const ChatGuardResult({required this.allowed, this.code, this.reason});
}

ChatGuardResult canStartShopChat({
  required String? currentUid,
  required bool isSuspended,
  required Shop? shop,
}) {
  final uid = (currentUid ?? '').trim();
  if (uid.isEmpty) {
    return const ChatGuardResult(
      allowed: false,
      code: 'AUTH_REQUIRED',
      reason: 'Please sign in to chat with this shop owner.',
    );
  }
  if (isSuspended) {
    return const ChatGuardResult(
      allowed: false,
      code: 'ACCOUNT_SUSPENDED',
      reason: 'Your account is currently suspended and cannot start new chats.',
    );
  }
  if (shop == null || shop.status == 'suspended') {
    return const ChatGuardResult(
      allowed: false,
      code: 'SHOP_UNAVAILABLE',
      reason: 'This shop is currently unavailable for messaging.',
    );
  }
  if (shop.ownerUid.isNotEmpty && shop.ownerUid == uid) {
    return const ChatGuardResult(
      allowed: false,
      code: 'SELF_CHAT_BLOCKED',
      reason: 'You cannot start a customer chat with your own shop.',
    );
  }
  return const ChatGuardResult(allowed: true);
}

String buildShopChatThreadId(String shopId, String buyerUid) {
  String clean(String raw, int maxLen) {
    final s = raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '-')
        .replaceAll(RegExp(r'-+'), '-');
    final safe = s.isEmpty ? 'default' : s;
    return safe.length > maxLen ? safe.substring(0, maxLen) : safe;
  }

  final rawId = 'shop-${clean(shopId, 56)}--${clean(buyerUid, 60)}';
  return rawId.length > 128 ? rawId.substring(0, 128) : rawId;
}

String buildShopShareUrl(String shopId, {String baseUrl = AppConfig.apiBaseUrl}) {
  final cleanOrigin = baseUrl.replaceFirst(RegExp(r'/+$'), '');
  return '$cleanOrigin/?mode=marketplace&shop=${Uri.encodeComponent(shopId.trim())}';
}

class CartTotals {
  final int itemCount;
  final double subtotal;
  final double discountAmount;
  final double deliveryFee;
  final double totalAmount;
  final String? appliedPromo;
  final String? promoError;

  const CartTotals({
    required this.itemCount,
    required this.subtotal,
    required this.discountAmount,
    required this.deliveryFee,
    required this.totalAmount,
    this.appliedPromo,
    this.promoError,
  });
}

CartTotals calculateMobileCartTotals({
  required List<CartItem> items,
  required String fulfillmentMethod, // 'delivery' | 'pickup'
  required GovernanceConfig governanceConfig,
  String promoCode = '',
}) {
  double subtotal = 0;
  int itemCount = 0;
  for (final item in items) {
    if (item.quantity <= 0) continue;
    itemCount += item.quantity;
    subtotal += item.product.price * item.quantity;
  }

  final code = promoCode.trim().toUpperCase();
  double discount = 0;
  bool waivesDelivery = false;
  String? appliedPromo;
  String? promoError;

  if (code.isNotEmpty) {
    if (code == 'HAWASSA10') {
      if (subtotal >= 300) {
        discount = (subtotal * 0.1).roundToDouble().clamp(0, 500);
        appliedPromo = 'HAWASSA10';
      } else {
        promoError = 'Minimum ETB 300 required for HAWASSA10.';
      }
    } else if (code == 'SIDAMA150') {
      if (subtotal >= 1000) {
        discount = 150;
        appliedPromo = 'SIDAMA150';
      } else {
        promoError = 'Minimum ETB 1,000 required for SIDAMA150.';
      }
    } else if (code == 'FREEDEL') {
      if (fulfillmentMethod == 'delivery') {
        waivesDelivery = true;
        appliedPromo = 'FREEDEL';
      } else {
        promoError = 'FREEDEL applies only to delivery orders.';
      }
    } else {
      promoError = 'Invalid promo code. Try HAWASSA10, SIDAMA150, or FREEDEL.';
    }
  }

  final netSubtotal = (subtotal - discount).clamp(0.0, double.infinity);
  final freeByThreshold = subtotal >= governanceConfig.freeDeliveryThresholdEtb;
  final deliveryFee = items.isNotEmpty &&
          fulfillmentMethod == 'delivery' &&
          !freeByThreshold &&
          !waivesDelivery
      ? governanceConfig.deliveryFeeEtb
      : 0.0;

  return CartTotals(
    itemCount: itemCount,
    subtotal: subtotal,
    discountAmount: discount,
    deliveryFee: deliveryFee,
    totalAmount: netSubtotal + deliveryFee,
    appliedPromo: appliedPromo,
    promoError: promoError,
  );
}

Map<String, String> validateShopProfileForm({
  required String name,
  required String mainCategory,
  required String productTypesRaw,
  required String description,
  required String neighborhood,
  required String address,
  required String phoneNumber,
  String businessPhoneNumber = '',
  bool publishBusinessPhone = false,
}) {
  final errors = <String, String>{};
  if (name.trim().length < 3 || name.trim().length > 100) {
    errors['name'] = 'Shop name must be between 3 and 100 characters.';
  }
  if (mainCategory.trim().isEmpty) {
    errors['mainCategory'] = 'Please select a main category.';
  }
  if (sanitizeProductTypes(productTypesRaw).isEmpty) {
    errors['productTypes'] = 'Add at least one product type your shop offers.';
  }
  if (description.trim().length < 10 || description.trim().length > 1000) {
    errors['description'] = 'Description must be 10–1,000 characters.';
  }
  if (neighborhood.trim().length < 2) {
    errors['neighborhood'] = 'Select a neighborhood.';
  }
  if (address.trim().length < 4 || address.trim().length > 200) {
    errors['address'] = 'Enter a street, building, or stall location.';
  }

  final phoneCheck = normalizePhoneToE164(phoneNumber);
  if (publishBusinessPhone || businessPhoneNumber.trim().isNotEmpty) {
    final bizCheck = normalizePhoneToE164(businessPhoneNumber);
    if (!bizCheck.valid) {
      errors['businessPhoneNumber'] =
          'Enter a valid business phone (e.g. 0911234567 or +251911234567).';
    }
  }
  if (!phoneCheck.valid && !publishBusinessPhone) {
    errors['phoneNumber'] =
        'Enter a valid phone number (e.g. 0911234567 or +251911234567).';
  }
  return errors;
}
