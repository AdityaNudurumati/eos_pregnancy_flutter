import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pregnancy_models.dart';

/// Thrown when saving the check-in to Firestore fails.
/// The check-in is NOT persisted when this is thrown.
class SaveCheckInException implements Exception {
  const SaveCheckInException();
}

/// Thrown when the Cloud Function call fails *after* the Firestore save
/// succeeded. The log is safely stored; only guidance is unavailable, so the
/// UI can offer to retry just the guidance call.
class GuidanceException implements Exception {
  const GuidanceException();
}

/// Thrown when there is no authenticated user. Shouldn't happen because we
/// sign in anonymously at startup, but we guard rather than write to a guessed
/// path.
class NotAuthenticatedException implements Exception {
  const NotAuthenticatedException();
}

/// Owns all Firebase access for the pregnancy feature. The controller talks to
/// this; the UI never touches Firestore / Functions / Auth directly.
class PregnancyRepository {
  PregnancyRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required FirebaseFunctions functions,
  })  : _auth = auth,
        _firestore = firestore,
        _functions = functions;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  /// Writes the symptom log to `users/{uid}/pregnancyLogs/{logId}` and returns
  /// the created document reference. Uses a server timestamp for `createdAt`.
  Future<DocumentReference<Map<String, dynamic>>> saveCheckIn(
    PregnancyCheckIn checkIn,
  ) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const NotAuthenticatedException();

    try {
      final docRef = await _firestore
          .collection('users')
          .doc(uid)
          .collection('pregnancyLogs')
          .add({
        'userId': uid,
        ...checkIn.toFirestore(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef;
    } on FirebaseException {
      // Swallow the raw Firebase error on purpose — never surface
      // `permission-denied`/etc. or any health data to the UI layer.
      throw const SaveCheckInException();
    }
  }

  /// Calls the callable Cloud Function and parses the non-diagnostic guidance.
  Future<PregnancyGuidance> fetchGuidance(PregnancyCheckIn checkIn) async {
    try {
      final callable = _functions.httpsCallable('generatePregnancyGuidance');
      final result = await callable.call<Map<String, dynamic>>(
        checkIn.toFunctionPayload(),
      );
      return PregnancyGuidance.fromMap(
        Map<String, dynamic>.from(result.data),
      );
    } on FirebaseFunctionsException {
      throw const GuidanceException();
    } catch (_) {
      throw const GuidanceException();
    }
  }

  /// Best-effort bonus: store the returned guidance back on the log document so
  /// a history view could show it later. Failure here is intentionally
  /// non-fatal — the user already has their guidance on screen.
  Future<void> attachGuidance(
    DocumentReference<Map<String, dynamic>> logRef,
    PregnancyGuidance guidance,
  ) async {
    try {
      await logRef.update({
        'guidance': {
          'careLevel': guidance.careLevel.name,
          'summary': guidance.summary,
          'message': guidance.guidance,
          'doctorQuestions': guidance.doctorQuestions,
        },
        'guidanceGeneratedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Ignore — this is a nicety, not part of the required flow.
    }
  }
}

// --- Providers -------------------------------------------------------------

final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final functionsProvider =
    Provider<FirebaseFunctions>((ref) => FirebaseFunctions.instance);

final pregnancyRepositoryProvider = Provider<PregnancyRepository>((ref) {
  return PregnancyRepository(
    auth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
    functions: ref.watch(functionsProvider),
  );
});
