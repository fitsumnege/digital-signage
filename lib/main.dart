import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'package:tv_player/screens/dashboard_screen.dart';
import 'package:tv_player/screens/auth_gate.dart';
import 'package:tv_player/screens/auth_screen.dart';

import 'widgets/ticker_tape.dart';
import 'widgets/menu_panel.dart';
import 'widgets/ad_zone.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://gqjwjytxvmcucvmmuyhb.supabase.co',
    anonKey: 'sb_publishable_uVFPQmMTXPClOn_zZPCS7w_UZpsC3EF',
  );

  runApp(const TVApp());
}

class ProductModel {
  final String id;
  final String title;
  final String price;
  final String availabilityTag;

  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.availabilityTag,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Unnamed Item',
      price: map['price']?.toString() ?? 'Price Pending',
      availabilityTag: map['availability_tag']?.toString() ?? 'all',
    );
  }
}

class PromotionModel {
  final String id;
  final String title;
  final String imageUrl;
  final String availabilityTag;

  const PromotionModel({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.availabilityTag,
  });

  factory PromotionModel.fromMap(Map<String, dynamic> map) {
    return PromotionModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Untitled Promo',
      imageUrl: map['image_url']?.toString() ?? '',
      availabilityTag: map['availability_tag']?.toString() ?? 'all',
    );
  }
}

class TVApp extends StatelessWidget {
  const TVApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SOLVEX HUB',
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFFFFC107), // Amber
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: Color(0xFFFFC107)),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey[900],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFFFC107)),
          ),
        ),
      ),
      initialRoute: '/dashboard',
      routes: {
        '/': (context) => const AuthGate(),
        '/auth': (context) => AuthScreen(),
        '/player': (context) => const SmartSignageScreen(),
        '/dashboard': (context) => const DashboardScreen(),
      },
    );
  }
}

class SmartSignageScreen extends StatefulWidget {
  const SmartSignageScreen({super.key});
  @override
  State<SmartSignageScreen> createState() => _SmartSignageScreenState();
}

class _SmartSignageScreenState extends State<SmartSignageScreen> {
  final _supabase = Supabase.instance.client;
  int _currentPage = 0;
  final int _itemsPerPage = 3;
  Timer? _pageTimer;
  Timer? _clockSyncTimer;
  StreamSubscription? _deviceActivationListener;
  String? _lastLoggedCampaignId; // Prevents duplicate logging

  List<ProductModel> _currentCloudProducts = [];
  List<PromotionModel> _currentCloudPromos = [];

  String _myDeviceFingerprint = "LOADING_IDENTITY";
  String _pairingPinCode = "------";
  bool _isDeviceApproved = false;
  bool _checkingHardware = true;
  String _currentMenuTimeSlot = "regular";

