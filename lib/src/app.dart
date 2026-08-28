import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'config.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class BabyLifeApp extends StatelessWidget {
  final AppStore store;
  const BabyLifeApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConfig.appName,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: AnimatedBuilder(
        animation: store,
        builder: (_, __) => store.ready ? MainShell(store: store) : const SplashScreen(),
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 42),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              BrandLogo(height: 190),
              SizedBox(height: 26),
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
              SizedBox(height: 14),
              Text('فروشگاه سیسمونی بی‌بی لایف', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
            ]),
          ),
        ),
      );
}

class MainShell extends StatefulWidget {
  final AppStore store;
  const MainShell({super.key, required this.store});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  void goTo(int value) => setState(() => index = value);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(store: widget.store, onOpenCategories: () => goTo(1)),
      CategoriesScreen(store: widget.store),
      CartScreen(store: widget.store),
      AccountScreen(store: widget.store),
    ];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: goTo,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
          const NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.dashboard_rounded), label: 'دسته‌بندی'),
          NavigationDestination(
            icon: Badge(isLabelVisible: widget.store.cartCount > 0, label: Text('${widget.store.cartCount}'), child: const Icon(Icons.shopping_bag_outlined)),
            selectedIcon: const Icon(Icons.shopping_bag_rounded),
            label: 'سبد خرید',
          ),
          const NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'حساب من'),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onOpenCategories;
  const HomeScreen({super.key, required this.store, required this.onOpenCategories});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void openSearch() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductListScreen(store: widget.store, title: 'جستجوی محصولات', initialSearch: search.text.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: store.refreshHome,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(children: [
                  const BrandLogo(height: 54),
                  const Spacer(),
                  IconButton(
                    tooltip: 'علاقه‌مندی‌ها',
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WishlistScreen(store: store))),
                    icon: const Icon(Icons.favorite_border_rounded),
                  ),
                  IconButton(
                    tooltip: 'پشتیبانی',
                    onPressed: () => _launchUrl(store.remoteConfig?.whatsapp ?? AppConfig.whatsapp),
                    icon: const Icon(Icons.support_agent_rounded),
                  ),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: TextField(
                  controller: search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => openSearch(),
                  decoration: InputDecoration(
                    hintText: 'جستجوی کالسکه، صندلی خودرو، شیرساز و…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(onPressed: openSearch, icon: const Icon(Icons.arrow_back_rounded)),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: _HeroCard(onShop: widget.onOpenCategories, onSupport: () => _launchUrl(store.remoteConfig?.whatsapp ?? AppConfig.whatsapp)),
              ),
            ),
            if (store.homeLoading && store.categories.isEmpty)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(38), child: Center(child: CircularProgressIndicator())))
            else if (store.homeError != null && store.categories.isEmpty)
              SliverToBoxAdapter(
                child: SizedBox(height: 300, child: EmptyState(icon: Icons.cloud_off_rounded, title: 'ارتباط با فروشگاه برقرار نشد', subtitle: store.homeError, action: 'تلاش دوباره', onAction: store.refreshHome)),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
                  child: SectionTitle(title: 'دسته‌بندی‌های محبوب', actionText: 'همه', onAction: widget.onOpenCategories),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 112,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: store.categories.take(10).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final c = store.categories[i];
                      return _CategoryBubble(
                        category: c,
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductListScreen(store: store, title: c.name, categoryId: c.id))),
                      );
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: SectionTitle(title: 'پرفروش‌های بی‌بی لایف'))),
              _ProductGridSliver(products: store.popular, store: store),
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 22, 16, 8), child: SectionTitle(title: 'جدیدترین محصولات'))),
              _ProductGridSliver(products: store.latest, store: store),
              if (store.recentlyViewed.isNotEmpty) ...[
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 22, 16, 8), child: SectionTitle(title: 'اخیراً دیده‌اید'))),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 300,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: store.recentlyViewed.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final p = store.recentlyViewed[i];
                        return SizedBox(
                          width: 178,
                          child: ProductCard(
                            product: p,
                            store: store,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(store: store, initial: p))),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                  child: _TrustStrip(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final VoidCallback onShop;
  final VoidCallback onSupport;
  const _HeroCard({required this.onShop, required this.onSupport});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Brand.softTeal, Brand.softPink], begin: Alignment.topRight, end: Alignment.bottomLeft),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Brand.teal.withValues(alpha: .14)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('سیسمونی اصل، خرید مطمئن', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Brand.navy, height: 1.45)),
              const SizedBox(height: 8),
              Text('محصولات معتبر مادر و کودک با موجودی و قیمت آنلاین', style: TextStyle(color: Brand.navy.withValues(alpha: .72), height: 1.6)),
              const SizedBox(height: 15),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(onPressed: onShop, icon: const Icon(Icons.shopping_bag_rounded), label: const Text('مشاهده محصولات')),
                OutlinedButton.icon(onPressed: onSupport, icon: const Icon(Icons.support_agent_rounded), label: const Text('مشاوره خرید')),
              ]),
            ]),
          ),
          const SizedBox(width: 10),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .78), shape: BoxShape.circle),
            padding: const EdgeInsets.all(12),
            child: Image.asset('assets/branding/app_icon.png'),
          ),
        ]),
      );
}

