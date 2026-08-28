# Green Guardian UI — Cartoon Minimal

## Direction

Friendly eco-adventure UI with warm cream cards, rounded silhouettes, short Thai labels, and bright color-coded status bubbles. Gameplay stays visually dominant: persistent HUD uses only a centered top status bar, one compact mission card, and one backpack action.

## Tokens

Runtime tokens live in `src/ReplicatedStorage/Shared/UITheme.lua`.

- Ink: deep forest green for readable text.
- Cream/Paper: warm card surfaces instead of heavy dark overlays.
- Mint: eco actions and success.
- Gold: coins and warnings.
- Blue: inventory and information.
- Radius: 10 / 15 / 20 / pill.
- Type: Gotham Medium, Bold, and Black.

## Components

| Component | Purpose | Behavior |
| --- | --- | --- |
| Status bar | Eco, coins, backpack | Top-center inside device safe area |
| Zone pill | Current location | Top-right, low visual weight |
| Mission card | Current objective and progress | Compact bottom-left card |
| Progress button/panel | Daily challenges and achievements | Bottom-right toggle, centered modal, shortcut `J` |
| Story tracker | Current chapter objective | Compact pill above the mission card |
| Backpack button | Opens inventory | Bottom-right; keyboard shortcut B |
| Notice pill | Short feedback | Animates below status bar, auto-dismisses |
| Inventory panel | Item breakdown | Toggle; never shown by default |

## Accessibility and UX rules

- HUD respects `DeviceSafeInsets` and never occupies Roblox core controls.
- Text has strong dark-on-light contrast and avoids relying on color alone.
- Primary touch targets are at least 42 px high.
- Persistent UI stays around the screen edges; the center remains clear for prompts and movement.
- World labels use a maximum distance and fixed text size so they do not cover gameplay.
