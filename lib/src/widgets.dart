import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

class BrandLogo extends StatelessWidget {
  final double height;
  const BrandLogo({super.key, this.height = 54});

  @override
  Widget build(BuildContext context) => Image.asset('assets/branding/babylife_logo.png', height: height, fit: BoxFit.contain);
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;
  const SectionTitle({super.key, required this.title, this.actionText, this.onAction});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Brand.navy))),
          if (actionText != null)
            TextButton(onPressed: onAction, child: Text(actionText!, style: const TextStyle(fontWeight: FontWeight.w800))),
        ],
      );
}

class NetworkThumb extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  const NetworkThumb({super.key, required this.url, this.width, this.height, this.fit = BoxFit.cover, this.radius = 16});
  @override
  Widget build(BuildContext context) {
    final child = url.trim().isEmpty
        ? Container(color: const Color(0xFFF3F5F6), child: const Icon(Icons.image_outlined, color: Colors.black26))
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 140),
            placeholder: (_, __) => Container(color: const Color(0xFFF6F7F8)),
            errorWidget: (_, __, ___) => Container(color: const Color(0xFFF6F7F8), child: const Icon(Icons.broken_image_outlined, color: Colors.black26)),
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: SizedBox(width: width, height: height, child: child));
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final AppStore store;
  final VoidCallback onTap;
  const ProductCard({super.key, required this.product, required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AspectRatio(aspectRatio: 1, child: NetworkThumb(url: product.image, width: double.infinity, height: double.infinity, radius: 16)),
                  Positioned(
                    top: 7,
                    right: 7,
                    child: _HeartButton(store: store, productId: product.id),
                  ),
                  if (product.onSale)
                    Positioned(
                      bottom: 7,
                      left: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Brand.pink, borderRadius: BorderRadius.circular(999)),
                        child: Text('${product.discountPercent}٪', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.55, color: Brand.navy)),
              const Spacer(),
              if (product.onSale)
                Text(product.regularPriceText, style: const TextStyle(fontSize: 11, color: Colors.black38, decoration: TextDecoration.lineThrough)),
              Text(product.priceText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Brand.tealDark)),
              const SizedBox(height: 3),
              Row(children: [
                Icon(product.inStock ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 14, color: product.inStock ? Brand.success : Colors.redAccent),
                const SizedBox(width: 4),
                Text(product.inStock ? 'موجود' : 'ناموجود', style: TextStyle(fontSize: 11, color: product.inStock ? Brand.success : Colors.redAccent, fontWeight: FontWeight.w700)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeartButton extends StatefulWidget {
  final AppStore store;
  final int productId;
  const _HeartButton({required this.store, required this.productId});
  @override
  State<_HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<_HeartButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final active = widget.store.isFavorite(widget.productId);
    return Material(
      color: Colors.white.withValues(alpha: .94),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: active ? 'حذف از علاقه‌مندی' : 'افزودن به علاقه‌مندی',
        iconSize: 21,
        onPressed: busy
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  await widget.store.toggleWishlist(widget.productId);
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        icon: Icon(active ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: active ? Brand.pink : Brand.navy),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 74, height: 74, decoration: const BoxDecoration(color: Brand.softTeal, shape: BoxShape.circle), child: Icon(icon, size: 36, color: Brand.tealDark)),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Brand.navy)),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, textAlign: TextAlign.center, style: TextStyle(color: Brand.navy.withValues(alpha: .65), height: 1.7)),
            ],
            if (action != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(action!)),
            ],
          ]),
        ),
      );
}
