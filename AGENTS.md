# AGENTS.md

This file provides guidance to AI coding agents (Claude Code, Codex, Copilot) when working with code in this repository.

OffMoney is an offline Flutter app for Android (Flutter 3.41.6, Dart 3.11) for personal monthly finance, with deterministic rules and no AI, plus a local browser build to view the data on a computer. Identifiers, docs and commits are in English; the UI is in Brazilian Portuguese.

## Commands

Generated code (Drift `*.g.dart` and `lib/presentation/l10n/generated/`) is git-ignored. Regenerate after cloning and whenever tables or `.arb` strings change:

```bash
flutter pub get
dart run build_runner build
flutter gen-l10n
```

Checks (the same ones CI runs; all must pass before pushing):

```bash
flutter analyze                           # very_good_analysis, zero issues
flutter test --coverage
dart run tool/check_domain_coverage.dart  # fails unless lib/domain has 100% line coverage
```

- Single test file: `flutter test test/domain/money_test.dart`; single test: add `--plain-name "<test description>"`.
- Integration test (needs a device or emulator): `flutter test integration_test`.
- CI sets `TZ=America/Sao_Paulo`: one test (local "today" vs UTC) only runs in a time zone behind UTC.
- Schema change: raise `schemaVersion` in `lib/data/offmoney_database.dart`, write the step in `stepByStep`, then `dart run drift_dev make-migrations` (schemas live in `drift_schemas/`; it regenerates `lib/data/offmoney_database.steps.dart` and `test/drift/offmoney/generated/`, and `test/drift/offmoney/migration_test.dart` is hand-written). A new column goes last in its table with its constraints on the column, so `addColumn` gives an upgraded database the same schema as a new one.
- Debug builds install as `com.azevedo1z.gemify.debug` ("OffMoney Dev"). Release builds need `android/key.properties` (git-ignored) and fail without it.
- Web (computer viewer): `flutter build web --dart-define=OFFMONEY_READ_ONLY=true --no-web-resources-cdn`, then `dart run tool/serve_web.dart [port]`, which serves `build/web` on `127.0.0.1` only (default port 47817, never `localhost`: the browser origin holds the data, and `localhost` can also resolve to `::1`, where another program could listen), refuses paths outside the folder, answers GET/HEAD with `Last-Modified`/304, and sends the security headers in `securityHeaders` (the same CSP is in `web/index.html`). `web/flutter_bootstrap.js` points CanvasKit and the engine's fallback fonts at the local server; `web/fallback-fonts/` holds, at the engine's own paths, the Roboto, Noto Sans Symbols and Noto Color Emoji files it would otherwise download from Google, so Android keeps the system Roboto. The engine retries a fallback font on every layout after an HTTP error but never after a file it cannot parse, so the server answers any missing `fallback-fonts/` path with an empty file (characters only those fonts cover render as boxes), and `test/web/web_assets_test.dart` checks against the installed web engine that every default font it asks for is served, and pins the SHA-256 of those fonts and of `web/sqlite3.wasm`; their licenses are registered by `registerWebFontLicenses` on web only. `web/sqlite3.wasm` must match the locked `sqlite3` package (the same test pins the version) and `web/drift_worker.js` is compiled from `web/drift_worker.dart` (`dart compile js -O4 --no-source-maps web/drift_worker.dart -o web/drift_worker.js`; CI recompiles and diffs it); replace both after upgrading `drift` or `sqlite3`, or the browser fails to open the database with a WebAssembly `LinkError`.

## Architecture

Clean architecture with dependencies pointing inward: `presentation -> application -> domain`, and `data` implements the `application` ports.

