# 5-Minute Video Script — EOS Pregnancy Check-In

> Speak naturally; don't read word-for-word. `[SHOW: …]` = what to put on screen.
> Total ~4:50 at a calm pace (~140 words/min).

---

## 0:00 – 0:30 · Intro & what the app is
[SHOW: the app running on the emulator — the "Pregnancy Check-In" form]

"Hi, I'm <your name>. This is the EOS Pregnancy Check-In module — a Flutter app
backed by Firebase. The idea is simple and deliberately careful: a pregnant user
logs how they're feeling — their pregnancy week, symptoms, and how severe they
are — and the app gives back **safe, non-diagnostic guidance** to help them
prepare for their next doctor visit. It never tries to diagnose anything; it
helps them have a better conversation with their doctor."

---

## 0:30 – 1:40 · Architecture & tech choices
[SHOW: the folder tree in lib/ and functions/]

"The architecture is layered, and that was intentional — no Firebase code lives
in the widgets. The flow is:

- The **UI screen** collects and validates the form.
- It calls a **Riverpod controller**, which owns all the business logic and the
  screen's state.
- The controller talks to a **repository**, and the repository is the only place
  that touches Firebase — Auth, Firestore, and Cloud Functions.

[SHOW: pregnancy_controller.dart — the CheckInStatus enum]

The controller drives a clean state machine: `initial`, `submitting`, `success`,
and two *separate* error states. That separation matters — if the Firestore save
fails, nothing was saved, so we retry the whole thing. But if the save succeeded
and only the guidance call failed, we keep the saved log and let the user retry
*just* the guidance. The saved log is the source of truth."

---

## 1:40 – 2:30 · Safety & privacy design
[SHOW: firestore.rules]

"Because this is sensitive health data, privacy and safety are built into the
design, not bolted on:

- The app signs in with **anonymous auth**, and the **Firestore security rules**
  lock every user to their own `users/{uid}` subtree — everything else is denied
  by default.
- The **guidance rule logic lives server-side**, in a Cloud Function — so it's
  consistent across platforms, can be updated without shipping a new app build,
  and can't be tampered with by the client.
- Raw Firebase errors are caught in the repository and **never shown to the
  user** — they only ever see a calm, friendly message.
- And every single guidance response carries the disclaimer: *'This guidance is
  not a diagnosis and does not replace medical advice.'*"

---

## 2:30 – 3:00 · The Cloud Function logic
[SHOW: functions/src/index.ts]

"The Cloud Function — `generatePregnancyGuidance` — applies clear rules:
severe symptoms or any spotting → **contact your doctor**; moderate severity with
a headache or dizziness → **monitor**; otherwise → **routine tracking**. It also
validates the input server-side, and returns suggested questions to ask the
doctor. The tone is always careful — it never tells someone they're 'fine.'"

---

## 3:00 – 4:30 · What I did so far (debugging the emulator)
[SHOW: lib/main.dart]

"Now, what I actually worked on. The app wasn't running properly on the Android
emulator, so I debugged it end to end.

**First — a blank screen.** The app was pointing Firebase at `localhost`. But on
an Android emulator, `localhost` means the *emulated device itself*, not the
host machine running the Firebase emulators. The host is only reachable through
the special alias `10.0.2.2`. So I made the emulator host platform-aware —
`10.0.2.2` on Android, `localhost` everywhere else.

**Second — cleartext traffic.** The Firebase emulators serve plain HTTP, but
Android 9+ blocks that by default. I added a debug-only network security config
that allows cleartext just to the emulator hosts — production stays locked down.

**Third — I made startup resilient.** The original code did all the Firebase
setup *before* `runApp`, so any failure gave a blank screen with no clue. I
wrapped it so the app always renders — either the real UI, or a clear error
message.

[SHOW: the guidance error message under the Submit button]

**Then the real one.** After that, saving worked but guidance failed with a
quiet error. I added diagnostic logging and caught the actual exception:
`not-found`. Digging in, I found the Firebase emulators that were running
actually belonged to a *different project* on the machine — so the Cloud
Function this app calls simply didn't exist there. Firestore tolerated it
because it runs in single-project mode, but the function returned NOT_FOUND.
The fix was to run the emulators from *this* project, so the function is
registered at the path the app calls."

---

## 4:30 – 4:50 · Wrap-up
[SHOW: the working guidance card with care level + doctor questions]

"So in short: it's a privacy-first, non-diagnostic pregnancy check-in built on a
clean Flutter–Firebase architecture, and I've gotten it running correctly on the
emulator by fixing the Android networking, the startup flow, and an
environment-level project mismatch. Thanks for watching."

---

### Recording tips
- Record at 720p+; keep the emulator window and your editor both visible if you can.
- Do one full dry run — it'll naturally tighten to ~5 minutes.
- For the demo: submit with empty fields first (show validation), then a real
  submit → loader → guidance card. If you want to show an error path, that's a
  nice bonus but optional given the time limit.
