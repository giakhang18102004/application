import 'dart:async';
import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../firebase_options.dart';
import '../models/device_state.dart';

class FirebaseService extends ChangeNotifier {
  final DatabaseReference _db = FirebaseDatabase.instance.ref('smart_home');
  final String? _configuredDatabaseUrl =
      DefaultFirebaseOptions.currentPlatform.databaseURL;
  static const String _fallbackDatabaseUrl =
      'https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app';
  Timer? _pollTimer;

  DeviceState _state = const DeviceState();
  bool _isLoading = true;

  DeviceState get state => _state;
  bool get isLoading => _isLoading;
  String get _databaseUrl {
    final value = _configuredDatabaseUrl;
    if (value == null || value.isEmpty) return _fallbackDatabaseUrl;
    return value;
  }

  FirebaseService() {
    _init();
  }

  bool get _useRestFallback {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  void _init() {
    if (_useRestFallback) {
      _startRestPolling();
    } else {
      _listenToRelays();
      _listenToSensors();
      _listenToStatus();
      _listenToOverheat();
    }

    Future.delayed(const Duration(seconds: 2), () {
      _isLoading = false;
      notifyListeners();
    });
  }

  void _startRestPolling() {
    _fetchStateFromRest();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _fetchStateFromRest();
    });
  }

  Future<void> _fetchStateFromRest() async {
    try {
      final uri = Uri.parse('$_databaseUrl/smart_home.json');
      final res = await http.get(uri);
      if (res.statusCode != 200 || res.body.isEmpty || res.body == 'null') {
        return;
      }
      final root = jsonDecode(res.body);
      if (root is! Map<String, dynamic>) return;
      _applyStateMap(root);
      notifyListeners();
    } catch (e) {
      debugPrint('REST poll error: $e');
    }
  }

  void _applyStateMap(Map<String, dynamic> root) {
    final relays = root['relays'];
    final sensors = root['sensors'];
    final status = root['status'];

    final currentRelays = Map<String, bool>.from(_state.relays);
    if (relays is Map) {
      currentRelays['relay1'] = _toBool(relays['relay1']);
      currentRelays['relay2'] = _toBool(relays['relay2']);
      currentRelays['relay3'] = _toBool(relays['relay3']);
      currentRelays['relay4'] = _toBool(relays['relay4']);
    }

    _state = _state.copyWith(
      relays: currentRelays,
      temperature: _toDouble(sensors is Map ? sensors['temperature'] : null),
      humidity: _toDouble(sensors is Map ? sensors['humidity'] : null),
      lightRaw: _toInt(sensors is Map ? sensors['light'] : null),
      lightPercent: _toInt(sensors is Map ? sensors['light_percent'] : null),
      online: _toBool(status is Map ? status['online'] : null),
      overheat: _toBool(status is Map ? status['overheat'] : null),
    );
  }

  bool _toBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v.toLowerCase() == 'true' || v == '1';
    return false;
  }

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  void _listenToRelays() {
    _db.child('relays').onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        final relays = {
          'relay1': data['relay1'] as bool? ?? false,
          'relay2': data['relay2'] as bool? ?? false,
          'relay3': data['relay3'] as bool? ?? false,
          'relay4': data['relay4'] as bool? ?? false,
        };
        _state = _state.copyWith(relays: relays);
        notifyListeners();
      }
    }, onError: (e) => debugPrint('Relay stream error: $e'));
  }

  void _listenToSensors() {
    _db.child('sensors').onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        _state = _state.copyWith(
          temperature: (data['temperature'] as num?)?.toDouble() ?? 0.0,
          humidity: (data['humidity'] as num?)?.toDouble() ?? 0.0,
          lightRaw: (data['light'] as num?)?.toInt() ?? 0,
          lightPercent: (data['light_percent'] as num?)?.toInt() ?? 0,
        );
        notifyListeners();
      }
    }, onError: (e) => debugPrint('Sensor stream error: $e'));
  }

  void _listenToStatus() {
    _db.child('status/online').onValue.listen((event) {
      _state = _state.copyWith(online: event.snapshot.value as bool? ?? false);
      notifyListeners();
    }, onError: (e) => debugPrint('Status stream error: $e'));
  }

  void _listenToOverheat() {
    _db.child('status/overheat').onValue.listen((event) {
      _state = _state.copyWith(
        overheat: event.snapshot.value as bool? ?? false,
      );
      notifyListeners();
    }, onError: (e) => debugPrint('Overheat stream error: $e'));
  }

  /// Toggle relay and push to Firebase
  Future<void> toggleRelay(String relayKey, bool newState) async {
    try {
      if (_useRestFallback) {
        await _restPut('smart_home/relays/$relayKey', newState);
      } else {
        await _db.child('relays/$relayKey').set(newState);
      }
      // Keep local state in sync only after successful write.
      final newRelays = Map<String, bool>.from(_state.relays);
      newRelays[relayKey] = newState;
      _state = _state.copyWith(relays: newRelays);
      notifyListeners();
    } catch (e) {
      debugPrint('Toggle relay error: $e');
    }
  }

  /// Turn all relays OFF
  Future<void> allOff() async {
    const payload = {
      'relay1': false,
      'relay2': false,
      'relay3': false,
      'relay4': false,
    };
    if (_useRestFallback) {
      await _restPatch('smart_home/relays', payload);
      _state = _state.copyWith(relays: Map<String, bool>.from(payload));
      notifyListeners();
      return;
    }
    await _db.child('relays').update(payload);
  }

  /// Turn all relays ON
  Future<void> allOn() async {
    const payload = {
      'relay1': true,
      'relay2': true,
      'relay3': true,
      'relay4': true,
    };
    if (_useRestFallback) {
      await _restPatch('smart_home/relays', payload);
      _state = _state.copyWith(relays: Map<String, bool>.from(payload));
      notifyListeners();
      return;
    }
    await _db.child('relays').update(payload);
  }

  Future<void> _restPut(String path, dynamic value) async {
    final uri = Uri.parse('$_databaseUrl/$path.json');
    final res = await http.put(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(value),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('PUT $path failed: ${res.statusCode} ${res.body}');
    }
  }

  Future<void> _restPatch(String path, Map<String, dynamic> value) async {
    final uri = Uri.parse('$_databaseUrl/$path.json');
    final res = await http.patch(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(value),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('PATCH $path failed: ${res.statusCode} ${res.body}');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
