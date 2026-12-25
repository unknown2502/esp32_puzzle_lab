# ESP32 Puzzle Lab — Backend Architecture Report

## 1. Executive Summary

`esp32_puzzle_lab` is currently a **100% client-side Flutter application** with no HTTP/networking dependencies and all state stored locally via `SharedPreferences`. Adding a backend will enable user accounts, cross-device progress sync, server-authoritative coin/reward integrity, analytics, leaderboards (e.g., Endless Way high scores), and optional remote curriculum updates.

This report maps **every piece of state and data actually present in the repository** to a concrete backend design, API contract, database schema, and phased Flutter integration plan.

---

## 2. Current Codebase Audit

### Tech Stack (`pubspec.yaml`)
- **Framework:** Flutter (Dart SDK `^3.11.5`), version `1.0.0+1`
- **Dependencies:** `provider`, `flutter_svg`, `shared_preferences`, `audioplayers`, `cupertino_icons`
- **Missing for backend:** No HTTP client (`dio` / `http`), no auth/token storage (`flutter_secure_storage`), no connectivity check, no backend SDK.

### Curriculum Size (Hardcoded in `lib/data/`)
| Entity | Source File | Count |
| --- | --- | --- |
| Circuit / puzzle levels (`LevelModel`) | `lib/data/levels.dart` | **53** (`7` with `skipBlockCode: true`, `1` with `lockCircuit: true`) |
| Modules (`ModuleModel`) | `lib/data/modules.dart` | **9** |
| Stages (`ModuleStage`) | `lib/data/modules.dart` | **22** |
| Educational lessons (`ModuleLevel`) | `lib/data/modules.dart` | **48** |
| Circuit module entries (`CircuitModuleLevel`) | `lib/data/modules.dart` | **31** |
| Quiz questions (`QuizQuestion`) | `lib/data/modules.dart` | **87** |

The 9 module IDs are: `basics_of_esp32`, `led`, `ldr_sensor`, `ir_sensor`, `oled_module`, `ultrasonic_sensor`, `actuators`, `temperature_sensor`, `hall_effect_sensor`.

### Stubbed / Legacy Features to Note
The following files are currently 1-line stubs (`// Engagement recommendation feature removed.`):
- `lib/screens/achievements_screen.dart`, `shop_screen.dart`, `stats_screen.dart`
- `lib/models/achievement_model.dart`, `daily_challenge_model.dart`
- `lib/data/shop_items.dart`, `achievements_data.dart`

However, `GameState` (`lib/services/game_state.dart`) **still loads and saves** fields for those removed features (`ownedItems`, `unlockedAchievements`, `streakCount`, `rewardClaimedToday`, `lastDailyChallengeDate`, `dailyChallengeCompleted`, etc.). You should decide whether to drop or re-enable them before designing your production schema.

### Current Local Persistence (`SharedPreferences`)
| Category | Keys | Notes |
| --- | --- | --- |
| Core progress | `unlockedLevels`, `completedLevels`, `completedModuleLevels` (`"moduleId:level"`) | Global integer index for levels; string key for modules |
| Economy | `totalCoins` (default `300`), `totalCoinsEarned`, `ownedItems` (default `{'led_red', 'resistor'}`) | Coins awarded client-side on first completion |
| Scoring & timing | `levelStars_$i`, `fastest_$i`, `noHintCompletions` | Stars: `1`–`3` based on lives, time left, and hint usage |
| Hint cooldown | `desc_chances_$i` (default `5`), `desc_first_use_$i` | Resets after 30 minutes |
| Settings | `musicEnabled`, `soundEnabled` | User audio preferences |
| Onboarding flags | `completed_workspace_tutorial`, `completed_block_code_tutorial`, `completed_simulation_tutorial` | Stored in respective screens |
| Stats & mini-game | `totalLevelsAttempted`, `totalWiresConnected`, `totalBlocksArranged`, `endlessWayHighScore` | Good candidates for analytics & leaderboard |
| Engagement (legacy) | `lastLoginDate`, `streakCount`, `rewardClaimedToday`, `unlockedAchievements`, `lastDailyChallengeDate`, `dailyChallengeCompleted` | Still in `GameState`, UI removed |
| Workspace drafts | `ws_$i` (JSON), `ws_${i}_seedVer` (int, currently `4`) | Serialized `esp32Pos`, `CircuitComponent[]`, `WireModel[]` |

---

## 3. Recommended Backend Architecture

```mermaid
flowchart LR
    Client["Flutter App (Web / Android / Windows)"]
    Local["Local Cache (SharedPreferences / SQLite)"]
    API["Backend API / BaaS"]
    DB["PostgreSQL Database"]
    Auth["Auth Provider (JWT / OAuth / Guest)"]
    Storage["Object Storage (Optional Assets)"]

    Client <--> Local
    Client <-->|"HTTPS JSON + Bearer JWT"| API
    API <--> Auth
    API <--> DB
    API -.-> Storage
```

