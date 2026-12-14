import 'package:affin_connect_mobile/models/models.dart';
import 'package:affin_connect_mobile/utils/hawassa_coordinates.dart';
import 'package:affin_connect_mobile/utils/shop_directory_utils.dart';
import 'package:flutter_test/flutter_test.dart';

Shop _makeShop({
  String shopId = 'shop-1',
  String ownerUid = 'seller-1',
  String name = 'Sidama Aroma Coffee',
  String phoneNumber = '0911223344',
  String? businessPhoneNumber,
  bool publishBusinessPhone = false,
  String mainCategory = 'coffee',
  String neighborhood = 'Piazza',
  String status = 'approved',
  String? verificationStatus = 'approved',
  ShopAvailabilityStatus availabilityStatus = ShopAvailabilityStatus.active,
  bool isPublished = true,
  bool featured = false,
  List<String> productTypes = const ['Sidama Green Beans', 'Roasted Coffee'],
}) {
  return Shop(
    shopId: shopId,
    ownerUid: ownerUid,
    name: name,
    slug: shopId,
    description: 'Verified Hawassa merchant serving Sidama Region customers.',
    logoUrl: '',
    coverImageUrl: '',
    phoneNumber: phoneNumber,
    businessPhoneNumber: businessPhoneNumber,
    publishBusinessPhone: publishBusinessPhone,
    mainCategory: mainCategory,
    productTypes: productTypes,
    neighborhood: neighborhood,
    address: 'Main Street, Piazza',
    status: status,
    verificationStatus: verificationStatus,
    availabilityStatus: availabilityStatus,
    isPublished: isPublished,
    featured: featured,
    createdAt: '2026-01-01T00:00:00Z',
    updatedAt: '2026-01-01T00:00:00Z',
  );
}

