import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/store_models.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../widgets/common_widgets.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product});
  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late Future<Product> _product;
  int _quantity = 1;
  List<ApiRecord> _reviews = [];

  @override
  void initState() {
    super.initState();
    _product = StoreService.product(widget.product.id);
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    try {
      final reviews = await StoreService.getList(
        '/reviews/product/${widget.product.id}',
      );
      if (mounted) setState(() => _reviews = reviews);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  Future<void> _addCart(Product product) async {
    try {
      await StoreService.post('/cart', {
        'product_id': product.id,
        'jumlah': _quantity,
      });
      if (mounted) showMessage(context, 'Produk ditambahkan ke keranjang.');
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  Future<void> _addWishlist(Product product) async {
    try {
      await StoreService.post('/wishlist', {'product_id': product.id});
      if (mounted) showMessage(context, 'Produk ditambahkan ke wishlist.');
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product>(
      future: _product,
      builder: (context, snapshot) {
        final product = snapshot.data ?? widget.product;
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(
              message: AuthService.errorMessage(snapshot.error!),
              onRetry: () =>
                  setState(() => _product = StoreService.product(product.id)),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Detail produk')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ProductImage(url: product.image, height: 280),
              const SizedBox(height: 18),
              Text(
                product.name,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                rupiah(product.price),
                style: const TextStyle(
                  color: AppTheme.orange,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Stok tersedia: ${product.stock}',
                style: const TextStyle(color: AppTheme.muted),
              ),
              const SizedBox(height: 16),
              Text(
                product.description?.isNotEmpty == true
                    ? product.description!
                    : 'Deskripsi produk tidak tersedia.',
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _quantity < product.stock
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _addWishlist(product),
                    icon: const Icon(Icons.favorite_border),
                    color: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: product.stock > 0 ? () => _addCart(product) : null,
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Tambah ke keranjang'),
              ),
              const SizedBox(height: 26),
              const SectionTitle('Ulasan pembeli'),
              const SizedBox(height: 8),
              if (_reviews.isEmpty)
                const Text(
                  'Belum ada ulasan.',
                  style: TextStyle(color: AppTheme.muted),
                )
              else
                ..._reviews.map(
                  (review) => Card(
                    child: ListTile(
                      title: Text(review['nama']?.toString() ?? 'Pembeli'),
                      subtitle: Text(
                        review['komentar']?.toString() ?? 'Tanpa komentar',
                      ),
                      trailing: Text('★ ${review['rating'] ?? '-'}'),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class CategoryProductsPage extends StatefulWidget {
  const CategoryProductsPage({super.key, required this.category});
  final Category category;

  @override
  State<CategoryProductsPage> createState() => _CategoryProductsPageState();
}

class _CategoryProductsPageState extends State<CategoryProductsPage> {
  late Future<List<Product>> _products;

  @override
  void initState() {
    super.initState();
    _products = StoreService.products();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.name)),
      body: FutureBuilder<List<Product>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: AuthService.errorMessage(snapshot.error!),
              onRetry: () =>
                  setState(() => _products = StoreService.products()),
            );
          }
          if (!snapshot.hasData) return const LoadingView();
          final products = snapshot.data!
              .where((product) => product.categoryId == widget.category.id)
              .toList();
          if (products.isEmpty) {
            return const EmptyView(
              message: 'Belum ada produk di kategori ini.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: products.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: .68,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, index) => ProductCard(
              product: products[index],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailPage(product: products[index]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late Future<List<ApiRecord>> _cart;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _cart = StoreService.getList('/cart');
  }

  Future<void> _update(ApiRecord item, int amount) async {
    try {
      if (amount < 1) {
        await StoreService.delete('/cart/${item['id']}');
      } else {
        await StoreService.put('/cart/${item['id']}', {'jumlah': amount});
      }
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: FutureBuilder<List<ApiRecord>>(
        future: _cart,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: AuthService.errorMessage(snapshot.error!),
              onRetry: () => setState(_refresh),
            );
          }
          if (!snapshot.hasData) return const LoadingView();
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const EmptyView(message: 'Keranjangmu masih kosong.');
          }
          final total = items.fold<num>(
            0,
            (sum, item) =>
                sum +
                (num.tryParse(item['harga'].toString()) ?? 0) *
                    (int.tryParse(item['jumlah'].toString()) ?? 0),
          );
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final quantity =
                        int.tryParse(item['jumlah'].toString()) ?? 1;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 76,
                              child: ProductImage(
                                url: item['gambar']?.toString(),
                                height: 76,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['nama']?.toString() ?? 'Produk',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    rupiah(
                                      num.tryParse(item['harga'].toString()) ??
                                          0,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _update(item, quantity - 1),
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                      ),
                                      Text('$quantity'),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _update(item, quantity + 1),
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                color: Colors.white,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total'),
                        Text(
                          rupiah(total),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CheckoutAddressPage(),
                          ),
                        ).then((_) => setState(_refresh)),
                        child: const Text('Lanjut ke checkout'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  late Future<List<ApiRecord>> _wishlist;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _wishlist = StoreService.getList('/wishlist');
  }

  Future<void> _remove(ApiRecord item) async {
    try {
      await StoreService.delete('/wishlist/${item['id']}');
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Wishlist')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _wishlist,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Wishlist masih kosong.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final item = snapshot.data![index];
            return Card(
              child: ListTile(
                leading: SizedBox(
                  width: 56,
                  child: ProductImage(
                    url: item['gambar']?.toString(),
                    height: 56,
                  ),
                ),
                title: Text(item['nama']?.toString() ?? 'Produk'),
                subtitle: Text(
                  rupiah(num.tryParse(item['harga'].toString()) ?? 0),
                ),
                trailing: IconButton(
                  onPressed: () => _remove(item),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class CheckoutAddressPage extends StatefulWidget {
  const CheckoutAddressPage({super.key});

  @override
  State<CheckoutAddressPage> createState() => _CheckoutAddressPageState();
}

class _CheckoutAddressPageState extends State<CheckoutAddressPage> {
  final _addressFormKey = GlobalKey<FormState>();
  final _addressControllers = List.generate(5, (_) => TextEditingController());
  static const _addressLabels = [
    'Nama penerima',
    'Nomor telepon',
    'Alamat lengkap',
    'Kota',
    'Kode pos',
  ];
  late Future<List<ApiRecord>> _addresses;
  ApiRecord? _selectedAddress;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    for (final controller in _addressControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    _addresses = StoreService.getList('/addresses');
  }

  Future<void> _saveAddress() async {
    if (!_addressFormKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await StoreService.post('/addresses', {
        'nama_penerima': _addressControllers[0].text.trim(),
        'telepon': _addressControllers[1].text.trim(),
        'alamat': _addressControllers[2].text.trim(),
        'kota': _addressControllers[3].text.trim(),
        'kode_pos': _addressControllers[4].text.trim(),
      });
      if (!mounted) return;
      for (final controller in _addressControllers) {
        controller.clear();
      }
      setState(_refresh);
      showMessage(context, 'Alamat berhasil ditambahkan.');
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _placeOrder(ApiRecord address) async {
    setState(() => _busy = true);
    try {
      final response = await StoreService.postRecord('/orders', {
        'address_id': address['id'],
      });
      final id = int.parse(response['order_id'].toString());
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PaymentPage(orderId: id)),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pilih alamat')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _addresses,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _addressFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tambah alamat baru',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(
                            _addressLabels.length,
                            (index) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TextFormField(
                                controller: _addressControllers[index],
                                keyboardType: index == 1
                                    ? TextInputType.phone
                                    : index == 4
                                    ? TextInputType.number
                                    : TextInputType.streetAddress,
                                decoration: InputDecoration(
                                  labelText: _addressLabels[index],
                                ),
                                validator: (value) =>
                                    index < 4 &&
                                        (value == null || value.trim().isEmpty)
                                    ? 'Wajib diisi'
                                    : null,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _busy ? null : _saveAddress,
                            child: const Text('Simpan alamat'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pilih alamat tersimpan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (snapshot.data!.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: Text('Belum ada alamat tersimpan.')),
                  )
                else
                  ...snapshot.data!.map(
                    (address) => Card(
                      child: ListTile(
                        title: Text(address['nama_penerima']?.toString() ?? ''),
                        subtitle: Text(
                          '${address['telepon'] ?? ''}\n${address['alamat'] ?? ''}, ${address['kota'] ?? ''} ${address['kode_pos'] ?? ''}',
                        ),
                        isThreeLine: true,
                        trailing: Icon(
                          _selectedAddress?['id'] == address['id']
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        selected: _selectedAddress?['id'] == address['id'],
                        onTap: _busy
                            ? null
                            : () => setState(() => _selectedAddress = address),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy || _selectedAddress == null
                        ? null
                        : () => _placeOrder(_selectedAddress!),
                    child: const Text('Lanjut ke pembayaran'),
                  ),
                ),
              ],
            ),
            if (_busy)
              const ColoredBox(
                color: Color(0x55FFFFFF),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        );
      },
    ),
  );
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.orderId});
  final int orderId;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String _method = 'transfer';
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      await StoreService.post('/payments', {
        'order_id': widget.orderId,
        'metode': _method,
      });
      if (mounted) {
        showMessage(context, 'Instruksi pembayaran berhasil dibuat.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pembayaran')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pesanan #${widget.orderId}',
            style: const TextStyle(
              fontSize: 18,
              color: AppTheme.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          const Text('Pilih metode pembayaran'),
          const SizedBox(height: 8),
          RadioGroup<String>(
            groupValue: _method,
            onChanged: (value) => setState(() => _method = value!),
            child: Column(
              children: [
                for (final method in const ['transfer', 'qris', 'cod'])
                  Card(
                    child: RadioListTile<String>(
                      value: method,
                      title: Text(method.toUpperCase()),
                      secondary: Icon(
                        method == 'qris'
                            ? Icons.qr_code_2
                            : method == 'cod'
                            ? Icons.local_shipping_outlined
                            : Icons.account_balance_outlined,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _busy ? null : _pay,
              child: _busy
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Buat pembayaran'),
            ),
          ),
        ],
      ),
    ),
  );
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Future<List<ApiRecord>> _orders;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _orders = StoreService.getList('/orders');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat pesanan')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada pesanan.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final order = snapshot.data![index];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFF1E7),
                  child: Icon(Icons.receipt_long, color: AppTheme.orange),
                ),
                title: Text('Pesanan #${order['id']}'),
                subtitle: Text(
                  '${order['status'] ?? '-'} · ${rupiah(num.tryParse(order['total'].toString()) ?? 0)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderDetailPage(
                      orderId: int.parse(order['id'].toString()),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final int orderId;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Future<ApiRecord> _detail;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _detail = StoreService.getRecord('/orders/${widget.orderId}');
  }

  Future<void> _review(ApiRecord item) async {
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => const _ReviewFormDialog(),
    );
    if (result == null) return;
    try {
      await StoreService.post('/reviews', {
        'product_id': item['product_id'],
        'rating': result.$1,
        'komentar': result.$2,
      });
      if (mounted) showMessage(context, 'Ulasan berhasil dikirim.');
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Pesanan #${widget.orderId}')),
    body: FutureBuilder<ApiRecord>(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final order = asRecord(snapshot.data!['order']);
        final items = asRecordList(snapshot.data!['items']);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                title: Text('Status: ${order['status'] ?? '-'}'),
                subtitle: Text(
                  'Total ${rupiah(num.tryParse(order['total'].toString()) ?? 0)}',
                ),
              ),
            ),
            const SizedBox(height: 12),
            const SectionTitle('Item pesanan'),
            ...items.map(
              (item) => Card(
                child: ListTile(
                  leading: SizedBox(
                    width: 54,
                    child: ProductImage(
                      url: item['gambar']?.toString(),
                      height: 54,
                    ),
                  ),
                  title: Text(item['nama']?.toString() ?? 'Produk'),
                  subtitle: Text(
                    '${item['jumlah'] ?? 0} × ${rupiah(num.tryParse(item['harga'].toString()) ?? 0)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Beri ulasan',
                    onPressed: () => _review(item),
                    icon: const Icon(Icons.rate_review_outlined),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ReviewFormDialog extends StatefulWidget {
  const _ReviewFormDialog();

  @override
  State<_ReviewFormDialog> createState() => _ReviewFormDialogState();
}

class _ReviewFormDialogState extends State<_ReviewFormDialog> {
  final _comment = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ulas produk'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _rating,
          decoration: const InputDecoration(labelText: 'Rating'),
          items: List.generate(
            5,
            (index) => DropdownMenuItem(
              value: index + 1,
              child: Text('${index + 1} bintang'),
            ),
          ),
          onChanged: (value) => setState(() => _rating = value ?? 5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _comment,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Komentar'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ElevatedButton(
        onPressed: () =>
            Navigator.pop(context, (_rating, _comment.text.trim())),
        child: const Text('Kirim'),
      ),
    ],
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user, required this.onLogout});
  final AppUser user;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFFFFF1E7),
                  child: Icon(Icons.person, color: AppTheme.orange),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        user.email,
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ProfileAction(
          icon: Icons.receipt_long_outlined,
          label: 'Riwayat pesanan',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrdersPage()),
          ),
        ),
        _ProfileAction(
          icon: Icons.location_on_outlined,
          label: 'Alamat pengiriman',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddressBookPage()),
          ),
        ),
        _ProfileAction(
          icon: Icons.payment_outlined,
          label: 'Riwayat pembayaran',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PaymentsPage()),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red.shade700,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: AppTheme.navy),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({super.key});

  @override
  State<AddressBookPage> createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  late Future<List<ApiRecord>> _addresses;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _addresses = StoreService.getList('/addresses');
  }

  Future<void> _remove(ApiRecord address) async {
    try {
      await StoreService.delete('/addresses/${address['id']}');
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Alamat pengiriman')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _addresses,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada alamat tersimpan.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final address = snapshot.data![index];
            return Card(
              child: ListTile(
                title: Text(address['nama_penerima']?.toString() ?? ''),
                subtitle: Text(
                  '${address['alamat'] ?? ''}, ${address['kota'] ?? ''}\n${address['telepon'] ?? ''}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  onPressed: () => _remove(address),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  late Future<List<ApiRecord>> _payments;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _payments = StoreService.getList('/payments');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pembayaran')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _payments,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada pembayaran.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final payment = snapshot.data![index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: Text('Pesanan #${payment['order_id']}'),
                subtitle: Text(
                  '${payment['metode'] ?? '-'} · ${rupiah(num.tryParse(payment['jumlah'].toString()) ?? 0)}',
                ),
                trailing: Text({
                  'pending': 'Menunggu',
                  'paid': 'Berhasil',
                  'failed': 'Gagal',
                }[payment['status']?.toString()] ?? '-'),
              ),
            );
          },
        );
      },
    ),
  );
}