class _TrustStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: const [
            _TrustItem(icon: Icons.verified_rounded, text: 'اصالت کالا'),
            _TrustItem(icon: Icons.local_shipping_rounded, text: 'ارسال سریع'),
            _TrustItem(icon: Icons.support_agent_rounded, text: 'پشتیبانی'),
          ]),
        ),
      );
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _TrustItem({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Column(children: [Icon(icon, color: Brand.tealDark), const SizedBox(height: 6), Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Brand.navy))]);
}

class _CategoryBubble extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onTap;
  const _CategoryBubble({required this.category, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 86,
          child: Column(children: [
            NetworkThumb(url: category.image, width: 72, height: 72, radius: 24),
            const SizedBox(height: 6),
            Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Brand.navy)),
          ]),
        ),
      );
}

class _ProductGridSliver extends StatelessWidget {
  final List<Product> products;
  final AppStore store;
  const _ProductGridSliver({required this.products, required this.store});
  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .60),
        delegate: SliverChildBuilderDelegate(
          (_, i) => ProductCard(
            product: products[i],
            store: store,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(store: store, initial: products[i]))),
          ),
          childCount: products.length,
        ),
      ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  final AppStore store;
  const CategoriesScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Scaffold(
          appBar: AppBar(title: const Text('دسته‌بندی محصولات', style: TextStyle(fontWeight: FontWeight.w900))),
          body: store.categories.isEmpty
              ? EmptyState(icon: Icons.category_outlined, title: 'دسته‌بندی‌ها در دسترس نیستند', action: 'بارگذاری مجدد', onAction: store.refreshHome)
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.15),
                  itemCount: store.categories.length,
                  itemBuilder: (_, i) {
                    final c = store.categories[i];
                    return InkWell(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductListScreen(store: store, title: c.name, categoryId: c.id))),
                      borderRadius: BorderRadius.circular(22),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(children: [
                            Expanded(child: NetworkThumb(url: c.image, width: double.infinity, height: double.infinity, radius: 16)),
                            const SizedBox(height: 8),
                            Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy)),
                            Text('${c.count} محصول', style: TextStyle(fontSize: 11, color: Brand.navy.withValues(alpha: .55))),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
        ),
      );
}

class ProductListScreen extends StatefulWidget {
  final AppStore store;
  final String title;
  final int categoryId;
  final String initialSearch;
  const ProductListScreen({super.key, required this.store, required this.title, this.categoryId = 0, this.initialSearch = ''});
  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  List<Product> items = [];
  bool loading = true;
  bool moreLoading = false;
  bool hasMore = true;
  int page = 1;
  String orderBy = 'date';
  String? error;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    controller.text = widget.initialSearch;
    scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (scroll.position.pixels > scroll.position.maxScrollExtent - 500 && !moreLoading && hasMore) _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        loading = true;
        error = null;
        page = 1;
        hasMore = true;
      });
    } else {
      setState(() => moreLoading = true);
    }
    try {
      final rows = await widget.store.api.products(search: controller.text.trim(), category: widget.categoryId, orderBy: orderBy, page: page, perPage: 20);
      if (!mounted) return;
      setState(() {
        if (reset) items = rows; else items.addAll(rows);
        hasMore = rows.length == 20;
        if (rows.isNotEmpty) page++;
      });
    } catch (e) {
      if (mounted) setState(() => error = e is ApiException ? e.message : '$e');
    } finally {
      if (mounted) setState(() { loading = false; moreLoading = false; });
    }
  }

  void _searchChanged(String _) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 450), () => _load(reset: true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w900))),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(children: [
              Expanded(child: TextField(controller: controller, onChanged: _searchChanged, decoration: const InputDecoration(hintText: 'جستجو در محصولات', prefixIcon: Icon(Icons.search_rounded)))),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'مرتب‌سازی',
                icon: const Icon(Icons.tune_rounded),
                onSelected: (v) { orderBy = v; _load(reset: true); },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'date', child: Text('جدیدترین')),
                  PopupMenuItem(value: 'popularity', child: Text('پرفروش‌ترین')),
                  PopupMenuItem(value: 'rating', child: Text('بالاترین امتیاز')),
                  PopupMenuItem(value: 'price', child: Text('قیمت')),
                ],
              ),
            ]),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null && items.isEmpty
                    ? EmptyState(icon: Icons.wifi_off_rounded, title: 'محصولات بارگذاری نشد', subtitle: error, action: 'تلاش دوباره', onAction: () => _load(reset: true))
                    : items.isEmpty
                        ? const EmptyState(icon: Icons.search_off_rounded, title: 'محصولی پیدا نشد', subtitle: 'عبارت دیگری را جستجو کنید.')
                        : GridView.builder(
                            controller: scroll,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .60),
                            itemCount: items.length + (moreLoading ? 2 : 0),
                            itemBuilder: (_, i) {
                              if (i >= items.length) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                              final p = items[i];
                              return ProductCard(product: p, store: widget.store, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(store: widget.store, initial: p))));
                            },
                          ),
          ),
        ]),
      );
}

