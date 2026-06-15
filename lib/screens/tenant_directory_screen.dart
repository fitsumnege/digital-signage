import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TenantDirectoryScreen extends StatefulWidget {
  const TenantDirectoryScreen({super.key});

  @override
  State<TenantDirectoryScreen> createState() => _TenantDirectoryScreenState();
}

class _TenantDirectoryScreenState extends State<TenantDirectoryScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _tenants = [];

  // Controllers for the new tenant form
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchTenantsWithBranchCount();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    super.dispose();
  }

  // 📥 Fetch Tenants with complete type resilience
  Future<void> _fetchTenantsWithBranchCount() async {
    try {
      final data = await _supabase
          .from('tenants')
          .select('*, branches(id)')
          .order('created_at', ascending: false);

      setState(() {
        _tenants = (data ?? []) as List<dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Supabase Directory Fetch Error: $e');
      _showSnackBar('Error fetching directory: $e', Colors.red);
      setState(() => _isLoading = false);
    }
  }

  // ➕ Insert a new tenant safely
  Future<void> _onboardNewTenant() async {
    final companyName = _nameController.text.trim();
    final businessType = _typeController.text.trim();

    if (companyName.isEmpty) {
      _showSnackBar('Company name cannot be blank!', Colors.orange);
      return;
    }

    Navigator.pop(context);
    setState(() => _isLoading = true);

    try {
      await _supabase.from('tenants').insert({
        'company_name': companyName,
        'business_type': businessType.isEmpty
            ? 'General Business'
            : businessType,
      });

      _nameController.clear();
      _typeController.clear();

      _showSnackBar('New client registered successfully!', Colors.green);
      await _fetchTenantsWithBranchCount();
    } catch (e) {
      debugPrint('Supabase Insertion Error: $e');
      _showSnackBar('Failed to onboard tenant: $e', Colors.red);
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // 🏙️ Fixed Modal Layout with exact named parameters
  void _showOnboardModal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16161A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(
            color: Colors.white10,
          ), // ◄ Fixed named parameter 'side'
        ),
        title: const Text(
          'Onboard New Business Tenant',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              autofocus: true,
              decoration: _inputDecoration('Company Name (e.g., Awash Bank)'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _typeController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration(
                'Business Sector (e.g., Banking, Retail)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _nameController.clear();
              _typeController.clear();
              Navigator.pop(context);
            },
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: _onboardNewTenant,
            child: const Text(
              'Register Brand',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFF1A1A22),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.blueAccent, width: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F11),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blueAccent,
        onPressed: _showOnboardModal,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Onboard New Tenant',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.blueAccent),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tenant Network Directory',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Overview of active business clients, distribution scales, and account resource mappings.',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  _tenants.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.only(top: 80),
                            child: Text(
                              'No active tenants registered yet.\nClick the action button below to onboard your first client!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, height: 1.5),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _tenants.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            // Safely read the row object as a map map
                            final rawTenant = _tenants[index];
                            if (rawTenant == null || rawTenant is! Map) {
                              return const SizedBox.shrink();
                            }

                            final tenant = Map<String, dynamic>.from(rawTenant);

                            // 🛡️ Safe extraction of text fields to prevent TypeErrors
                            final String companyName =
                                (tenant['company_name'] ?? 'Unknown Company')
                                    .toString();
                            final String businessType =
                                (tenant['business_type'] ?? 'General Tenant')
                                    .toString();

                            // 🛡️ Bulletproof parsing of nested branches list
                            int branchCount = 0;
                            if (tenant['branches'] != null &&
                                tenant['branches'] is List) {
                              branchCount = (tenant['branches'] as List).length;
                            }

                            return Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16161A),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.blueAccent
                                        .withOpacity(0.1),
                                    radius: 28,
                                    child: const Icon(
                                      Icons.business,
                                      color: Colors.blueAccent,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          companyName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Sector: $businessType',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1A1A22),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white10),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.tv_rounded,
                                          color: Colors.grey,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '$branchCount Active ${branchCount == 1 ? "Branch" : "Branches"}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }
}
