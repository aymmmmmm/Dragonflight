# DFUI · Dragonflight

[简体中文](README.md) · **English**

**Designed for vanilla World of Warcraft, with OCTO support.** DFUI brings the look of Dragonflight 10.1 to unit frames, action bars, maps and raid frames. It includes OCTO quest, spell and item data.

[**Download DFUI 2.4**](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip)　[Release notes](https://github.com/aymmmmmm/Dragonflight/releases/tag/v2.4)　[Installation](#installation-and-upgrades)　[Gallery](#gallery)　[Commands](#commands)

![DFUI in combat with an enemy nameplate and the warrior action bar](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/9eb674dec17deb9ea0e059f628a185ec3d77d402/docs/images/dragonflight-en.webp)

## What's new in 2.4

- **Adventure Guide**　Use `/dfguide` to browse loot and quests across 46 dungeon and raid sections.
- **World map**　Shield numbers mark quest objectives. Click the star beside the quest search box to open rare tracking.
- **Combat**　Find the personal resource bar in settings. Type `/dfdispel ui` to manage dispel priorities.
- **Chat**　Remember channels and whisper recipients independently of mouse-wheel scrolling and input history.

Open `/dfui` and go to **Overview → New in this version** to find the settings available to your character.

## Installation and upgrades

1. Exit the game and download [Dragonflight.zip](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip). If you’re upgrading, back up `WTF` and your current addon folder, then move the old addon out of `AddOns`.
2. Extract the `Dragonflight` folder into `Interface\AddOns`. Check that `Dragonflight.toc` sits directly inside the folder.
3. Enable **Dragonflight** on the character selection screen. Choose a layout when the setup wizard opens, or skip it to keep your current layout.

**Upgrading from Fix**　Both editions use the same ZIP. If your old folder was named `Dragonflight-Fix`, rename the new folder to match. Install only one copy.

Check version **2.4** in the About panel after opening `/dfui`. [Verify the ZIP checksum](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip.sha256).

## Gallery

[HUD editor](#hud-editor) · [Cooldowns](#cooldowns-and-alerts) · [Adventure Guide](#adventure-guide) · [Loot](#loot-and-group-rolls) · [Raids](#raids-and-combat) · [Map](#world-map-and-quest-log) · [Spellbook](#spellbook) · [Talents](#talent-planner) · [Bags](#bags-and-bank)

The screenshots show the Simplified Chinese client.

### Three layouts

Use `/dfsetup` to preview Classic Era, Dragonflight and Compact. Switching layouts preserves fonts, key bindings and feature settings. The change applies to every character sharing that profile.

![Dragonflight on the left, Classic Era and Compact on the right](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/setup-layouts.webp)

### HUD editor

Use `/dfedit` out of combat. Drag the blue frames to position your party, unit frames, cooldown groups and action bars independently.

![Full HUD editor with draggable party, player, cooldown and action bar frames in blue](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/bdb353def8a30a8c09a384b07117a88260722f0a/docs/images/hud-overview.webp)

Select a frame to adjust its size, appearance and anchor point. Use the grid for alignment and hold **Alt** while dragging to temporarily disable snapping.

![HUD grid, target frame settings and tooltip preview](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/hud-edit.webp)

### Cooldowns and alerts

Keep **Essential** abilities near the center of the screen with larger icons. Put **Utility** abilities in a separate group. Each group has its own icon size, spacing and row length. Show it all the time, only in combat or only while abilities are on cooldown.

![Large warrior ability icons with smaller cooldowns in separate rows below the character](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/bdb353def8a30a8c09a384b07117a88260722f0a/docs/images/cooldown-tracking.webp)

Open `/dfalerts` out of combat and drag abilities between groups. Right-click an ability to set a sound or flash when its cooldown ends, or to override the group’s visibility rules.

![Choosing a sound or a golden flash for Rend](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/skill-alerts.webp)

### Adventure Guide

Click the red book next to the world map button or type `/dfguide`. Browse 36 dungeon sections and 10 raid sections, or search by boss, item or quest.

![Dungeon directory and Edwin VanCleef’s loot table in the Deadmines](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/a2cb31514c6822b1b0e4a2f95eb2a6991749c673/docs/images/adventure-loot.webp)

Select a boss to see drop rates. Hover over gear for its stats, hold **Shift** to compare it, or **Shift-click** to try it on.

Open a related quest to check each step and its rewards. Use the location button beside the turn-in NPC to see the destination on the map and start navigation.

![Quest rewards in the Deadmines and the turn-in location in Westfall](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/a2cb31514c6822b1b0e4a2f95eb2a6991749c673/docs/images/adventure-quests.webp)

### Loot and group rolls

Preview loot windows and group rolls in the **Bags · Loot** settings. A line below the item name tells you whether it binds on pickup or on equip.

![Loot window settings, item quantities and binding types in the group roll preview](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/loot-roll.webp)

### Raids and combat

Preview a five-player party or a 40-player raid. Simulate combat to check threat indicators and incoming heals.

![Frame size and spacing for parties and raids](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/raid-settings.webp)

![Simulated raid combat with nameplates, shields and interrupts](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/combat.webp)

### Action bars and key bindings

Use `/dfbind`, hover over an action, bag, micro menu or page button, press a key, then confirm to save. DFUI asks before replacing an important binding.

![Action bar example from 2.3](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/action-settings.webp)

### World map and quest log

Press **M** to open the map. **Alt-click** an empty spot to mark a destination. With pfQuest and matching quest data, you can highlight a quest area from the quest log.

![Available quests and highlighted areas in Feralas](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/map.webp)

![Eastern Plaguelands quest log and a highlighted quest area in Feralas](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/quest-log.webp)

### Character and equipment

Press **C** to check stats and item level. Hold **Shift** while hovering over equipment to compare items. Double-click a saved set to equip it.

![Character stats, item level, equipment sets and titles](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/equipment.webp)

### Spellbook

Search across spellbook tabs, hover over a spell to highlight it on your action bars or look up a key to see what it casts.

![Spell search and action bar key bindings](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/spellbook.webp)

### Talent planner

Try different builds without spending talent points. Save up to 20 builds in the planner.

![A warrior’s current talents and a planned build](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/talents.webp)

### Professions and crafting

Search recipes, check output quantities and see which reagents you still need. With the chat box closed, **Shift-click** a recipe to track its materials.

![Engineering recipes, output quantities and missing reagents](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/crafting.webp)

### Bags and bank

Combine bags, group items by category or keep bags separate. Inventory snapshots show what each character had in the bank at their last visit.

![Combined bags, categories and inventory across characters](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bags.webp)

Use vendor protection to prevent sales from an entire bag. Excluding a bag from sorting still allows you to sell its contents.

![Bag sorting, vendor protection and a bank snapshot](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bag-menu.webp)

## Commands

| Command | Action |
| --- | --- |
| `/dfui` | Open settings, search options and manage profiles |
| `/dfsetup` | Preview layouts or import settings |
| `/dfedit` | Edit the HUD |
| `/dfbind` | Bind a key by hovering over a button |
| `/dfguide` · `/dfdm` | Open the Adventure Guide or jump to VanCleef’s loot in the Deadmines |
| `/dfdispel ui` · `/dfdispel` | Manage dispel rules or attempt to dispel the next eligible unit |
| `/dfalerts` | Manage spell, item and aura alerts |
| `/dfplates` | Open the full nameplate editor |
| `/dfmeter` | Show combat statistics |
| `/dfnative` | Check for features controlled by other addons |

<details>
<summary>More commands</summary>

| Command | Action |
| --- | --- |
| `/dfbuff` · `/dfbuff clear` | List or clear tracked buffs |
| `/dfbuffcheck` | Diagnose aura display issues |
| `/dfbags combined` · `/dfbags grouped` · `/dfbags separate` | Switch bag layouts |
| `/dfbags stock` · `/dfbags bank` · `/dfbags status` | View bag or bank snapshots, or check search status |
| `/dfmeter edit 1` · `/dfmeter add` | Edit the first meter with sample data or add a window |
| `/si` · `/si target` | Inspect your gear or your target’s gear |
| `/dftrainer rescan` | Refresh the list of available spells at a trainer |
| `/dfgb` | Preview a guild combat report locally |
| `/dftest` · `/dftest stop` | Start or stop the animation preview out of combat |

</details>

## Compatibility and support

DFUI runs without extra addons or DLLs. SuperWoW can provide additional cast and aura events. Distance tooltips require UnitXP. If bags, nameplates or raid frames are missing, run `/dfnative` to check which addon controls them.

[Report an issue](https://github.com/aymmmmmm/Dragonflight/issues) · [Release files and checksums](https://github.com/aymmmmmm/Dragonflight/releases/tag/v2.4) · [Guides in Chinese](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/INDEX.md) · [Third-party licenses](licenses/)

Author [anym](https://github.com/aymmmmmm)　Testing [marcoatbath](https://github.com/marcoatbath)