class ProductScreen extends StatefulWidget {
  final AppStore store;
  final Product initial;
  const ProductScreen({super.key, required this.store, required this.initial});
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  Product? product;
  List<Product> variations = [];
  Product? selectedVariation;
  bool loading = true;
  String? error;
  int galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await widget.store.api.product(widget.initial.id);
      List<Product> v = [];
      if (p.hasOptions) v = await widget.store.api.variations(p.id);
      await widget.store.markViewed(p);
      if (!mounted) return;
      setState(() { product = p; variations = v; loading = false; });
    } catch (e) {
      if (!mounted) return;
      widget.store.markViewed(widget.initial);
      setState(() { product = widget.initial; loading = false; error = e is ApiException ? e.message : '$e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = product ?? widget.initial;
    final buyProduct = selectedVariation ?? p;
    return Scaffold(
      appBar: AppBar(
        title: const Text('جزئیات محصول', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(onPressed: () => widget.store.toggleWishlist(p.id).catchError((_) {}), icon: Icon(widget.store.isFavorite(p.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: widget.store.isFavorite(p.id) ? Brand.pink : null)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x12000000), blurRadius: 16, offset: Offset(0, -4))]),
          child: Row(children: [
            Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('قیمت', style: TextStyle(fontSize: 11, color: Colors.black45)),
              Text(buyProduct.priceText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.tealDark)),
            ])),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: !p.inStock || !p.purchasable || (p.hasOptions && selectedVariation == null)
                    ? null
                    : () {
                        widget.store.addToCart(p, variation: selectedVariation);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('به سبد خرید اضافه شد.')));
                      },
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(p.hasOptions && selectedVariation == null ? 'انتخاب مدل' : 'افزودن به سبد'),
              ),
            ),
          ]),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (error != null) Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(14)), child: Text(error!, style: const TextStyle(fontSize: 12))),
                AspectRatio(
                  aspectRatio: 1,
                  child: Stack(children: [
                    PageView.builder(
                      itemCount: p.images.isEmpty ? 1 : p.images.length,
                      onPageChanged: (i) => setState(() => galleryIndex = i),
                      itemBuilder: (_, i) => NetworkThumb(url: p.images.isEmpty ? '' : p.images[i], width: double.infinity, height: double.infinity, fit: BoxFit.contain, radius: 24),
                    ),
                    if (p.images.length > 1)
                      Positioned(bottom: 12, right: 0, left: 0, child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)), child: Text('${galleryIndex + 1}/${p.images.length}', style: const TextStyle(color: Colors.white, fontSize: 11))))),
                  ]),
                ),
                const SizedBox(height: 18),
                Text(p.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, height: 1.55, color: Brand.navy)),
                const SizedBox(height: 10),
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: p.inStock ? Brand.softTeal : Brand.softPink, borderRadius: BorderRadius.circular(999)), child: Text(p.inStock ? 'موجود و آماده سفارش' : 'ناموجود', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.inStock ? Brand.success : Colors.redAccent))),
                  if (p.reviewCount > 0) ...[
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                    Text('${p.rating.toStringAsFixed(1)} (${p.reviewCount})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ]),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (p.onSale) Text(p.regularPriceText, style: const TextStyle(color: Colors.black38, decoration: TextDecoration.lineThrough)),
                      Text(buyProduct.priceText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Brand.tealDark)),
                      if (p.onSale) ...[
                        const SizedBox(height: 4),
                        Text('${p.discountPercent}٪ تخفیف روی قیمت محصول', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Brand.pink)),
                      ],
                    ]),
                  ),
                ),
                if (p.hasOptions) ...[
                  const SizedBox(height: 18),
                  const Text('انتخاب رنگ / مدل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.navy)),
                  const SizedBox(height: 10),
                  if (variations.isEmpty)
                    const Text('مدل موجودی برای این محصول دریافت نشد.', style: TextStyle(color: Colors.black54))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: variations.map((v) {
                        final selected = selectedVariation?.id == v.id;
                        final label = v.variationLabel.trim().isNotEmpty ? v.variationLabel : v.name;
                        return ChoiceChip(label: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis), selected: selected, onSelected: (_) => setState(() => selectedVariation = v));
                      }).toList(),
                    ),
                ],
                if (p.shortDescription.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const Text('معرفی کوتاه', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.navy)),
                  const SizedBox(height: 8),
                  Text(p.shortDescription, style: TextStyle(height: 1.9, color: Brand.navy.withValues(alpha: .78))),
                ],
                if (p.description.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const Text('توضیحات محصول', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.navy)),
                  const SizedBox(height: 8),
                  Text(p.description, style: TextStyle(height: 1.95, color: Brand.navy.withValues(alpha: .78))),
                ],
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: const [
                      _InfoRow(icon: Icons.verified_user_rounded, text: 'ضمانت اصالت کالا'),
                      Divider(),
                      _InfoRow(icon: Icons.local_shipping_rounded, text: 'ارسال به سراسر ایران'),
                      Divider(),
                      _InfoRow(icon: Icons.support_agent_rounded, text: 'پشتیبانی قبل و بعد از خرید'),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, color: Brand.tealDark), const SizedBox(width: 10), Text(text, style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.navy))]);
}

class CartScreen extends StatefulWidget {
  final AppStore store;
  const CartScreen({super.key, required this.store});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool checkoutBusy = false;

