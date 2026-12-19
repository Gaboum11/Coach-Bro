import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Configuración de Firebase para GymRat Tracker (proyecto Starter Tier).
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId = 'gymrat-tracker-db';
  static const String googleServerClientId =
      '468335871384-1rrr4uhsjokbci4pluaohqd09i1mhve9.apps.googleusercontent.com';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAS2ZsmPSKkPpZ52dzSmCK17uY_NRkj8B4',
    appId: '1:468335871384:android:9472f8b3f0358e5efad7ed',
    messagingSenderId: '468335871384',
    projectId: 'charged-winter-vm2sj',
    storageBucket: 'charged-winter-vm2sj.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCHXUSC_xWde78lAAZOrPBNGraH_osPV-g',
    appId: '1:468335871384:web:a3ec7d71219d8fdefad7ed',
    messagingSenderId: '468335871384',
    projectId: 'charged-winter-vm2sj',
    authDomain: 'charged-winter-vm2sj.firebaseapp.com',
    storageBucket: 'charged-winter-vm2sj.firebasestorage.app',
  );
}