  @override
  void initState() {
    super.initState();
    _updateActiveTimeSlot();
    _initializeHardwareVerification();

    // Time-Aware Campaign Listener
    _globalCampaignListener = _supabase
        .from('global_campaigns')
        .stream(primaryKey: ['id'])
        .eq('is_active', true)
        .listen((snapshot) {
          final now = DateTime.now().toUtc();
          final activeCampaign = snapshot.firstWhere((c) {
            final start = DateTime.parse(c['start_time']).toUtc();
            final end = c['expiry_date'] != null
                ? DateTime.parse(c['expiry_date']).toUtc()
                : null;
            return now.isAfter(start) && (end == null || now.isBefore(end));
          }, orElse: () => {});

          if (mounted)
            setState(
              () => _activeGlobalCampaign = activeCampaign.isNotEmpty
                  ? activeCampaign
                  : null,
            );
        });

    _pageTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted || _currentCloudProducts.isEmpty) return;
      setState(() {
        int totalProducts = _currentCloudProducts.length;
        int totalPages = (totalProducts / _itemsPerPage).ceil();
        _currentPage = (_currentPage + 1) % totalPages;
      });
    });

    Future<void> _logAdImpression(String campaignId) async {
      try {
        await _supabase.from('ad_analytics').insert({
          'campaign_id': campaignId,
          'device_id': _myDeviceFingerprint,
          'timestamp': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint("Failed to log impression: $e");
      }
    }

    _clockSyncTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _updateActiveTimeSlot();
    });
  }

  void _updateActiveTimeSlot() {
    final int currentHour = DateTime.now().hour;
    String determinedSlot = (currentHour >= 6 && currentHour < 12)
        ? "breakfast"
        : "regular";
    if (_currentMenuTimeSlot != determinedSlot) {
      setState(() {
        _currentMenuTimeSlot = determinedSlot;
        _currentPage = 0;
      });
    }
  }

  Future<void> _initializeHardwareVerification() async {
    String fingerprint = "test_tv_01";
    try {
      if (!kIsWeb &&
          !Platform.isLinux &&
          !Platform.isWindows &&
          !Platform.isMacOS) {
        DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        if (androidInfo.isPhysicalDevice == true) {
          fingerprint =
              "${androidInfo.brand}_${androidInfo.model}_${androidInfo.id}";
        }
      }

      final deviceMatch = await _supabase
          .from('devices')
          .select()
          .eq('device_id', fingerprint)
          .maybeSingle();
      if (deviceMatch != null && deviceMatch['is_active'] == true) {
        if (mounted) {
          setState(() {
            _myDeviceFingerprint = fingerprint;
            _checkingHardware = false;
            _isDeviceApproved = true;
          });
        }
        return;
      }

      final existingPinRow = await _supabase
          .from('setup_pins')
          .select()
          .eq('device_id', fingerprint)
          .maybeSingle();
      String activePin = existingPinRow != null
          ? existingPinRow['pin_code'].toString()
          : (100000 + Random().nextInt(900000)).toString();

      if (existingPinRow == null) {
        await _supabase.from('setup_pins').insert({
          'device_id': fingerprint,
          'pin_code': activePin,
        });
      }

      if (mounted) {
        setState(() {
          _myDeviceFingerprint = fingerprint;
          _pairingPinCode = activePin;
          _checkingHardware = false;
          _isDeviceApproved = false;
        });
      }

      _deviceActivationListener = _supabase
          .from('devices')
          .stream(primaryKey: ['id'])
          .eq('device_id', fingerprint)
          .listen((snapshot) {
            if (snapshot.isNotEmpty && snapshot.first['is_active'] == true) {
              _deviceActivationListener?.cancel();
              if (mounted) setState(() => _isDeviceApproved = true);
            }
          });
    } catch (e) {
      if (mounted) setState(() => _checkingHardware = false);
    }
  }

  @override
  void dispose() {
    _pageTimer?.cancel();
    _clockSyncTimer?.cancel();
    _deviceActivationListener?.cancel();
    super.dispose();
  }

  List<ProductModel> _getCurrentPageProducts() {
    int startIndex = _currentPage * _itemsPerPage;
    int endIndex = (startIndex + _itemsPerPage > _currentCloudProducts.length)
        ? _currentCloudProducts.length
        : startIndex + _itemsPerPage;
    return (startIndex >= _currentCloudProducts.length)
        ? _currentCloudProducts
        : _currentCloudProducts.sublist(startIndex, endIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingHardware)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    // OVERRIDE: Broadcast Logic with Proof-of-Play Logging
    if (_activeGlobalCampaign != null) {
      final String imageUrl = _activeGlobalCampaign!['media_url'];

      // Log impression exactly once
      if (_activeGlobalCampaign != null) {
      final String imageUrl = _activeGlobalCampaign!['media_url'];
      final String campaignId = _activeGlobalCampaign!['id'].toString();

      if (_lastLoggedCampaignId != campaignId) {
        _logAdImpression(campaignId);
        _lastLoggedCampaignId = campaignId;
      }

      return Scaffold(
        body: FutureBuilder<String>(
          future: MediaCacheManager.getOrDownload(imageUrl),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            return Center(child: Image.file(File(snapshot.data!), fit: BoxFit.contain));
          },
        ),
      );
    } else {
      _lastLoggedCampaignId = null;
    }

    if (!_isDeviceApproved) {
      String formattedPin =
          "${_pairingPinCode.substring(0, 3)} - ${_pairingPinCode.substring(3, 6)}";
      return Scaffold(
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(40.0),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_to_queue,
                  size: 70,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(height: 24),
                const Text(
                  "LINK NEW DISPLAY NODE",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  formattedPin,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: StreamBuilder<List<Map<String, dynamic>>>(
        // RECOMMENDED FIX: Removed invalid .or() builder restriction. We stream the table modifications raw.
        stream: _supabase.from('products').stream(primaryKey: ['id']),
        builder: (context, productSnapshot) {
          return StreamBuilder<List<Map<String, dynamic>>>(
            // RECOMMENDED FIX: Removed invalid .or() builder restriction. We stream the table modifications raw.
            stream: _supabase.from('promotions').stream(primaryKey: ['id']),
            builder: (context, promoSnapshot) {
              if (!productSnapshot.hasData || !promoSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              // Filter products dynamically in memory on the client side
              _currentCloudProducts = productSnapshot.data!
                  .where((row) {
                    final targetId = row['device_id']?.toString();
                    return targetId == _myDeviceFingerprint ||
                        targetId == 'global';
                  })
                  .map((row) => ProductModel.fromMap(row))
                  .where(
                    (p) =>
                        p.availabilityTag == 'all' ||
                        p.availabilityTag == _currentMenuTimeSlot,
                  )
                  .toList();

              // Filter promotions dynamically in memory on the client side
              _currentCloudPromos = promoSnapshot.data!
                  .where((row) {
                    final targetId = row['device_id']?.toString();
                    return targetId == _myDeviceFingerprint ||
                        targetId == 'global';
                  })
                  .map((row) => PromotionModel.fromMap(row))
                  .where(
                    (p) =>
                        p.availabilityTag == 'all' ||
                        p.availabilityTag == _currentMenuTimeSlot,
                  )
                  .toList();

              return Column(
                children: [
                  Expanded(
                    flex: 9,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 7,
                          child: _currentCloudPromos.isEmpty
                              ? Container()
                              : AdZone(
                                  adImageUrls: _currentCloudPromos
                                      .map((p) => p.imageUrl)
                                      .toList(),
                                ),
                        ),
                        Expanded(
                          flex: 3,
                          child: MenuPanel(
                            visibleProducts: _getCurrentPageProducts(),
                            currentPage: _currentPage,
                            totalProductsCount: _currentCloudProducts.length,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: TickerTape(
                      message:
                          ' 🔒 Secure Node Active. Schedule Mode: [${_currentMenuTimeSlot.toUpperCase()}] running dynamically. ',
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