  Future<void> checkout() async {
    if (widget.store.cart.isEmpty || checkoutBusy) return;

    if (!widget.store.loggedIn && widget.store.remoteConfig?.guestCheckout == false) {
      final login = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ورود برای ادامه خرید'),
          content: const Text('خرید مهمان در فروشگاه غیرفعال است. برای ادامه پرداخت با شماره موبایل وارد شوید.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ورود / عضویت')),
          ],
        ),
      );
      if (login == true && mounted) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AuthScreen(store: widget.store)));
      }
      if (!widget.store.loggedIn) return;
    }

    setState(() => checkoutBusy = true);
    try {
      final url = await widget.store.api.createCheckout(widget.store.cart, token: widget.store.loggedIn ? widget.store.token : null);
      await _launchUrl(url);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => checkoutBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('سبد خرید', style: TextStyle(fontWeight: FontWeight.w900))),
        body: store.cart.isEmpty
            ? const EmptyState(icon: Icons.shopping_bag_outlined, title: 'سبد خرید شما خالی است', subtitle: 'محصول موردنظرتان را از فروشگاه انتخاب کنید.')
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
                itemCount: store.cart.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final item = store.cart[i];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        NetworkThumb(url: item.product.image, width: 84, height: 84, radius: 16),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy, height: 1.5)),
                          if (item.product.variationLabel.isNotEmpty) Text(item.product.variationLabel, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          const SizedBox(height: 6),
                          Text(item.product.priceText, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.tealDark)),
                          const SizedBox(height: 7),
                          Row(children: [
                            IconButton(onPressed: item.quantity > 1 ? () => store.changeQuantity(item, item.quantity - 1) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
                            Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.w900)),
                            IconButton(onPressed: () => store.changeQuantity(item, item.quantity + 1), icon: const Icon(Icons.add_circle_outline_rounded)),
                            const Spacer(),
                            IconButton(onPressed: () => store.removeCart(item), icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent)),
                          ]),
                        ])),
                      ]),
                    ),
                  );
                },
              ),
        bottomSheet: store.cart.isEmpty
            ? null
            : SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x10000000), blurRadius: 18, offset: Offset(0, -4))]),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('جمع سبد', style: TextStyle(fontSize: 11, color: Colors.black45)),
                        Text(_cartTotalText(store), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.navy)),
                      ])),
                      const SizedBox(width: 12),
                      Expanded(child: FilledButton(onPressed: checkoutBusy ? null : checkout, child: Text(checkoutBusy ? 'در حال انتقال…' : 'ادامه و پرداخت'))),
                    ]),
                    const SizedBox(height: 6),
                    const Text('قیمت، موجودی، هزینه ارسال و مبلغ نهایی در صفحه امن پرداخت دوباره بررسی می‌شود.', style: TextStyle(fontSize: 10.5, color: Colors.black45), textAlign: TextAlign.center),
                  ]),
                ),
              ),
      ),
    );
  }

  String _cartTotalText(AppStore store) {
    if (store.cart.isEmpty) return '۰ تومان';
    final first = store.cart.first.product;
    return formatMoney(store.cartTotalRaw, first.minorUnit, first.currencySymbol);
  }
}

class AccountScreen extends StatelessWidget {
  final AppStore store;
  const AccountScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('حساب کاربری', style: TextStyle(fontWeight: FontWeight.w900))),
        body: !store.loggedIn
            ? _GuestAccount(store: store)
            : RefreshIndicator(
                onRefresh: store.refreshUser,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _ProfileHeader(user: store.user!),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: _StatCard(value: '${store.user!.ordersCount}', label: 'سفارش‌ها')),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(value: '${store.user!.wishlistCount}', label: 'علاقه‌مندی')),
                    ]),
                    const SizedBox(height: 14),
                    _AccountTile(icon: Icons.receipt_long_rounded, title: 'سفارش‌های من', subtitle: 'تاریخچه و وضعیت خریدها', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrdersScreen(store: store)))),
                    _AccountTile(icon: Icons.shopping_bag_rounded, title: 'اقلام خریداری‌شده', subtitle: 'محصولاتی که قبلاً از بی‌بی لایف خریده‌اید', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PurchasesScreen(store: store)))),
                    _AccountTile(icon: Icons.favorite_rounded, title: 'علاقه‌مندی‌های من', subtitle: 'محصولاتی که ذخیره کرده‌اید', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WishlistScreen(store: store)))),
                    _AccountTile(icon: Icons.location_on_rounded, title: 'آدرس‌های من', subtitle: 'آدرس صورتحساب و ارسال', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddressesScreen(store: store)))),
                    _AccountTile(icon: Icons.manage_accounts_rounded, title: 'ویرایش مشخصات', subtitle: 'نام و مشخصات حساب کاربری', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileEditScreen(store: store)))),
                    _AccountTile(icon: Icons.health_and_safety_outlined, title: 'وضعیت اتصال اپ', subtitle: 'بررسی فروشگاه، پیامک و خرید مهمان', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConnectionStatusScreen(store: store)))),
                    _AccountTile(icon: Icons.support_agent_rounded, title: 'پشتیبانی خرید', subtitle: store.remoteConfig?.supportPhone ?? AppConfig.supportPhone, onTap: () => _launchUrl(store.remoteConfig?.whatsapp ?? AppConfig.whatsapp)),
                    _AccountTile(icon: Icons.language_rounded, title: 'مشاهده سایت', subtitle: 'babylifeshiraz.com', onTap: () => _launchUrl(AppConfig.siteUrl)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(onPressed: () => store.logout(), icon: const Icon(Icons.logout_rounded), label: const Text('خروج از حساب')),
                  ],
                ),
              ),
      ),
    );
  }
}

