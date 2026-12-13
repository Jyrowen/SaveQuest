# Business Rules

## Confirmed

- Use PHP and store monetary values as integer centavos; reject invalid amounts and any operation that would make available savings negative.
- Calculate total and goal savings from transaction history. Goal completion is derived from saved amount meeting the target, so withdrawals or target edits can return a goal to Active.
- New accounts have empty savings records. Demo data is opt-in and isolated from normal accounts.
- Persist structured JSON through SharedPreferences and a repository layer; centralize app state with Provider. Local-only account passwords are salted and PBKDF2-hashed; plaintext is never stored. The current implementation uses PBKDF2-HMAC-SHA256 with 600,000 iterations, a random 16-byte salt, and a 256-bit derived hash; benchmark before changing these implementation parameters. This is not production authentication.
- Transactions support deposits, withdrawals, optional goal assignment, All/Deposits/Withdrawals history, edit, and confirmed delete. Recalculate affected totals after edits/deletions.
- Goals support create/view/edit, Active/Completed, target/saved/progress, deposit/withdrawal, and represented pause/archive behavior. Goal-linked withdrawals reduce both goal savings and total savings. A completed goal becomes active if it falls below target again. Paused goals retain savings and can resume. Archived goals retain financial records and are excluded from active goals.
- Implement the nine quests named in `PROJECT_SPEC.md`, their reference detail overlays, applicable start/abandon controls, and activity-based progress. Daily periods reset at local midnight; weekly periods reset Monday at local midnight. Savings quests count qualifying deposits. Review Spending completes after the user starts it and visits transaction history.
- Automatically award XP once per eligible quest period; prevent duplicate rewards. Level 1 begins at 0 XP and each level requires 100 additional XP. Preserve the reward amounts shown by the reference quests.
- Achievement rules: First Deposit = first valid deposit; Consistency = deposits on three distinct calendar days; Goal Getter = first completed goal; Quest Champion = three completed daily quests; Streak Keeper = deposits on seven consecutive calendar days.
- Emergency Fund quest matches a goal named Emergency Fund case-insensitively.
- Phase 1 profile setup may collect a first-goal name and amount, but stores them as onboarding draft data. New account goal records remain empty until the user explicitly saves a goal in Phase 2; the draft pre-fills that form.
- Quest reward values shown in the references: daily quests = 20 XP each; weekly quests = 100 XP each; milestones = 50 XP for Emergency Fund 50%, 50 XP for any goal at 75%, and 150 XP for the first completed goal.
- Quest completions, XP history, started/abandoned quest state, and unlocked achievements are stored inside the owning account's records. XP is permanent once awarded and is never duplicated for the same quest period.
- Demo data is available only through the opt-in demo account, which is stored separately from ordinary accounts. New registrations remain empty.
- Total savings remains derived only from external deposits and withdrawals. Available savings = total savings − active goal allocations; goal allocations include goal-linked transaction balances and internal allocation movements. Internal movements are persisted separately, recorded in goal allocation history, and never become deposits/withdrawals or count toward deposit quests/charts.
- Internal allocation cannot exceed available savings or a goal's remaining target. Releasing funds reduces that goal's allocation and increases available savings; neither operation changes total savings. Preset application is previewed and explicitly confirmed. Archiving releases the remaining goal allocation while retaining transaction/allocation history.
- Smart Savings charts use account transaction data: seven local calendar-day ending balances, current Monday-start week's deposits/withdrawals, and available-plus-active-goal distribution. Internal movements do not change balances or appear as external chart activity.
- Round-up uses manually entered expense values and ₱10/₱100/₱1,000 increments. It records no expense; the suggested difference becomes a deposit only after explicit confirmation that the user set it aside.

## Phase 3 progress interpretations

- Daily “Save at least ₱20” and weekly “Save ₱100”, “three different days”, and “three daily challenges” are active by default, matching their visible reference states. “Record a savings deposit”, “Review personal spending”, and milestone quests require starting where the reference shows an available/start action.
- Deposit progress sums qualifying deposits in the current local day/week; withdrawals do not subtract from quest progress. The three-day quest counts distinct local calendar days. The weekly challenge counts completed daily quest rewards during the Monday-start week.
- Emergency Fund progress uses 50% of that goal's target; the 75% quest uses the highest progress among non-archived goals. Review Spending completes only after start and a visit to transaction history.
- Inferred: deposits already recorded within the eligible day/week count after a quest is started. Abandoned quests may be restarted during the same period. Completed rewards and unlocked achievements are retained if later transaction/goal edits reduce current progress.
- Inferred: preset percentages apply to the currently available savings; priority and secondary shares are rounded down to whole centavos, target-limited excess stays available, and any unselected share remains available. Custom priority and secondary percentages may sum to less than 100%; the remainder stays available.
- Inferred: no daily/weekly goal suggestion is shown without a deadline rather than inventing a time horizon. With a deadline, calendar days are counted inclusively through the target date; daily and weekly amounts round up to centavos.
- Backward-compatible migration defaults missing allocation history to empty. Legacy archived goal balances receive a recorded release; if older unassigned withdrawals left active goal allocations greater than total savings, recorded migration releases reduce allocations in saved goal order until available savings is nonnegative. Original transactions remain unchanged.

## Reference copy versus implementation rules

The screenshots display example requirements/rewards such as ₱20 today, ₱100 within one week, deposits on three different days, goal thresholds, and completing three daily challenges. Treat visible wording and example values as reference copy. The screenshots do not define every calculation, reset rule, eligibility edge case, or whether the displayed sample progress is authoritative.

## Unresolved

- Prototype connections were not verified, so quest detail transitions and start/abandon behavior are limited to the approved rules and visible controls.
- The Rewards screenshot sample shows Level 2 at 140/250 XP, which conflicts with the approved 100-XP-per-level rule. The explicit rule takes precedence; screenshot figures are treated as sample data.
- Goal target dates and descriptions currently display as information; no due-date or expiry behavior has been approved.
- Local-only password hashes and records in browser storage are not equivalent to secure production credential storage; authentication is for this academic prototype only.
