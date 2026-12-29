# PAYDAY 2 mod collection

[Animated weapon skins for PAYDAY 2](https://mental-breakdown-payday-2.fabulouspartridge21.chatgpt.site/) · [Mental Breakdown v1.2.1 release](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/releases/tag/mental-breakdown-v1.2.1)

**[Download Mental Breakdown v1.2.1 with the skin (2.2 MB ZIP)](https://mental-breakdown-payday-2.fabulouspartridge21.chatgpt.site/mental-breakdown-1.2.1-complete.zip)** · [Installation guide](https://mental-breakdown-payday-2.fabulouspartridge21.chatgpt.site/#install) · [Missing skin?](https://mental-breakdown-payday-2.fabulouspartridge21.chatgpt.site/#help)

The complete ZIP includes both folders. The table also offers the two files separately on GitHub.

| Mod | Features | Getting started |
| --- | --- | --- |
| [Mental Breakdown](#mental-breakdown) | Animated weapon skins | [Download v1.2.1 (base mod only)](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/mental-breakdown.zip) · [Download skin](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/mental-breakdown-skins.zip) |
| [Sora’s HUD Reborn](Sora%27s%20HUD%20Reborn/) | Personal HUD, custom pictures, damage numbers and enemy health | [Download the full preview ZIP](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/Downloads/Sora-Studio-Native-Full.zip) |
| [Frostline 2.16.1 Beta](#frostline-2161-beta) | CS2 bare arms and 81 finishes across 11 glove types | [Download the full ZIP](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/Downloads/Frostline-2.16.1-Full-Beta.zip) |
| [Frostline AIO](#frostline-aio) | Fixed wireframe gloves and sleeves | [Download v2.8.6](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/Downloads/Frostline-AIO-2.8.6.zip) |
| [Frostline](Frostline/) | Glove and sleeve editor | [Installation and F6 controls](Frostline/README.txt) |
| [Legacy View](LegacyView/) | Configurable first-person view | [Installation and settings](LegacyView/README.txt) |
| [Viewmodel XYZ](ViewmodelXYZ/) | Live position and rotation sliders | [Download v1.2.0](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/Downloads/ViewmodelXYZ-1.2.0.zip) |

## About us

We share PAYDAY 2 mods and help players get them working. If a mod still doesn’t show up after installation, your skins are missing, or you run into another issue, [join our Discord](https://discord.gg/68wvfdYMHa). Tell us which mod and version you installed, what happened, and what you’ve already tried. A screenshot of your mods folder can help us spot installation issues.

## Mental Breakdown

The base mod adds an **Animated** category to weapon colors. The separate ZIP contains one skin, **Mental Breakdown**.

1. Close PAYDAY 2 and install [SuperBLT](https://superblt.znix.xyz/) if needed.
2. Extract the complete ZIP (or both separate ZIPs) into `PAYDAY 2/mods/`. The two folders should sit side by side.
3. Start the game, choose a weapon and look for **Mental Breakdown** under **Animated** in weapon colors.

If the skin is missing, check for duplicate folders created during extraction. You should see both files here.

```text
PAYDAY 2/mods/mental-breakdown/mod.txt
PAYDAY 2/mods/mental-breakdown-skins/Mental Breakdown/config.json
```

## Sora’s HUD Studio preview

Requires SuperBLT and BeardLib. Close PAYDAY 2 and back up your custom picture from `Assets/NepgearsyHUDReborn/HUD/Personal.texture`. Replace the old mod folder with the one from the full ZIP. Check that `PAYDAY 2/mods/Sora's HUD Reborn/mod.txt` exists.

Open **Sora HUD Control Panel → HUD Options** to move your player card or show teammates. [Picture Maker guide](Sora%27s%20HUD%20Reborn/Picture%20Maker%20Guide.txt)

**Testing status** — An earlier build crashed on the renderer thread during heist loading. This preview uses the existing HUD by default. Leave independent sizing off for the first heist. In-game stability is unverified.

Based on Sora’s HUD Reborn by Nepgearsy. [Original MIT license](Sora%27s%20HUD%20Reborn/LICENSE)

## Viewmodel XYZ

With SuperBLT installed, extract the ViewmodelXYZ folder into `PAYDAY 2/mods/`. Press **F7** in a safe spot during a heist. Drag a slider to preview changes, release at either end to expand its range, or scroll for 0.1 steps. **Done** saves and closes the panel.

Tested in simulation only. Legacy View can also adjust weapon position, so try one at a time. [Controls and installation](ViewmodelXYZ/README.txt)

![Editor layout preview with sample settings](ViewmodelXYZ-preview.svg)

## Frostline 2.16.1 Beta

[Download the full ZIP](https://github.com/TLDR-iamRetardmenblyat/PAYDAY-2-Mods/raw/refs/heads/main/Downloads/Frostline-2.16.1-Full-Beta.zip) for CS2 bare arms, Carbon + Gloss and wireframe. This beta adjusts the model bounds to help keep hands visible when you move the viewmodel close to the camera. The camera change still needs in-game testing.

1. Install SuperBLT and close PAYDAY 2.
2. If upgrading, move your old `mods/Frostline` and `assets/mod_overrides/FrostlineWire` folders outside the game.
3. Extract the ZIP into the PAYDAY 2 folder. Merge both `mods` and `assets` and keep the included cache folder.
4. Go to **Options → Mod Keybinds** and assign **Frostline - Toggle editor** to **F6** or another free key. Press it during a heist.

## Frostline AIO

This experimental SuperBLT build swaps your first-person gloves and sleeves to a fixed Biker Red and Cybertrench wireframe. It leaves your inventory selections unchanged. Tested in simulation only.

Close PAYDAY 2 and move any existing `mods/Frostline`, `mods/FrostlineScan` and `assets/mod_overrides/FrostlineWire` folders outside the game. Merge both `assets` and `mods` from the ZIP into the PAYDAY 2 folder. Keep the included `mods/Frostline/cache` folder. Press **F6** in a heist to open the editor, then **Enter** to apply saved settings. Choose **Original** to restore one slot or press **End** with the editor open to reset both.
