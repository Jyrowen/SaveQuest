# SaveQuest Project Specification

## Purpose and scope

SaveQuest is a local personal-savings tracker with gamification. It records activity only; it does not transfer money, connect to banks, or require internet access for core features.

## Confirmed requirements

- Flutter for Chrome and Android; responsive, keyboard-safe layouts and ordinary back navigation.
- Local registration/login, profile setup/edit/logout, and persistent account-specific records. Never store plaintext passwords.
- Persist structured JSON through SharedPreferences behind a repository layer; use Provider for centralized app state.
- Hash passwords with per-account random salts and PBKDF2 using a maintained, web/Android-compatible Dart package. This local-only authentication is an academic prototype, not production authentication.
- Currency is PHP; amounts use integer centavos.
- Home totals and summaries must be calculated from actual records.
- Transactions: deposit/withdrawal, view/edit/delete with confirmation, All/Deposits/Withdrawals filters, optional goal assignment, validation, and no negative available savings.
- Calculate total and goal savings from transaction history using integer centavos. Goal-linked withdrawals reduce both totals; goal completion is derived from saved amount and target.
- Goals: create/view/edit; Active/Completed; target, saved amount, progress; deposit/withdraw; pause/archive where represented. Archiving retains financial history, paused goals retain savings, and goals below target return to Active.
- Quests: Daily/Weekly/Milestone; all nine reference quests; detail overlays, applicable start/abandon actions, activity-based progress, date boundaries, automatic XP, and no duplicate rewards.
- Rewards: XP, level/progress, XP history, and First Deposit, Consistency, Goal Getter, Quest Champion, Streak Keeper with activity-based locked states.
- The optional demo account is separate from ordinary accounts; its sample records never prefill a normal registration.
- Home displays total, available, and goal-allocated savings. Internal allocation/release is recorded separately from deposits and withdrawals; it must not change total savings, count toward deposit quests, or appear as external chart activity. Archiving releases remaining allocation without deleting transaction history.
- Smart Savings includes a seven-day savings-balance chart, available/goal distribution donut, current-week deposit/withdrawal chart, and a manual round-up calculator. Round-up deposits require explicit confirmation that the user set aside the suggested difference.
- Goal planning provides daily/weekly savings suggestions when a deadline exists. Allocation plans offer Balanced 50/30/20, Goal-focused 70/20/10, Flexible 30/20/50, and custom priority/secondary percentages, with preview, confirmation, target caps, and remaining funds kept available.
- Daily quest periods reset at local midnight; weekly periods reset Monday at local midnight. Savings quests count qualifying deposits. A started Review Spending quest completes when transaction history is visited.
- Award XP automatically once per eligible quest period. Level 1 starts at 0 XP; each subsequent level requires 100 additional XP. Preserve the rewards displayed on the reference quests.
- Goal-linked withdrawals reduce both the goal's saved amount and total savings. A completed goal becomes active again if its saved amount falls below target. Paused goals retain savings and can resume. Archived goals retain financial records and are excluded from active goals.
- Emergency Fund quest matching is case-insensitive. Achievement conditions: First Deposit = first valid deposit; Consistency = deposits on three distinct calendar days; Goal Getter = first completed goal; Quest Champion = three completed daily quests; Streak Keeper = deposits on seven consecutive calendar days.
- Money uses integer centavos (or another exact integer unit). New accounts start empty. Demo data is optional and isolated from ordinary accounts.
- Preserve the SaveQuest identity, piggy-bank logo, warm gold/cream palette, screen hierarchy, and four-tab navigation. Implement widgets; never use full screenshots as app backgrounds.

## Workspace and references observed

Initial inspection found a fresh Flutter counter app. The implementation now uses the dependencies listed below and includes the required app modules. There are 46 PNG references in `docs/design_reference/`, with no nested folders shown by the workspace listing. The screenshots are the visual source of truth. The Figma design/prototype connections were not verified.

## Inferred behavior

- Use a small repository layer for persistence and one simple centralized state solution.
- Quest/achievement progress is derived from dated user activity; implementation interpretations and remaining uncertainty are recorded in `BUSINESS_RULES.md`.
- Reference screenshots contain illustrative sample data; normal accounts must not be prefilled with it.
- The first-goal values collected during Phase 1 profile setup are onboarding draft data only; Phase 2 pre-fills them into the goal form, and the user explicitly saves to create a goal.
- Preset percentages are applied to currently available savings; unselected/target-capped portions remain available. No daily/weekly suggestion is invented when a goal has no deadline. See `BUSINESS_RULES.md` for calculations and migration behavior.

## Selected minimal dependencies

- Keep `material_ui` for Material widgets supported by the installed Flutter SDK; add `shared_preferences` for local persistence and `provider` for simple app state.
- Use `cryptography` PBKDF2 with `cryptography_flutter` for native acceleration. Package metadata verified: `cryptography` 2.9.0 requires Dart >=3.3 and documents browser Web Crypto support; `cryptography_flutter` 2.3.4 requires Dart >=3.3 / Flutter >=3.13 and supports Android. The project environment is Flutter 3.50.1 / Dart 3.14.0.
- Current implementation parameters are PBKDF2-HMAC-SHA256, 600,000 iterations, a fresh 16-byte salt, and a 256-bit derived hash. These are engineering choices, not design requirements; benchmark on target devices before changing them.
- `cupertino_icons` was removed because Phase 1 uses no Cupertino icons. No backend, Firebase, banking, cloud sync, paid API, or other package is used.

## Reference discrepancy

The Rewards reference sample shows Level 2 at 140/250 XP, while the approved implementation rule is 100 XP per level. Treat the screenshot's level/progress numbers as sample data; the implementation follows the explicit 100-XP rule.