class _GuestAccount extends StatelessWidget {
  final AppStore store;
  const _GuestAccount({required this.store});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 18),
          const BrandLogo(height: 145),
          const SizedBox(height: 18),
          const Text('حساب بی‌بی لایف', textAlign: TextAlign.center, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Brand.navy)),
          const SizedBox(height: 8),
          Text('ورود و عضویت با شماره موبایل و کد پیامکی ۴ رقمی. ساخت حساب اختیاری است و بدون ثبت‌نام هم می‌توانید خرید کنید.', textAlign: TextAlign.center, style: TextStyle(height: 1.8, color: Brand.navy.withValues(alpha: .7))),
          const SizedBox(height: 22),
          FilledButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AuthScreen(store: store))), icon: const Icon(Icons.phone_android_rounded), label: const Text('ورود / عضویت با موبایل')),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WishlistScreen(store: store))), icon: const Icon(Icons.favorite_border_rounded), label: const Text('علاقه‌مندی‌های این گوشی')),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConnectionStatusScreen(store: store))), icon: const Icon(Icons.health_and_safety_outlined), label: const Text('بررسی وضعیت اتصال اپ')),
          const SizedBox(height: 18),
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(children: [
            _InfoRow(icon: Icons.shopping_cart_checkout_rounded, text: 'خرید مهمان بدون اجبار به ثبت‌نام'),
            Divider(),
            _InfoRow(icon: Icons.sms_rounded, text: 'ورود امن با OTP چهار رقمی'),
            Divider(),
            _InfoRow(icon: Icons.history_rounded, text: 'تاریخچه سفارش پس از ورود'),
          ]))),
        ],
      );
}

class _ProfileHeader extends StatelessWidget {
  final AppUser user;
  const _ProfileHeader({required this.user});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Brand.softTeal, Brand.softPink]), borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Container(width: 58, height: 58, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.person_rounded, size: 32, color: Brand.tealDark)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.friendlyName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Brand.navy)),
            const SizedBox(height: 3),
            Text(user.phone, style: TextStyle(color: Brand.navy.withValues(alpha: .62))),
          ])),
        ]),
      );
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  const _StatCard({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Brand.tealDark)), const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Brand.navy))])));
}

class _AccountTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _AccountTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 9),
        child: ListTile(
          onTap: onTap,
          leading: Container(width: 42, height: 42, decoration: const BoxDecoration(color: Brand.softTeal, shape: BoxShape.circle), child: Icon(icon, color: Brand.tealDark)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_left_rounded),
        ),
      );
}


class ConnectionStatusScreen extends StatefulWidget {
  final AppStore store;
  const ConnectionStatusScreen({super.key, required this.store});
  @override
  State<ConnectionStatusScreen> createState() => _ConnectionStatusScreenState();
}

class _ConnectionStatusScreenState extends State<ConnectionStatusScreen> {
  late Future<AppHealth> future;

  @override
  void initState() {
    super.initState();
    future = widget.store.api.health();
  }

  void retry() => setState(() => future = widget.store.api.health());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('وضعیت اتصال اپ', style: TextStyle(fontWeight: FontWeight.w900))),
        body: FutureBuilder<AppHealth>(
          future: future,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) {
              return EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'اتصال کامل برقرار نیست',
                subtitle: '${snap.error}',
                action: 'تلاش دوباره',
                onAction: retry,
              );
            }
            final h = snap.data!;
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: h.ok ? Brand.softTeal : Brand.softPink, borderRadius: BorderRadius.circular(22)),
                  child: Row(children: [
                    Icon(h.ok ? Icons.check_circle_rounded : Icons.warning_amber_rounded, color: h.ok ? Brand.success : Colors.redAccent, size: 34),
                    const SizedBox(width: 12),
                    Expanded(child: Text(h.ok ? 'اپ به سرور بی‌بی لایف متصل است' : 'بخشی از سرویس‌ها آماده نیست', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Brand.navy))),
                  ]),
                ),
                const SizedBox(height: 14),
                _HealthTile(title: 'فروشگاه WooCommerce', ok: h.woocommerce, detail: h.woocommerce ? 'آماده' : 'در دسترس نیست'),
                _HealthTile(title: 'پیامک ورود OTP', ok: h.smsReady, detail: h.smsReady ? 'تنظیمات IPPanel آماده است' : 'تنظیمات پیامک کامل نیست'),
                _HealthTile(title: 'خرید مهمان', ok: h.guestCheckout, detail: h.guestCheckout ? 'فعال' : 'نیاز به ورود دارد'),
                _HealthTile(title: 'App Bridge', ok: h.bridgeVersion.isNotEmpty, detail: h.bridgeVersion.isEmpty ? 'نسخه نامشخص' : 'نسخه ${h.bridgeVersion}'),
                const SizedBox(height: 14),
                FilledButton.icon(onPressed: retry, icon: const Icon(Icons.refresh_rounded), label: const Text('بررسی دوباره')),
                const SizedBox(height: 10),
                Text('این صفحه فقط وضعیت فنی اتصال را بررسی می‌کند و هیچ تغییری در سایت ایجاد نمی‌کند.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.6, color: Brand.navy.withValues(alpha: .5))),
              ],
            );
          },
        ),
      );
}

