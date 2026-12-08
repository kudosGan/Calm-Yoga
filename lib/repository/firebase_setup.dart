import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_repository.dart';
import 'yoga_repository.dart';

// Filled in at build time from firebase_keys.json, which is not saved in git:
//   flutter run -d chrome --dart-define-from-file=firebase_keys.json
const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
const _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
const _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
const _androidApiKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
const _iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');

/// The real server, or null when the app was built without keys (and on Linux,
/// which Firebase does not support), so it runs as the practice version.
Future<YogaRepository?> openFirebase() async {
  final platform = defaultTargetPlatform;
  if (_projectId.isEmpty || (!kIsWeb && platform == TargetPlatform.linux)) {
    return null;
  }
  final android = !kIsWeb && platform == TargetPlatform.android;
  final apple =
      !kIsWeb &&
      (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: android
          ? _androidApiKey
          : apple
          ? _iosApiKey
          : _apiKey,
      appId: android
          ? _androidAppId
          : apple
          ? _iosAppId
          : _webAppId,
      messagingSenderId: _senderId,
      projectId: _projectId,
      authDomain: _authDomain,
    ),
  );
  return FirebaseRepository.open(
    FirebaseAuth.instance,
    FirebaseFirestore.instance,
  );
}
