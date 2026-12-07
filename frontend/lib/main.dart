import 'package:flutter/material.dart';

import 'config/app_theme.dart';
import 'models/app_user.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth_screen.dart';
import 'screens/buyer/buyer_shell.dart';
import 'services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ToyDistrictApp());
}

class ToyDistrictApp extends StatefulWidget {
  const ToyDistrictApp({super.key});

  @override
  State<ToyDistrictApp> createState() => _ToyDistrictAppState();
}

class _ToyDistrictAppState extends State<ToyDistrictApp> {
  AppUser? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final user = await AuthService.restoreSession();
    if (!mounted) return;
    setState(() {
      _user = user;
      _loading = false;
    });
  }

  void _onAuthenticated(AppUser user) {
    setState(() => _user = user);
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (mounted) setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ToyDistrict',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: _loading
          ? const _LoadingScreen()
          : _user == null
          ? AuthScreen(onAuthenticated: _onAuthenticated)
          : _user!.role == 'admin'
          ? AdminShell(user: _user!, onLogout: _logout)
          : BuyerShell(user: _user!, onLogout: _logout),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
