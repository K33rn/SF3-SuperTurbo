# How SF3 SuperTurbo works

This page covers every feature in detail, how the add-on does it inside the game, and how it was tested.
For install steps see the [README](../README.md).

- [Features in detail](#features-in-detail)
- [How it works](#how-it-works)
- [RAM map](#ram-map)
- [Tested](#tested)
- [Known limits](#known-limits)

## Features in detail

### Button strength picks the Super Art

Light = SA I, Medium = SA II, Heavy = SA III. Do the super's normal command with its normal P or K button.

- Ryu: QCF QCF + LP = Shinku Hadoken, + MP = Shin Shoryuken, + HP = Denjin Hadoken.
- Ken: QCF QCF + LP = Shoryureppa, + MK = Shinryuken, + HK = Shippu Jinraikyaku.

The HUD above each meter shows the armed SA (`P1 SA II FREE`). It works for both players and for recorded
dummy replays.

### Free supers

The meter shown is the one for the SA you picked on the select screen. You need one stock to start a super,
and the stock is given back. EX moves still cost their normal meter.

### Install supers

Genei Jin, Seiei Enbu, Tanden Renki, Total Destruction, X.C.O.P.Y. and Oro's installs last their normal time,
even when armed from another SA.

### No juggle limit

When the game would refuse a juggle, the hit lands anyway, with the game's normal damage scaling. For example,
Ryu's Shoryuken cancelled into Shinku Hadoken normally gets no beam hits; with this on the beam hits 3 times.
Air resets (an anti-air that lets the opponent land on their feet) are left alone.

### Super cancels (every character)

During a super, do another of your supers' commands (QCF QCF + that super's own P or K button, strength = SA)
and you cancel straight into it. Examples: Ryu Shinku Hadoken → Shin Shoryuken → Denjin Hadoken,
Ken Shoryureppa (LP) → Shippu Jinraikyaku (HK), Chun-Li Houyoku Sen (MK) → Kikoushou (LP).

- The cancel opens once the super's screen freeze is over. If a hit pause is still running, the new super
  starts when it ends. A button without the motion doesn't cancel.
- Ground only. During supers that leave the ground (Shin Shoryuken's rise, Chun-Li's Tensei Ranka) the input
  is ignored until you land.
- Some supers open the cancel a bit after the freeze ends (Elena's Brave Dance, Ibuki's Yoroi Dooshi,
  Twelve's X.N.D.L., Shin Akuma's Messatsu Gou Hadou). Input the next command a little later for those.
- Can't be cancelled into: Alex SA I (Hyper Bomb, 360), Hugo SA I (Gigas Breaker, 720), and the air supers
  Ibuki SA I and Twelve SA II.
- Can't be cancelled out of: the grab supers (Necro's Slam Dance, Alex's Stun Gun Headbutt, Hugo's Megaton
  Press) and the install supers (Genei Jin, Kishin Riki, Tengu Stone, Seiei Enbu, Tanden Renki, Total
  Destruction, X.C.O.P.Y.). Once an install is on you're free to act anyway.

### EX cancels

During an EX move, or during a super once its screen freeze is over, do an EX move's command (motion + two
punches or two kicks) and you cancel straight into it. It costs EX meter as usual. Every character with EX
moves is covered, which is everyone except Gill, Akuma and Shin Akuma. Examples: Ryu's EX Hadoken → EX Joudan →
EX Hadoken, or Shinku Hadoken → EX Shoryuken.

- Ground only, like super cancels. EX moves that leave the ground almost at once (Ryu's EX Shoryuken and
  EX Tatsumaki, for example) can only be cancelled in their first few frames.
- Charge moves (Alex, Oro, Urien, Chun-Li, Q, Remy): hold back or down for about two-thirds of a second, then
  release with the buttons. You can build the charge during the super or EX you are cancelling.
- A fireball EX can't come out while your own projectile is on screen; the game does a normal instead. That
  includes the Shinku Hadoken beam, the Denjin ball while it charges, and Remy's Light of Justice, which
  blocks his EX Light of Virtue.
- A press during a hit starts the new move when the hit pause ends.
- Normals and normal specials still can't be cancelled into EX moves, except where the game already allows it.

### Combos with EX → super

A super motion can also complete an EX command. QCF QCF + two punches cancels an EX into a super: the
strongest punch picks the SA (LP+MP = SA II, MP+HP = SA III).

### Hotkeys and settings

Lua hotkeys are set in FBNeo's input/hotkey config. The training script keeps 1 to 4.

| Hotkey | Toggles |
|---|---|
| 5 | All Supers on/off |
| 6 | free supers |
| 7 | the add-on's HUD |
| 8 | the juggle limit |
| 9 | super cancels |
| 0 | EX cancels (only if your FBNeo build has a 10th Lua hotkey) |

The settings are also a global table that other scripts can read or change:

```lua
ALLSUPERS = { enabled = true, freesupers = true, hud = true, nojugglelimit = true,
              supercancel = true, excancel = true }
```

## How it works

The add-on is one Lua file that runs inside FBNeo's Lua engine. It doesn't patch the ROM; everything is done
by reading and writing the game's RAM around each emulated frame.

### 1. Loading the training script

The add-on loads `fbneo-training-mode.lua` with `loadfile(...)()` (not `dofile`, because the training script
waits frames while loading and a C function can't yield). The training script doesn't block: it registers its
frame hooks from three global lists (`registers.registerbefore`, `registers.registerafter`,
`registers.guiregister`). The add-on puts its own hooks into those lists, so both run in the same order every
frame and every training feature keeps working.

### 2. Picking the Super Art

The game doesn't decide which super to do from the SA number. It reads a **super move ID** stored in each
player's Super Art block (offset `+0x0E` for ground supers, `+0x11` for air supers). The game fills that block
once at round start from the SA picked on the select screen.

Every frame, just before the training script hands inputs to the game, the add-on looks at the inputs the
game will really see that frame, after the training script's swap, replay and input delay. When a punch or
kick goes down, the add-on writes the whole profile for the matching SA into the block: ground ID, second
ID, air ID, install settings and gauge length. The values in that table were taken from the game itself
for all 20 characters × 3 SAs. Timing matters: the ID has to be in place on the frame the button goes down.
One frame late and the game uses the old super.

### 3. Free supers

A super takes its stock about 44 frames after the flash, at the end of the screen freeze. The gauge block has
a "super active" flag (`+0x0B`) that stays set during the super. After each frame, if the stock count dropped
while a super is running, the add-on writes the stock back. EX moves are told apart from supers, so their
meter isn't refunded.

### 4. Install supers

Install supers (Yun's Genei Jin and others) count their timer down from the gauge length of the *selected*
SA. Armed from another SA, Genei Jin would last 0x78 frames instead of 0x48. On the first frame the timer is
set, the add-on rescales it to the install's own gauge length, so it matches a normal install frame for frame.

### 5. No juggle limit

When the game refuses a juggle, it marks the falling player as "can't be hit while falling" (player object
`+0x3C2` / `+0x3C6`) and sets the juggle counter (`+0x3C3`) to 0xFF. The add-on clears the marks before and
after each frame, so the hit lands. It leaves the counter alone because the game also uses it for damage
scaling. Air resets (`+0x3C7` = 6) are skipped.

### 6. Super and EX cancels

While a move runs, the player object has a "busy" state (`+0x027` = 4 while attacking). The game won't read a
new command while it's set. When the add-on sees a cancel command finish (it keeps its own short input
history, per character, from the player's facing side), it checks the following:

- the move is a super past its freeze, or an EX move;
- the player is on the ground (signed height ≤ 0, since some moves dip a pixel below the floor);
- for fireball EX moves, the player has no projectile on screen (found by walking the game's object list).

If all of those hold, the add-on writes idle values into the busy state **for that one frame**. The game then
reads its own motion buffer and starts the new move itself, so damage, hitboxes and meter cost are all the
game's. If the game didn't start a new move, the add-on puts the running super back exactly as it was after
the frame.

## RAM map

All addresses were verified on `sfiii3nr1`.

| What | P1 | P2 | Notes |
|---|---|---|---|
| Character ID | `0x02011387` | `0x02011388` | 0 Gill, 1 Alex, 2 Ryu, 3 Yun, 4 Dudley, 5 Necro, 6 Hugo, 7 Ibuki, 8 Elena, 9 Oro, 10 Yang, 11 Ken, 12 Sean, 13 Urien, 14 Akuma, 15 Shin Akuma, 16 Chun-Li, 17 Makoto, 18 Q, 19 Twelve, 20 Remy |
| Selected SA (0-based) | `0x0201138B` | `0x0201138C` | changing it mid-fight does nothing |
| Super Art block | `0x02069590` | `0x020695BC` | +0x0E ground super ID, +0x0F second ID, +0x11 air ID, +0x14 install flag, +0x23 gauge length, +0x25 fill, +0x29..+0x2B install timer |
| Stocks | `0x020695BF` | `0x020695EB` | |
| Gauge block | `0x020286A0` | `0x020286D4` | +0x0B super active, +0x0D max stocks, +0x1E install flag |
| Player object | `0x02068C6C` | `0x02069104` | +0x027 busy state, +0x3C2/+0x3C3/+0x3C6/+0x3C7 juggle state |

Super IDs are 0x14, 0x15 and 0x16, in a per-character order (Ryu: SA I 0x14, SA II 0x16, SA III 0x15). The air
supers are 0x26 / 0x27. The full per-character table is `saprofiles` in the script.

## Tested

The tests ran on Fightcade 2.1.45, `sfiii3nr1` (Japan 990512, NO CD), with fbneo-training-mode v0.22.10.28.
All of them ran in the real emulator, most through scripted inputs fed to the real training script.

- **Picking the SA:** each test picked one SA on the select screen, did another SA's command with its strength
  button, and checked the super-active flag and the active super ID. 61 of 63 character × SA combinations
  passed automatically, covering all 20 characters plus Shin Akuma and the air supers. The other two (Alex's
  Hyper Bomb and Hugo's Gigas Breaker) were then tested with pad-style inputs: both grab, hit in full, cost
  no meter and end on the ground. They're command grabs, so stand next to the opponent. Hugo's 720 needs the
  usual trick of doing it during a jump and pressing LP as you land.
- **Install supers:** Genei Jin armed from another SA matches the native timer frame for frame.
- **Super cancels:** every character starts each super, then inputs every other super's command after the
  freeze with both punch and kick. Every target super cancels with exactly one button type, and every run ends
  idle on the ground. A press during the freeze, a button without the motion, and the toggle off all leave the
  first super running.
- **EX cancels:** each character's EX moves were first found by trying every motion with PP / KK. Then each
  home super or EX was cancelled into each EX move at three delays (360 runs). Every pair that should cancel
  does. The only ones that don't are a fireball EX while the character's own projectile is still out. Every run
  ends on the ground. A super's stock is refunded, but an EX's meter never is.
- **Pad-style checks:** charge EX moves out of supers (Alex, Urien, Remy), Q's EX into his charge EX, and
  EX → EX chains for Dudley, Elena, Sean, Makoto, Yang and Ken.

## Known limits

- Mash moves (Chun-Li's Hyakuretsukyaku, Necro's Electric Snake) aren't covered by EX cancels.
- Rarely, an EX input also completes another command and the game picks that one. Hugo's QCF+KK EX right after
  another one can come out as his plain F,D,DF+K special (with no meter spent). Sean's HCF+PP EX followed by
  F,D,DF+PP also completes QCF×2+P and comes out as his (free) SA I.
- Fightcade's FBNeo may have only nine Lua hotkeys. Then EX cancels can't be toggled by key; set
  `ALLSUPERS.excancel = false` instead.
