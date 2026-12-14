import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  final String baseUrl;
  final http.Client _client;

  ApiService({String? baseUrl, http.Client? client})
      : baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceFirst(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  Future<Map<String, String>> _headers({bool requireAuth = false}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (AppConfig.isFirebaseConfigured) {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      } else if (requireAuth) {
        throw const ApiException('Please sign in to continue.', statusCode: 401);
      }
    } else if (requireAuth) {
      throw const ApiException(
        'Firebase Auth is not configured in mobile/env.json.',
        statusCode: 401,
      );
    }
    return headers;
  }

  Future<List<Shop>> fetchDiscoverShops({
    String search = '',
    String category = 'all',
    String location = '',
    String availability = 'all',
    int page = 1,
    int pageSize = 20,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'pageSize': pageSize.toString(),
      if (search.trim().isNotEmpty) 'q': search.trim(),
      if (category != 'all') 'category': category,
      if (location.trim().isNotEmpty && location != 'All Hawassa')
        'location': location.trim(),
      if (availability != 'all') 'availability': availability,
    };

    final uri = Uri.parse('$baseUrl/api/shops').replace(queryParameters: queryParams);
    final res = await _client.get(uri, headers: await _headers()).timeout(
          const Duration(seconds: 12),
        );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Could not load shops (${res.statusCode})', statusCode: res.statusCode);
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final rawList = (decoded['shops'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Shop.fromJson)
        .toList();
  }

  Future<Shop?> fetchShopById(String shopId) async {
    final uri = Uri.parse('$baseUrl/api/shops/${Uri.encodeComponent(shopId)}');
    final res = await _client.get(uri, headers: await _headers()).timeout(
          const Duration(seconds: 12),
        );
    if (res.statusCode == 404) return null;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Could not load shop details (${res.statusCode})', statusCode: res.statusCode);
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final raw = decoded['shop'];
    if (raw is Map<String, dynamic>) return Shop.fromJson(raw);
    return null;
  }

  Future<List<Shop>> fetchMySellerShops() async {
    final uri = Uri.parse('$baseUrl/api/shops/me');
    final res = await _client
        .get(uri, headers: await _headers(requireAuth: true))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Could not load your seller shops.', statusCode: res.statusCode);
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final rawList = (decoded['shops'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Shop.fromJson)
        .toList();
  }

  Future<Shop> saveShopProfile({
    String? shopId,
    required Map<String, dynamic> payload,
  }) async {
    final isEdit = shopId != null && shopId.isNotEmpty;
    final uri = isEdit
        ? Uri.parse('$baseUrl/api/shops/${Uri.encodeComponent(shopId)}')
        : Uri.parse('$baseUrl/api/shops');
    final headers = await _headers(requireAuth: true);
    final res = isEdit
        ? await _client
            .put(uri, headers: headers, body: jsonEncode(payload))
            .timeout(const Duration(seconds: 15))
        : await _client
            .post(uri, headers: headers, body: jsonEncode(payload))
            .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        (decoded['error'] ?? 'Could not save shop profile.').toString(),
        statusCode: res.statusCode,
      );
    }
    return Shop.fromJson(decoded['shop'] as Map<String, dynamic>);
  }

  Future<Shop> updateShopAvailability({
    required String shopId,
    required ShopAvailabilityStatus status,
    required bool isPublished,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/shops/${Uri.encodeComponent(shopId)}/status',
    );
    final res = await _client
        .patch(
          uri,
          headers: await _headers(requireAuth: true),
          body: jsonEncode({
            'availabilityStatus': Shop.availabilityToWire(status),
            'isPublished': isPublished,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        (decoded['error'] ?? 'Could not update shop status.').toString(),
        statusCode: res.statusCode,
      );
    }
    return Shop.fromJson(decoded['shop'] as Map<String, dynamic>);
  }
}
