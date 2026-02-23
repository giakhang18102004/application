// File: lib/firebase_options.dart
// Auto-configured from google-services.json (odienpremiumiot)

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.macOS:
        return windows; // dùng chung credentials
      case TargetPlatform.linux:
        return windows; // dùng chung credentials
      default:
        return windows;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDo13Jc2stHQ_R3JgHTfn_yvSR7AXEUUlU',
    appId: '1:1080180181022:android:9f5e2bd95183e31720460f',
    messagingSenderId: '1080180181022',
    projectId: 'odienpremiumiot',
    databaseURL:
        'https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'odienpremiumiot.firebasestorage.app',
  );

  // iOS - thêm sau nếu cần
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDo13Jc2stHQ_R3JgHTfn_yvSR7AXEUUlU',
    appId: '1:1080180181022:ios:000000000000000020460f',
    messagingSenderId: '1080180181022',
    projectId: 'odienpremiumiot',
    databaseURL:
        'https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'odienpremiumiot.firebasestorage.app',
    iosBundleId: 'com.example.application',
  );

  // Web - thêm sau nếu cần
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDo13Jc2stHQ_R3JgHTfn_yvSR7AXEUUlU',
    appId: '1:1080180181022:web:000000000000000020460f',
    messagingSenderId: '1080180181022',
    projectId: 'odienpremiumiot',
    databaseURL:
        'https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'odienpremiumiot.firebasestorage.app',
    authDomain: 'odienpremiumiot.firebaseapp.com',
  );

  // Windows / macOS / Linux desktop
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDo13Jc2stHQ_R3JgHTfn_yvSR7AXEUUlU',
    appId: '1:1080180181022:android:9f5e2bd95183e31720460f',
    messagingSenderId: '1080180181022',
    projectId: 'odienpremiumiot',
    databaseURL:
        'https://odienpremiumiot-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'odienpremiumiot.firebasestorage.app',
  );
}
