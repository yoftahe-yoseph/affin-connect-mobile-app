import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../config/app_config.dart';
import '../models/models.dart';

class FirestoreService {
  FirebaseFirestore? get _db {
    if (!AppConfig.isFirebaseConfigured || Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: AppConfig.firestoreDatabaseId,
    );
  }

  /// Streams Web Admin Control System live governance rules (`marketplace_config/global`).
  Stream<GovernanceConfig> watchGovernanceConfig() {
    final db = _db;
    if (db == null) return Stream.value(const GovernanceConfig());
    return db
        .collection('marketplace_config')
        .doc('global')
        .snapshots()
        .map((snap) {
      if (!snap.exists || snap.data() == null) return const GovernanceConfig();
      return GovernanceConfig.fromJson(snap.data()!);
    }).handleError((_) {});
  }

  Stream<List<Shop>> watchShops() {
    final db = _db;
    if (db == null) return const Stream.empty();
    return db.collection('shops').limit(150).snapshots().map((snap) {
      return snap.docs.map((d) => Shop.fromJson(d.data())).toList();
    });
  }

  Stream<List<Product>> watchProducts() {
    final db = _db;
    if (db == null) return const Stream.empty();
    return db.collection('products').limit(200).snapshots().map((snap) {
      return snap.docs.map((d) => Product.fromJson(d.data())).toList();
    });
  }

  Future<UserProfile?> fetchUserProfile(String uid) async {
    final db = _db;
    if (db == null) return null;
    final snap = await db.collection('users').doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromJson(snap.data()!);
  }

  Future<void> upsertUserProfile(UserProfile profile) async {
    final db = _db;
    if (db == null) return;
    await db
        .collection('users')
        .doc(profile.uid)
        .set(profile.toJson(), SetOptions(merge: true));
  }

  Stream<List<TradeChatThread>> watchUserChatThreads(String uid) {
    final db = _db;
    if (db == null) return Stream.value(const []);

    final controller = StreamController<List<TradeChatThread>>();
    var buyerThreads = <TradeChatThread>[];
    var sellerThreads = <TradeChatThread>[];

    void emitMerged() {
      final map = <String, TradeChatThread>{};
      for (final t in [...buyerThreads, ...sellerThreads]) {
        map[t.threadId] = t;
      }
      final merged = map.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!controller.isClosed) controller.add(merged);
    }

