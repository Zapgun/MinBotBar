# MinBotBar

MinBotBar is a small, pet-bar-style row of secure group-order buttons for PlayerbotV2 bots on WoW Forever. It sits above the right end of the action bar, opposite the pet bar.

![MinBotBar shown above the right end of the action bar](docs/minbotbar-action-bar.png)

It is a standalone companion to the official `ForeverBots` addon, not part of it. MinBotBar deliberately shares no code with `ForeverBots`; when both are installed, MinBotBar only writes the shared stance setting so joining bots keep the stance selected from the bar.

## Features

- Ten small secure order buttons, listed below.
- Left-click sends the main order; right-click sends the paired order shown in the tooltip.
- Secure `/party` or `/raid` macro clicks, so orders still work in combat.
- Stance lights follow the last selected stance.
- Shows while grouped, hides while solo.
- Drag the thin grip at the left edge to move it.

## Buttons

The current bar has ten buttons, left to right:

| Button | Left-click | Right-click |
|---|---|---|
| Attack | Bots attack your target. | Ignore the target so bots do not attack it. |
| Follow | Bots follow you and only defend. | Come: bots teleport to you. |
| Stay | Bots hold where they stand. | Resume normal behavior after Stay, Follow, or Fall back. |
| Pull | Tank bots open on your target; the rest join once it is engaged. | Stop: bots stop attacking and go back to normal. |
| Pull back | The main tank pulls your target back to the rally point. | Set the rally point where you stand. |
| Flee | Bots break off and run to you. | Release dead bots after a wipe so they run back and rejoin you. |
| Fall back | Bots drop the fight, run to the rally point, and re-form there. | Clear the ignored-target list. |
| Aggressive | Set the aggressive stance: bots also attack nearby hostile enemies. | No separate action. |
| Defensive | Set the defensive stance: bots fight only what you pull or what attacks the group. | No separate action. |
| Passive | Set the passive stance: bots attack nothing, but still heal and buff. | No separate action. |

## Commands

```text
/mbb on      enable the bar
/mbb off     disable the bar
/mbb reset   return it to the default position above the action bar
```

`/minbotbar` is an alias for `/mbb`.

## Installation

1. Download `MinBotBar-1.0.0.zip` from the release page.
2. Extract it so the files are at:

   ```text
   <WoW client>\_forever_\Interface\AddOns\MinBotBar\MinBotBar.toc
   <WoW client>\_forever_\Interface\AddOns\MinBotBar\MinBotBar.lua
   ```

   The containing folder name must remain `MinBotBar`.
3. Restart the client or reload the UI, enable MinBotBar in the AddOns list, and tick "Load out of date AddOns" if the client marks it out of date.

## Notes

MinBotBar is written for the WoW Forever Classic client (`Interface: 16001`) and the PlayerbotV2 group-order words used by that server. It does not need the official ForeverBots addon, but works alongside it.

## License

MinBotBar is copyright (C) 2026 Zapgun and licensed under version 3.0 of the GNU Affero General Public License (`AGPL-3.0-only`). See [LICENSE](LICENSE).
