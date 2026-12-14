enum SupportedLanguage { en, am, om, sid }

enum ShopAvailabilityStatus { active, temporarilyClosed, inactive }

enum PreferredContactMethod { phone, chat, both }

class Coordinates {
  final double lat;
  final double lng;

  const Coordinates({required this.lat, required this.lng});
}

class GovernanceConfig {
  final double deliveryFeeEtb;
  final double freeDeliveryThresholdEtb;
  final double maxOrderAmountEtb;
  final bool orderingPaused;
  final String maintenanceBanner;
  final bool strictShopVerification;
  final String updatedAt;

  const GovernanceConfig({
    this.deliveryFeeEtb = 80,
    this.freeDeliveryThresholdEtb = 2000,
    this.maxOrderAmountEtb = 250000,
    this.orderingPaused = false,
    this.maintenanceBanner = '',
    this.strictShopVerification = true,
    this.updatedAt = '',
  });

  factory GovernanceConfig.fromJson(Map<String, dynamic> json) {
    return GovernanceConfig(
      deliveryFeeEtb: (json['deliveryFeeEtb'] as num?)?.toDouble() ?? 80,
      freeDeliveryThresholdEtb:
          (json['freeDeliveryThresholdEtb'] as num?)?.toDouble() ?? 2000,
      maxOrderAmountEtb:
          (json['maxOrderAmountEtb'] as num?)?.toDouble() ?? 250000,
      orderingPaused: json['orderingPaused'] == true,
      maintenanceBanner: (json['maintenanceBanner'] ?? '').toString(),
      strictShopVerification: json['strictShopVerification'] != false,
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }
}

class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String? phoneNumber;
  final String role; // 'customer' | 'seller' (admin lives strictly on Web)
  final String accountStatus; // 'active' | 'suspended' | 'pending'
  final String preferredLanguage;
  final String? neighborhood;
  final String? shopId;
  final String createdAt;
  final String updatedAt;

  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.phoneNumber,
    required this.role,
    required this.accountStatus,
    this.preferredLanguage = 'en',
    this.neighborhood,
    this.shopId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: (json['uid'] ?? '').toString(),
      displayName: (json['displayName'] ?? 'Affin Member').toString(),
      email: (json['email'] ?? '').toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      role: (json['role'] ?? 'customer').toString(),
      accountStatus: (json['accountStatus'] ?? 'active').toString(),
      preferredLanguage: (json['preferredLanguage'] ?? 'en').toString(),
      neighborhood: json['neighborhood']?.toString(),
      shopId: json['shopId']?.toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        if (phoneNumber != null && phoneNumber!.isNotEmpty)
          'phoneNumber': phoneNumber,
        'role': role == 'seller' ? 'seller' : 'customer',
        'accountStatus': accountStatus,
        'preferredLanguage': preferredLanguage,
        if (neighborhood != null) 'neighborhood': neighborhood,
        if (shopId != null) 'shopId': shopId,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}

class Shop {
  final String shopId;
  final String ownerUid;
  final String name;
  final String slug;
  final String description;
  final String logoUrl;
  final String coverImageUrl;
  final String phoneNumber;
  final String? businessPhoneNumber;
  final bool publishBusinessPhone;
  final PreferredContactMethod preferredContactMethod;
  final String mainCategory;
  final List<String> productTypes;
  final String region;
  final String city;
  final String? subCity;
  final String neighborhood;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? operatingHours;
  final bool deliveryAvailable;
  final bool pickupAvailable;
  final String status; // 'pending' | 'approved' | 'suspended'
  final String? verificationStatus; // 'unverified' | 'pending_review' | 'approved' | 'rejected'
  final ShopAvailabilityStatus availabilityStatus;
  final bool isPublished;
  final String? traderType; // 'general' | 'coffee'
  final double rating;
  final int reviewCount;
  final bool featured;
  final String createdAt;
  final String updatedAt;

  const Shop({
    required this.shopId,
    required this.ownerUid,
    required this.name,
    required this.slug,
    required this.description,
    required this.logoUrl,
    required this.coverImageUrl,
    required this.phoneNumber,
    this.businessPhoneNumber,
    this.publishBusinessPhone = false,
    this.preferredContactMethod = PreferredContactMethod.both,
    this.mainCategory = 'other',
    this.productTypes = const [],
    this.region = 'Sidama Region',
    this.city = 'Hawassa',
    this.subCity,
    required this.neighborhood,
    required this.address,
    this.latitude,
    this.longitude,
    this.operatingHours,
    this.deliveryAvailable = true,
    this.pickupAvailable = true,
    this.status = 'approved',
    this.verificationStatus,
    this.availabilityStatus = ShopAvailabilityStatus.active,
    this.isPublished = true,
    this.traderType,
    this.rating = 4.7,
    this.reviewCount = 0,
    this.featured = false,
    required this.createdAt,
    required this.updatedAt,
  });

