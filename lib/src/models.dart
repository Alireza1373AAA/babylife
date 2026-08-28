import 'dart:convert';
import 'package:intl/intl.dart';

String cleanHtml(String value) {
  return value
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&hellip;', '…')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n\s+'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String formatMoney(int raw, int minor, String symbol) {
  var divisor = 1;
  for (var i = 0; i < minor; i++) divisor *= 10;
  final value = raw / divisor;
  final f = NumberFormat.decimalPattern('fa');
  final text = minor == 0 ? f.format(value.round()) : f.format(value);
  final s = symbol.trim().isEmpty ? 'تومان' : symbol.trim();
  return '$text $s';
}

String variationText(dynamic raw) {
  if (raw == null) return '';
  if (raw is String) return cleanHtml(raw);
  if (raw is Map) {
    return raw.entries.map((e) => '${cleanHtml('${e.key}')}: ${cleanHtml('${e.value}')}').join(' • ');
  }
  if (raw is List) {
    final parts = <String>[];
    for (final item in raw) {
      if (item is Map) {
        final m = item.cast<String, dynamic>();
        final label = cleanHtml('${m['attribute'] ?? m['name'] ?? ''}');
        final value = cleanHtml('${m['value'] ?? m['option'] ?? ''}');
        if (value.isNotEmpty) parts.add(label.isEmpty ? value : '$label: $value');
      } else if ('$item'.trim().isNotEmpty) {
        parts.add(cleanHtml('$item'));
      }
    }
    return parts.join(' • ');
  }
  return cleanHtml('$raw');
}

class RemoteConfig {
  final String name;
  final String siteUrl;
  final String supportPhone;
  final String whatsapp;
  final bool guestCheckout;
  final bool otpLogin;

  const RemoteConfig({
    required this.name,
    required this.siteUrl,
    required this.supportPhone,
    required this.whatsapp,
    required this.guestCheckout,
    required this.otpLogin,
  });

  factory RemoteConfig.fromJson(Map<String, dynamic> json) {
    final f = (json['features'] as Map?)?.cast<String, dynamic>() ?? {};
    return RemoteConfig(
      name: '${json['name'] ?? 'بی‌بی لایف'}',
      siteUrl: '${json['site_url'] ?? ''}',
      supportPhone: '${json['support_phone'] ?? ''}',
      whatsapp: '${json['whatsapp'] ?? ''}',
      guestCheckout: f['guest_checkout'] != false,
      otpLogin: f['otp_login'] != false,
    );
  }
}

class Product {
  final int id;
  final int parentId;
  final String name;
  final String permalink;
  final List<String> images;
  final String shortDescription;
  final String description;
  final int price;
  final int regularPrice;
  final int minorUnit;
  final String currencySymbol;
  final bool inStock;
  final bool purchasable;
  final bool hasOptions;
  final String variationLabel;
  final double rating;
  final int reviewCount;

  const Product({
    required this.id,
    required this.parentId,
    required this.name,
    required this.permalink,
    required this.images,
    required this.shortDescription,
    required this.description,
    required this.price,
    required this.regularPrice,
    required this.minorUnit,
    required this.currencySymbol,
    required this.inStock,
    required this.purchasable,
    required this.hasOptions,
    this.variationLabel = '',
    this.rating = 0,
    this.reviewCount = 0,
  });

  String get image => images.isEmpty ? '' : images.first;
  String get priceText => formatMoney(price, minorUnit, currencySymbol);
  String get regularPriceText => formatMoney(regularPrice, minorUnit, currencySymbol);
  bool get onSale => regularPrice > 0 && price > 0 && regularPrice > price;
  int get discountPercent => onSale ? (((regularPrice - price) * 100) / regularPrice).round() : 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    final prices = (json['prices'] as Map?)?.cast<String, dynamic>() ?? {};
    final imagesRaw = (json['images'] as List?) ?? const [];
    final imgs = <String>[];
    for (final raw in imagesRaw) {
      if (raw is! Map) continue;
      final m = raw.cast<String, dynamic>();
      final src = '${m['src'] ?? m['thumbnail'] ?? ''}'.trim();
      if (src.isNotEmpty) imgs.add(src);
    }
    return Product(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      parentId: int.tryParse('${json['parent'] ?? 0}') ?? 0,
      name: cleanHtml('${json['name'] ?? ''}'),
      permalink: '${json['permalink'] ?? ''}',
      images: imgs,
      shortDescription: cleanHtml('${json['short_description'] ?? json['summary'] ?? ''}'),
      description: cleanHtml('${json['description'] ?? ''}'),
      price: int.tryParse('${prices['price'] ?? 0}') ?? 0,
      regularPrice: int.tryParse('${prices['regular_price'] ?? prices['price'] ?? 0}') ?? 0,
      minorUnit: int.tryParse('${prices['currency_minor_unit'] ?? 0}') ?? 0,
      currencySymbol: cleanHtml('${prices['currency_symbol'] ?? prices['currency_code'] ?? 'تومان'}'),
      inStock: json['is_in_stock'] != false,
      purchasable: json['is_purchasable'] != false,
      hasOptions: json['has_options'] == true,
      variationLabel: variationText(json['variation']),
      rating: double.tryParse('${json['average_rating'] ?? 0}') ?? 0,
      reviewCount: int.tryParse('${json['review_count'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'parent_id': parentId,
        'name': name,
        'permalink': permalink,
        'images': images,
        'short_description': shortDescription,
        'description': description,
        'price': price,
        'regular_price': regularPrice,
        'minor_unit': minorUnit,
        'currency_symbol': currencySymbol,
        'in_stock': inStock,
        'purchasable': purchasable,
        'has_options': hasOptions,
        'variation_label': variationLabel,
        'rating': rating,
        'review_count': reviewCount,
      };

  factory Product.fromStored(Map<String, dynamic> json) => Product(
        id: json['id'] as int? ?? 0,
        parentId: json['parent_id'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        permalink: json['permalink'] as String? ?? '',
        images: (json['images'] as List? ?? const []).map((e) => '$e').toList(),
        shortDescription: json['short_description'] as String? ?? '',
        description: json['description'] as String? ?? '',
        price: json['price'] as int? ?? 0,
        regularPrice: json['regular_price'] as int? ?? 0,
        minorUnit: json['minor_unit'] as int? ?? 0,
        currencySymbol: json['currency_symbol'] as String? ?? 'تومان',
        inStock: json['in_stock'] as bool? ?? true,
        purchasable: json['purchasable'] as bool? ?? true,
        hasOptions: json['has_options'] as bool? ?? false,
        variationLabel: json['variation_label'] as String? ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: json['review_count'] as int? ?? 0,
      );
}

class CategoryModel {
  final int id;
  final String name;
  final String image;
  final int count;
  const CategoryModel({required this.id, required this.name, required this.image, required this.count});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final imageMap = (json['image'] as Map?)?.cast<String, dynamic>();
    return CategoryModel(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      name: cleanHtml('${json['name'] ?? ''}'),
      image: '${imageMap?['thumbnail'] ?? imageMap?['src'] ?? ''}',
      count: int.tryParse('${json['count'] ?? 0}') ?? 0,
    );
  }
}

class CartItem {
  final Product product;
  final int parentProductId;
  final int variationId;
  int quantity;

  CartItem({required this.product, required this.parentProductId, this.variationId = 0, this.quantity = 1});
  int get lineTotal => product.price * quantity;
  String get key => '${parentProductId}_$variationId';

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'parent_product_id': parentProductId,
        'variation_id': variationId,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        product: Product.fromStored((json['product'] as Map).cast<String, dynamic>()),
        parentProductId: json['parent_product_id'] as int? ?? 0,
        variationId: json['variation_id'] as int? ?? 0,
        quantity: json['quantity'] as int? ?? 1,
      );

  static String encodeList(List<CartItem> list) => jsonEncode(list.map((e) => e.toJson()).toList());
}

class AppUser {
  final int id;
  final String displayName;
  final String firstName;
  final String lastName;
  final String phone;
  final int ordersCount;
  final int wishlistCount;

  const AppUser({
    required this.id,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.ordersCount = 0,
    this.wishlistCount = 0,
  });

  String get friendlyName {
    final n = '$firstName $lastName'.trim();
    return n.isNotEmpty ? n : (displayName.trim().isNotEmpty ? displayName : 'کاربر بی‌بی لایف');
  }

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: int.tryParse('${json['id'] ?? 0}') ?? 0,
        displayName: '${json['display_name'] ?? ''}',
        firstName: '${json['first_name'] ?? ''}',
        lastName: '${json['last_name'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        ordersCount: int.tryParse('${json['orders_count'] ?? 0}') ?? 0,
        wishlistCount: int.tryParse('${json['wishlist_count'] ?? 0}') ?? 0,
      );
}

