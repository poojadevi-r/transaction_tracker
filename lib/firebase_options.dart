import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCe3iEnv5BrSkV62ETamNrJheGKaWx_vig',
    appId: '1:423283651261:web:59735d43c20c870f8b3dd4',
    messagingSenderId: '423283651261',
    projectId: 'transaction-tracker-pooja',
    authDomain: 'transaction-tracker-pooja.firebaseapp.com',
    storageBucket: 'transaction-tracker-pooja.firebasestorage.app',
    measurementId: 'G-XL3XZY9PGL',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBKD3086GCYdQ_djYc6CPj7PGeF5V7mdK0',
    appId: '1:423283651261:android:002a88d725083e2e8b3dd4',
    messagingSenderId: '423283651261',
    projectId: 'transaction-tracker-pooja',
    storageBucket: 'transaction-tracker-pooja.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA_mock_api_key_for_testing',
    appId: '1:1234567890:ios:mock_app_id',
    messagingSenderId: '1234567890',
    projectId: 'mock-project-id',
    storageBucket: 'mock-project-id.appspot.com',
    iosBundleId: 'com.pooja.transactionTracker',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyA_mock_api_key_for_testing',
    appId: '1:1234567890:ios:mock_app_id',
    messagingSenderId: '1234567890',
    projectId: 'mock-project-id',
    storageBucket: 'mock-project-id.appspot.com',
    iosBundleId: 'com.pooja.transactionTracker',
  );
}