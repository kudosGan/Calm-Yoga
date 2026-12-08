# Calm Yoga

Yoga website and class booking app for one teacher, built with Flutter and Firebase.

Website: https://calm-yoga-app.web.app

```
flutter run -d chrome --dart-define-from-file=firebase_keys.json   # real server
flutter run -d chrome                                              # practice version
flutter analyze
flutter test
node tool/server_check.mjs                                         # server rules, locally
```

`firebase_keys.json` is not saved in git; see `firebase_keys.example.json` and `notes/step-07-server-and-logins.txt`.

In the practice version data stays on one device and the teacher login is `teacher@example.com`. Edit the teacher's name and welcome text in `lib/config.dart`.