class OrderModel {
  final int id;
  final String number;
  final String status;
  final String statusName;
  final String date;
  final String total;
  final String currency;
  final String paymentMethod;
  final String shippingMethod;
  final List<Map<String, dynamic>> items;

  const OrderModel({
    required this.id,
    required this.number,
    required this.status,
    required this.statusName,
    required this.date,
    required this.total,
    required this.currency,
    required this.items,
    this.paymentMethod = '',
    this.shippingMethod = '',
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id: int.tryParse('${json['id'] ?? 0}') ?? 0,
        number: '${json['number'] ?? ''}',
        status: '${json['status'] ?? ''}',
        statusName: '${json['status_name'] ?? ''}',
        date: '${json['date'] ?? ''}',
        total: '${json['total'] ?? ''}',
        currency: '${json['currency'] ?? ''}',
        paymentMethod: '${json['payment_method'] ?? ''}',
        shippingMethod: '${json['shipping_method'] ?? ''}',
        items: ((json['items'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(),
      );
}

class AddressModel {
  final String firstName;
  final String lastName;
  final String phone;
  final String address1;
  final String address2;
  final String city;
  final String state;
  final String postcode;
  final String country;

  const AddressModel({
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
    this.address1 = '',
    this.address2 = '',
    this.city = '',
    this.state = '',
    this.postcode = '',
    this.country = 'IR',
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) => AddressModel(
        firstName: '${json['first_name'] ?? ''}',
        lastName: '${json['last_name'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        address1: '${json['address_1'] ?? ''}',
        address2: '${json['address_2'] ?? ''}',
        city: '${json['city'] ?? ''}',
        state: '${json['state'] ?? ''}',
        postcode: '${json['postcode'] ?? ''}',
        country: '${json['country'] ?? 'IR'}',
      );

  Map<String, dynamic> toJson() => {
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'address_1': address1,
        'address_2': address2,
        'city': city,
        'state': state,
        'postcode': postcode,
        'country': country,
      };

  String get summary {
    final parts = [city, state, address1].where((e) => e.trim().isNotEmpty).toList();
    return parts.isEmpty ? 'هنوز آدرسی ثبت نشده است' : parts.join('، ');
  }
}

class AppHealth {
  final bool ok;
  final String bridgeVersion;
  final bool woocommerce;
  final bool smsReady;
  final bool guestCheckout;

  const AppHealth({
    required this.ok,
    required this.bridgeVersion,
    required this.woocommerce,
    required this.smsReady,
    required this.guestCheckout,
  });

  factory AppHealth.fromJson(Map<String, dynamic> json) => AppHealth(
        ok: json['ok'] == true,
        bridgeVersion: '${json['bridge_version'] ?? ''}',
        woocommerce: json['woocommerce'] == true,
        smsReady: json['sms_ready'] == true,
        guestCheckout: json['guest_checkout'] != false,
      );
}
