# MinBotBar

MinBotBar is a small, pet-bar-style row of secure group-order buttons for PlayerbotV2 bots on WoW Forever. It sits above the right end of the action bar, opposite the pet bar.

It is a standalone companion to the official `ForeverBots` addon, not part of it. MinBotBar deliberately shares no code with `ForeverBots`; when both are installed, MinBotBar only writes the shared stance setting so joining bots keep the stance selected from the bar.

## Features

- Ten small order buttons: Attack, Follow, Stay, Pull, Pull back, Flee, Fall back, Aggressive, Defensive, Passive.
- Left-click sends the main order; right-click sends the paired order shown in the tooltip.
- Secure `/party` or `/raid` macro clicks, so orders still work in combat.
- Stance lights follow the last selected stance.
- Shows while grouped, hides while solo.
- Drag the thin grip at the left edge to move it.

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