### Stack Comparison

| Option | Best For | Pros | Cons |
| --- | --- | --- | --- |
| **Supabase (PostgreSQL + Auth + PostgREST/Edge Functions)** *(Recommended for fast MVP)* | Solo dev / small team wanting relational SQL | Built-in Auth (email, Google, anonymous), Postgres + Row Level Security, official Flutter SDK, free tier | Edge Functions needed for strict server-side reward/validation logic |
| **Custom REST API (FastAPI or Node/Fastify) + PostgreSQL** | Full backend control, school/classroom dashboards, custom logic | Clean OpenAPI docs, easy to share validation logic, full control over ledger/rate-limits, portable | You manage hosting, auth, migrations, and backups |
| **Firebase (Auth + Firestore)** | Real-time apps with minimal SQL needs | Fast Flutter setup, offline persistence built-in | NoSQL makes reporting/leaderboards/relational module queries harder than Postgres |

**Recommendation:** Use **PostgreSQL** regardless — either via **Supabase** (fastest path to production) or **FastAPI / Node.js Fastify + PostgreSQL** (best if this is also a backend portfolio/engineering project or needs a custom admin/teacher portal).

---

## 4. Proposed Database Schema (PostgreSQL)

```mermaid
erDiagram
    PROFILES ||--|| USER_SETTINGS : has
    PROFILES ||--o{ USER_LEVEL_PROGRESS : tracks
    PROFILES ||--o{ USER_MODULE_PROGRESS : tracks
    PROFILES ||--o{ WORKSPACE_DRAFTS : saves
    PROFILES ||--o{ COIN_TRANSACTIONS : earns_spends
    PROFILES ||--o{ LEVEL_ATTEMPTS : logs
    PROFILES ||--o{ ENDLESS_WAY_SCORES : submits
    LEVELS ||--o{ USER_LEVEL_PROGRESS : referenced_by
    LEVELS ||--o{ WORKSPACE_DRAFTS : referenced_by
```

### Core Tables
1. **`profiles`**
   - `id` (UUID, PK)
   - `username` (text, unique, nullable for guests)
   - `email` (text, unique, nullable for anonymous/guest accounts)
   - `role` (`student` | `teacher` | `admin`)
   - `is_guest` (boolean, default `true`)
   - `coin_balance` (integer, default `300`, derived/checked against ledger)
   - `total_coins_earned` (integer, default `0`)
   - `no_hint_completions` (integer, default `0`)
   - `total_levels_attempted` (integer, default `0`)
   - `total_wires_connected` (integer, default `0`)
   - `total_blocks_arranged` (integer, default `0`)
   - `endless_way_high_score` (integer, default `0`)
   - `created_at`, `updated_at` (timestamptz)

2. **`user_settings`**
   - `user_id` (UUID, PK, FK → `profiles.id`)
   - `music_enabled` (boolean, default `true`)
   - `sound_enabled` (boolean, default `true`)
   - `completed_workspace_tutorial` (boolean, default `false`)
   - `completed_block_code_tutorial` (boolean, default `false`)
   - `completed_simulation_tutorial` (boolean, default `false`)
   - `updated_at` (timestamptz)

3. **`user_level_progress`**
   - `user_id` (UUID, FK → `profiles.id`)
   - `level_id` (text, e.g., `'led_blink_1'` — **avoid relying solely on array index**)
   - `level_index` (integer, matches current `levels` list order during migration)
   - `unlocked` (boolean, default `false`)
   - `completed` (boolean, default `false`)
   - `best_stars` (smallint, check `0..3`)
   - `fastest_seconds` (integer, nullable)
   - `hint_chances_remaining` (smallint, default `5`)
   - `hint_cooldown_started_at` (timestamptz, nullable)
   - `first_completed_at`, `updated_at` (timestamptz)
   - **PK:** `(user_id, level_id)`

4. **`user_module_progress`**
   - `user_id` (UUID, FK → `profiles.id`)
   - `module_id` (text, e.g., `'ir_sensor'`)
   - `module_level` (integer, 1-based matching `ModuleLevel.level`)
   - `completed_at` (timestamptz)
   - `best_quiz_score` (integer, nullable)
   - **PK:** `(user_id, module_id, module_level)`

5. **`workspace_drafts`**
   - `user_id` (UUID, FK → `profiles.id`)
   - `level_id` (text)
   - `seed_version` (integer, default `4` — matches `_seedVersion` in `workspace_screen.dart`)
   - `state_json` (JSONB — stores `{ esp32Pos: {dx, dy}, components: [...], wires: [...] }` directly matching `CircuitComponent.toJson()` and `WireModel.toJson()`)
   - `updated_at` (timestamptz)
   - **PK:** `(user_id, level_id)`

