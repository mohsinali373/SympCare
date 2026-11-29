# 50% submission milestone — acceptance evidence

**Scope update:** the user explicitly approved SQLite for the local 50% submission and deferred Firebase. Firebase setup is no longer a milestone blocker. See [latest SQLite submission status](SQLITE_SUBMISSION_STATUS.md) for current tests and remaining runtime checks; earlier pending-Firebase wording below is historical.

This milestone is **complete database + working Flutter frontend**, using labeled demo results until the final trained/validated model phase. It must not be signed off from source-code volume alone. The following is the current evidence, not a completion claim.

| Acceptance area | Evidence available | Sign-off status |
|---|---|---|
| Database schema/migrations | Four atomic migrations, profile/context, symptom metadata, report/history, guidance, disease catalog/model registry | Direct tests pass |
| Relationships/indexes/seeds | FK/cascade checks, account isolation, idempotency/rollback tests, 10 symptoms and 3 sourced guidance entries | Direct tests pass |
| Backend interfaces | Auth/profile/catalog/NLP/assessment/history/PDF endpoints and OpenAPI snapshot | Service tests pass; HTTP integration tests skipped |
| UI design system | Shared Material 3 theme, teal/navy/mint tokens, original decorative vector painter, consistent controls/cards | Dart parsed/formatted; no visual runtime sign-off |
| Auth and dashboard | Validated forms, backend client injection, responsive dashboard, actual saved counts, empty states | Widget workflow test written; not executed |
| Assessment | Symptom search/categories/chips, confirmed NLP suggestions, severity/duration, consent and back/next | Source ready; runtime verification pending |
| Results/history/profile | SHAP display, status labeling, descriptions/precautions, PDF print/export action, delete confirmation, saved history/profile | Source ready; device/export interaction testing pending |
| Platform targets | Official local Flutter Android template sources, Kotlin activity/Gradle config/resources and Flutter web bootstrap host | Engine/Gradle artifacts and builds pending |
| Mobile/tablet layouts | 375×812, 812×375 and 1200×850 layout tests prepared | Not run; accessibility/large-text/device checks pending |
| Desktop installation | Copy installer and launch/setup scripts | Not executed: Desktop is outside writable roots |

## Work added for this milestone pass

Dashboard redesigned with a dark teal hero, mint action button, original code-native orbit illustration, consistent metric cards, contextual empty state and three-step explanation. The metric cards use actual assessment/profile data. The sign-in form is first on small screens, and the large status badge collapses on phones. Category filters and empty-search feedback were added. Step navigation resets scroll position. Shared tokens standardize controls, card borders and minimum touch sizes.

The app accepts an injected API client, enabling a full signup → symptom selection → consent → save → reopen-history widget test. API-client tests cover expired-session clearing and no-content deletes. These tests are prepared but are not counted as passed.

## Exact remaining blocker

The local Flutter SDK exists, but the required Google storage artifact download fails with host lookup/network restrictions. The current approval policy rejects escalated shell downloads. Consequently Flutter dependency resolution, analyzer, widget tests, actual UI screenshots and Android/web compilation cannot be verified here. The previous HTTP test client also hangs in this restricted host. No fabricated screenshot, APK or successful runtime result is supplied.

Once the runtime has network access, run `scripts/Setup-Mobile.ps1`, `scripts/Test-Backend.ps1 -IncludeHttp`, then the backend/mobile launchers. Finish the 375px/landscape/tablet/large-text/accessibility check and a signup-to-report manual walkthrough. Desktop copy additionally needs a filesystem grant covering the user's Desktop or user execution of `Install-OnDesktop.ps1`.

Firebase primary deployment is still pending project access. The local SQLite implementation is an explicit proposal-permitted alternative, not a claim that cloud Firebase is connected. Kaggle remains Provisional — Pending Supervisor Approval and is not trained; the 50% UI demonstration must retain the synthetic label.
