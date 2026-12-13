# TropicaGuide — Collaborative Gamified Trip Planner

TropicaGuide turns group trip planning into a collaborative, real-time experience with role-based permissions, offline resilience, live weather/activity/currency feeds, and a privacy-safe **AI Trip Optimizer** powered by Gemini via Firebase AI Logic.

## Team Ownership & Attribution
- **Marquez Johnson (`S1–S3`, Core Engine, Challenges 1 & 3):** Firebase Auth & Private Preferences (`S1`), My Trips Dashboard (`S2`), Collaborative Itinerary Builder with drag-and-drop & overlap detection (`S3`), Open-Meteo weather cache, deterministic rule-based baseline planner, 10-trip T6 evaluator, Crashlytics/Analytics/Remote Config, base `firestore.rules`, and `docs/ARCHITECTURE_AND_SECURITY.md`.
- **Oluchi (`S4–S6`, Collaboration, Challenges 2 & 4):** Activity Discover with OpenTripMap & Frankfurter FX (`S4`), Gemini AI Optimizer UI with T7 fallback (`S5`), Trip Hub with RBAC & idempotent packing (`S6`), Cloud Storage upload progress, FCM deep links, 2 Cloud Functions, RBAC `firestore.rules` + `storage.rules`, `AI_Usage_Log.md`, and tests `T1–T3, T5, T7`.

## Tech Stack & Environment
- **Framework:** Flutter (Dart) — Material 3
- **Backend:** Firebase (Auth, Cloud Firestore, Cloud Storage, Cloud Messaging, Cloud Functions, Remote Config, Analytics, Crashlytics, Firebase AI Logic)
- **External APIs:** Open-Meteo (Weather), OpenTripMap (Activities), Frankfurter (Currency FX)