6. **`coin_transactions`** *(Append-only ledger)*
   - `id` (UUID, PK)
   - `user_id` (UUID, FK → `profiles.id`)
   - `delta` (integer — positive for rewards, negative for purchases)
   - `reason` (`level_complete` | `module_level_complete` | `daily_reward` | `shop_purchase` | `admin_adjust`)
   - `ref_id` (text — e.g. `level_id` or `module_id:level`)
   - `idempotency_key` (text, unique — prevents double rewards on retries)
   - `created_at` (timestamptz)

7. **`level_attempts`** *(Analytics & anti-cheat)*
   - `id` (UUID, PK)
   - `user_id` (UUID, FK → `profiles.id`)
   - `level_id` (text)
   - `lives_remaining` (smallint)
   - `seconds_remaining` (integer)
   - `hint_used` (boolean)
   - `stars_earned` (smallint)
   - `succeeded` (boolean)
   - `created_at` (timestamptz)

8. **`endless_way_scores`** *(Leaderboard)*
   - `id` (UUID, PK)
   - `user_id` (UUID, FK → `profiles.id`)
   - `score` (integer)
   - `created_at` (timestamptz)

### Optional Tables (If Moving Curriculum or Engagement Server-Side)
- **Remote Curriculum CMS:** `modules`, `module_stages`, `module_levels`, `levels`, `quiz_questions`, `content_version` (lets you fix typos, rewards, or quiz answers without shipping a new app build).
- **Re-enabled Engagement:** `shop_items`, `user_inventory`, `achievements`, `user_achievements`, `daily_login_claims`.

---

## 5. REST API Contract

Base path: `/api/v1` (all routes except auth & health require `Authorization: Bearer <jwt>`).

### Authentication
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `POST` | `/auth/guest` | Create an anonymous guest account so players can start immediately |
| `POST` | `/auth/register` | Register email/password (or upgrade a guest account without losing progress) |
| `POST` | `/auth/login` | Sign in and return access + refresh tokens |
| `POST` | `/auth/refresh` | Rotate access token |
| `POST` | `/auth/logout` | Revoke refresh token |

### Bootstrap & Sync
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/me/bootstrap` | Return profile, settings, level progress, module progress, and active hints in one call |
| `POST` | `/me/sync` | Upload queued offline events (using `idempotency_key`) and merge conflicts |
| `POST` | `/me/reset` | Reset player progress (mirrors `GameState.resetProgress()`) |

### Levels, Modules & Workspaces
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `POST` | `/levels/{levelId}/attempts` | Record a level start or failure/timeout |
| `POST` | `/levels/{levelId}/complete` | Validate completion payload (`livesRemaining`, `secondsRemaining`, `hintUsed`, optional circuit/block solution), award first-time coin reward server-side, compute stars, unlock next level |
| `POST` | `/levels/{levelId}/hints/consume` | Consume one description/hint chance and return updated chances + `cooldownEndsAt` |
| `PUT` | `/workspaces/{levelId}` | Save/upsert `workspace_drafts.state_json` + `seedVersion` (debounced on client) |
| `GET` | `/workspaces/{levelId}` | Fetch saved workspace draft |
| `POST` | `/modules/{moduleId}/levels/{level}/complete` | Record module lesson/quiz completion and award first-time reward server-side |

### Settings, Stats & Leaderboard
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `PATCH` | `/me/settings` | Update audio prefs and tutorial completion booleans |
| `PATCH` | `/me/stats` | Batch increment `wiresConnected`, `blocksArranged` |
| `POST` | `/endless-way/scores` | Submit score and update personal best |
| `GET` | `/endless-way/leaderboard?limit=20` | Return top scores with usernames |

### Optional Curriculum Endpoints
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/curriculum/version` | Check if remote curriculum changed |
| `GET` | `/curriculum/modules` | Fetch modules, stages, lessons, and quizzes |
| `GET` | `/curriculum/levels` | Fetch level definitions and required connections/blocks |

---

## 6. Offline-First Sync Strategy

Because this is a learning lab/game where users may be offline (classrooms, mobile, or local web builds), **do not block UI actions on network calls**.

