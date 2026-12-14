import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../data/seed_data.dart';
import '../l10n/app_translations.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/firestore_service.dart';
import '../utils/hawassa_coordinates.dart';

class AppState extends ChangeNotifier {
  static const _prefTheme = 'affin_theme_mode';
  static const _prefLanguage = 'affin_language';
  static const _prefNeighborhood = 'affin_neighborhood';

  final ApiService apiService;
  final FirestoreService firestoreService;

  ThemeMode _themeMode = ThemeMode.dark; // Dark teal/emerald default
  SupportedLanguage _language = SupportedLanguage.en;
  String _selectedNeighborhood = 'All Hawassa';
  Coordinates? _userCoords;
  bool _detectingLocation = false;

  GovernanceConfig _governanceConfig = const GovernanceConfig();
  List<Shop> _shops = List<Shop>.from(kSeedShops);
  List<Product> _products = List<Product>.from(kSeedProducts);
  final List<CartItem> _cart = [];

  User? _firebaseUser;
  UserProfile? _userProfile;
  bool _authReady = false;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<GovernanceConfig>? _govSub;
  StreamSubscription<List<Shop>>? _shopsSub;
  StreamSubscription<List<Product>>? _productsSub;

  AppState({
    ApiService? apiService,
    FirestoreService? firestoreService,
  })  : apiService = apiService ?? ApiService(),
        firestoreService = firestoreService ?? FirestoreService();

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  SupportedLanguage get language => _language;
  String get selectedNeighborhood => _selectedNeighborhood;
  Coordinates get effectiveUserCoords =>
      _userCoords ?? getNeighborhoodCoordinates(_selectedNeighborhood);
  bool get detectingLocation => _detectingLocation;
  GovernanceConfig get governanceConfig => _governanceConfig;
  List<Shop> get shops => _shops;
  List<Product> get products => _products;
  List<CartItem> get cart => List.unmodifiable(_cart);
  int get cartItemCount => _cart.fold(0, (acc, item) => acc + item.quantity);

  User? get firebaseUser => _firebaseUser;
  UserProfile? get userProfile => _userProfile;
  bool get authReady => _authReady;
  bool get isSignedIn => _firebaseUser != null;
  bool get isSuspended => _userProfile?.accountStatus == 'suspended';
  bool get isSeller => _userProfile?.role == 'seller';

  String t(String key) => translate(_language, key);

