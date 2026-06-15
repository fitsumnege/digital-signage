import 'package:flutter/material.dart';

class TenantDashboard extends StatelessWidget {
  const TenantDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Client Manager Console')),
      body: const Center(
        child: Text(
          'Welcome! You are securely sandboxed inside your tenant workspace.',
        ),
      ),
    );
  }
}
