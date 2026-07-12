import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'STUB_API_KEY',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'alu-connect-stub',
    authDomain: 'alu-connect-stub.firebaseapp.com',
    storageBucket: 'alu-connect-stub.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC_ONjWAlD4YAQK9ZfA4T7xpAw4DTY5-J4',
    appId: '1:621459429632:android:a51d8f5aa56b8db8a5bbe5',
    messagingSenderId: '621459429632',
    projectId: 'alu-connect-3193a',
    storageBucket: 'alu-connect-3193a.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'STUB_API_KEY',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'alu-connect-stub',
    storageBucket: 'alu-connect-stub.appspot.com',
    iosBundleId: 'com.example.aluConnect',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'STUB_API_KEY',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'alu-connect-stub',
    storageBucket: 'alu-connect-stub.appspot.com',
    iosBundleId: 'com.example.aluConnect',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'STUB_API_KEY',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'alu-connect-stub',
    authDomain: 'alu-connect-stub.firebaseapp.com',
    storageBucket: 'alu-connect-stub.appspot.com',
  );
}
