import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_theme.dart';
import '../../models/store_models.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../widgets/common_widgets.dart';

class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({super.key});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  late Future<List<Product>> _products;
  final _imageCacheBusters = <int, int>{};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _products = StoreService.products();
  }

  Future<void> _edit([Product? product]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ProductFormDialog(product: product),
    );
    if (saved != true || !mounted) return;
    if (product != null) {
      _imageCacheBusters[product.id] = DateTime.now().microsecondsSinceEpoch;
    }
    setState(_refresh);
    showMessage(
      context,
      product == null ? 'Produk berhasil ditambahkan.' : 'Produk diperbarui.',
    );
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('Produk "${product.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await StoreService.delete('/products/${product.id}');
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola produk')),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _edit(),
      backgroundColor: AppTheme.navy,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add),
    ),
    body: FutureBuilder<List<Product>>(
      future: _products,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada produk.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final product = snapshot.data![index];
            return Card(
              child: ListTile(
                leading: SizedBox(
                  width: 54,
                  child: ProductImage(
                    url: product.image,
                    height: 54,
                    cacheBuster: _imageCacheBusters[product.id]?.toString(),
                  ),
                ),
                title: Text(product.name),
                subtitle: Text(
                  '${rupiah(product.price)} · Stok ${product.stock}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? _edit(product) : _delete(product),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({this.product});
  final Product? product;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
    text: widget.product?.price.toString(),
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock.toString(),
  );
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late Future<List<Category>> _categories;
  int? _category;
  XFile? _image;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _categories = StoreService.categories();
    _category = widget.product?.categoryId;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image != null && mounted) setState(() => _image = image);
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (_category == null) {
      showMessage(context, 'Pilih kategori produk.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await StoreService.saveProduct(
        id: widget.product?.id,
        fields: {
          'nama': _name.text.trim(),
          'category_id': _category,
          'harga': _price.text.trim(),
          'stok': _stock.text.trim(),
          'deskripsi': _description.text.trim(),
        },
        image: _image,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product == null ? 'Tambah produk' : 'Ubah produk'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _key,
        child: FutureBuilder<List<Category>>(
          future: _categories,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(AuthService.errorMessage(snapshot.error!));
            }
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final categories = snapshot.data!;
            if (_category != null &&
                !categories.any((category) => category.id == _category)) {
              _category = null;
            }
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _category = value),
                    validator: (value) =>
                        value == null ? 'Pilih kategori' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Harga'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stok'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      _image?.name ??
                          (widget.product?.image == null
                              ? 'Pilih gambar'
                              : 'Ganti gambar'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ElevatedButton(
        onPressed: _busy ? null : _save,
        child: _busy
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Simpan'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
}

class AdminCategoriesPage extends StatefulWidget {
  const AdminCategoriesPage({super.key});

  @override
  State<AdminCategoriesPage> createState() => _AdminCategoriesPageState();
}

class _AdminCategoriesPageState extends State<AdminCategoriesPage> {
  late Future<List<Category>> _categories;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _categories = StoreService.categories();
  }

  Future<void> _edit([Category? category]) async {
    final name = TextEditingController(text: category?.name);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Tambah kategori' : 'Ubah kategori'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama kategori'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, name.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    name.dispose();
    if (result == null || result.isEmpty) return;
    try {
      if (category == null) {
        await StoreService.post('/categories', {'nama': result});
      } else {
        await StoreService.put('/categories/${category.id}', {'nama': result});
      }
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  Future<void> _delete(Category category) async {
    try {
      await StoreService.delete('/categories/${category.id}');
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola kategori')),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _edit(),
      backgroundColor: AppTheme.navy,
      foregroundColor: Colors.white,
      child: const Icon(Icons.add),
    ),
    body: FutureBuilder<List<Category>>(
      future: _categories,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada kategori.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final category = snapshot.data![index];
            return Card(
              child: ListTile(
                title: Text(category.name),
                leading: const Icon(Icons.category_outlined),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? _edit(category) : _delete(category),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  late Future<List<ApiRecord>> _orders;
  static const _statuses = [
    'pending',
    'processing',
    'shipped',
    'completed',
    'cancelled',
  ];
  static const _statusLabels = {
    'pending': 'Menunggu',
    'processing': 'Diproses',
    'shipped': 'Dikirim',
    'completed': 'Selesai',
    'cancelled': 'Dibatalkan',
  };

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _orders = StoreService.getList('/orders');
  }

  Future<void> _status(ApiRecord order) async {
    final current = order['status']?.toString() ?? 'pending';
    final value = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Pesanan #${order['id']}'),
        children: _statuses
            .map(
              (status) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, status),
                child: Row(
                  children: [
                    Icon(
                      status == current
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    const SizedBox(width: 10),
                    Text(_statusLabels[status]!),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (value == null) return;
    try {
      await StoreService.put('/orders/${order['id']}/status', {
        'status': value,
      });
      if (mounted) {
        setState(() => order['status'] = value);
        showMessage(context, 'Status pesanan berhasil diperbarui.');
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Kelola pesanan'),
      actions: [
        IconButton(
          tooltip: 'Muat ulang pesanan',
          onPressed: () => setState(_refresh),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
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
                title: Text('Pesanan #${order['id']}'),
                subtitle: Text(
                  '${rupiah(num.tryParse(order['total'].toString()) ?? 0)} · ${_statusLabels[order['status']?.toString()] ?? order['status'] ?? '-'}',
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _status(order),
              ),
            );
          },
        );
      },
    ),
  );
}

class AdminPaymentsPage extends StatefulWidget {
  const AdminPaymentsPage({super.key});

  @override
  State<AdminPaymentsPage> createState() => _AdminPaymentsPageState();
}

class _AdminPaymentsPageState extends State<AdminPaymentsPage> {
  late Future<List<ApiRecord>> _payments;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _payments = StoreService.getList('/payments');
  }

  Future<void> _setStatus(ApiRecord payment) async {
    const statusLabels = {
      'pending': 'Menunggu',
      'paid': 'Berhasil',
      'failed': 'Gagal',
    };
    final status = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['pending', 'paid', 'failed']
              .map(
                (value) => ListTile(
                  title: Text(statusLabels[value]!),
                  onTap: () => Navigator.pop(context, value),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (status == null) return;
    try {
      await StoreService.put('/payments/${payment['id']}', {'status': status});
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola pembayaran')),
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
                title: Text('Pembayaran #${payment['id']}'),
                subtitle: Text(
                  'Pesanan #${payment['order_id']} · ${rupiah(num.tryParse(payment['jumlah'].toString()) ?? 0)}',
                ),
                trailing: Text({
                  'pending': 'Menunggu',
                  'paid': 'Berhasil',
                  'failed': 'Gagal',
                }[payment['status']?.toString()] ?? '-'),
                onTap: () => _setStatus(payment),
              ),
            );
          },
        );
      },
    ),
  );
}

class AdminReviewsPage extends StatefulWidget {
  const AdminReviewsPage({super.key});

  @override
  State<AdminReviewsPage> createState() => _AdminReviewsPageState();
}

class _AdminReviewsPageState extends State<AdminReviewsPage> {
  late Future<List<ApiRecord>> _reviews;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<List<ApiRecord>> _loadReviews() async {
    final products = await StoreService.products();
    final results = await Future.wait(
      products.map((product) async {
        final reviews = await StoreService.getList(
          '/reviews/product/${product.id}',
        );
        return reviews
            .map((review) => {...review, '_product_name': product.name})
            .toList();
      }),
    );
    return results.expand((reviewList) => reviewList).toList();
  }

  void _refresh() {
    _reviews = _loadReviews();
  }

  Future<void> _delete(ApiRecord review) async {
    try {
      await StoreService.delete('/reviews/${review['id']}');
      if (mounted) setState(_refresh);
    } catch (error) {
      if (mounted) {
        showMessage(context, AuthService.errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola ulasan')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _reviews,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada ulasan.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final review = snapshot.data![index];
            return Card(
              child: ListTile(
                title: Text(review['nama']?.toString() ?? 'Pembeli'),
                subtitle: Text(
                  '${review['_product_name']}\n${review['komentar'] ?? 'Tanpa komentar'}',
                ),
                isThreeLine: true,
                leading: Text('★ ${review['rating'] ?? '-'}'),
                trailing: IconButton(
                  onPressed: () => _delete(review),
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

class AdminCustomersPage extends StatefulWidget {
  const AdminCustomersPage({super.key});

  @override
  State<AdminCustomersPage> createState() => _AdminCustomersPageState();
}

class _AdminCustomersPageState extends State<AdminCustomersPage> {
  late Future<List<ApiRecord>> _customers;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _customers = StoreService.getList('/admin/customers');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pelanggan')),
    body: FutureBuilder<List<ApiRecord>>(
      future: _customers,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        if (snapshot.data!.isEmpty) {
          return const EmptyView(message: 'Belum ada pelanggan.');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final customer = snapshot.data![index];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(customer['nama']?.toString() ?? ''),
                subtitle: Text(customer['email']?.toString() ?? ''),
              ),
            );
          },
        );
      },
    ),
  );
}

class AdminReportPage extends StatefulWidget {
  const AdminReportPage({super.key});

  @override
  State<AdminReportPage> createState() => _AdminReportPageState();
}

class _AdminReportPageState extends State<AdminReportPage> {
  late Future<ApiRecord> _report;
  static const _months = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _report = StoreService.getRecord('/reports/sales');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laporan penjualan')),
    body: FutureBuilder<ApiRecord>(
      future: _report,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final summary = asRecord(snapshot.data!['ringkasan']);
        final monthly = asRecordList(snapshot.data!['penjualanBulanan']);
        if (monthly.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _summary(summary),
              const SizedBox(height: 18),
              const EmptyView(message: 'Belum ada data penjualan bulanan.'),
            ],
          );
        }
        final chartData = monthly.reversed.toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _summary(summary),
            const SizedBox(height: 22),
            const SectionTitle('Penjualan per bulan'),
            const SizedBox(height: 14),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  gridData: const FlGridData(
                    show: true,
                    drawVerticalLine: false,
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= chartData.length) {
                            return const SizedBox.shrink();
                          }
                          final month =
                              int.tryParse(
                                chartData[index]['bulan'].toString(),
                              ) ??
                              0;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              month > 0 && month < _months.length
                                  ? _months[month]
                                  : '$month',
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(chartData.length, (index) {
                    final amount =
                        num.tryParse(
                          chartData[index]['penjualan'].toString(),
                        ) ??
                        0;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: amount.toDouble(),
                          width: 18,
                          color: AppTheme.orange,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('Rincian'),
            ...chartData.map((entry) {
              final month = int.tryParse(entry['bulan'].toString()) ?? 0;
              final label = month > 0 && month < _months.length
                  ? _months[month]
                  : '$month';
              return Card(
                child: ListTile(
                  title: Text('$label ${entry['tahun'] ?? ''}'),
                  subtitle: Text('${entry['jumlah_pesanan'] ?? 0} pesanan'),
                  trailing: Text(
                    rupiah(num.tryParse(entry['penjualan'].toString()) ?? 0),
                  ),
                ),
              );
            }),
          ],
        );
      },
    ),
  );

  Widget _summary(ApiRecord summary) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total penjualan selesai',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 6),
          Text(
            rupiah(num.tryParse(summary['total_penjualan'].toString()) ?? 0),
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text('${summary['total_pesanan'] ?? 0} pesanan selesai'),
        ],
      ),
    ),
  );
}
