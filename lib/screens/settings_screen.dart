import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  bool _isSaving = false;

  // Form Controllers
  final _refreshController = TextEditingController();
  final _safetyLoopController = TextEditingController();
  final _durationController = TextEditingController();
  final _maxSizeController = TextEditingController();
  final _startTimeController = TextEditingController();
  final _endTimeController = TextEditingController();

  DateTime? _lastCacheWipe;

  @override
  void initState() {
    super.initState();
    _fetchSystemSettings();
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _safetyLoopController.dispose();
    _durationController.dispose();
    _maxSizeController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  // 📥 Fetch settings from Supabase
  // 📥 Fetch settings from Supabase safely
  Future<void> _fetchSystemSettings() async {
    try {
      final data = await _supabase
          .from('system_settings')
          .select()
          .eq('id', 1)
          .single();

      setState(() {
        _refreshController.text = (data['refresh_interval_minutes'] ?? 5)
            .toString();
        _safetyLoopController.text = (data['safety_loop_percentage'] ?? 15)
            .toString();
        _durationController.text = (data['default_slot_duration_seconds'] ?? 10)
            .toString();
        _maxSizeController.text = (data['max_upload_size_mb'] ?? 5).toString();

        // 🛡️ Safe Time Parsing Check
        final rawStartTime = data['operating_start_time'] as String?;
        final rawEndTime = data['operating_end_time'] as String?;

        _startTimeController.text =
            rawStartTime != null && rawStartTime.length >= 5
            ? rawStartTime.substring(0, 5)
            : "08:00";

        _endTimeController.text = rawEndTime != null && rawEndTime.length >= 5
            ? rawEndTime.substring(0, 5)
            : "22:00";

        if (data['cache_wipe_signal'] != null) {
          _lastCacheWipe = DateTime.parse(data['cache_wipe_signal']);
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading settings detail: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading settings: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  // 💾 Save configurations
  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      await _supabase
          .from('system_settings')
          .update({
            'refresh_interval_minutes': int.parse(_refreshController.text),
            'safety_loop_percentage': int.parse(_safetyLoopController.text),
            'default_slot_duration_seconds': int.parse(
              _durationController.text,
            ),
            'max_upload_size_mb': int.parse(_maxSizeController.text),
            'operating_start_time': "${_startTimeController.text}:00",
            'operating_end_time': "${_endTimeController.text}:00",
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', 1);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuration updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // ⚡ Broadcast cache wipe signal
  Future<void> _triggerCacheWipe() async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16161A),
        title: const Text(
          'Broadcast Cache Wipe?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will force every active TV player node in the field to instantly delete its local image storage and re-download fresh assets from Supabase.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Wipe All Nodes'),
          ),
        ],
      ),
    );

    if (confirmation != true) return;

    try {
      final nowUtc = DateTime.now().toUtc();
      await _supabase
          .from('system_settings')
          .update({'cache_wipe_signal': nowUtc.toIso8601String()})
          .eq('id', 1);

      setState(() => _lastCacheWipe = nowUtc);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cache wipe signal broadcasted!'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to broadcast signal: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Helper to pick operating hours
  Future<void> _selectTime(TextEditingController controller) async {
    final initialTime = TimeOfDay(
      hour: int.parse(controller.text.split(':')[0]),
      minute: int.parse(controller.text.split(':')[1]),
    );

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (pickedTime != null) {
      setState(() {
        final hours = pickedTime.hour.toString().padLeft(2, '0');
        final minutes = pickedTime.minute.toString().padLeft(2, '0');
        controller.text = "$hours:$minutes";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.blue));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F11),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Global Network Settings',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Text(
              'Configure baseline operations, performance bounds, and power scheduling for physical TV nodes.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 32),

            // Core Configurations Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hardware Synchronization & Bounds',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 24),

                  // Setting 1: Refresh Interval
                  _buildSettingRow(
                    title: 'Content Sync Interval',
                    subtitle:
                        'How often (in minutes) TV nodes check for new or updated campaigns.',
                    width: 110,
                    child: TextField(
                      controller: _refreshController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration(suffix: 'min'),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Setting 2: Safety Loop Allocation
                  _buildSettingRow(
                    title: 'House/Safety Ad Allocation',
                    subtitle:
                        'Fallback loop space reserved for internal content when ad space isn\'t booked.',
                    width: 110,
                    child: TextField(
                      controller: _safetyLoopController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration(suffix: '%'),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Setting 3: Default Slot Duration
                  _buildSettingRow(
                    title: 'Default Creative Duration',
                    subtitle:
                        'Screen runtime given to static graphics if an explicit timeline isn\'t assigned.',
                    width: 110,
                    child: TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration(suffix: 'sec'),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Setting 4: Max Payload Capacity
                  _buildSettingRow(
                    title: 'Max Creative Upload Limit',
                    subtitle:
                        'The safety ceiling for asset files to preserve network bandwidth.',
                    width: 110,
                    child: TextField(
                      controller: _maxSizeController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration(suffix: 'MB'),
                    ),
                  ),

                  const SizedBox(height: 32),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _isSaving ? null : _saveSettings,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Save Network Configurations',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Power Management Scheduling Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Network Power Management & Operating Hours',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'Determines when physical nodes enter an eco-friendly standby/sleep mode.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const Divider(color: Colors.white10, height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectTime(_startTimeController),
                          child: AbsorbPointer(
                            child: TextField(
                              controller: _startTimeController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Wake Time (Start)',
                                labelStyle: const TextStyle(color: Colors.grey),
                                prefixIcon: const Icon(
                                  Icons.wb_sunny_outlined,
                                  color: Colors.amber,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF1A1A22),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _selectTime(_endTimeController),
                          child: AbsorbPointer(
                            child: TextField(
                              controller: _endTimeController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Sleep Time (End)',
                                labelStyle: const TextStyle(color: Colors.grey),
                                prefixIcon: const Icon(
                                  Icons.nightlight_round_outlined,
                                  color: Colors.indigoAccent,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF1A1A22),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Emergency Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF16161A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Emergency Broadcast Signals',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.redAccent,
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Force Global Cache Purge',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Text(
                              'Instantly clears cached image files on all remote hardware nodes. Use this if media files are corrupted or urgent hotfixes are deployed.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _lastCacheWipe != null
                                  ? 'Last Signal Sent: ${_lastCacheWipe!.toLocal().toString().split('.')[0]}'
                                  : 'Last Signal Sent: Never',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C1A1D),
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(
                            color: Colors.redAccent,
                            width: 1,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _triggerCacheWipe,
                        icon: const Icon(Icons.cached, size: 18),
                        label: const Text('Trigger Cache Wipe'),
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
  }

  // Clean layout helper for configuration rows
  Widget _buildSettingRow({
    required String title,
    required String subtitle,
    required double width,
    required Widget child,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        SizedBox(width: width, child: child),
      ],
    );
  }

  // Unified text field theme decoration
  InputDecoration _inputDecoration({required String suffix}) {
    return InputDecoration(
      suffixText: suffix,
      suffixStyle: const TextStyle(color: Colors.grey),
      filled: true,
      fillColor: const Color(0xFF1A1A22),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    );
  }
}