1. **Local-first writes:** Keep `SharedPreferences` (or Hive/Drift) as the immediate source of truth so gameplay stays instant.
2. **Event outbox queue:** Every mutation (`completeLevel`, `completeModuleLevel`, `useDescription`, `saveWorkspace`, `setSoundEnabled`) appends an event with a UUID `idempotency_key` to a local sync queue.
3. **Background flush:** Flush the queue on app launch, after level completion, and whenever connectivity returns.
4. **Conflict resolution:**
   - **Boolean unlocks / completions:** Union (`local || server`) — never un-complete a level.
   - **Best stars / high score:** `max(local, server)`.
   - **Fastest time:** `min(local, server)`.
   - **Coins:** Always authoritative from the server's `coin_transactions` ledger after sync.
   - **Workspace draft:** Last-write-wins using `updated_at` timestamp (with `seed_version` check).
   - **Hint cooldown:** Authoritative server `hint_cooldown_started_at` (prevents changing device clock to bypass the 30-minute timer).

---

## 7. Security & Integrity Considerations

- **Never trust client reward amounts:** The client currently calls `completeLevel(levelIndex, reward)`. The backend must look up the reward amount from server-side level metadata instead of accepting `reward` from the request body.
- **Idempotency:** Use `idempotency_key` + unique DB constraints on `(user_id, ref_id)` for first-time completion rewards so duplicate retries never double-credit coins.
- **Server-side validation (optional phase 2):** Mirror the rules in `lib/services/level_validator.dart` and `lib/services/circuit_validator.dart` on the server if you want tamper-proof completion checks for graded classrooms.
- **CORS & Auth:** Configure explicit CORS origins for Flutter Web (`localhost` only in dev, real domain in prod). Store tokens securely (`flutter_secure_storage` on mobile/desktop; HttpOnly cookies or scoped storage on web).
- **Rate limiting:** Apply rate limits on `/auth/*`, `/hints/consume`, and `/endless-way/scores`.

---

## 8. Flutter Client Refactoring Plan & Tech Debt Notes

### New Files to Introduce in `lib/`
- `lib/services/api_client.dart` — HTTP wrapper with JWT refresh, timeouts, typed errors
- `lib/services/auth_service.dart` — guest sign-in, email login/signup, guest-to-account upgrade
- `lib/services/sync_service.dart` — offline event queue, debounced workspace saves, bootstrap merge
- `lib/repositories/progress_repository.dart` — decouples `GameState` from direct `SharedPreferences` calls

### Key Codebase Notes Before Integrating
1. **Add stable string IDs to `LevelModel`:** Right now levels are keyed by integer list index (`0..52`). Inserting or reordering a level would corrupt saved backend progress. Add a permanent `final String id;` field (e.g., `'led_blink'`, `'ir_parking_alarm'`).
2. **Large screen files:** `lib/screens/simulation_screen.dart` (~1 MB / ~24,000 lines) and `lib/screens/block_code_screen.dart` (~273 KB) are very large. Keep API calls out of individual widgets — route everything through `GameState` / `ProgressRepository`.
3. **Clean up removed feature state:** Decide whether to delete or restore the stubbed shop/achievement/daily-challenge fields in `GameState` so you don't build unused API endpoints and tables.
4. **Decouple `AudioService` / `SharedPreferences`:** Settings (`musicEnabled`, `soundEnabled`) and tutorial flags currently write to `SharedPreferences` from multiple screens (`workspace_screen.dart`, `block_code_screen.dart`, `simulation_screen.dart`). Centralize tutorial flags in `GameState`.

---

## 9. Recommended Phased Roadmap

| Phase | Scope | Deliverable |
| --- | --- | --- |
| **Phase 1 — Foundation** | Choose stack (Supabase or FastAPI/Fastify + Postgres), add stable `LevelModel.id`, create core DB schema + migrations | Running backend + Swagger/OpenAPI spec |
| **Phase 2 — Auth & Sync** | Guest + email auth, `/me/bootstrap`, `/levels/{id}/complete`, `/modules/{id}/levels/{level}/complete`, `/me/settings`, `coin_transactions` ledger | Cross-device progress sync working in Flutter |
| **Phase 3 — Drafts & Hints** | Sync `workspace_drafts` (debounced), server-side hint cooldowns, Endless Way leaderboard | Full state persistence + leaderboard |
| **Phase 4 — Remote Curriculum & Classroom (Optional)** | Move `levels.dart` / `modules.dart` to DB/JSON bundle with versioning; add teacher dashboard & server-side circuit/block validation | Admin content updates + student analytics |

---

### Immediate Next Steps
1. Pick your stack: **Supabase** (fastest) or **Custom API (FastAPI / Node.js) + PostgreSQL** (most control).
2. Decide if you want **guest-only login**, **email/Google login**, or **guest → upgrade to account**.
3. Decide if **Shop, Achievements, and Daily Challenges** stay removed or should be included in the backend.
4. Start Phase 1 by adding stable `id` strings to `lib/data/levels.dart` and bootstrapping the backend project (e.g., in a sibling folder `esp32_puzzle_lab_backend/` or `backend/`).