- `lib/domain/`: pure Dart business rules. No Flutter, Drift or `intl` imports, and no clock reads (`today` is always passed in). `Money` is integer cents; never use `double`. A `PaymentCard` has a name and a `CardColor`; only an `InstallmentExpense` points to one, by `cardId`, so a rename or a new color shows everywhere. Totals (`MonthSummary`) are derived from the items on every read, never stored. `ExpenseOrdering` sorts the items; each category has a default order plus the alternatives in `ExpenseOrder`, and ties always fall back to the default order, then the id. `ExpenseQuery` is the search rule: every word of the text, normalized by `Names.key`, must appear in the expense name (never in a card name). `MonthClosing.plan` computes a `ClosePlan` (fixed expenses kept, installments advancing or finishing, variables cleared, next reference and income) or a `CloseError`; the same plan feeds both the close preview screen and the write.
- `lib/application/`: use cases as callable classes in `month_actions.dart` (`SaveExpense`, `CheckExpense`, `PrepareClose`, `ConfirmClose`, ...), `SaveCard` and `ArchiveCard` in `card_actions.dart`, the `MonthRepository` and `CardRepository` ports, `Clock` (`systemClock` returns UTC; `todayFrom` converts to the local date), the rejection exceptions, `ReadOnlyMonthRepository` and `ReadOnlyCardRepository` (decorators that throw `ReadOnlyException` on every write except `ensureOpenMonth` and `replaceAll`, used by the read-only build), and backup (`backup_codec.dart` validates a whole JSON file into a `BackupSnapshot` or a `BackupProblem` before anything is replaced; it writes version 2, with the cards, and still reads version 1).
- `lib/data/`: Drift `OffMoneyDatabase` (tables `months`, `cards`, `expenses`, `change_log`), `DriftMonthRepository` and `DriftCardRepository`, both over the same database and logging through `ChangeLogWriter`. Cards are archived, never deleted, so an installment never loses its card. Every write runs in one transaction and appends a `change_log` row with before/after JSON, except `ensureOpenMonth`, which creates the first empty month unlogged. CHECK constraints, foreign keys and the partial unique index `one_open_month` repeat the domain rules as a second line of defense. `applyClose` closes the month only if it is still open, otherwise it throws `CloseConflictException`, so a repeated confirmation writes nothing.
- `lib/presentation/`: Riverpod (`flutter_riverpod` 2.x) providers in `providers.dart` wire the use cases. `monthRepositoryProvider`, `cardRepositoryProvider`, `themeModeStoreProvider`, `clockProvider` and `readOnlyProvider` are overridden at startup (`startup.dart`, called from `main.dart`), which also ensures an open month exists. `main.dart` reads `OFFMONEY_READ_ONLY`; when it is true, `startApp` wraps both repositories in the read-only decorators and `readOnlyProvider` makes the open month screen hide every edit action (backup import stays). `kIsWeb` is read only in `main.dart` (to register the web fallback font licenses before the providers exist) and in `providers.dart`: `shareTargetProvider` picks the share sheet on Android and copy to clipboard on web (`ShareMonthButton`), since share_plus on web can fall back to a `mailto:` link, and `backupFilesProvider` picks `DownloadBackupFiles` on web, where a save is a browser download that always completes. Screens watch repository streams (`openMonthProvider`, `monthProvider`, `closedMonthsProvider`, `cardsProvider`); both month screens wrap their page in `MonthLoader`, which waits for the month and the cards and passes the cards down as a plain map. `expenseOrdersProvider` holds the order chosen per category in memory only (not overridden, not persisted), read by `MonthScaffold` for the open and closed month screens alike; the share text and the close preview always use the default order. `MonthScaffold` receives the edit actions as one `MonthEditing` (null on the closed month and in read-only mode, which hides the add buttons, the floating button, the income and expense taps and "Fechar mês"), and owns the search as local widget state (not a provider), so the text lives only while the search is open on that screen; while it filters, `MonthView` shows only the matches and the scaffold hides the add buttons, "Fechar mês" and the Saldo bar. On wide screens every page stays at most `Metrics.maxContentWidth` (720) wide and centered: the theme's `centeredPageTransitions` wraps each page in `ContentWidth`, so dialogs and menus still cover the whole window. An action that can fail runs through `guarded` (`shared/failure.dart`), which reports the error and shows the given message. Every UI string goes in `lib/presentation/l10n/app_pt.arb`.

Domain invariants: exactly one open month at a time; categories always in the order income, fixed, installment, variable; the audit line is `(Entrada) - (Fixos + Parcelados + Variáveis) = Saldo`; a close is irreversible and atomic; variable expenses are dated and never in the future.

## Tests

- `test/` mirrors `lib/` by layer. `test/application/acceptance_test.dart` runs full monthly cycles and checks every total to the cent.
- Test doubles in `test/support/`: `MemoryRepository` is the real `DriftMonthRepository` (`repository`) and `DriftCardRepository` (`cards`) over one in-memory SQLite database with a controllable `TestClock` (starts at 2026-11-07); `HoldableRepository` can hold writes to test in-flight UI states; `builders.dart` builds domain objects.
- Widget tests use `testApp(...)` from `app_harness.dart`, which pumps `OffMoneyApp` with all providers overridden, plus a `seed` callback to prepare data; use `app.wait(...)` to await database futures inside a widget test.
- Test data is invented (`sample_cycle.dart`). The repo is public: never put the owner's real names or amounts in it.

## Conventions

- No comments in hand-written code.
- Every behavior change comes with a test in the right layer.
- Commits follow Conventional Commits in English; GitHub Release notes are built from the subjects (`tool/release_notes.sh`), so write them for the release reader. There is no changelog file.
- Release: set `version: X.Y.Z+N` in `pubspec.yaml` (`N` must increase), commit `chore(release): vX.Y.Z`, push, then push tag `vX.Y.Z`. The release workflow rejects a tag that does not match `pubspec.yaml`.
