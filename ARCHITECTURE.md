# Nyan Read — Application Architecture Map

> This document is the **top-level map of the app as it is actually built** (last verified 2026-12-31).
> It intentionally stays short: rules and constraints live in [`AGENTS.md`](AGENTS.md),
> the reader subsystem is documented in [`READER_ARCHITECTURE.md`](READER_ARCHITECTURE.md),
> and performance checks live in [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md).
> When this file and the code disagree, the code wins — fix this file in the same PR.

## 1. Layering

Five layers with a strict downward-only call direction (full matrix in `AGENTS.md` §3.2):

```
Presentation  →  Controller  →  Engine  →  Service  →  Platform / Infra
```

- **Presentation** — `lib/modules/**` pages & widgets. Never touches `DatabaseService`, `File`, or `SharedPreferences` directly.
- **Controller** — `ReaderController` + managers, `BookshelfViewModel`. Owns orchestration and state.
- **Engine** — `ReaderEngine` contract + TXT / EPUB / PDF implementations (see `READER_ARCHITECTURE.md`).
- **Service** — `lib/core/services/`. All persistence and platform-facing logic.
- **Infra** — `sqflite`, `path_provider`, `pdfx` (draws PDF pages, with the vendored `third_party/photo_view`), `pdfrx_engine` (PDF outline and text), the self-hosted EPUB parser, etc.

## 2. Module Map (`lib/modules/`)

| Module | Responsibility |
|---|---|
| `bookshelf` / `home` | Library grid/list, import flow, multi-select delete with undo grace window, search, sort |
| `reader` | Reading session: engines, controllers, One Paper chrome, brightness subsystem |
| `bookmark` / `notes` | Browse & jump-to for bookmarks, highlights and notes |
| `privacy` | PIN / biometric gate for the private shelf, forgot-PIN flow, auto-lock |
| `settings` | App & reading preferences UI |
| `admin` | Debug panel: Pro mode, unlock and nudge overrides, SAF probe (debug builds only) |
| `ads` | Placeholder cards; the ad placeholder shows in debug builds only, the Pro nudge is switched off (§6) |

## 3. Service Layer (`lib/core/services/`)

| Service | Role |
|---|---|
| `DatabaseService` | Single SQLite entry point (`nyan_read.db`, schema v10); self-heal + cold-backup restore path |
| `BackupRecoveryService` | `VACUUM INTO` cold backups on app pause (max 3), cleanup in isolate; the exported backup (progress, notes, chosen covers, TXT encodings, reading settings), and finding its books again in a folder the user picks, by content signature only |
| `SignatureBackfillService` | Backfills `content_signature` for legacy rows after startup |
| `ReaderPreferencesService` | Reader UI prefs via SharedPreferences, 300ms debounced writes |
| `BookshelfPreferencesService` | Shelf sort/view prefs |
| `PinService` / `BiometricService` | Privacy shelf auth — salted PIN hash and the retry-lockout state (30 s, 1 min, 5 min, then 30 min after every 5 wrong PINs) in `flutter_secure_storage`; **there is no file encryption** — private books are gated by `books.is_private` + auth wall, files stay plain on disk |
| `PrivacyScreenService` | Hides private content from screenshots and the app switcher (`FLAG_SECURE`, Android only) |
| `DiagnosticLog` | Local log of the last 3 days, without titles, paths or book text; leaves the device only when the user exports it |
| `ReaderFontStore` | The font file the user imported for reading |
| `FeatureManager` | Pro mode flag and private-shelf unlock state (`ChangeNotifier`, get_it-registered — not a static singleton) |
| `LanguageManager` / `ReadingReminderService` | Locale, rest-reminder timers |
| `MascotManager` | **Unused** — nothing references it |

`ThemeManager` lives in `lib/core/theme/` and is registered the same way.

**Startup / DI**: `setupServiceLocator()` registers services with `get_it`
(`registerSingletonAsync`), `main.dart` does `await getIt.allReady()` before `runApp`.
UI state assembly is `flutter_riverpod`; services are constructor-injected into
managers/view-models. `GetIt` is used only in `service_locator.dart`,
`riverpod_providers.dart` and `main.dart` (`AGENTS.md` §2.3).

## 4. Database Schema (SQLite, version 10)

Source of truth: `_onCreate` / `_onUpgrade` in
[`lib/core/services/database_service.dart`](lib/core/services/database_service.dart).
Migrations are append-only (`ALTER TABLE`), never drop user tables (`AGENTS.md` §2.4).

| Table | Purpose | Notes |
|---|---|---|
| `books` | Book metadata + last reading position | `last_position_type/payload` (serialized `ReadingPosition`), `content_signature` (SHA-256 import fingerprint), `storage_type`, `title_sort_key`, `is_private`, `finished_at` (null = not finished), `tags` (JSON list). `cover_path` holds the file name of a cover the user chose (`BookCoverStore`); extracted covers are cached by `BookCoverCache`, keyed by book id |
| `bookmarks` | Per-book bookmarks | `position_type/payload` supersede legacy `page_index`/`cfi`; `ON DELETE CASCADE` |
| `highlights` | Text highlights + notes | Anchor healing columns `pre_context` / `post_context` / `is_healed`; `ON DELETE CASCADE` |
| `reading_stats` | **Unused** | Feature never wired up; table kept per no-drop rule — do not build on it without a plan |

⚠️ Never use `ConflictAlgorithm.replace` on `books` — it cascade-deletes bookmarks/highlights (historical data-loss incident; see comments in `database_service.dart`).

## 5. Storage Split

| Store | Holds |
|---|---|
| SQLite | Books, positions, bookmarks, highlights (all user-created data) |
| SharedPreferences | UI config only (font size, theme, brightness, sort prefs) — debounced for slider input |
| `flutter_secure_storage` | Salted PIN hash (salt, iterations) and retry-lockout state only; there is no encryption key |
| Disk cache | Covers found in the books (`covers/`, LRU, ≤100 MB, an empty file = none found; filled by `OwnBookCovers` one book at a time, deleted with the book) and working copies of books opened through Android content URIs (`book_copies/`, LRU, ≤500 MB) |

## 6. Feature Flags (Free vs Pro)

No feature is paid today. The private shelf is free and gated only by its
PIN / biometric unlock. `FeatureManager.proSurfacesEnabled` is `false`, which
hides every upgrade prompt, and "Pro" is a local flag that debug builds always
turn on. The app is fully offline, with no subscription backend. What has to
change before anything is sold is in [`docs/BACKLOG.md`](docs/BACKLOG.md).