class _HealthTile extends StatelessWidget {
  final String title;
  final bool ok;
  final String detail;
  const _HealthTile({required this.title, required this.ok, required this.detail});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 9),
        child: ListTile(
          leading: Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded, color: ok ? Brand.success : Colors.redAccent),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy)),
          subtitle: Text(detail),
        ),
      );
}

class AuthScreen extends StatefulWidget {
  final AppStore store;
  const AuthScreen({super.key, required this.store});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool sent = false;
  bool busy = false;
  int seconds = 0;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  String normalize(String raw) {
    var v = raw.replaceAll(RegExp(r'\D'), '');
    if (v.startsWith('98') && v.length == 12) v = '0${v.substring(2)}';
    if (v.length == 10 && v.startsWith('9')) v = '0$v';
    return v;
  }

  bool get validPhone => RegExp(r'^09\d{9}$').hasMatch(normalize(phone.text));

  Future<void> sendOtp() async {
    if (!validPhone || busy) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شماره موبایل معتبر وارد کنید.')));
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.requestOtp(normalize(phone.text));
      if (!mounted) return;
      setState(() { sent = true; seconds = 60; otp.clear(); });
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        if (seconds <= 1) { t.cancel(); setState(() => seconds = 0); } else { setState(() => seconds--); }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verify() async {
    final code = otp.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 4 || busy) return;
    setState(() => busy = true);
    try {
      await widget.store.loginWithOtp(normalize(phone.text), code);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
          children: [
            const BrandLogo(height: 135),
            const SizedBox(height: 14),
            Text(sent ? 'کد تأیید را وارد کنید' : 'ورود و عضویت با موبایل', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Brand.navy)),
            const SizedBox(height: 8),
            Text(sent ? 'کد ۴ رقمی ارسال‌شده به ${normalize(phone.text)} را وارد کنید.' : 'اگر قبلاً حساب دارید وارد می‌شوید؛ اگر ندارید حساب شما به‌صورت امن ساخته می‌شود.', textAlign: TextAlign.center, style: TextStyle(height: 1.75, color: Brand.navy.withValues(alpha: .66))),
            const SizedBox(height: 24),
            if (!sent) ...[
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                maxLength: 11,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'شماره موبایل', hintText: '09123456789', prefixIcon: Icon(Icons.phone_android_rounded), counterText: ''),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: busy ? null : sendOtp, child: Text(busy ? 'در حال ارسال…' : 'ارسال کد ورود')),
            ] else ...[
              TextField(
                controller: otp,
                autofocus: true,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                maxLength: 4,
                onChanged: (v) { if (v.replaceAll(RegExp(r'\D'), '').length == 4) verify(); },
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 12),
                decoration: const InputDecoration(labelText: 'کد ۴ رقمی', hintText: '••••', counterText: ''),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: busy ? null : verify, child: Text(busy ? 'در حال بررسی…' : 'تأیید و ورود')),
              const SizedBox(height: 8),
              TextButton(onPressed: seconds == 0 && !busy ? sendOtp : null, child: Text(seconds > 0 ? 'ارسال مجدد تا $seconds ثانیه' : 'ارسال مجدد کد')),
              TextButton(onPressed: busy ? null : () => setState(() => sent = false), child: const Text('تغییر شماره موبایل')),
            ],
            const SizedBox(height: 20),
            Text('با ادامه، فقط برای ورود امن و مدیریت سفارش‌های خود از شماره موبایل استفاده می‌کنید.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.7, color: Brand.navy.withValues(alpha: .48))),
          ],
        ),
      );
}

class OrdersScreen extends StatefulWidget {
  final AppStore store;
  const OrdersScreen({super.key, required this.store});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Future<List<OrderModel>>? future;
  @override
  void initState() {
    super.initState();
    future = widget.store.api.orders(widget.store.token!);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('سفارش‌های من', style: TextStyle(fontWeight: FontWeight.w900))),
        body: FutureBuilder<List<OrderModel>>(
          future: future,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return EmptyState(icon: Icons.error_outline_rounded, title: 'سفارش‌ها دریافت نشد', subtitle: '${snap.error}', action: 'تلاش دوباره', onAction: () => setState(() => future = widget.store.api.orders(widget.store.token!)));
            final items = snap.data ?? const [];
            if (items.isEmpty) return const EmptyState(icon: Icons.receipt_long_outlined, title: 'هنوز سفارشی ثبت نکرده‌اید');
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final o = items[i];
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetailScreen(store: widget.store, orderId: o.id))),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Expanded(child: Text('سفارش #${o.number}', style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy))), Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: Brand.softTeal, borderRadius: BorderRadius.circular(999)), child: Text(o.statusName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Brand.tealDark)))]),
                      const SizedBox(height: 8),
                      Text(o.date, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 8),
                      Text('${o.total} ${o.currency}', style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.tealDark)),
                      if (o.items.isNotEmpty) ...[
                        const Divider(height: 24),
                        ...o.items.take(3).map((x) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• ${x['name']} × ${x['quantity']}', maxLines: 1, overflow: TextOverflow.ellipsis))),
                      ],
                      ]),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}