    final sub1 = db
        .collection('trade_chats')
        .where('buyerUid', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .listen((snap) {
      buyerThreads =
          snap.docs.map((d) => TradeChatThread.fromJson(d.data())).toList();
      emitMerged();
    });

    final sub2 = db
        .collection('trade_chats')
        .where('sellerUid', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .listen((snap) {
      sellerThreads =
          snap.docs.map((d) => TradeChatThread.fromJson(d.data())).toList();
      emitMerged();
    });

    controller.onCancel = () async {
      await sub1.cancel();
      await sub2.cancel();
    };

    return controller.stream;
  }

  Stream<List<TradeChatMessage>> watchChatMessages(String threadId) {
    final db = _db;
    if (db == null) return Stream.value(const []);
    return db
        .collection('trade_chats')
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .limit(100)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => TradeChatMessage.fromJson(d.data())).toList());
  }

  /// Sends a buyer-seller message atomically via WriteBatch so `firestore.rules`
  /// `getAfter(/databases/$(database)/documents/trade_chats/$(threadId))` passes on first message.
  Future<void> sendTradeChatMessage({
    required String threadId,
    required Shop shop,
    required String senderUid,
    required String senderName,
    required String senderRole, // 'buyer' | 'seller'
    required String body,
    required String buyerUid,
    required String buyerName,
  }) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase is not configured.');
    }
    if (buyerUid == shop.ownerUid) {
      throw StateError('Self-chat is not permitted.');
    }

    final trimmed = body.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final threadRef = db.collection('trade_chats').doc(threadId);
    final msgId = 'msg_${DateTime.now().millisecondsSinceEpoch}';
    final msgRef = threadRef.collection('messages').doc(msgId);
    final existing = await threadRef.get();

    final batch = db.batch();
    if (!existing.exists) {
      batch.set(threadRef, {
        'threadId': threadId,
        'orderId': 'shop-inquiry-${shop.shopId}',
        'orderCode': 'INQ-${shop.shopId.substring(0, shop.shopId.length.clamp(0, 6)).toUpperCase()}',
        'shopId': shop.shopId,
        'shopName': shop.name,
        'buyerUid': buyerUid,
        'buyerName': buyerName,
        'sellerUid': shop.ownerUid,
        'sellerName': shop.name,
        'status': 'active',
        'supervisionStatus': 'none',
        'lastMessageText': trimmed.length > 160 ? trimmed.substring(0, 160) : trimmed,
        'lastMessageAt': now,
        'lastMessageSenderRole': senderRole,
        'messageCount': 1,
        'createdAt': now,
        'updatedAt': now,
      });
    } else {
      final prevCount = (existing.data()?['messageCount'] as num?)?.toInt() ?? 0;
      batch.update(threadRef, {
        'lastMessageText': trimmed.length > 160 ? trimmed.substring(0, 160) : trimmed,
        'lastMessageAt': now,
        'lastMessageSenderRole': senderRole,
        'messageCount': prevCount + 1,
        'updatedAt': now,
      });
    }

    batch.set(msgRef, {
      'messageId': msgId,
      'threadId': threadId,
      'senderUid': senderUid,
      'senderName': senderName,
      'senderRole': senderRole,
      'body': trimmed,
      'createdAt': now,
    });

    await batch.commit();
  }

  /// Escalates a chat thread to the Web Admin Control System mediation queue.
  Future<void> requestAdminSupervision({
    required String threadId,
    required String requesterUid,
    required String reason,
  }) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.collection('trade_chats').doc(threadId).update({
      'supervisionStatus': 'requested',
      'supervisionRequestedByUid': requesterUid,
      'supervisionRequestedAt': now,
      'supervisionReason': reason.trim().isEmpty
          ? 'Requested mediation from Flutter mobile app'
          : reason.trim(),
      'updatedAt': now,
    });
  }

  Future<String> submitOrder({
    required String customerUid,
    required String customerName,
    required String customerPhone,
    required Shop shop,
    required List<CartItem> items,
    required String fulfillmentMethod,
    required String neighborhood,
    required double subtotal,
    required double discountAmount,
    required double deliveryFee,
    required double totalAmount,
    String? promoCode,
  }) async {
    final db = _db;
    final now = DateTime.now().toUtc().toIso8601String();
    final orderId = 'ord_${DateTime.now().millisecondsSinceEpoch}';
    final deliveryPin =
        (1000 + (DateTime.now().millisecondsSinceEpoch % 9000)).toString();

    if (db != null) {
      await db.collection('orders').doc(orderId).set({
        'orderId': orderId,
        'customerUid': customerUid,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'shopId': shop.shopId,
        'shopOwnerUid': shop.ownerUid,
        'shopName': shop.name,
        'items': items
            .map((ci) => {
                  'productId': ci.product.productId,
                  'name': ci.product.name,
                  'price': ci.product.price,
                  'quantity': ci.quantity,
                  'imageUrl': ci.product.imageUrl,
                })
            .toList(),
        'subtotal': subtotal,
        'discountAmount': discountAmount,
        if (promoCode != null && promoCode.isNotEmpty) 'promoCode': promoCode,
        'deliveryFee': deliveryFee,
        'totalAmount': totalAmount,
        'currency': 'ETB',
        'fulfillmentMethod': fulfillmentMethod,
        'neighborhood': neighborhood,
        'paymentMethod':
            fulfillmentMethod == 'pickup' ? 'pay_at_pickup' : 'cash_on_delivery',
        'paymentStatus': 'pending',
        'orderStatus': 'pending',
        'deliveryPin': deliveryPin,
        'createdAt': now,
        'updatedAt': now,
      });
    }
    return deliveryPin;
  }
}
