import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/store_models.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../widgets/common_widgets.dart';
import 'buyer_workflows.dart';

class BuyerShell extends StatefulWidget {
  const BuyerShell({super.key, required this.user, required this.onLogout});
  final AppUser user;
  final Future<void> Function() onLogout;

  @override
  State<BuyerShell> createState() => _BuyerShellState();
}

class _BuyerShellState extends State<BuyerShell> {
  int _index = 0;
  late final List<Widget> _pages = [
    BuyerHome(user: widget.user),
    const CategoryPage(),
    const CartPage(),
    const WishlistPage(),
    ProfilePage(user: widget.user, onLogout: widget.onLogout),
  ];

  @override
  Widget build(BuildContext context) {
    const labels = ['Beranda', 'Kategori', 'Keranjang', 'Wishlist', 'Profil'];
    const icons = [
      Icons.home_outlined,
      Icons.grid_view_rounded,
      Icons.shopping_bag_outlined,
      Icons.favorite_border,
      Icons.person_outline,
    ];
    return Scaffold(
      body: SafeArea(child: _pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: List.generate(
          labels.length,
          (index) => NavigationDestination(
            icon: Icon(icons[index]),
            label: labels[index],
          ),
        ),
      ),
    );
  }
}

class BuyerHome extends StatefulWidget {
  const BuyerHome({super.key, required this.user});
  final AppUser user;

  @override
  State<BuyerHome> createState() => _BuyerHomeState();
}

class _BuyerHomeState extends State<BuyerHome> {
  late Future<List<Product>> _products;
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _products = StoreService.products();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addWishlist(Product product) async {
    try {
      await StoreService.post('/wishlist', {'product_id': product.id});
      if (mounted) {
        showMessage(context, '${product.name} ditambahkan ke wishlist');
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _products,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(() => _products = StoreService.products()),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final products = snapshot.data!
            .where(
              (product) =>
                  product.name.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList();
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Halo,',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                              Text(
                                widget.user.name,
                                style: const TextStyle(
                                  color: AppTheme.navy,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.toys_outlined,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppTheme.navy,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Waktu bermain,',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'penuh imajinasi.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Temukan mainan favorit keluarga.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _search,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: const InputDecoration(
                        hintText: 'Cari mainan favorit...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const SectionTitle('Pilihan untukmu'),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            if (products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(message: 'Produk tidak ditemukan.'),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final product = products[index];
                    return ProductCard(
                      product: product,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailPage(product: product),
                        ),
                      ),
                      onFavorite: () => _addWishlist(product),
                    );
                  }, childCount: products.length),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: .68,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        );
      },
    );
  }
}

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  late Future<List<Category>> _categories;

  @override
  void initState() {
    super.initState();
    _categories = StoreService.categories();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Category>>(
      future: _categories,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () =>
                setState(() => _categories = StoreService.categories()),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final categories = snapshot.data!;
        return Scaffold(
          appBar: AppBar(title: const Text('Kategori')),
          body: categories.isEmpty
              ? const EmptyView(message: 'Belum ada kategori.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFF1E7),
                        child: Icon(
                          Icons.toys_outlined,
                          color: AppTheme.orange,
                        ),
                      ),
                      title: Text(categories[index].name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CategoryProductsPage(category: categories[index]),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