  Map<String, double> get distanceByShopId {
    final origin = effectiveUserCoords;
    final map = <String, double>{};
    for (final shop in _shops) {
      final target = (shop.latitude != null && shop.longitude != null)
          ? Coordinates(lat: shop.latitude!, lng: shop.longitude!)
          : getNeighborhoodCoordinates(shop.neighborhood);
      map[shop.shopId] = calculateDistanceKm(origin, target);
    }
    return map;
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_prefTheme);
    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }

    final savedLang = prefs.getString(_prefLanguage);
    if (savedLang != null) {
      _language = SupportedLanguage.values.firstWhere(
        (l) => l.name == savedLang,
        orElse: () => SupportedLanguage.en,
      );
    }

    _selectedNeighborhood = prefs.getString(_prefNeighborhood) ?? 'All Hawassa';
    notifyListeners();

    if (AppConfig.isFirebaseConfigured) {
      _govSub = firestoreService.watchGovernanceConfig().listen((cfg) {
        _governanceConfig = cfg;
        notifyListeners();
      });

      _shopsSub = firestoreService.watchShops().listen((cloudShops) {
        if (cloudShops.isNotEmpty) {
          _shops = cloudShops;
          notifyListeners();
        }
      });

      _productsSub = firestoreService.watchProducts().listen((cloudProducts) {
        if (cloudProducts.isNotEmpty) {
          _products = cloudProducts;
          notifyListeners();
        }
      });

      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
        _firebaseUser = user;
        if (user != null) {
          _userProfile = await firestoreService.fetchUserProfile(user.uid);
        } else {
          _userProfile = null;
        }
        _authReady = true;
        notifyListeners();
      });
    } else {
      _authReady = true;
      notifyListeners();
    }

    // Also pull latest verified public directory from deployed REST API
    unawaited(refreshShopsFromApi());
  }

  Future<void> refreshShopsFromApi() async {
    try {
      final apiShops = await apiService.fetchDiscoverShops(pageSize: 50);
      if (apiShops.isNotEmpty) {
        final byId = <String, Shop>{for (final s in _shops) s.shopId: s};
        for (final s in apiShops) {
          byId[s.shopId] = s;
        }
        _shops = byId.values.toList();
        notifyListeners();
      }
    } catch (_) {
      // Keep Firestore or seed fallback gracefully when offline
    }
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefTheme,
      _themeMode == ThemeMode.light ? 'light' : 'dark',
    );
  }

  Future<void> setLanguage(SupportedLanguage next) async {
    _language = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefLanguage, next.name);
  }

  Future<void> setNeighborhood(String neighborhood) async {
    _selectedNeighborhood = neighborhood;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefNeighborhood, neighborhood);
  }

  Future<String?> detectGpsNeighborhood() async {
    _detectingLocation = true;
    notifyListeners();
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'Enable location services to detect your Hawassa neighborhood.';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return 'Location permission denied. Select a neighborhood manually.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _userCoords = Coordinates(lat: pos.latitude, lng: pos.longitude);
      final match = resolveClosestNeighborhood(pos.latitude, pos.longitude);
      await setNeighborhood(match.neighborhood);
      return null;
    } catch (e) {
      return 'Could not detect GPS location.';
    } finally {
      _detectingLocation = false;
      notifyListeners();
    }
  }

  void addToCart(Product product) {
    final idx = _cart.indexWhere((c) => c.product.productId == product.productId);
    if (idx >= 0) {
      _cart[idx] = _cart[idx].copyWith(quantity: _cart[idx].quantity + 1);
    } else {
      _cart.add(CartItem(product: product, quantity: 1));
    }
    notifyListeners();
  }

  void updateCartQuantity(String productId, int quantity) {
    final idx = _cart.indexWhere((c) => c.product.productId == productId);
    if (idx < 0) return;
    if (quantity <= 0) {
      _cart.removeAt(idx);
    } else {
      _cart[idx] = _cart[idx].copyWith(quantity: quantity);
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<void> signInWithEmail(String email, String password) async {
    if (!AppConfig.isFirebaseConfigured) {
      throw StateError('Configure Firebase in mobile/env.json to sign in.');
    }
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Registers a Customer or Seller account only.
  /// Admin accounts are created & managed strictly in the Web Admin Control System.
  Future<void> registerAccount({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String accountType, // 'customer' | 'seller'
  }) async {
    if (!AppConfig.isFirebaseConfigured) {
      throw StateError('Configure Firebase in mobile/env.json to register.');
    }
    final safeRole = accountType == 'seller' ? 'seller' : 'customer';
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(fullName.trim());
    final now = DateTime.now().toUtc().toIso8601String();
    final profile = UserProfile(
      uid: cred.user!.uid,
      displayName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phoneNumber: phoneNumber.trim(),
      role: safeRole,
      accountStatus: 'active',
      preferredLanguage: _language.name,
      neighborhood: _selectedNeighborhood == 'All Hawassa'
          ? 'Piazza'
          : _selectedNeighborhood,
      createdAt: now,
      updatedAt: now,
    );
    await firestoreService.upsertUserProfile(profile);
    _userProfile = profile;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (AppConfig.isFirebaseConfigured) {
      await FirebaseAuth.instance.signOut();
    }
    _firebaseUser = null;
    _userProfile = null;
    notifyListeners();
  }

  Shop? findShopById(String shopId) {
    for (final s in _shops) {
      if (s.shopId == shopId) return s;
    }
    return null;
  }

  List<Product> productsForShop(String shopId) {
    return _products
        .where((p) => p.shopId == shopId && p.status == 'active')
        .toList();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _govSub?.cancel();
    _shopsSub?.cancel();
    _productsSub?.cancel();
    super.dispose();
  }
}
