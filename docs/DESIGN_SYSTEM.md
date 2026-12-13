# Design System

## Observed in the PNG references

- Warm cream/off-white surfaces with gold/yellow primary actions and selected navigation.
- Dark ink headings/body text; muted slate secondary text; green deposits and red withdrawals/destructive actions.
- Serif display headings, sans-serif body text, and monospaced-looking helper labels.
- Rounded outlined cards and fields, thin warm borders, restrained shadows, and gold-on-warm-neutral progress bars.
- SaveQuest wordmark and piggy-bank mark; four-tab bottom navigation: Home, Quests, Milestones, Rewards.
- Modal sheets show a blurred underlying screen.
- Currency shown in the references uses the Philippine peso sign; approved app currency is PHP.

## Guidance and limits

These are visual observations, not measured design tokens. Exact colors, font families, sizes, and prototype transitions are unverified; do not invent exact values. Compare candidate tokens/typefaces against the PNGs during implementation. Preserve the existing visual personality; improve only alignment, spacing, readability, accessibility, validation, and responsive behavior. Use real Flutter widgets, not complete screenshot backgrounds. Avoid generic gradients, glass effects, excessive shadows, or unrelated elements.

Implementation decisions: use serif display text and sans-serif body text with locally available/system fonts; no paid or runtime-downloaded fonts. Theme color values are provisional approximations to be compared with the PNGs, not verified design tokens. The Rewards screenshot's Level 2 140/250 XP sample conflicts with the approved 100-XP level rule; follow the approved rule when displaying Rewards data.

Use safe areas, scrollable content, keyboard-safe forms, adequate touch targets, and accessible contrast. Keep repeated cards, fields, buttons, progress bars, navigation, and blurred modal treatment reusable.

Smart Savings uses a compact expandable Home section. Keep its charts in the existing cream/gold palette with concise legends and empty states; internal allocation history stays visually distinct from external transaction history. Goal planning and allocation controls belong in Milestones or the goal details sheet.
