# Project Progress

- **References:** 46 PNGs inventoried in `docs/design_reference/`; Figma prototype connections were not verified.
- **Phase 1:** Complete. Theme, reusable controls, splash/welcome, local authentication with back navigation from Login and Create Account, profile editing, account-specific persistence, and four-tab navigation are implemented.
- **Phase 2:** Complete. Home, transactions/history, and savings goals use persistent structured records and integer-centavo calculations.
- **Phase 3:** Complete. All nine quests, progress and period handling, persistent XP/levels/history, five achievements, detail overlays, history/goals/deposit actions, and isolated opt-in demo data are implemented.
- **Smart Savings enhancement:** Complete. Home shows total, available, and goal-allocated savings; users can allocate/release funds, preview goal plans, view savings suggestions and three data-driven charts, and confirm round-up deposits.
- **Currency input refinement:** Shared PHP amount fields insert thousands separators while preserving editing and cursor behavior, accept formatted pasted values, and normalize valid amounts to two decimal places on blur/submission. Parsing accepts grouped values; existing transaction and goal amounts use the shared input formatter, while displays continue to use the PHP currency formatter.
- **Persistence/security:** SharedPreferences stores versioned JSON through a repository. Passwords are stored only as salted PBKDF2-HMAC-SHA256 hashes; local-only authentication is an academic prototype, not production credential storage.
- **Goal onboarding:** Optional profile goal values remain drafts until a user explicitly saves a goal; the saved draft pre-fills the Phase 2 goal form.
- **Dependencies:** Phase 3 added none. Existing dependencies: `shared_preferences ^2.5.6`, `provider ^6.1.6`, `cryptography ^2.9.0`, `cryptography_flutter ^2.3.4`, and `material_ui ^1.13.0`.

## Quests and rewards

- Daily, Weekly, and Milestone tabs include the nine reference quests, progress cards, detail overlays, start/abandon flows where applicable, and links to deposits, transaction history, and goals.
- Periods use local midnight and Monday-start weeks. Deposit-based progress is derived from qualifying deposits; XP awards are persisted once per quest period.
- Rewards show total XP, Level 1 at 0 XP with 100 XP per level, XP history, and the five rule-defined achievements.
- Demo data is available only through the separate opt-in demo account; normal registrations remain empty.

## Smart Savings

- Internal allocations are persisted separately from external transactions: they do not change total savings, count as deposits, award deposit XP, or appear in transaction-based charts. Goal progress includes linked transactions and internal allocations.
- Allocation/release respects available savings and goal target headroom. Archiving releases the remaining allocation without deleting transaction history. Older records migrate with no allocation history; archived legacy allocations are released and active allocations are reconciled if needed to avoid negative available savings.
- Goal plans use available savings, selected priority/secondary goals, and percentage presets or custom percentages. Target caps and rounding leave unused funds available. Daily/weekly suggestions require a deadline; the amount is rounded up to cents.
- The round-up calculator stores no expense. A suggested difference becomes a deposit only after explicit confirmation that the money was set aside.
- Seven-day savings growth, savings distribution, and weekly deposits-versus-withdrawals charts use account transaction and allocation data as applicable; empty states are provided.

## Validation

- `flutter analyze` — passed; no issues found.
- `flutter test` — passed; all 44 tests.
- Currency input tests cover grouping, cursor/selection behavior, separator deletion, pasted values, over-precision validation, normalization, and focus loss.
- Focused Smart Savings flows and financial invariants are covered by tests, including migration, allocation caps/rounding, suggestions, chart calculations, round-up confirmation, and reward consistency.
- No dependencies were added. No web build or Android tooling was run.

## Final usability audit

- Home **View goals** now selects the existing Milestones tab instead of opening the goal form. Milestones has an **Archived** filter; archived goal details retain history and are view-only.
- Allocation/release now explain internal movement and disabled states, cap entry at available balance/goal headroom, validate amounts, require confirmation, and show success feedback. Allocation planning reports when no savings are available.
- Invalid round-up amounts show inline validation rather than leaving the confirmation action silently disabled.
- Widget regression tests exercise Home-to-goals navigation, archive/history access, allocation and release validation/confirmation, and invalid round-up input.
- Final `flutter analyze` passed; `flutter test` passed all 40 tests. Chrome and Android were not manually verified.

## Known issues and implementation interpretations

- Prototype connections remain unverified. Daily ₱20 and weekly savings/challenge quests are active by default; deposit recording, review, and milestone quests require starting where the reference indicates.
- Earlier activity in the same eligible period counts after a quest is started. Abandoned quests may restart in-period; earned XP and achievements remain after later edits reduce progress.
- Emergency Fund progress uses 50% of that goal's target; 75% progress uses the highest non-archived goal. Full reward and interpretation details are in `BUSINESS_RULES.md`.
- The Rewards reference's Level 2 140/250 sample conflicts with the approved 100-XP level rule; the explicit rule is implemented.
- Goal target dates/descriptions remain informational. Palette values and system serif/sans-serif typography are approximations, not measured Figma tokens.
- SharedPreferences/browser local storage is inspectable and editable; this prototype is not suitable for real credentials or financial records.
- Allocation presets operate on current available savings; this is an implementation interpretation. Internal allocation can complete a savings goal, while deposit XP remains transaction-based.

## Manual Chrome verification

1. Run `flutter run -d chrome`; verify restored login and the approximately 1.2-second cold-start splash.
2. At 393 × 895 logical pixels, verify all four tabs, quest detail overlays, responsive scrolling, Rewards, and achievement detail overlays.
3. Use a demo account to verify sample progress and XP; register a normal account and confirm it starts empty.
4. Start Review Spending, visit transaction history, and verify the once-per-day XP reward. Add deposits and confirm daily/weekly progress updates.
5. Refresh Chrome and confirm quest state, XP history, achievements, and financial data persist per account.
6. Confirm available quest periods use local midnight/Monday boundaries; visual spot-check only unless using fixed-clock tests.

## Next

Smart Savings enhancement is complete. Chrome has not been manually run; follow the manual verification steps above when ready. Await approval before any further implementation.
