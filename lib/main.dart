import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

/// Toggle for local development against the Firebase Emulator Suite.
///
///   true  -> Auth/Firestore/Functions emulators on localhost (fully offline,
///            no Blaze billing required). Run `firebase emulators:start` first.
///   false -> live Firebase project (Cloud Functions require the Blaze plan).
///
/// Default is `true` so the app runs end-to-end on the emulator out of the box.
const bool useEmulator = true;

/// Host that the running app must use to reach the Firebase Emulator Suite on
/// the developer's machine.
///
/// The Android emulator runs inside its own virtual network, so `localhost`
/// (127.0.0.1) resolves to the emulated device itself — not the host. The host
/// loopback is reachable from the Android emulator only via the special alias
/// `10.0.2.2`. iOS simulators, desktop and web all share the host's network, so
/// `localhost` works there.
String get _emulatorHost {
  if (!kIsWeb && Platform.isAndroid) {
    return '10.0.2.2';
  }
  return 'localhost';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Firebase before anything else. If this fails the app cannot
  // function, so we render a visible error screen instead of a blank window.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (useEmulator) {
      // Point every SDK at the local emulators before any calls are made.
      final host = _emulatorHost;
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
    }
  } catch (e, st) {
    debugPrint('Firebase initialisation failed: $e\n$st');
    runApp(_StartupErrorApp(error: e.toString()));
    return;
  }

  // Sign in anonymously so every Firestore/Functions request is authenticated
  // and scoped to this user's subtree (see firestore.rules). We deliberately
  // do not log the uid or any health data to the console.
  //
  // A failure here (e.g. the auth emulator is unreachable) must NOT leave a
  // blank screen: render the app anyway so the UI can show a friendly error
  // when the user submits, rather than crashing before the first frame.
  try {
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e, st) {
    debugPrint('Anonymous sign-in failed (continuing): $e\n$st');
  }

  runApp(const ProviderScope(child: EosPregnancyApp()));
}

/// Minimal standalone app shown when Firebase cannot be initialised at all.
/// Guarantees the user sees *something* actionable instead of a blank screen.
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.redAccent),
                const SizedBox(height: 16),
                const Text(
                  'Could not start the app',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  useEmulator
                      ? 'Firebase failed to initialise. Make sure the Firebase '
                          'emulators are running (`firebase emulators:start`).'
                      : 'Firebase failed to initialise.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
