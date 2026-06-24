import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tv_player/screens/super_admin_dashboard.dart';
import 'package:tv_player/screens/tenant_dashboard.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _checkRoleAndRoute();
  }

  Future<void> _checkRoleAndRoute() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      // 🧠 Wrap the navigation in a post-frame callback to break the lock
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/login');
      });
      return;
    }

    try {
      final profile = await _supabase
          .from('user_profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        setState(() {
          _userRole = 'tenant_client';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _userRole = profile['role'];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading role metadata: $e');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/login');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Direct traffic smoothly at startup based on database reality
    if (_userRole == 'super_admin') {
      return const SuperAdminDashboardScreen();
    } else {
      return const TenantDashboard();
    }
  }
}
