import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class ApiService {
  final http.Client _client = http.Client();
  final Duration timeout = const Duration(seconds: 18);

  Future<dynamic> _request(
    Uri uri, {
    String method = 'GET',
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-BabyLife-App': '2.2.0',
    };
    if (body != null) headers['Content-Type'] = 'application/json; charset=utf-8';
    if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';

    http.Response response;
    try {
      if (method == 'POST') {
        response = await _client.post(uri, headers: headers, body: jsonEncode(body ?? const {})).timeout(timeout);
      } else {
        response = await _client.get(uri, headers: headers).timeout(timeout);
      }
    } catch (_) {
      throw const ApiException('ارتباط با فروشگاه برقرار نشد. اینترنت را بررسی کنید.');
    }

    dynamic decoded;
    try {
      decoded = response.body.isEmpty ? {} : jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      decoded = {};
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'خطای سرور (${response.statusCode})';
      if (decoded is Map && '${decoded['message'] ?? ''}'.trim().isNotEmpty) {
        message = cleanHtml('${decoded['message']}');
      }
      throw ApiException(message, response.statusCode);
    }
    return decoded;
  }

  Future<RemoteConfig> config() async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/config'));
    return RemoteConfig.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<AppHealth> health() async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/health'));
    return AppHealth.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<List<Product>> products({
    String search = '',
    int category = 0,
    String orderBy = 'date',
    String order = 'desc',
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'orderby': orderBy,
      'order': order,
      'stock_status[]': 'instock',
      'catalog_visibility': 'visible',
    };
    if (search.trim().isNotEmpty) qp['search'] = search.trim();
    if (category > 0) qp['category'] = '$category';
    final data = await _request(Uri.parse('${AppConfig.storeApi}/products').replace(queryParameters: qp));
    return (data as List).whereType<Map>().map((e) => Product.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<Product> product(int id) async {
    final data = await _request(Uri.parse('${AppConfig.storeApi}/products/$id'));
    return Product.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<List<Product>> variations(int parentId) async {
    final qp = <String, String>{
      'type': 'variation',
      'parent': '$parentId',
      'per_page': '100',
      'stock_status[]': 'instock',
    };
    final data = await _request(Uri.parse('${AppConfig.storeApi}/products').replace(queryParameters: qp));
    return (data as List).whereType<Map>().map((e) => Product.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<List<CategoryModel>> categories() async {
    final uri = Uri.parse('${AppConfig.storeApi}/products/categories').replace(queryParameters: {
      'per_page': '100',
      'hide_empty': 'true',
    });
    final data = await _request(uri);
    final all = (data as List).whereType<Map>().map((e) => CategoryModel.fromJson(e.cast<String, dynamic>())).where((e) => e.count > 0).toList();
    all.sort((a, b) => b.count.compareTo(a.count));
    return all;
  }

  Future<void> requestOtp(String phone) async {
    await _request(Uri.parse('${AppConfig.appApi}/auth/request-otp'), method: 'POST', body: {'phone': phone});
  }

  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/auth/verify-otp'), method: 'POST', body: {
      'phone': phone,
      'otp': otp,
      'device_name': 'BabyLife Flutter 2.2.0',
    });
    return (data as Map).cast<String, dynamic>();
  }

  Future<AppUser> me(String token) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/me'), token: token);
    return AppUser.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<List<OrderModel>> orders(String token, {int page = 1}) async {
    final uri = Uri.parse('${AppConfig.appApi}/me/orders').replace(queryParameters: {'page': '$page'});
    final data = await _request(uri, token: token);
    final rows = ((data as Map)['items'] as List?) ?? const [];
    return rows.whereType<Map>().map((e) => OrderModel.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<OrderModel> orderDetail(String token, int id) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/me/orders/$id'), token: token);
    return OrderModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<AppUser> updateProfile(String token, {required String firstName, required String lastName}) async {
    final data = await _request(
      Uri.parse('${AppConfig.appApi}/me/profile'),
      method: 'POST',
      token: token,
      body: {'first_name': firstName, 'last_name': lastName},
    );
    return AppUser.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<Map<String, AddressModel>> addresses(String token) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/me/addresses'), token: token);
    final map = (data as Map).cast<String, dynamic>();
    return {
      'billing': AddressModel.fromJson(((map['billing'] as Map?) ?? const {}).cast<String, dynamic>()),
      'shipping': AddressModel.fromJson(((map['shipping'] as Map?) ?? const {}).cast<String, dynamic>()),
    };
  }

  Future<Map<String, AddressModel>> updateAddresses(
    String token, {
    required AddressModel billing,
    required AddressModel shipping,
  }) async {
    final data = await _request(
      Uri.parse('${AppConfig.appApi}/me/addresses'),
      method: 'POST',
      token: token,
      body: {'billing': billing.toJson(), 'shipping': shipping.toJson()},
    );
    final map = (data as Map).cast<String, dynamic>();
    return {
      'billing': AddressModel.fromJson(((map['billing'] as Map?) ?? const {}).cast<String, dynamic>()),
      'shipping': AddressModel.fromJson(((map['shipping'] as Map?) ?? const {}).cast<String, dynamic>()),
    };
  }

  Future<List<Product>> purchases(String token, {int page = 1}) async {
    final uri = Uri.parse('${AppConfig.appApi}/me/purchases').replace(queryParameters: {'page': '$page'});
    final data = await _request(uri, token: token);
    final rows = ((data as Map)['items'] as List?) ?? const [];
    return rows.whereType<Map>().map((e) {
      final m = e.cast<String, dynamic>();
      final price = double.tryParse('${m['price'] ?? 0}') ?? 0;
      final regular = double.tryParse('${m['regular_price'] ?? m['price'] ?? 0}') ?? price;
      return Product(
        id: int.tryParse('${m['id'] ?? 0}') ?? 0,
        parentId: 0,
        name: '${m['name'] ?? ''}',
        permalink: '${m['permalink'] ?? ''}',
        images: ['${m['image'] ?? ''}'].where((e) => e.isNotEmpty).toList(),
        shortDescription: '',
        description: '',
        price: price.round(),
        regularPrice: regular.round(),
        minorUnit: 0,
        currencySymbol: '${m['currency_symbol'] ?? 'تومان'}',
        inStock: m['in_stock'] == true,
        purchasable: m['purchasable'] != false,
        hasOptions: m['has_options'] == true,
      );
    }).toList();
  }

  Future<List<Product>> wishlist(String token) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/me/wishlist'), token: token);
    final rows = ((data as Map)['items'] as List?) ?? const [];
    return rows.whereType<Map>().map((e) {
      final m = e.cast<String, dynamic>();
      final price = double.tryParse('${m['price'] ?? 0}') ?? 0;
      final regular = double.tryParse('${m['regular_price'] ?? m['price'] ?? 0}') ?? price;
      return Product(
        id: int.tryParse('${m['id'] ?? 0}') ?? 0,
        parentId: 0,
        name: '${m['name'] ?? ''}',
        permalink: '${m['permalink'] ?? ''}',
        images: ['${m['image'] ?? ''}'].where((e) => e.isNotEmpty).toList(),
        shortDescription: '',
        description: '',
        price: price.round(),
        regularPrice: regular.round(),
        minorUnit: 0,
        currencySymbol: '${m['currency_symbol'] ?? 'تومان'}',
        inStock: m['in_stock'] == true,
        purchasable: m['purchasable'] != false,
        hasOptions: m['has_options'] == true,
      );
    }).toList();
  }

  Future<bool> toggleWishlist(String token, int productId) async {
    final data = await _request(Uri.parse('${AppConfig.appApi}/me/wishlist/toggle'), method: 'POST', token: token, body: {'product_id': productId});
    return (data as Map)['active'] == true;
  }

  Future<String> createCheckout(List<CartItem> items, {String? token}) async {
    final body = {
      'items': items.map((e) => {
            'product_id': e.parentProductId,
            'variation_id': e.variationId,
            'quantity': e.quantity,
          }).toList(),
    };
    final data = await _request(Uri.parse('${AppConfig.appApi}/checkout-session'), method: 'POST', body: body, token: token);
    final url = '${(data as Map)['checkout_url'] ?? ''}';
    if (url.isEmpty) throw const ApiException('لینک پرداخت ساخته نشد.');
    return url;
  }

  Future<void> logout(String token) async {
    await _request(Uri.parse('${AppConfig.appApi}/auth/logout'), method: 'POST', token: token, body: {});
  }
}
