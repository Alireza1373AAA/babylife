import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'models.dart';

class AppStore extends ChangeNotifier {
  final ApiService api;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  AppStore(this.api);

  bool ready = false;
  bool homeLoading = false;
  String? homeError;
  RemoteConfig? remoteConfig;
  String? token;
  AppUser? user;
  List<CategoryModel> categories = [];
  List<Product> latest = [];
  List<Product> popular = [];
  final List<CartItem> cart = [];
  final Set<int> localWishlist = {};
  final Set<int> remoteWishlist = {};
  final List<Product> recentlyViewed = [];

  bool get loggedIn => token != null && token!.isNotEmpty && user != null;
  int get cartCount => cart.fold(0, (sum, item) => sum + item.quantity);
  int get cartTotalRaw => cart.fold(0, (sum, item) => sum + item.lineTotal);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    token = await _secure.read(key: 'auth_token');
    _loadLocalCart();
    _loadHomeCache();
    _loadRecentlyViewed();
    localWishlist.addAll(_prefs?.getStringList('wishlist_local_v2')?.map(int.tryParse).whereType<int>() ?? const <int>[]);

    try {
      remoteConfig = await api.config();
    } catch (_) {}

    if (token != null) {
      try {
        user = await api.me(token!);
        await refreshWishlist();
      } catch (_) {
        await _secure.delete(key: 'auth_token');
        token = null;
        user = null;
      }
    }
    ready = true;
    notifyListeners();
    await refreshHome();
  }


  void _loadHomeCache() {
    try {
      final rawLatest = _prefs?.getString('home_latest_v21');
      final rawPopular = _prefs?.getString('home_popular_v21');
      final rawCategories = _prefs?.getString('home_categories_v21');
      if (rawLatest != null) {
        latest = (jsonDecode(rawLatest) as List).whereType<Map>().map((e) => Product.fromStored(e.cast<String, dynamic>())).toList();
      }
      if (rawPopular != null) {
        popular = (jsonDecode(rawPopular) as List).whereType<Map>().map((e) => Product.fromStored(e.cast<String, dynamic>())).toList();
      }
      if (rawCategories != null) {
        categories = (jsonDecode(rawCategories) as List).whereType<Map>().map((e) {
          final m = e.cast<String, dynamic>();
          return CategoryModel(
            id: int.tryParse('${m['id'] ?? 0}') ?? 0,
            name: '${m['name'] ?? ''}',
            image: '${m['image'] ?? ''}',
            count: int.tryParse('${m['count'] ?? 0}') ?? 0,
          );
        }).toList();
      }
    } catch (_) {}
  }

  void _loadRecentlyViewed() {
    final raw = _prefs?.getString('recently_viewed_v21');
    if (raw == null || raw.isEmpty) return;
    try {
      recentlyViewed
        ..clear()
        ..addAll((jsonDecode(raw) as List).whereType<Map>().map((e) => Product.fromStored(e.cast<String, dynamic>())).take(12));
    } catch (_) {}
  }

  Future<void> markViewed(Product product) async {
    recentlyViewed.removeWhere((e) => e.id == product.id);
    recentlyViewed.insert(0, product);
    if (recentlyViewed.length > 12) recentlyViewed.removeRange(12, recentlyViewed.length);
    await _prefs?.setString('recently_viewed_v21', jsonEncode(recentlyViewed.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  void _loadLocalCart() {
    final raw = _prefs?.getString('cart_v2');
    if (raw == null || raw.isEmpty) return;
    try {
      final rows = (jsonDecode(raw) as List).whereType<Map>();
      cart.addAll(rows.map((e) => CartItem.fromJson(e.cast<String, dynamic>())));
    } catch (_) {}
  }

  Future<void> refreshHome() async {
    homeLoading = true;
    homeError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.categories(),
        api.products(orderBy: 'date', perPage: 10),
        api.products(orderBy: 'popularity', perPage: 10),
      ]);
      categories = results[0] as List<CategoryModel>;
      latest = results[1] as List<Product>;
      popular = results[2] as List<Product>;
      await _prefs?.setString('home_categories_v21', jsonEncode(categories.map((e) => {'id': e.id, 'name': e.name, 'image': e.image, 'count': e.count}).toList()));
      await _prefs?.setString('home_latest_v21', jsonEncode(latest.map((e) => e.toJson()).toList()));
      await _prefs?.setString('home_popular_v21', jsonEncode(popular.map((e) => e.toJson()).toList()));
    } catch (e) {
      homeError = e is ApiException ? e.message : 'بارگذاری فروشگاه انجام نشد.';
    } finally {
      homeLoading = false;
      notifyListeners();
    }
  }

  Future<void> requestOtp(String phone) => api.requestOtp(phone);

  Future<void> loginWithOtp(String phone, String otp) async {
    final data = await api.verifyOtp(phone, otp);
    final newToken = '${data['token'] ?? ''}';
    if (newToken.isEmpty) throw const ApiException('توکن ورود دریافت نشد.');
    token = newToken;
    await _secure.write(key: 'auth_token', value: newToken);
    user = AppUser.fromJson((data['user'] as Map).cast<String, dynamic>());
    await _syncLocalWishlistToAccount();
    await refreshWishlist();
    user = await api.me(newToken);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    if (!loggedIn) return;
    user = await api.me(token!);
    notifyListeners();
  }

  Future<void> updateProfile({required String firstName, required String lastName}) async {
    if (!loggedIn) return;
    user = await api.updateProfile(token!, firstName: firstName, lastName: lastName);
    notifyListeners();
  }

  Future<void> logout() async {
    final t = token;
    token = null;
    user = null;
    remoteWishlist.clear();
    await _secure.delete(key: 'auth_token');
    notifyListeners();
    if (t != null) {
      try {
        await api.logout(t);
      } catch (_) {}
    }
  }

  void addToCart(Product parent, {Product? variation}) {
    final chosen = variation ?? parent;
    final variationId = variation?.id ?? 0;
    final key = '${parent.id}_$variationId';
    final existing = cart.where((e) => e.key == key).firstOrNull;
    if (existing != null) {
      existing.quantity = (existing.quantity + 1).clamp(1, 20);
    } else {
      cart.add(CartItem(product: chosen, parentProductId: parent.id, variationId: variationId));
    }
    _saveCart();
    notifyListeners();
  }

  void changeQuantity(CartItem item, int q) {
    item.quantity = q.clamp(1, 20);
    _saveCart();
    notifyListeners();
  }

  void removeCart(CartItem item) {
    cart.remove(item);
    _saveCart();
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    _saveCart();
    notifyListeners();
  }

  Future<void> toggleWishlist(int productId) async {
    if (loggedIn) {
      final active = await api.toggleWishlist(token!, productId);
      if (active) {
        remoteWishlist.add(productId);
      } else {
        remoteWishlist.remove(productId);
      }
      await refreshUser();
    } else {
      if (localWishlist.contains(productId)) {
        localWishlist.remove(productId);
      } else {
        localWishlist.add(productId);
      }
      await _prefs?.setStringList('wishlist_local_v2', localWishlist.map((e) => '$e').toList());
    }
    notifyListeners();
  }

  bool isFavorite(int productId) => loggedIn ? remoteWishlist.contains(productId) : localWishlist.contains(productId);

  Future<void> refreshWishlist() async {
    if (!loggedIn) return;
    final items = await api.wishlist(token!);
    remoteWishlist
      ..clear()
      ..addAll(items.map((e) => e.id));
    notifyListeners();
  }

  Future<List<Product>> wishlistProducts() async {
    if (loggedIn) return api.wishlist(token!);
    final out = <Product>[];
    for (final id in localWishlist.take(40)) {
      try {
        out.add(await api.product(id));
      } catch (_) {}
    }
    return out;
  }

  Future<void> _syncLocalWishlistToAccount() async {
    if (token == null || localWishlist.isEmpty) return;
    final remote = await api.wishlist(token!);
    final ids = remote.map((e) => e.id).toSet();
    for (final id in localWishlist) {
      if (!ids.contains(id)) {
        try {
          await api.toggleWishlist(token!, id);
        } catch (_) {}
      }
    }
    localWishlist.clear();
    await _prefs?.remove('wishlist_local_v2');
  }

  Future<void> _saveCart() async {
    await _prefs?.setString('cart_v2', CartItem.encodeList(cart));
  }
}

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
