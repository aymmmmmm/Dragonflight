# DFUI · Dragonflight

[简体中文](README.md) · **English**

**Designed for vanilla World of Warcraft, with OCTO support.** DFUI brings the look of Dragonflight 10.1 to unit frames, action bars, maps and raid frames. It includes OCTO quest, spell and item data.

[**Download DFUI 2.3**](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.3/Dragonflight.zip)　[What’s new](#whats-new-in-23)　[Installation](#installation-and-upgrades)　[Gallery](#gallery)　[Commands](#commands)

![DFUI in combat with an enemy nameplate and the warrior action bar](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/9eb674dec17deb9ea0e059f628a185ec3d77d402/docs/images/dragonflight-en.webp)

## What's new in 2.3

- **Skill alerts**　Set timers, sounds or flashes for spells, items and auras. Alerts are off by default and saved per character.
- **HUD editing**　Select a frame to adjust its position, size and appearance. Preview loot windows, group rolls and tooltips.
- **Combat**　Track up to three important buffs and see how much time a hit adds to your cast. Raid members and auras now refresh correctly after changing zones.
- **Maps and professions**　Check recommended zone levels, follow crafting progress and share a recipe’s material list.

Open `/dfui` and go to **Overview → New in this version** to find the new settings available to your character.

## Installation and upgrades

1. Exit the game and download [Dragonflight.zip](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.3/Dragonflight.zip). If you’re upgrading, back up `WTF` and your current addon folder, then move the old addon out of `AddOns`.
2. Extract the `Dragonflight` folder into `Interface\AddOns`. Check that `Dragonflight.toc` sits directly inside the folder.
3. Enable **Dragonflight** on the character selection screen. Choose a layout when the setup wizard opens, or skip it to keep your current layout.

**Upgrading from Fix**　Both editions use the same ZIP. If your old folder was named `Dragonflight-Fix`, rename the new folder to match. Install only one copy.

## Gallery

The screenshots show the Simplified Chinese client.

### Three layouts

Use `/dfsetup` to preview Classic Era, Dragonflight and Compact. Switching layouts preserves fonts, key bindings and feature settings. The change applies to every character sharing that profile.

![Dragonflight on the left, Classic Era and Compact on the right](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/setup-layouts.webp)

### HUD editor

Use `/dfedit` out of combat. Drag frames into place and save. Hold **Alt** while dragging to temporarily disable snapping.

![HUD grid, target frame settings and tooltip preview](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/hud-edit.webp)

### Skill alerts

Open `/dfalerts` out of combat and right-click an ability to add an alert. The examples show a sound and a visual effect when Rend comes off cooldown.

![Choosing a sound or a golden flash for Rend](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/skill-alerts.webp)

### Loot and group rolls

Preview loot windows and group rolls in the **Bags · Loot** settings. A line below the item name tells you whether it binds on pickup or on equip.

![Loot window settings, item quantities and binding types in the group roll preview](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/loot-roll.webp)

<details>
<summary><strong>Combat, raid frames and action bars</strong> · 3 images</summary>

Preview a five-player party or a 40-player raid. Simulate combat to check threat indicators and incoming heals. Use `/dfbind` to assign two keys to the same action button.

![Frame size and spacing for parties and raids](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/raid-settings.webp)

![Simulated raid combat with nameplates, shields and interrupts](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/combat.webp)

![Action bar styles and two key bindings for one button](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/action-settings.webp)

</details>

<details>
<summary><strong>World map and quest log</strong> · 2 images</summary>

Press **M** to open the map. **Alt-click** an empty spot to mark a destination. With pfQuest and matching quest data, you can highlight a quest area from the quest log.

![Available quests and highlighted areas in Feralas](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/map.webp)

![Eastern Plaguelands quest log and a highlighted quest area in Feralas](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/quest-log.webp)

</details>

<details>
<summary><strong>Character, spellbook and talents</strong> · 3 images</summary>

Press **C** to check stats and item level. Hold **Shift** while hovering over equipment to compare items. Search across spellbook tabs and save up to 20 talent builds in the planner.

![Character stats, item level, equipment sets and titles](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/equipment.webp)

![Spell search and action bar key bindings](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/spellbook.webp)

![A warrior’s current talents and a planned build](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/talents.webp)

</details>

<details>
<summary><strong>Crafting, bags and bank</strong> · 3 images</summary>

See missing reagents in the crafting panel. Combine bags, group items by category or keep bags separate. Inventory snapshots show what each character had in the bank at their last visit.

![Engineering recipes, output quantities and missing reagents](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/crafting.webp)

![Combined bags, categories and inventory across characters](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bags.webp)

![Bag sorting, vendor protection and a bank snapshot](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bag-menu.webp)

</details>

## Commands

| Command | Action |
| --- | --- |
| `/dfui` | Open settings, search options and manage profiles |
| `/dfsetup` | Preview layouts or import settings |
| `/dfedit` | Edit the HUD |
| `/dfbind` | Assign or look up key bindings |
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

[Report an issue](https://github.com/aymmmmmm/Dragonflight/issues) · [Release files and checksums](https://github.com/aymmmmmm/Dragonflight/releases/tag/v2.3) · [Guides in Chinese](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/INDEX.md) · [Third-party licenses](licenses/)

Author [anym](https://github.com/aymmmmmm)　Testing [marcoatbath](https://github.com/marcoatbath)