class ProfileEditScreen extends StatefulWidget {
  final AppStore store;
  const ProfileEditScreen({super.key, required this.store});
  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController firstName;
  late final TextEditingController lastName;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    firstName = TextEditingController(text: widget.store.user?.firstName ?? '');
    lastName = TextEditingController(text: widget.store.user?.lastName ?? '');
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.store.updateProfile(firstName: firstName.text.trim(), lastName: lastName.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مشخصات حساب ذخیره شد.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ویرایش مشخصات', style: TextStyle(fontWeight: FontWeight.w900))),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const SizedBox(height: 6),
            TextField(controller: firstName, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'نام', prefixIcon: Icon(Icons.person_outline_rounded))),
            const SizedBox(height: 12),
            TextField(controller: lastName, textInputAction: TextInputAction.done, decoration: const InputDecoration(labelText: 'نام خانوادگی', prefixIcon: Icon(Icons.badge_outlined))),
            const SizedBox(height: 12),
            TextField(
              enabled: false,
              controller: TextEditingController(text: widget.store.user?.phone ?? ''),
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'شماره موبایل', prefixIcon: Icon(Icons.phone_android_rounded), helperText: 'شماره ورود از این بخش تغییر نمی‌کند.'),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: busy ? null : save, icon: const Icon(Icons.save_rounded), label: Text(busy ? 'در حال ذخیره…' : 'ذخیره تغییرات')),
          ],
        ),
      );
}

class AddressesScreen extends StatefulWidget {
  final AppStore store;
  const AddressesScreen({super.key, required this.store});
  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  bool loading = true;
  bool busy = false;
  bool sameShipping = true;
  final Map<String, TextEditingController> b = {};
  final Map<String, TextEditingController> s = {};

  TextEditingController _c(Map<String, TextEditingController> map, String key) => map.putIfAbsent(key, () => TextEditingController());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.store.api.addresses(widget.store.token!);
      _fill(b, data['billing'] ?? const AddressModel());
      _fill(s, data['shipping'] ?? const AddressModel());
      sameShipping = _similar(data['billing'] ?? const AddressModel(), data['shipping'] ?? const AddressModel());
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fill(Map<String, TextEditingController> map, AddressModel a) {
    _c(map, 'first').text = a.firstName;
    _c(map, 'last').text = a.lastName;
    _c(map, 'phone').text = a.phone;
    _c(map, 'address1').text = a.address1;
    _c(map, 'address2').text = a.address2;
    _c(map, 'city').text = a.city;
    _c(map, 'state').text = a.state;
    _c(map, 'postcode').text = a.postcode;
  }

  bool _similar(AddressModel a, AddressModel z) =>
      a.address1.trim() == z.address1.trim() && a.city.trim() == z.city.trim() && a.state.trim() == z.state.trim() && a.postcode.trim() == z.postcode.trim();

  AddressModel _address(Map<String, TextEditingController> map, {String fallbackPhone = ''}) => AddressModel(
        firstName: _c(map, 'first').text.trim(),
        lastName: _c(map, 'last').text.trim(),
        phone: _c(map, 'phone').text.trim().isEmpty ? fallbackPhone : _c(map, 'phone').text.trim(),
        address1: _c(map, 'address1').text.trim(),
        address2: _c(map, 'address2').text.trim(),
        city: _c(map, 'city').text.trim(),
        state: _c(map, 'state').text.trim(),
        postcode: _c(map, 'postcode').text.trim(),
        country: 'IR',
      );

  Future<void> save() async {
    if (busy) return;
    final billing = _address(b, fallbackPhone: widget.store.user?.phone ?? '');
    final shipping = sameShipping ? billing : _address(s, fallbackPhone: billing.phone);
    if (billing.firstName.isEmpty || billing.lastName.isEmpty || billing.address1.isEmpty || billing.city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام، نام خانوادگی، شهر و آدرس را کامل کنید.')));
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.api.updateAddresses(widget.store.token!, billing: billing, shipping: shipping);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('آدرس‌ها ذخیره شدند.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(Map<String, TextEditingController> map, String key, String label, IconData icon, {TextInputType? keyboardType, int maxLines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: TextField(
          controller: _c(map, key),
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        ),
      );

  Widget _form(Map<String, TextEditingController> map, {required bool includePhone}) => Column(children: [
        Row(children: [
          Expanded(child: _field(map, 'first', 'نام', Icons.person_outline_rounded)),
          const SizedBox(width: 10),
          Expanded(child: _field(map, 'last', 'نام خانوادگی', Icons.badge_outlined)),
        ]),
        if (includePhone) _field(map, 'phone', 'شماره موبایل گیرنده', Icons.phone_android_rounded, keyboardType: TextInputType.phone),
        _field(map, 'state', 'استان', Icons.map_outlined),
        _field(map, 'city', 'شهر', Icons.location_city_outlined),
        _field(map, 'address1', 'آدرس کامل', Icons.home_outlined, maxLines: 2),
        _field(map, 'address2', 'پلاک / واحد / توضیحات تکمیلی', Icons.apartment_outlined),
        _field(map, 'postcode', 'کد پستی', Icons.markunread_mailbox_outlined, keyboardType: TextInputType.number),
      ]);

  @override
  void dispose() {
    for (final c in [...b.values, ...s.values]) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('آدرس‌های من', style: TextStyle(fontWeight: FontWeight.w900))),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                children: [
                  const Text('آدرس صورتحساب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Brand.navy)),
                  const SizedBox(height: 12),
                  _form(b, includePhone: true),
                  SwitchListTile(
                    value: sameShipping,
                    onChanged: (v) => setState(() => sameShipping = v),
                    title: const Text('آدرس ارسال همان آدرس صورتحساب است', style: TextStyle(fontWeight: FontWeight.w800)),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (!sameShipping) ...[
                    const SizedBox(height: 10),
                    const Text('آدرس ارسال', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Brand.navy)),
                    const SizedBox(height: 12),
                    _form(s, includePhone: false),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(onPressed: busy ? null : save, icon: const Icon(Icons.save_rounded), label: Text(busy ? 'در حال ذخیره…' : 'ذخیره آدرس‌ها')),
                ],
              ),
      );
}

class PurchasesScreen extends StatefulWidget {
  final AppStore store;
  const PurchasesScreen({super.key, required this.store});
  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  late Future<List<Product>> future;
  @override
  void initState() {
    super.initState();
    future = widget.store.api.purchases(widget.store.token!);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اقلام خریداری‌شده', style: TextStyle(fontWeight: FontWeight.w900))),
        body: FutureBuilder<List<Product>>(
          future: future,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return EmptyState(icon: Icons.error_outline_rounded, title: 'لیست خریدها دریافت نشد', subtitle: '${snap.error}', action: 'تلاش دوباره', onAction: () => setState(() => future = widget.store.api.purchases(widget.store.token!)));
            final items = snap.data ?? const [];
            if (items.isEmpty) return const EmptyState(icon: Icons.shopping_bag_outlined, title: 'هنوز محصول خریداری‌شده‌ای ندارید');
            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .60),
              itemCount: items.length,
              itemBuilder: (_, i) => ProductCard(product: items[i], store: widget.store, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(store: widget.store, initial: items[i])))),
            );
          },
        ),
      );
}

