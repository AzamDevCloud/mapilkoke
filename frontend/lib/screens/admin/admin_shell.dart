import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../models/app_user.dart';
import '../../models/store_models.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../widgets/common_widgets.dart';
import 'admin_workflows.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.user, required this.onLogout});
  final AppUser user;
  final Future<void> Function() onLogout;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  late final _pages = [
    AdminDashboard(user: widget.user),
    const AdminProductsPage(),
    AdminProfilePage(user: widget.user, onLogout: widget.onLogout),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: _pages[_index]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.space_dashboard_outlined),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          label: 'Produk',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Profil',
        ),
      ],
    ),
  );
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key, required this.user});
  final AppUser user;

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<ApiRecord> _dashboard;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _dashboard = StoreService.getRecord('/admin/dashboard');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Dashboard'),
      actions: [
        IconButton(
          tooltip: 'Laporan',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminReportPage()),
          ),
          icon: const Icon(Icons.bar_chart),
        ),
      ],
    ),
    body: FutureBuilder<ApiRecord>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            message: AuthService.errorMessage(snapshot.error!),
            onRetry: () => setState(_refresh),
          );
        }
        if (!snapshot.hasData) return const LoadingView();
        final data = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'Selamat datang, ${widget.user.name}',
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ringkasan toko ToyDistrict',
              style: TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _MetricCard(
                  label: 'Total produk',
                  value: data['totalProduk'],
                  icon: Icons.toys_outlined,
                  color: AppTheme.orange,
                ),
                _MetricCard(
                  label: 'Pelanggan',
                  value: data['totalPelanggan'],
                  icon: Icons.people_outline,
                  color: Colors.blue,
                ),
                _MetricCard(
                  label: 'Pesanan',
                  value: data['totalPesanan'],
                  icon: Icons.receipt_long_outlined,
                  color: Colors.purple,
                ),
                _MetricCard(
                  label: 'Penjualan',
                  value: rupiah(
                    num.tryParse(data['totalPenjualan'].toString()) ?? 0,
                  ),
                  icon: Icons.payments_outlined,
                  color: Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionTitle('Kelola toko'),
            const SizedBox(height: 8),
            _AdminAction(
              icon: Icons.category_outlined,
              title: 'Kategori',
              subtitle: 'Tambah dan atur kategori produk',
              onTap: () => _open(const AdminCategoriesPage()),
            ),
            _AdminAction(
              icon: Icons.receipt_long_outlined,
              title: 'Pesanan',
              subtitle: 'Tinjau pesanan dan perbarui status',
              onTap: () => _open(const AdminOrdersPage()),
            ),
            _AdminAction(
              icon: Icons.payments_outlined,
              title: 'Pembayaran',
              subtitle: 'Periksa dan konfirmasi pembayaran',
              onTap: () => _open(const AdminPaymentsPage()),
            ),
            _AdminAction(
              icon: Icons.rate_review_outlined,
              title: 'Ulasan',
              subtitle: 'Tinjau ulasan produk',
              onTap: () => _open(const AdminReviewsPage()),
            ),
            _AdminAction(
              icon: Icons.bar_chart_outlined,
              title: 'Laporan penjualan',
              subtitle: 'Grafik dan ringkasan penjualan',
              onTap: () => _open(const AdminReportPage()),
            ),
            _AdminAction(
              icon: Icons.people_outline,
              title: 'Pelanggan',
              subtitle: 'Daftar pelanggan terdaftar',
              onTap: () => _open(const AdminCustomersPage()),
            ),
          ],
        );
      },
    ),
  );

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final dynamic value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          Text(
            '$value',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _AdminAction extends StatelessWidget {
  const _AdminAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppTheme.navy),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class AdminProfilePage extends StatelessWidget {
  const AdminProfilePage({
    super.key,
    required this.user,
    required this.onLogout,
  });
  final AppUser user;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil admin')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.navy,
              child: Icon(Icons.admin_panel_settings, color: Colors.white),
            ),
            title: Text(user.name),
            subtitle: Text(user.email),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar dari admin'),
        ),
      ],
    ),
  );
}