  static ShopAvailabilityStatus parseAvailability(dynamic raw) {
    final val = (raw ?? 'active').toString().toLowerCase();
    if (val == 'temporarily_closed') {
      return ShopAvailabilityStatus.temporarilyClosed;
    }
    if (val == 'inactive') return ShopAvailabilityStatus.inactive;
    return ShopAvailabilityStatus.active;
  }

  static String availabilityToWire(ShopAvailabilityStatus status) {
    switch (status) {
      case ShopAvailabilityStatus.active:
        return 'active';
      case ShopAvailabilityStatus.temporarilyClosed:
        return 'temporarily_closed';
      case ShopAvailabilityStatus.inactive:
        return 'inactive';
    }
  }

  static PreferredContactMethod parsePreferredContact(dynamic raw) {
    final val = (raw ?? 'both').toString().toLowerCase();
    if (val == 'phone') return PreferredContactMethod.phone;
    if (val == 'chat') return PreferredContactMethod.chat;
    return PreferredContactMethod.both;
  }

  static String preferredContactToWire(PreferredContactMethod method) {
    switch (method) {
      case PreferredContactMethod.phone:
        return 'phone';
      case PreferredContactMethod.chat:
        return 'chat';
      case PreferredContactMethod.both:
        return 'both';
    }
  }