class OrderDetailScreen extends StatefulWidget {
  final AppStore store;
  final int orderId;
  const OrderDetailScreen({super.key, required this.store, required this.orderId});
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<OrderModel> future;
  @override
  void initState() {
    super.initState();
    future = widget.store.api.orderDetail(widget.store.token!, widget.orderId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('جزئیات سفارش', style: TextStyle(fontWeight: FontWeight.w900))),
        body: FutureBuilder<OrderModel>(
          future: future,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return EmptyState(icon: Icons.error_outline_rounded, title: 'سفارش دریافت نشد', subtitle: '${snap.error}', action: 'تلاش دوباره', onAction: () => setState(() => future = widget.store.api.orderDetail(widget.store.token!, widget.orderId)));
            final o = snap.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Brand.softTeal, Brand.softPink]), borderRadius: BorderRadius.circular(24)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('سفارش #${o.number}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Brand.navy)),
                    const SizedBox(height: 8),
                    Text(o.statusName, style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.tealDark)),
                    const SizedBox(height: 4),
                    Text(o.date, style: TextStyle(color: Brand.navy.withValues(alpha: .62))),
                    const SizedBox(height: 8),
                    Text('${o.total} ${o.currency}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Brand.navy)),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('اقلام سفارش', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Brand.navy)),
                const SizedBox(height: 10),
                ...o.items.map((x) => Card(
                      margin: const EdgeInsets.only(bottom: 9),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          NetworkThumb(url: '${x['image'] ?? ''}', width: 64, height: 64, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${x['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, color: Brand.navy)),
                            const SizedBox(height: 5),
                            Text('تعداد: ${x['quantity'] ?? 1}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            if ('${x['total'] ?? ''}'.isNotEmpty) Text('${x['total']} ${o.currency}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.tealDark)),
                          ])),
                        ]),
                      ),
                    )),
                if (o.paymentMethod.isNotEmpty || o.shippingMethod.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        if (o.paymentMethod.isNotEmpty) _InfoRow(icon: Icons.payments_outlined, text: 'پرداخت: ${o.paymentMethod}'),
                        if (o.paymentMethod.isNotEmpty && o.shippingMethod.isNotEmpty) const Divider(),
                        if (o.shippingMethod.isNotEmpty) _InfoRow(icon: Icons.local_shipping_outlined, text: 'ارسال: ${o.shippingMethod}'),
                      ]),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      );
}

class WishlistScreen extends StatefulWidget {
  final AppStore store;
  const WishlistScreen({super.key, required this.store});
  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  Future<List<Product>>? future;
  @override
  void initState() {
    super.initState();
    future = widget.store.wishlistProducts();
  }

  Future<void> refresh() async {
    setState(() => future = widget.store.wishlistProducts());
    await future;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('علاقه‌مندی‌های من', style: TextStyle(fontWeight: FontWeight.w900))),
        body: FutureBuilder<List<Product>>(
          future: future,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return EmptyState(icon: Icons.error_outline_rounded, title: 'علاقه‌مندی‌ها دریافت نشد', subtitle: '${snap.error}', action: 'تلاش دوباره', onAction: refresh);
            final items = snap.data ?? const [];
            if (items.isEmpty) return const EmptyState(icon: Icons.favorite_border_rounded, title: 'هنوز محصولی ذخیره نکرده‌اید', subtitle: 'قلب کنار محصولات را بزنید تا اینجا نگه داشته شوند.');
            return RefreshIndicator(
              onRefresh: refresh,
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .60),
                itemCount: items.length,
                itemBuilder: (_, i) => ProductCard(product: items[i], store: widget.store, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(store: widget.store, initial: items[i])))),
              ),
            );
          },
        ),
      );
}

Future<void> _launchUrl(String raw) async {
  final uri = Uri.tryParse(raw);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
