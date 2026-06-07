import {onCall, HttpsError} from "firebase-functions/v2/https";

// Required on every guidance result — never claim a diagnosis.
const DISCLAIMER =
  "This guidance is not a diagnosis and does not replace medical advice.";

type CareLevel = "routine" | "monitor" | "contact_doctor";

/**
 * Callable Cloud Function: returns safe, non-diagnostic pregnancy guidance.
 *
 * Rule logic (from the assignment, section 9):
 *   - severity severe OR spotting selected      -> contact_doctor
 *   - severity moderate with headache/dizziness  -> monitor
 *   - otherwise (e.g. mild nausea/fatigue)        -> routine
 *
 * The rule logic lives server-side on purpose: it stays consistent across
 * platforms, can be updated without an app release, can't be tampered with by
 * the client, and is the natural seam to later swap in a real model + secrets
 * while keeping the non-diagnostic safety wording enforced here.
 */
export const generatePregnancyGuidance = onCall((request) => {
  const data = request.data ?? {};
  const week = data.pregnancyWeek;
  const symptoms: string[] = Array.isArray(data.symptoms) ? data.symptoms : [];
  const severity: string = (data.severity ?? "").toString().toLowerCase();

  // Validate server-side too — never trust the client.
  if (typeof week !== "number" || symptoms.length === 0 || severity === "") {
    throw new HttpsError(
      "invalid-argument",
      "pregnancyWeek, at least one symptom, and severity are required."
    );
  }

  const s = symptoms.map((x) => x.toString().toLowerCase());
  const hasSpotting = s.includes("spotting");
  const hasHeadache = s.includes("headache");
  const hasDizziness = s.includes("dizziness");

  let careLevel: CareLevel = "routine";
  let guidance: string;

  if (severity === "severe" || hasSpotting) {
    careLevel = "contact_doctor";
    const trigger =
      severity === "severe" && hasSpotting
        ? "spotting along with severe symptoms"
        : hasSpotting
          ? "spotting"
          : "severe symptoms";
    guidance =
      `Since you logged ${trigger}, it may be important to contact your ` +
      "doctor or care team. This app cannot tell whether this is normal " +
      "for you.";
  } else if (severity === "moderate" && (hasHeadache || hasDizziness)) {
    careLevel = "monitor";
    guidance =
      "These symptoms are worth keeping an eye on. Consider noting when " +
      "they happen and discussing them with your doctor at your next visit.";
  } else {
    careLevel = "routine";
    guidance =
      "Some symptoms can be common during pregnancy, but this app cannot " +
      "confirm what is normal for you. Tracking them and mentioning them at " +
      "your next visit can help.";
  }

  const doctorQuestions = [
    `Are these symptoms expected at week ${week}?`,
    "Should I track anything specific before my next visit?",
  ];
  if (careLevel === "contact_doctor") {
    doctorQuestions.push(
      "Which symptoms should prompt me to seek care sooner?"
    );
  }

  return {
    careLevel,
    summary: `You logged ${s.join(", ")} at week ${week} (${severity}).`,
    guidance,
    doctorQuestions,
    disclaimer: DISCLAIMER,
  };
});
