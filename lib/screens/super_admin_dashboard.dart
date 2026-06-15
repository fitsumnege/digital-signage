import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;

  bool _isLoading = true;
  List<Map<String, dynamic>> _filteredDevices = [];
  List<Map<String, dynamic>> _activeSetupPins = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initialSystemBootSync();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initialSystemBootSync() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    await _syncGlobalDeviceMetrics();
    if (mounted) setState(() => _isLoading = false);
  }

  // Updated to be RLS compliant
  Future<void> _syncGlobalDeviceMetrics() async {
    try {
      final devicesData = await _supabase
          .from('devices')
          .select(
            'device_id, display_name, is_active, last_heartbeat, app_version, tenant_id, tenant_profiles(merchant_name)',
          );

      final pinsData = await _supabase
          .from('setup_pins')
          .select('pin_code, device_id, created_at');

      if (mounted) {
        setState(() {
          _filteredDevices = List<Map<String, dynamic>>.from(devicesData);
          _activeSetupPins = List<Map<String, dynamic>>.from(pinsData);
        });
      }
    } catch (e) {
      debugPrint("Sync failure: $e");
    }
  }

  String _calculateDeviceStatus(String? heartbeatTimestamp) {
    if (heartbeatTimestamp == null) return "NEVER_CONNECTED";
    final variance = DateTime.now().toUtc().difference(
      DateTime.parse(heartbeatTimestamp),
    );
    return variance.inMinutes > 3 ? "OFFLINE" : "ONLINE";
  }

  Future<void> _forceDisconnectDevice(String deviceId) async {
    await _supabase
        .from('devices')
        .update({'tenant_id': null, 'is_active': false})
        .eq('device_id', deviceId);
    _syncGlobalDeviceMetrics();
  }

  Future<void> _showBroadcastDialog() async {
    final TextEditingController urlController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "Broadcast Image URL",
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: urlController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            filled: true,
            fillColor: Colors.black,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              await _supabase
                  .from('global_campaigns')
                  .update({'is_active': false})
                  .eq('is_active', true);
              await _supabase.from('global_campaigns').insert({
                'campaign_name': 'Manual Override',
                'media_url': urlController.text,
                'is_active': true,
                'start_time': DateTime.now().toIso8601String(),
                'expiry_date': DateTime.now()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
              });
              Navigator.pop(ctx);
            },
            child: const Text("GO LIVE"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        title: const Text(
          "👑 SYSTEM OVERLORD",
          style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: Colors.amber,
          tabs: const [
            Tab(icon: Icon(Icons.dns), text: "Fleet"),
            Tab(icon: Icon(Icons.vpn_key), text: "Pairing"),
            Tab(icon: Icon(Icons.broadcast_on_personal), text: "Broadcast"),
            Tab(icon: Icon(Icons.analytics), text: "Analytics"),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTelemetryPanel(),
                _buildPairingMonitorPanel(),
                _buildBroadcastPanel(),
                _buildAnalyticsPanel(),
              ],
            ),
    );
  }

  Widget _buildTelemetryPanel() => ListView.separated(
    itemCount: _filteredDevices.length,
    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
    itemBuilder: (context, idx) {
      final d = _filteredDevices[idx];
      return ListTile(
        leading: Icon(
          Icons.tv,
          color: _calculateDeviceStatus(d['last_heartbeat']) == "ONLINE"
              ? Colors.green
              : Colors.redAccent,
        ),
        title: Text(
          d['display_name'] ?? 'Unknown',
          style: const TextStyle(color: Colors.white),
        ),
        subtitle: Text(
          "Owner: ${d['tenant_profiles']?['merchant_name'] ?? 'UNASSIGNED'}",
        ),
        trailing: IconButton(
          icon: const Icon(Icons.power_settings_new, color: Colors.redAccent),
          onPressed: () => _forceDisconnectDevice(d['device_id']),
        ),
      );
    },
  );

  Widget _buildPairingMonitorPanel() => ListView.builder(
    itemCount: _activeSetupPins.length,
    itemBuilder: (context, idx) {
      final p = _activeSetupPins[idx];
      return Card(
        color: Colors.grey[850],
        child: ListTile(
          title: Text(
            "PIN: ${p['pin_code']}",
            style: const TextStyle(color: Colors.amber, fontSize: 20),
          ),
        ),
      );
    },
  );

  Widget _buildBroadcastPanel() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cast_connected, size: 80, color: Colors.amber),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _showBroadcastDialog,
          child: const Text("LAUNCH GLOBAL CAMPAIGN"),
        ),
      ],
    ),
  );

  // Analytics Panel: Fetching raw logs for now to ensure compatibility
  Widget _buildAnalyticsPanel() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _supabase
          .from('ad_analytics')
          .select('id, campaign_id, timestamp'),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          );
        return ListView.builder(
          itemCount: snapshot.data!.length,
          itemBuilder: (context, idx) {
            final log = snapshot.data![idx];
            return Card(
              color: Colors.grey[900],
              child: ListTile(
                leading: const Icon(Icons.visibility, color: Colors.amber),
                title: Text(
                  "Campaign: ${log['campaign_id']}",
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  "Logged at: ${log['timestamp']}",
                  style: const TextStyle(color: Colors.white54),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