  factory Shop.fromJson(Map<String, dynamic> json) {
    final rawTypes = json['productTypes'];
    final types = rawTypes is List
        ? rawTypes.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final telHref = json['telHref']?.toString() ?? '';
    final phoneFromHref =
        telHref.toLowerCase().startsWith('tel:') ? telHref.substring(4) : '';
    final verifiedFlag = json['verified'];
    final statusStr = json['status']?.toString() ??
        (verifiedFlag == true ? 'approved' : 'pending');
    final verStr = json['verificationStatus']?.toString() ??
        (verifiedFlag == true ? 'approved' : null);

    return Shop(
      shopId: (json['shopId'] ?? '').toString(),
      ownerUid: (json['ownerUid'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      logoUrl: (json['logoUrl'] ?? '').toString(),
      coverImageUrl: (json['coverImageUrl'] ?? '').toString(),
      phoneNumber: phoneFromHref.isNotEmpty
          ? phoneFromHref
          : (json['phoneNumber'] ?? '').toString(),
      businessPhoneNumber: json['businessPhoneNumber']?.toString(),
      publishBusinessPhone: json['publishBusinessPhone'] == true,
      preferredContactMethod:
          parsePreferredContact(json['preferredContactMethod']),
      mainCategory: (json['mainCategory'] ?? 'other').toString(),
      productTypes: types,
      region: (json['region'] ?? 'Sidama Region').toString(),
      city: (json['city'] ?? 'Hawassa').toString(),
      subCity: json['subCity']?.toString(),
      neighborhood: (json['neighborhood'] ?? 'Piazza').toString(),
      address: (json['address'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      operatingHours: json['operatingHours']?.toString(),
      deliveryAvailable: json['deliveryAvailable'] != false,
      pickupAvailable: json['pickupAvailable'] != false,
      status: statusStr,
      verificationStatus: verStr,
      availabilityStatus: parseAvailability(json['availabilityStatus']),
      isPublished: json['isPublished'] != false,
      traderType: json['traderType']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      featured: json['featured'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Shop copyWith({
    ShopAvailabilityStatus? availabilityStatus,
    bool? isPublished,
    String? status,
  }) {
    return Shop(
      shopId: shopId,
      ownerUid: ownerUid,
      name: name,
      slug: slug,
      description: description,
      logoUrl: logoUrl,
      coverImageUrl: coverImageUrl,
      phoneNumber: phoneNumber,
      businessPhoneNumber: businessPhoneNumber,
      publishBusinessPhone: publishBusinessPhone,
      preferredContactMethod: preferredContactMethod,
      mainCategory: mainCategory,
      productTypes: productTypes,
      region: region,
      city: city,
      subCity: subCity,
      neighborhood: neighborhood,
      address: address,
      latitude: latitude,
      longitude: longitude,
      operatingHours: operatingHours,
      deliveryAvailable: deliveryAvailable,
      pickupAvailable: pickupAvailable,
      status: status ?? this.status,
      verificationStatus: verificationStatus,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      isPublished: isPublished ?? this.isPublished,
      traderType: traderType,
      rating: rating,
      reviewCount: reviewCount,
      featured: featured,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

class Product {
  final String productId;
  final String shopId;
  final String shopName;
  final String name;
  final String description;
  final String category;
  final double price;
  final double? previousPrice;
  final int stock;
  final bool isAvailable;
  final String imageUrl;
  final bool pickupAvailable;
  final bool deliveryAvailable;
  final String status; // 'active' | 'archived' | 'pending_review'
  final double rating;
  final int reviewCount;

  const Product({
    required this.productId,
    required this.shopId,
    required this.shopName,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.previousPrice,
    required this.stock,
    this.isAvailable = true,
    required this.imageUrl,
    this.pickupAvailable = true,
    this.deliveryAvailable = true,
    this.status = 'active',
    this.rating = 4.7,
    this.reviewCount = 0,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      productId: (json['productId'] ?? '').toString(),
      shopId: (json['shopId'] ?? '').toString(),
      shopName: (json['shopName'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'other').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      previousPrice: (json['previousPrice'] as num?)?.toDouble(),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] != false,
      imageUrl: (json['imageUrl'] ?? '').toString(),
      pickupAvailable: json['pickupAvailable'] != false,
      deliveryAvailable: json['deliveryAvailable'] != false,
      status: (json['status'] ?? 'active').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class CartItem {
  final Product product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);
}

class TradeChatThread {
  final String threadId;
  final String orderId;
  final String orderCode;
  final String shopId;
  final String shopName;
  final String buyerUid;
  final String buyerName;
  final String sellerUid;
  final String sellerName;
  final String status;
  final String supervisionStatus;
  final String? lastMessageText;
  final String? lastMessageAt;
  final String? lastMessageSenderRole;
  final int messageCount;
  final String createdAt;
  final String updatedAt;

  const TradeChatThread({
    required this.threadId,
    required this.orderId,
    required this.orderCode,
    required this.shopId,
    required this.shopName,
    required this.buyerUid,
    required this.buyerName,
    required this.sellerUid,
    required this.sellerName,
    required this.status,
    required this.supervisionStatus,
    this.lastMessageText,
    this.lastMessageAt,
    this.lastMessageSenderRole,
    required this.messageCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TradeChatThread.fromJson(Map<String, dynamic> json) {
    return TradeChatThread(
      threadId: (json['threadId'] ?? '').toString(),
      orderId: (json['orderId'] ?? '').toString(),
      orderCode: (json['orderCode'] ?? '').toString(),
      shopId: (json['shopId'] ?? '').toString(),
      shopName: (json['shopName'] ?? '').toString(),
      buyerUid: (json['buyerUid'] ?? '').toString(),
      buyerName: (json['buyerName'] ?? '').toString(),
      sellerUid: (json['sellerUid'] ?? '').toString(),
      sellerName: (json['sellerName'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      supervisionStatus: (json['supervisionStatus'] ?? 'none').toString(),
      lastMessageText: json['lastMessageText']?.toString(),
      lastMessageAt: json['lastMessageAt']?.toString(),
      lastMessageSenderRole: json['lastMessageSenderRole']?.toString(),
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }
}

class TradeChatMessage {
  final String messageId;
  final String threadId;
  final String senderUid;
  final String senderName;
  final String senderRole; // 'buyer' | 'seller' | 'admin' | 'system'
  final String body;
  final String createdAt;

  const TradeChatMessage({
    required this.messageId,
    required this.threadId,
    required this.senderUid,
    required this.senderName,
    required this.senderRole,
    required this.body,
    required this.createdAt,
  });

  factory TradeChatMessage.fromJson(Map<String, dynamic> json) {
    return TradeChatMessage(
      messageId: (json['messageId'] ?? '').toString(),
      threadId: (json['threadId'] ?? '').toString(),
      senderUid: (json['senderUid'] ?? '').toString(),
      senderName: (json['senderName'] ?? '').toString(),
      senderRole: (json['senderRole'] ?? 'buyer').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
