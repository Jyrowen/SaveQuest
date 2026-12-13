# Project Progress

- **References:** 46 PNGs inventoried in `docs/design_reference/`; Figma prototype connections were not verified.
- **Phase 1:** Complete. Theme, reusable controls, splash/welcome, local authentication, profile editing, account-specific persistence, and four-tab navigation are implemented.
- **Phase 2:** Complete. Home, transactions/history, and savings goals use persistent structured records and integer-centavo calculations.
- **Phase 3:** Complete. All nine quests, progress and period handling, persistent XP/levels/history, five achievements, detail overlays, history/goals/deposit actions, and isolated opt-in demo data are implemented.
- **Persistence/security:** SharedPreferences stores versioned JSON through a repository. Passwords are stored only as salted PBKDF2-HMAC-SHA256 hashes; local-only authentication is an academic prototype, not production credential storage.
- **Goal onboarding:** Optional profile goal values remain drafts until a user explicitly saves a goal; the saved draft pre-fills the Phase 2 goal form.
- **Dependencies:** Phase 3 added none. Existing dependencies: `shared_preferences ^2.5.6`, `provider ^6.1.6`, `cryptography ^2.9.0`, `cryptography_flutter ^2.3.4`, and `material_ui ^1.13.0`.

## Phase 3 features

- Daily, Weekly, and Milestone tabs include the nine reference quests, progress cards, detail overlays, start/abandon flows where applicable, and links to deposits, transaction history, and goals.
- Periods use local midnight and Monday-start weeks. Deposit-based progress is derived from qualifying deposits; XP awards are persisted once per quest period.
- Rewards show total XP, Level 1 at 0 XP with 100 XP per level, XP history, and the five rule-defined achievements.
- Demo data is available only through the separate opt-in demo account; normal registrations remain empty.

## Validation

- `flutter analyze` — passed; no issues found.
- `flutter test` — passed; all 25 tests.
- Focused quest/rewards tests — passed; all 9 tests.
- No dependencies were added, so `flutter pub get` was not needed. No web build or Android tooling was run.

## Known issues and implementation interpretations

- Prototype connections remain unverified. Daily ₱20 and weekly savings/challenge quests are active by default; deposit recording, review, and milestone quests require starting where the reference indicates.
- Earlier activity in the same eligible period counts after a quest is started. Abandoned quests may restart in-period; earned XP and achievements remain after later edits reduce progress.
- Emergency Fund progress uses 50% of that goal's target; 75% progress uses the highest non-archived goal. Full reward and interpretation details are in `BUSINESS_RULES.md`.
- The Rewards reference's Level 2 140/250 sample conflicts with the approved 100-XP level rule; the explicit rule is implemented.
- Goal target dates/descriptions remain informational. Palette values and system serif/sans-serif typography are approximations, not measured Figma tokens.
- SharedPreferences/browser local storage is inspectable and editable; this prototype is not suitable for real credentials or financial records.

## Manual Chrome verification

1. Run `flutter run -d chrome`; verify restored login and the approximately 1.2-second cold-start splash.
2. At 393 × 895 logical pixels, verify all four tabs, quest detail overlays, responsive scrolling, Rewards, and achievement detail overlays.
3. Use a demo account to verify sample progress and XP; register a normal account and confirm it starts empty.
4. Start Review Spending, visit transaction history, and verify the once-per-day XP reward. Add deposits and confirm daily/weekly progress updates.
5. Refresh Chrome and confirm quest state, XP history, achievements, and financial data persist per account.
6. Confirm available quest periods use local midnight/Monday boundaries; visual spot-check only unless using fixed-clock tests.

## Next

Await approval before starting Phase 4: integration testing, visual corrections, README, and actual application screenshots. Chrome has not yet been manually run.
