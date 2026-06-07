import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pregnancy_models.dart';
import 'pregnancy_repository.dart';

/// The lifecycle of a check-in submission, surfaced to the UI.
enum CheckInStatus {
  /// Nothing submitted yet — show the empty-guidance placeholder.
  initial,

  /// Saving to Firestore + generating guidance.
  submitting,

  /// Guidance received and displayed.
  success,

  /// Firestore write failed — nothing saved. Safe to retry the whole submit.
  saveFailed,

  /// Saved successfully, but the guidance call failed. Offer to retry guidance
  /// only (the log is already the source of truth).
  guidanceFailed,
}

/// Immutable state object the screen renders from.
@immutable
class PregnancyCheckInState {
  const PregnancyCheckInState({
    this.status = CheckInStatus.initial,
    this.guidance,
    this.errorMessage,
  });

  final CheckInStatus status;
  final PregnancyGuidance? guidance;

  /// Friendly, user-facing message. Never a raw Firebase error.
  final String? errorMessage;

  bool get isSubmitting => status == CheckInStatus.submitting;
  bool get hasGuidance => status == CheckInStatus.success && guidance != null;
  bool get hasError =>
      status == CheckInStatus.saveFailed ||
      status == CheckInStatus.guidanceFailed;

  PregnancyCheckInState copyWith({
    CheckInStatus? status,
    PregnancyGuidance? guidance,
    String? errorMessage,
  }) {
    return PregnancyCheckInState(
      status: status ?? this.status,
      guidance: guidance ?? this.guidance,
      errorMessage: errorMessage,
    );
  }
}

/// Orchestrates the submit flow and owns all business logic. The screen calls
/// [submit] / [retryGuidance] / [reset] and only reads state — no Firebase
/// calls live in the widget.
class PregnancyController extends Notifier<PregnancyCheckInState> {
  @override
  PregnancyCheckInState build() => const PregnancyCheckInState();

  PregnancyRepository get _repo => ref.read(pregnancyRepositoryProvider);

  // Remember the last attempt so we can retry guidance against the saved log.
  PregnancyCheckIn? _lastCheckIn;
  DocumentReference<Map<String, dynamic>>? _lastLogRef;

  /// Full flow: save the log (source of truth) -> call the function ->
  /// display guidance. Each failure maps to a distinct, friendly state.
  Future<void> submit(PregnancyCheckIn checkIn) async {
    _lastCheckIn = checkIn;
    state = const PregnancyCheckInState(status: CheckInStatus.submitting);

    // 1) Persist first. If this fails, nothing is saved — retry the whole form.
    final DocumentReference<Map<String, dynamic>> logRef;
    try {
      logRef = await _repo.saveCheckIn(checkIn);
      _lastLogRef = logRef;
    } catch (_) {
      state = const PregnancyCheckInState(
        status: CheckInStatus.saveFailed,
        errorMessage:
            'We could not save your check-in right now. Please try again.',
      );
      return;
    }

    // 2) Generate guidance. The log is already saved, so a failure here is a
    //    softer error: the user can retry guidance without re-saving.
    await _generateGuidance(checkIn, logRef);
  }

  /// Retry only the guidance call after a [CheckInStatus.guidanceFailed].
  Future<void> retryGuidance() async {
    final checkIn = _lastCheckIn;
    final logRef = _lastLogRef;
    if (checkIn == null || logRef == null) return;
    state = const PregnancyCheckInState(status: CheckInStatus.submitting);
    await _generateGuidance(checkIn, logRef);
  }

  Future<void> _generateGuidance(
    PregnancyCheckIn checkIn,
    DocumentReference<Map<String, dynamic>> logRef,
  ) async {
    try {
      final guidance = await _repo.fetchGuidance(checkIn);
      // Bonus, best-effort: write guidance back onto the log. Non-blocking.
      unawaited(_repo.attachGuidance(logRef, guidance));
      state = PregnancyCheckInState(
        status: CheckInStatus.success,
        guidance: guidance,
      );
    } catch (_) {
      state = const PregnancyCheckInState(
        status: CheckInStatus.guidanceFailed,
        errorMessage:
            'We saved your check-in, but could not generate guidance right '
            'now. You can try again.',
      );
    }
  }

  /// Back to a clean form (used by "New check-in").
  void reset() {
    _lastCheckIn = null;
    _lastLogRef = null;
    state = const PregnancyCheckInState();
  }
}

final pregnancyControllerProvider =
    NotifierProvider<PregnancyController, PregnancyCheckInState>(
  PregnancyController.new,
);