## Four-phase implementation plan

1. **Foundation, theme, authentication, navigation:** app structure, design tokens, local account/profile flow, persistence boundary, shared shell and navigation.
2. **Dashboard, transactions, savings goals:** derived balances, transaction CRUD/history, goals and goal-linked activity.
3. **Quests, rewards, achievements, demo data:** nine quests, progress/XP rules, five achievements, optional isolated demo dataset.
4. **Integration testing, visual corrections, README:** verify end-to-end flows and persistence, compare layouts to references, document setup/run steps, capture actual app screenshots.

## Reference frame inventory

Each row records visible purpose and likely interactions. Reusable component labels are proposals; prototype wiring is unverified.

| Frame | Module / purpose | Likely interaction | Reusable screen or overlay |
|---|---|---|---|
| `Splash.png` | Brand/loading entry | Continue to welcome or session route | Splash screen |
| `Welcome.png` | Product introduction | Sign up or log in | Welcome screen |
| `Create account.png` | Enter account credentials | Validate and submit | Authentication form |
| `Log in.png` | Authenticate account | Validate and submit | Authentication form |
| `Profile setup.png` | Set display name and optional first goal | Continue or skip | Profile setup form |
| `Edit profile.png` | Edit name and username | Save changes | Profile form |
| `Profile.png` | Profile, currency, logout | Edit profile or log out | Profile screen |
| `Home.png` | Savings, goal, XP, daily quest, recent activity | Add savings, withdraw, view history, open profile | Home dashboard |
| `Home · Save at least ₱20 today.png` | Daily quest detail over blurred Home | Add savings, abandon, dismiss | Quest detail sheet |
| `Add deposit.png` | Record deposit details | Select amount/category/goal/date/note; save | Transaction form |
| `Add withdrawal.png` | Record withdrawal details | Select amount/category/goal/date/note; save | Transaction form |
| `Edit transaction.png` | Modify existing transaction | Save changes | Transaction form |
| `Delete transaction confirmation.png` | Confirm deletion | Keep or delete | Confirmation sheet |
| `History — All.png` | Browse all activity | Filter or open transaction | Transaction history |
| `History — Deposits.png` | Browse deposits | Filter or open transaction | Transaction history |
| `History — Withdrawals.png` | Browse withdrawals | Filter or open transaction | Transaction history |
| `Transaction details — Home.png` | View transaction opened from Home | Edit, delete, dismiss | Transaction detail sheet |
| `Transaction details — All.png` | View transaction from All history | Edit, delete, dismiss | Transaction detail sheet |
| `Transaction details — Deposits.png` | View deposit from filtered history | Edit, delete, dismiss | Transaction detail sheet |
| `Transaction details — Withdrawals.png` | View withdrawal from filtered history | Edit, delete, dismiss | Transaction detail sheet |
| `Milestones — Active.png` | Active goals and saved summary | Open goal or create goal | Milestones screen |
| `Milestones — Completed.png` | Completed goals tab and empty state | Switch tab; inspect listed goals | Milestones screen |
| `Create savings goal.png` | Define a goal and optional details | Save goal | Goal form |
| `Edit savings goal.png` | Change goal details | Save changes | Goal form |
| `Goal details — Emergency Fund.png` | Goal progress and actions | Deposit, withdraw, edit, pause, archive | Goal detail screen |
| `Goal details — New Headphones.png` | Goal progress and linked transactions | Goal actions or inspect activity | Goal detail screen |
| `Goal details — Travel fund.png` | Empty goal progress state | Use goal actions | Goal detail screen |
| `Archive savings goal confirmation.png` | Confirm archive; savings remain recorded | Keep or archive | Archive confirmation |
| `Quests · Daily.png` | Daily quests and XP summary | Open quest or profile | Quest list |
| `Quests · Weekly.png` | Weekly quests and progress | Open quest | Quest list |
| `Quests · Milestone.png` | Goal-related quests | Open quest | Quest list |
| `Quest · Save at least ₱20 today.png` | Daily savings quest details | Add savings, abandon, dismiss | Quest detail sheet |
| `Quest · Record a savings deposit.png` | Deposit quest details | Start quest or dismiss | Quest detail sheet |
| `Quest · Review personal spending.png` | Spending-review quest details | Review history or start quest | Quest detail sheet |
| `Quest · Save ₱100 within one week.png` | Weekly amount quest details | Add savings or abandon | Quest detail sheet |
| `Quest · Record savings on three different days.png` | Weekly activity quest details | Start or abandon | Quest detail sheet |
| `Quest · Reach 50% of Emergency Fund.png` | Goal-threshold quest details | View goals or start quest | Quest detail sheet |
| `Quest · Reach 75% of a savings goal.png` | Goal-threshold quest details | View goals or start quest | Quest detail sheet |
| `Quest · Complete your first savings goal.png` | First completed-goal quest details | View goals or start quest | Quest detail sheet |
| `Quest · Complete three daily challenges.png` | Weekly quest-count details | View daily quests or abandon | Quest detail sheet |
| `Rewards.png` | XP, level, achievements, XP history | Open achievement or profile | Rewards screen |
| `Achievement · First Deposit.png` | Unlocked achievement detail | Return to rewards | Achievement sheet |
| `Achievement · Consistency.png` | Locked achievement detail | Dismiss or return | Achievement sheet |
| `Achievement · Goal Getter.png` | Locked achievement detail | Dismiss or return | Achievement sheet |
| `Achievement · Quest Champion.png` | Locked achievement detail | Dismiss or return | Achievement sheet |
| `Achievement · Streak Keeper.png` | Locked achievement detail | Dismiss or return | Achievement sheet |
