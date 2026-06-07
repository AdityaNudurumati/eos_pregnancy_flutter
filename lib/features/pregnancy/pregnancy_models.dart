import 'package:flutter/foundation.dart';

/// Symptoms the user can multi-select on the check-in form.
/// The wire value (sent to Firestore + the Cloud Function) is the lowercase
/// [name]; [label] is what we show in the UI.
enum Symptom {
  nausea('Nausea'),
  fatigue('Fatigue'),
  cramps('Cramps'),
  headache('Headache'),
  dizziness('Dizziness'),
  spotting('Spotting'),
  backPain('Back pain'),
  other('Other');

  const Symptom(this.label);
  final String label;

  /// Stable value persisted to Firestore and sent to the function.
  String get wire => name == 'backPain' ? 'back_pain' : name;
}

/// Severity selector: Mild, Moderate, Severe.
enum Severity {
  mild('Mild'),
  moderate('Moderate'),
  severe('Severe');

  const Severity(this.label);
  final String label;

  String get wire => name; // mild | moderate | severe
}

/// Care level returned by the Cloud Function.
enum CareLevel {
  routine('Routine'),
  monitor('Monitor'),
  contactDoctor('Contact doctor');

  const CareLevel(this.label);
  final String label;

  static CareLevel fromWire(String value) {
    switch (value) {
      case 'contact_doctor':
        return CareLevel.contactDoctor;
      case 'monitor':
        return CareLevel.monitor;
      case 'routine':
      default:
        return CareLevel.routine;
    }
  }
}

/// Validated form input the user submits. This is the single object that flows
/// Screen -> Controller -> Repository -> Firestore + Cloud Function.
@immutable
class PregnancyCheckIn {
  const PregnancyCheckIn({
    required this.pregnancyWeek,
    required this.symptoms,
    required this.severity,
    this.notes,
  });

  final int pregnancyWeek;
  final List<Symptom> symptoms;
  final Severity severity;
  final String? notes;

  /// Payload for the Firestore document. `createdAt` is added in the
  /// repository as a server timestamp so we don't trust the client clock.
  Map<String, dynamic> toFirestore() => {
        'pregnancyWeek': pregnancyWeek,
        'symptoms': symptoms.map((s) => s.wire).toList(),
        'severity': severity.wire,
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      };

  /// Payload for the callable Cloud Function input.
  Map<String, dynamic> toFunctionPayload() => {
        'pregnancyWeek': pregnancyWeek,
        'symptoms': symptoms.map((s) => s.wire).toList(),
        'severity': severity.wire,
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      };
}

/// Non-diagnostic guidance returned by the Cloud Function.
@immutable
class PregnancyGuidance {
  const PregnancyGuidance({
    required this.careLevel,
    required this.summary,
    required this.guidance,
    required this.doctorQuestions,
    required this.disclaimer,
  });

  final CareLevel careLevel;
  final String summary;
  final String guidance;
  final List<String> doctorQuestions;
  final String disclaimer;

  /// Builds from the callable function's `data` map. Defensive parsing keeps a
  /// malformed/partial response from crashing the UI.
  factory PregnancyGuidance.fromMap(Map<String, dynamic> map) {
    return PregnancyGuidance(
      careLevel: CareLevel.fromWire((map['careLevel'] ?? 'routine').toString()),
      summary: (map['summary'] ?? '').toString(),
      guidance: (map['guidance'] ?? '').toString(),
      doctorQuestions: (map['doctorQuestions'] as List?)
              ?.map((q) => q.toString())
              .toList() ??
          const [],
      disclaimer: (map['disclaimer'] ?? '').toString(),
    );
  }
}
