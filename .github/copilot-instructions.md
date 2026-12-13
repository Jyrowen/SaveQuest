# SaveQuest guidance

- SaveQuest is a local savings activity tracker, not a money-transfer or banking app.
- Follow `docs/PROJECT_SPEC.md`, `docs/DESIGN_SYSTEM.md`, `docs/NAVIGATION_MAP.md`, and `docs/BUSINESS_RULES.md`; treat the design PNGs as visual source of truth.
- Distinguish confirmed requirements from inferences. Do not invent exact design tokens, quest semantics, or unverified prototype transitions.
- Preserve SaveQuest branding, piggy-bank mark, warm gold/cream appearance, and Home/Quests/Milestones/Rewards navigation. Build interactive Flutter widgets; never use full screenshots as application backgrounds.
- Keep implementation minimal, responsive, accessible, and compatible with Chrome and Android. Use exact integer monetary units, account-isolated persistent data, and never store plaintext passwords.
- Approved foundations: SharedPreferences with structured JSON/repository, Provider, salted PBKDF2 via compatible Dart cryptography packages, PHP in integer centavos. Local authentication is academic-prototype only.
- Approved quest rules: daily reset at local midnight; weekly reset Monday midnight; deposits count for savings quests; spending review completes after starting and visiting history; XP once per eligible period; 100 XP per level from Level 1 at 0 XP. Follow achievement and goal behavior recorded in `docs/BUSINESS_RULES.md`.
- The Rewards PNG's Level 2 140/250 XP is illustrative and conflicts with the approved 100-XP level rule; follow the explicit business rule.
- Implement one approved phase at a time. After each phase, run `flutter analyze` and relevant tests, report actual outcomes and unresolved issues, update `docs/PROGRESS.md`, and wait for approval.
