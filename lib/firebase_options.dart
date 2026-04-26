import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Le Web n\'est pas encore configuré');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: // <-- La correction est ici
        return android;
      default:
        throw UnsupportedError('Plateforme non supportée');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'TON_API_KEY_ICI', 
    appId: '1:600238910762:android:cad7d1385f6037e62cc253', 
    messagingSenderId: '600238910762', 
    projectId: 'dealgo-f1026',
    storageBucket: 'dealgo-f1026.appspot.com',
  );
}