void main() {
  group('Phone normalization & Call Shop resolution', () {
    test('normalizes Ethiopian local numbers to E.164', () {
      expect(normalizePhoneToE164('0911223344').e164, '+251911223344');
      expect(normalizePhoneToE164('911-223-344').e164, '+251911223344');
      expect(normalizePhoneToE164('+251 911 223 344').e164, '+251911223344');
      expect(normalizePhoneToE164('invalid').valid, isFalse);
    });

    test('resolves registered phone by default and business phone when enabled', () {
      final defaultShop = _makeShop(
        phoneNumber: '0911223344',
        businessPhoneNumber: '0922334455',
        publishBusinessPhone: false,
      );
      final resolvedDefault = resolveShopCallablePhone(defaultShop);
      expect(resolvedDefault.callable, isTrue);
      expect(resolvedDefault.telHref, 'tel:+251911223344');
      expect(resolvedDefault.source, 'account');

      final bizShop = _makeShop(
        phoneNumber: '0911223344',
        businessPhoneNumber: '0922334455',
        publishBusinessPhone: true,
      );
      final resolvedBiz = resolveShopCallablePhone(bizShop);
      expect(resolvedBiz.callable, isTrue);
      expect(resolvedBiz.telHref, 'tel:+251922334455');
      expect(resolvedBiz.source, 'business');
    });

    test('disables call action for missing or zero-filled phone numbers', () {
      final badShop = _makeShop(phoneNumber: '0000000000');
      final res = resolveShopCallablePhone(badShop);
      expect(res.callable, isFalse);
      expect(res.telHref, isNull);
    });
  });

  group('Discover Shops filtering & verification gates', () {
    test('excludes suspended, unverified, and inactive shops when strict mode is on', () {
      final shops = [
        _makeShop(shopId: 's1', name: 'Verified Open'),
        _makeShop(
          shopId: 's2',
          name: 'Temp Closed',
          availabilityStatus: ShopAvailabilityStatus.temporarilyClosed,
        ),
        _makeShop(shopId: 's3', name: 'Pending Shop', status: 'pending'),
        _makeShop(shopId: 's4', name: 'Suspended Shop', status: 'suspended'),
        _makeShop(
          shopId: 's5',
          name: 'Inactive Shop',
          availabilityStatus: ShopAvailabilityStatus.inactive,
        ),
      ];

      final all = filterAndPaginateDiscoverShops(shops, strictShopVerification: true);
      expect(all.items.map((s) => s.shopId), ['s1', 's2']);

      final openOnly = filterAndPaginateDiscoverShops(
        shops,
        availability: 'active',
        strictShopVerification: true,
      );
      expect(openOnly.items.map((s) => s.shopId), ['s1']);
    });

    test('filters by search query across product types and neighborhood', () {
      final shops = [
        _makeShop(
          shopId: 'coffee-1',
          name: 'Yirga Roasters',
          neighborhood: 'Tabor',
          productTypes: const ['Washed Yirgacheffe', 'Green Beans'],
        ),
        _makeShop(
          shopId: 'elec-1',
          name: 'Lakeview Electronics',
          mainCategory: 'electronics',
          neighborhood: 'Piazza',
          productTypes: const ['Smartphones', 'Chargers'],
        ),
      ];

      final res = filterAndPaginateDiscoverShops(
        shops,
        searchQuery: 'smartphones',
      );
      expect(res.total, 1);
      expect(res.items.first.shopId, 'elec-1');
    });
  });

  group('In-app chat guards & thread IDs', () {
    test('blocks self-chat, suspended accounts, and unauthenticated users', () {
      final shop = _makeShop(ownerUid: 'owner-99');

      expect(
        canStartShopChat(currentUid: null, isSuspended: false, shop: shop).code,
        'AUTH_REQUIRED',
      );
      expect(
        canStartShopChat(currentUid: 'owner-99', isSuspended: false, shop: shop).code,
        'SELF_CHAT_BLOCKED',
      );
      expect(
        canStartShopChat(currentUid: 'buyer-1', isSuspended: true, shop: shop).code,
        'ACCOUNT_SUSPENDED',
      );
      expect(
        canStartShopChat(currentUid: 'buyer-1', isSuspended: false, shop: shop).allowed,
        isTrue,
      );
    });

    test('produces deterministic thread IDs matching web Firestore schema', () {
      expect(
        buildShopChatThreadId('shop_12', 'buyer_34'),
        'shop-shop_12--buyer_34',
      );
    });
  });

  group('Hawassa GPS & Web Admin synchronized cart totals', () {
    test('resolves nearest Hawassa neighborhood from GPS coordinates', () {
      final match = resolveClosestNeighborhood(7.0504, 38.4955);
      expect(match.neighborhood, 'Hawassa University Main Campus');
    });

    test('applies Web Admin delivery fee and free-delivery threshold', () {
      const product = Product(
        productId: 'p1',
        shopId: 'shop-1',
        shopName: 'Sidama Aroma',
        name: 'Sidama Coffee 1kg',
        description: 'Freshly roasted',
        category: 'coffee',
        price: 850,
        stock: 10,
        imageUrl: '',
      );
      const gov = GovernanceConfig(
        deliveryFeeEtb: 120,
        freeDeliveryThresholdEtb: 1500,
      );

      final under = calculateMobileCartTotals(
        items: const [CartItem(product: product, quantity: 1)],
        fulfillmentMethod: 'delivery',
        governanceConfig: gov,
      );
      expect(under.deliveryFee, 120);
      expect(under.totalAmount, 970);

      final over = calculateMobileCartTotals(
        items: const [CartItem(product: product, quantity: 2)],
        fulfillmentMethod: 'delivery',
        governanceConfig: gov,
      );
      expect(over.deliveryFee, 0);
      expect(over.totalAmount, 1700);
    });
  });

  group('Shop profile form validation', () {
    test('validates required shop profile fields without requiring product listings', () {
      final errors = validateShopProfileForm(
        name: 'Ab',
        mainCategory: 'coffee',
        productTypesRaw: '',
        description: 'Short',
        neighborhood: 'Piazza',
        address: '12',
        phoneNumber: 'bad',
      );
      expect(errors.containsKey('name'), isTrue);
      expect(errors.containsKey('productTypes'), isTrue);
      expect(errors.containsKey('description'), isTrue);
      expect(errors.containsKey('address'), isTrue);
      expect(errors.containsKey('phoneNumber'), isTrue);

      final clean = validateShopProfileForm(
        name: 'Hawassa Coffee Hub',
        mainCategory: 'coffee',
        productTypesRaw: 'Green Beans, Roasted Coffee',
        description: 'Direct Sidama coffee traders serving Hawassa Piazza.',
        neighborhood: 'Piazza',
        address: 'Piazza Main Road, Stall 14',
        phoneNumber: '+251911223344',
      );
      expect(clean, isEmpty);
    });
  });
}
