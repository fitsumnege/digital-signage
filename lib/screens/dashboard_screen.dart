import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
//import '../repositories/product_repository.dart';//

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;

  // Keeping this initialized to prevent breaking anything else structurally reliant on it
  // late final ProductRepository _repo;

  StreamSubscription<AuthState>? _authSubscription;
  late TabController _tabController;

  // State Management Fields
  bool _isLoading = true;
  bool _isSaving = false;

  // Dynamic Device Registries
  List<Map<String, dynamic>> _myConnectedDevices = [];
  String? _selectedTargetDeviceId;

  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _promotions = [];

  // ==========================================
  // 🚨 TICKER CONFIGURATION STATE FIELDS
  // ==========================================
  final _tickerController = TextEditingController();
  bool _isTickerSaving = false;

  @override
  void initState() {
    super.initState();
    // _repo = ProductRepository(_supabase);
    _tabController = TabController(length: 2, vsync: this);

    _loadDeviceInventory();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _tabController.dispose();
    _tickerController.dispose(); // Clean layout memory tree footprints
    super.dispose();
  }

  // 1. FETCH ALL PAIRED SCREENS AND INJECT THE GLOBAL CHANNEL AT THE TOP
  Future<void> _loadDeviceInventory() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final devicesData = await _supabase
          .from('devices')
          .select()
          .eq('is_active', true);

      if (mounted) {
        setState(() {
          // Permanently seed Global Broadcast as option [0]
          _myConnectedDevices = [
            {
              'device_id': 'global',
              'display_name': '🌍 Global Broadcast (All Screens)',
            },
            ...List<Map<String, dynamic>>.from(devicesData),
          ];

          // Default to Global target mapping on dashboard start if nothing is selected yet
          _selectedTargetDeviceId ??= 'global';

          // Fallback verify context if previous device was deleted or became inactive
          bool exists = _myConnectedDevices.any(
            (d) => d['device_id']?.toString() == _selectedTargetDeviceId,
          );
          if (!exists) {
            _selectedTargetDeviceId = 'global';
          }
        });

        // Load content for our selected active profile
        _syncDashboardContent();
      }
    } catch (e) {
      debugPrint("Device network inventory allocation runtime exception: $e");
      if (mounted) {
        setState(() {
          _myConnectedDevices = [
            {
              'device_id': 'global',
              'display_name': '🌍 Global Broadcast (All Screens)',
            },
          ];
          _selectedTargetDeviceId = 'global';
        });
        _syncDashboardContent();
      }
    }
  }

  // 2. RE-SYNC DASHBOARD VISUAL GRID BASED ON CHOSEN TARGET DEVICE ID
  Future<void> _syncDashboardContent() async {
    if (_selectedTargetDeviceId == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      // Direct Query targeting products table
      final productsData = await _supabase
          .from('products')
          .select()
          .eq('device_id', _selectedTargetDeviceId!);

      // Direct Query targeting promotions table
      final promotionsData = await _supabase
          .from('promotions')
          .select()
          .eq('device_id', _selectedTargetDeviceId!);

      if (mounted) {
        setState(() {
          _products = List<Map<String, dynamic>>.from(productsData);
          _promotions = List<Map<String, dynamic>>.from(promotionsData);
          _isLoading = false;
        });
      }

      // Sync the live running ticker concurrently
      _loadCurrentTicker();
    } catch (e) {
      debugPrint("Dashboard data segment sync exception: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ==========================================
  // 🚨 TICKER RUNTIME STORAGE HANDLERS
  // ==========================================
  Future<void> _loadCurrentTicker() async {
    if (_selectedTargetDeviceId == null) return;
    try {
      final data = await _supabase
          .from('tickers')
          .select('ticker_text')
          .eq('device_id', _selectedTargetDeviceId!)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _tickerController.text = data?['ticker_text'] ?? '';
        });
      }
    } catch (e) {
      debugPrint("Failed to fetch running ticker line: $e");
    }
  }

  Future<void> _updateTickerBroadcast() async {
    if (_selectedTargetDeviceId == null) return;
    if (_tickerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ticker string content cannot be empty.")),
      );
      return;
    }

    setState(() => _isTickerSaving = true);

    try {
      await _supabase.from('tickers').upsert({
        'device_id': _selectedTargetDeviceId!,
        'ticker_text': _tickerController.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'device_id');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text(
              "Multi-ticker array pushed live to display nodes successfully!",
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("Ticker update error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text("Supabase Ticker Rejection: $e"),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTickerSaving = false);
    }
  }

  // ==========================================
  // DEVICE PAIRING FLOW WIDGET INTERFACE
  // ==========================================
  void _showPairingDialog() {
    final pinController = TextEditingController();
    final nameController = TextEditingController();
    bool isPairingProcessing = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text(
            "Link New TV Screen",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Enter the 6-digit pairing code displayed on your TV screen to attach it to this management system.",
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: "6-Digit Pairing PIN",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: "123456",
                    hintStyle: TextStyle(color: Colors.white24),
                    counterText: "",
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white30),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.amber),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: "Screen Name / Location",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: "e.g., Bole Branch - Main Menu",
                    hintStyle: TextStyle(color: Colors.white24),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white30),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.amber),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isPairingProcessing
                  ? null
                  : () => Navigator.pop(context),
              child: const Text(
                "Cancel",
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
              onPressed: isPairingProcessing
                  ? null
                  : () async {
                      final typedPin = pinController.text.trim();
                      final customName = nameController.text.trim();

                      if (typedPin.length != 6 || customName.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Please fill out both fields properly.",
                            ),
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isPairingProcessing = true);

                      try {
                        final pinMatch = await _supabase
                            .from('setup_pins')
                            .select()
                            .eq('pin_code', typedPin)
                            .maybeSingle();

                        if (pinMatch == null) {
                          throw Exception(
                            "Invalid pairing code. Please check your TV screen.",
                          );
                        }

                        final String targetedHardwareFingerprint =
                            pinMatch['device_id'].toString();

                        await _supabase.from('devices').upsert({
                          'device_id': targetedHardwareFingerprint,
                          'display_name': customName,
                          'is_active': true,
                        });

                        await _supabase
                            .from('setup_pins')
                            .delete()
                            .eq('pin_code', typedPin);

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Successfully linked: $customName!",
                              ),
                            ),
                          );
                          _loadDeviceInventory();
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                e.toString().replaceAll("Exception: ", ""),
                              ),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) {
                          setDialogState(() => isPairingProcessing = false);
                        }
                      }
                    },
              child: isPairingProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Text(
                      "Link Screen",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // PRODUCT MANAGEMENT DIALOG INTERFACE
  // ==========================================
  void _showProductDialog({Map<String, dynamic>? item}) {
    final isEditing = item != null;
    final titleController = TextEditingController(text: item?['title'] ?? '');
    final priceController = TextEditingController(text: item?['price'] ?? '');
    String selectedTag = item?['availability_tag'] ?? 'all';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            isEditing ? "Modify Menu Item" : "Deploy Menu Item",
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: "Display Title (e.g. Avocado Juice)",
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceController,
                decoration: const InputDecoration(
                  labelText: "Price Metric (e.g. 120 ETB)",
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedTag,
                dropdownColor: Colors.grey[850],
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Schedule Validity Slot",
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('All Day Availability'),
                  ),
                  DropdownMenuItem(
                    value: 'breakfast',
                    child: Text('Breakfast Hours (6AM - 12PM)'),
                  ),
                  DropdownMenuItem(
                    value: 'regular',
                    child: Text('Regular Hours (Afternoon/Night)'),
                  ),
                ],
                onChanged: (val) => setDialogState(() => selectedTag = val!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (titleController.text.trim().isEmpty ||
                          priceController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("All fields are mandatory fields."),
                          ),
                        );
                        return;
                      }
                      setDialogState(() => _isSaving = true);

                      try {
                        if (isEditing) {
                          await _supabase
                              .from('products')
                              .update({
                                'title': titleController.text.trim(),
                                'price': priceController.text.trim(),
                                'availability_tag': selectedTag,
                              })
                              .eq('id', item['id'].toString());
                        } else {
                          await _supabase.from('products').insert({
                            'title': titleController.text.trim(),
                            'price': priceController.text.trim(),
                            'availability_tag': selectedTag,
                            'device_id': _selectedTargetDeviceId!,
                          });
                        }

                        _syncDashboardContent();
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                        debugPrint(
                          "Error execution on product interaction: $e",
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.redAccent,
                              content: Text("Product Save Failure: $e"),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setDialogState(() => _isSaving = false);
                      }
                    },
              child: Text(isEditing ? "Update" : "Broadcast"),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // AD CAMPAIGN INTERACTIVE DIALOG INTERFACE
  // ==========================================
  void _showPromoDialog() {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    String selectedTag = 'all';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text(
            "Inject Campaign Banner Ad",
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: "Internal Campaign Name",
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: "Ad Graphic Asset URL",
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedTag,
                dropdownColor: Colors.grey[850],
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Display Schedule Slot",
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('Always Looping')),
                  DropdownMenuItem(
                    value: 'breakfast',
                    child: Text('Loop During Breakfast'),
                  ),
                  DropdownMenuItem(
                    value: 'regular',
                    child: Text('Loop During Regular Scale'),
                  ),
                ],
                onChanged: (val) => setDialogState(() => selectedTag = val!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (titleController.text.trim().isEmpty ||
                          urlController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Campaign definitions cannot be missing.",
                            ),
                          ),
                        );
                        return;
                      }
                      setDialogState(() => _isSaving = true);

                      try {
                        await _supabase.from('promotions').insert({
                          'title': titleController.text.trim(),
                          'image_url': urlController.text.trim(),
                          'availability_tag': selectedTag,
                          'device_id': _selectedTargetDeviceId!,
                        });

                        _syncDashboardContent();
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                        debugPrint("Error processing campaign insert: $e");
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.redAccent,
                              content: Text("Campaign Save Failure: $e"),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setDialogState(() => _isSaving = false);
                      }
                    },
              child: const Text("Push Live"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        title: _myConnectedDevices.isEmpty
            ? const Text(
                "Loading Node Directories...",
                style: TextStyle(fontSize: 14),
              )
            : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedTargetDeviceId,
                  dropdownColor: Colors.grey[900],
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  items: _myConnectedDevices.map((device) {
                    final String idString =
                        device['device_id']?.toString() ?? 'unknown';
                    final String nameString =
                        device['display_name']?.toString() ?? idString;
                    return DropdownMenuItem<String>(
                      value: idString,
                      child: Text(
                        idString == 'global' ? nameString : "🖥️ $nameString",
                      ),
                    );
                  }).toList(),
                  onChanged: (newDeviceId) {
                    if (newDeviceId != null) {
                      setState(() => _selectedTargetDeviceId = newDeviceId);
                      _syncDashboardContent();
                    }
                  },
                ),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_to_queue, color: Colors.amber),
            tooltip: "Pair New TV Screen",
            onPressed: () => _showPairingDialog(),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: Colors.amber,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(
              icon: Icon(Icons.restaurant_menu),
              text: "Menu Board Management",
            ),
            Tab(
              icon: Icon(Icons.featured_video_sharp),
              text: "Campaign Ad Zone",
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.amber,
        onPressed: () => _tabController.index == 0
            ? _showProductDialog()
            : _showPromoDialog(),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : TabBarView(
              controller: _tabController,
              children: [
                // PANEL 1: MENU RECTIFIER GRID VIEW
                _products.isEmpty
                    ? const Center(
                        child: Text(
                          "No live products running on this screen node.",
                          style: TextStyle(color: Colors.white30),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _products.length,
                        separatorBuilder: (_, __) =>
                            const Divider(color: Colors.white10),
                        itemBuilder: (context, idx) {
                          final p = _products[idx];
                          return p['id'] == null
                              ? const SizedBox.shrink()
                              : ListTile(
                                  title: Text(
                                    p['title'] ?? 'Unnamed',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    "Availability Slot: [${p['availability_tag'].toString().toUpperCase()}]",
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        p['price'] ?? '',
                                        style: const TextStyle(
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Colors.blue,
                                        ),
                                        onPressed: () =>
                                            _showProductDialog(item: p),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.redAccent,
                                        ),
                                        onPressed: () async {
                                          await _supabase
                                              .from('products')
                                              .delete()
                                              .eq('id', p['id'].toString());
                                          _syncDashboardContent();
                                        },
                                      ),
                                    ],
                                  ),
                                );
                        },
                      ),

                // PANEL 2: AD CAMPAIGNS & TICKER VIEW
                SingleChildScrollView(
                  child: Column(
                    children: [
                      // PERSISTENT MARQUEE TICKER PANEL CARD UI
                      Card(
                        color: Colors.grey[900],
                        margin: const EdgeInsets.all(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "🚨 Live Scrolling Ticker Message",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Pro tip: Separate multiple announcements using a pipe symbol ' | '. (e.g. Welcome to our Restaurant! | Today's special: 10% off Juices!)",
                                style: TextStyle(
                                  color: Colors.white30,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _tickerController,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText:
                                            "Enter updates separated by | ...",
                                        hintStyle: TextStyle(
                                          color: Colors.white30,
                                        ),
                                        enabledBorder: UnderlineInputBorder(
                                          borderSide: BorderSide(
                                            color: Colors.white24,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber,
                                      foregroundColor: Colors.black,
                                    ),
                                    onPressed: _isTickerSaving
                                        ? null
                                        : () => _updateTickerBroadcast(),
                                    child: _isTickerSaving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.black,
                                            ),
                                          )
                                        : const Text(
                                            "Broadcast",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // PROMOTIONAL LIST GRID MAPPING LAYER
                      _promotions.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40.0),
                              child: Center(
                                child: Text(
                                  "No promotional campaigns mapped to this node.",
                                  style: TextStyle(color: Colors.white30),
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: _promotions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(color: Colors.white10),
                              itemBuilder: (context, idx) {
                                final promo = _promotions[idx];
                                return ListTile(
                                  leading: const Icon(
                                    Icons.image,
                                    color: Colors.amber,
                                  ),
                                  title: Text(
                                    promo['title'] ?? 'Untitled Promo',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    "Slot: ${promo['availability_tag'].toString().toUpperCase()}",
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () async {
                                      await _supabase
                                          .from('promotions')
                                          .delete()
                                          .eq('id', promo['id'].toString());
                                      _syncDashboardContent();
                                    },
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
