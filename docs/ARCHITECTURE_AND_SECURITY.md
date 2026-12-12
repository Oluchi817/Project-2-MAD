# TropicaGuide — Architecture, Security & Decision Records

## 1. System Architecture & Data Flow
- **Client UI & State:** Flutter (Material 3) with reactive Firestore `StreamBuilder` bindings across 6 core screens (`S1` Auth/Preferences, `S2` My Trips, `S3` Itinerary Builder, `S4` Discover, `S5` AI Optimizer, `S6` Trip Hub).
- **Offline Persistence:** Cloud Firestore local persistence is enabled with unlimited cache size in `lib/main.dart`, paired with `SharedPreferences` caching for Open-Meteo weather forecasts, OpenTripMap activities, and Frankfurter currency rates (`"may be outdated"` fallback indicator).
- **AI Privacy Boundary:** Before calling Gemini via `firebase_ai`, `GeminiAiService.buildRedactedPayload()` strips all user names, emails, and UIDs—transmitting only anonymized activity IDs, titles, minute offsets, durations, and costs.

## 2. Firestore Schema & Composite Indexes
- `users/{uid}` & `users/{uid}/preferences/settings` — Private budget, season, pace, and accessibility preferences.
- `trips/{tripId}` — Trip metadata (`title`, `destination`, `startDate`, `endDate`, `budget`, `ownerId`, `members[]`, `roles{uid: role}`).
- `trips/{tripId}/days/{dayId}/items/{itemId}` — Nested itinerary activities (`startMinutes`, `durationMinutes`, `cost`, `order`, `version`, `updatedBy`).
- `trips/{tripId}/invites/{inviteId}`, `checklists/{listId}/packing_items/{itemId}`, `ai_suggestions/{planId}` — Collaborative subcollections.
- `activities/{activityId}` — Shared activity catalog (`category`, `status`, `cost`, `openingHours`, `cachedAt`).
- **Composite Indexes (`firestore.indexes.json`):**
  1. `trips`: `members` (`CONTAINS`) + `startDate` (`ASCENDING`)
  2. `activities`: `category` (`ASCENDING`) + `status` (`ASCENDING`) + `cost` (`ASCENDING`)

## 3. Security Rules & Trust Boundaries
- **Firestore (`firestore.rules`):**
  - `users/{uid}` and `users/{uid}/preferences/*` are strictly isolated to `request.auth.uid == userId`.
  - Trip access requires membership (`request.auth.uid in members`). `viewer` roles are read-only; `editor` roles can modify itinerary items, checklists, and AI suggestions without altering `members` or `roles`; only `owner` roles can manage invites, roles, or delete trips.
- **Cloud Storage (`storage.rules`):**
  - Restricts uploads under `trip_covers/` and `user_avatars/` to authenticated users, `image/*` content types, and `< 5 MB` file size.

## 4. Must-Solve Challenge Decision Records (Challenges 1 & 3)
### Challenge 1: Drag-and-Drop Itinerary Reordering (`ReorderableListView`)
- **Problem:** Reordering an activity in a shared day list must feel instantaneous without rewriting every document in the subcollection or overwriting concurrent edits.
- **Options Considered:** (A) Rewrite the entire day list array in a single parent document vs. (B) Store each activity as a subcollection document with an integer `order` field and update only the moved item's `order` + `version`.
- **Decision & Trade-off:** Chose Option B (`ItineraryRepository.reorderSingleItem`). Updating a single document minimizes write contention and preserves per-item version tracking, while `ItineraryItem.overlapsWith()` immediately flags schedule collisions in the UI.

### Challenge 3: Complex Nested Trip Data Structures
- **Problem:** Multi-day trips with dozens of activities, checklists, and invites become slow and conflict-prone if stored in one monolithic document.
- **Options Considered:** (A) Single nested JSON map inside `trips/{tripId}` vs. (B) Hierarchical subcollections (`trips/{tripId}/days/{dayId}/items/{itemId}`) with Firestore offline persistence.
- **Decision & Trade-off:** Chose Option B. Subcollections scale cleanly per day, support targeted security rules and real-time listeners, and persist automatically across app restarts via Firestore's local cache.