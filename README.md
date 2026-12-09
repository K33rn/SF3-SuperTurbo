# SF3 SuperTurbo

**Use all three Super Arts in one match in Street Fighter III: 3rd Strike.** This is an add-on for the training
mode that ships with Fightcade (peon2's `fbneo-training-mode`), and every training feature still works.

Version 1.0 · [How it works (full documentation)](docs/how-it-works.md)

## What it does

- **Button strength picks the Super Art:** Light = SA I, Medium = SA II, Heavy = SA III.
  Example, Ryu: QCF QCF + LP = Shinku Hadoken, + MP = Shin Shoryuken, + HP = Denjin Hadoken.
- **Free supers:** you need one stock to start a super, and you get it back.
- **No juggle limit:** juggles the game would refuse land anyway.
- **Super cancels:** cancel a super into another super after its screen freeze (every character).
- **EX cancels:** cancel a super or an EX move into an EX move, which costs normal EX meter.

## Install

1. Download `sfiii3-all-supers.lua` from the [latest release](../../releases/latest).
2. Copy it into `Fightcade\emulator\fbneo\fbneo-training-mode\`, next to `fbneo-training-mode.lua`.
3. Start 3rd Strike offline in Fightcade (Test Game).
4. Go to **Game > Lua Scripting > New Lua Script Window > Browse**, pick `sfiii3-all-supers.lua`, then **Run**.
   It loads the training script for you, so don't run that one as well.

To uninstall, delete the file.

## Hotkeys

Set the Lua hotkeys in FBNeo's input config. The training script keeps 1 to 4.

| 5 | 6 | 7 | 8 | 9 | 0 |
|---|---|---|---|---|---|
| All Supers on/off | free supers | HUD | juggle limit | super cancels | EX cancels |

## Requirements

- Fightcade 2 with the bundled training mode. Tested on Fightcade 2.1.45, `sfiii3nr1`, and
  fbneo-training-mode v0.22.10.28.
- Your own copy of the game. No game files are included.

Offline and training only. Don't use it in online or ranked matches.

## Credits

- Training script: peon2 and contributors, https://github.com/peon2/fbneo-training-mode
- Emulator: FBNeo / Fightcade
- RAM notes cross-checked against Grouflon's 3rd_training_lua, https://github.com/Grouflon/3rd_training_lua
- Written with an AI assistant (Claude Code) and tested in the emulator.

MIT License, see [LICENSE](LICENSE).
