# Game Coverage

Which games get the fast graphics path, and which still fall back to the slow one. Last measured 2026-11-27 (arMLEt `ed931b4`).

## What This Measures

Every N64 game ships its own copy of a graphics microcode ("ucode") that runs on the console's RSP. The bundle's RSP plugin, arMLEt, has
two ways to run a graphics task:

- **Native**: a C / NEON implementation of that ucode. This is the fast path.
- **Fallback**: the ucode's own machine code, run through a JIT (parallel-rsp). The picture is the same, but it costs more CPU.

A game on the fallback still works and looks right. It is only slower: in our measurements a native task costs between a half and a
sixth of the same task on the JIT. How much of that you notice depends on the game and the device. Light 2D games have headroom
either way; a heavy 3D game on a Cortex-A53 handheld may drop below full speed.

arMLEt recognises a ucode in one of two ways: it is a build we registered by hand, or it is close enough to one that a matching
build can be derived, checked against the JIT on the game's real tasks, and then switched on ("latched") and remembered in a cache
file. A game that depends on a latch runs on the fallback for its first minute or so, the first time it is played.

## Summary

484 retail titles were run, one ROM per title. Three of them issue no graphics task in the test window.

| Share of graphics tasks run natively | Titles | |
|---|---|---|
| 90 % or more | 406 | Fast path |
| Between 50 % and 90 % | 18 | [Partly on the fallback](#partly-on-the-fallback) |
| 50 % or less | 57 | [Mostly on the fallback](#mostly-on-the-fallback) |

## Mostly On The Fallback

Do not expect the best performance in these games yet. Unless a figure is given, none of their graphics tasks run natively.

| Ucode | Games | What is missing |
|---|---|---|
| F3D 2.0D variants | Killer Instinct Gold, Mortal Kombat Trilogy, J.League Live 64, Yuke Yuke!! Trouble Makers (the Japanese Mischief Makers; the other regions are native), Dark Rift, Space Dynamites, Power League 64 | Three builds close to the registered F3D ones, not yet written up as build records |
| F3D 2.0D | Wave Race 64 (Europe; the USA version is native) | Has a build, but nearly every task is declined at the start of its command loop |
| F3D 2.0G | AeroFighters Assault, Sonic Wings Assault | A close relative of the registered 2.0G builds |
| F3DEX 0.96 / 1.00 | F1 Pole Position 64, Jikkyou J.League Perfect Striker, Jikkyou Powerful Pro Yakyuu 4 | An early F3DEX build |
| F3DLX.NoN 1.00 | Extreme-G | An early F3DEX build |
| F3DEX 1.21 variant | Chameleon Twist, Mace: The Dark Age, Wayne Gretzky's 3D Hockey, Human Grand Prix: The New Generation | A build that differs from the registered 1.21 |
| F3DEX.NoN 1.21 | Star Fox 64 (Japan; the other regions use 1.22 and are native) | A build that differs from the registered ones |
| F3DTEX/A 1.23 | 64 de Hakken!! Tamagotchi | Not covered |
| S2DEX 1.05 | Susume! Taisen Puzzle Dama | Not covered |
| F3DEX 1.23 | Space Station Silicon Valley (30 % native) | Switches to a ucode of another family in the middle of a frame |
| F3DEX.NoN fifo 2.03 | Starshot: Space Circus Fever | The derived build fails its check |
| F3DEX fifo 2.04 / 2.07 | NASCAR 2000 (14 % native), NASCAR 99 (35 % native) | Loads a second ucode that is not covered |
| F3DEX.NoN fifo 2.05 | Carmageddon 64, Extreme-G XG2 | A build is derived and passes every check, but latches only after several minutes of play; XG2 then still sends most tasks to the fallback |
| F3DEX.NoN fifo 2.06 | Rally '99, Rally Challenge 2000 | Loads a second ucode that is not covered |
| F3DEX.Rej fifo 2.07 | Super Bowling | Not covered |
| F3DEX fifo 2.08 variant | Cruis'n Exotica | A build that differs from the registered 2.08 |
| F3DEX fifo 2.08 | Battlezone: Rise of the Black Dogs, Bass Rush, Bomberman 64: The Second Attack (15 % native), Baku Bomberman 2 (34 % native) | The main ucode is native, but the game loads a second one that is not covered |
| L3DEX fifo 2.05 / 2.08 | Hey You, Pikachu!, Pikachuu Genki de Chuu, WinBack / Operation WinBack (50 % native) | The line-drawing ucode of the 2.x series |
| ZSortp 0.33 | Mia Hamm Soccer 64, Michael Owen's WLS 2000, RTL World League Soccer 2000, Telefoot Soccer 2000 | A separate ucode family, not started |
| T3DUX 0.83 / 0.85 | Last Legion UX, Toukon Road: Brave Spirits (50 % native), Toukon Road 2 (50 % native) | A separate ucode family, not started |
| Custom, no version banner | Star Wars: Rogue Squadron, Star Wars Episode I: Battle for Naboo, World Driver Championship, Stunt Racer 64, Morita Shougi 64, Pachinko 365 Nichi, Saikyou Habu Shougi, Tetris 64, Eikou no Saint Andrews | The studio's own ucode; each needs a hand-written implementation |

Rogue Squadron and WinBack count once per regional title in the summary (two and three titles).

## Partly On The Fallback

These games run their main ucode natively and lose some tasks to the fallback.

| Game | Native | Ucode behind the rest | Why |
|---|---|---|---|
| Doraemon: Nobita to 3tsu no Seireiseki | 54 % | F3D 2.0D variant | A triangle form the build declines |
| GT 64: Championship Edition | 55 % | S2DEX 1.03 | Not covered |
| Indiana Jones and the Infernal Machine | 56 % | Custom | A textured-triangle mode the hand-written build does not handle |
| V-Rally Edition 99 | 61 % | S2DEX fifo 2.05 | A 2D command the build declines |
| Doraemon 2: Nobita to Hikari no Shinden | 62 % | F3DEX fifo 2.05 | Loads a 2D ucode whose sprite commands are declined |
| WWF Attitude | 64 % | F3DEX.Rej fifo 2.08 | Not covered |
| NFL Quarterback Club 2000 | 65 % | F3DEX.NoN fifo 2.05 | Derived build; commands it has not yet been checked on go to the fallback |
| Nushi Zuri 64: Shiokaze ni Notte | 65 % | S2DEX fifo 2.08 | A 2D command the build declines |
| City-Tour GP | 67 % | S2DEX 1.03 | Not covered |
| Doubutsu no Mori | 71 % | F3DZEX.NoN fifo 2.08J | Display lists placed inside the output buffer are declined |
| Big Mountain 2000 | 72 % | F3DEX.NoN fifo 2.06 | Derived build; commands it has not yet been checked on go to the fallback |
| Snow Speeder | 73 % | F3DEX.NoN fifo 2.06 | Same as Big Mountain 2000 |
| ECW Hardcore Revolution | 74 % | F3DEX.Rej fifo 2.08 | Not covered |
| Polaris SnoCross | 74 % | F3DEX.NoN fifo 2.07 | Loads a second ucode that is not covered |
| NFL QB Club 2001 | 77 % | F3DEX.NoN fifo 2.05 | Same as NFL Quarterback Club 2000 |
| Flying Dragon | 77 % | L3DEX 1.23 | One build of the 1.x line ucode not registered |
| Blast Corps / Blastdozer | 85 % | F3D 2.0D variant | Not covered; mostly menus and the level select |

## How It Was Measured

- One ROM per title (the latest revision; the European one where several regions exist), on an x86_64 desktop build of the same code.
- Each game runs from boot with a scripted pad. Titles that were under 90 % in an earlier 30-second sweep ran twice: 60 seconds with
  an empty cache, then 30 seconds with that cache, and the second run is the one counted. The other 307 titles keep the earlier
  sweep's figure (arMLEt `b6fbbc4`, 2026-10-31); nothing since should have lowered it.
- The figure is the share of graphics tasks, not of time, and it only sees the intro, the menus and whatever the scripted pad reaches.
  A game that uses another ucode in play can be better or worse than its row says.
- Regional versions usually share their ucodes (189 of the 214 pairs compared), but not always: see Star Fox 64 and Wave Race 64 above.
- Speed on the devices was not measured per title. This page says where the fast path is missing, not how slow a game is.

## Helping

Each row of the first table is one piece of work in arMLEt (`ext/mupen64plus-rsp-armlet`). Its `docs/` describe the families
(`ucode-*.md`), how a build is derived from a registered one (`ucode-derive.md`) and how a new build is proven identical to the JIT
(`testing.md`). The rows with the most games behind a single build are the F3D 2.0D variants, the F3DEX 1.21 variant, ZSortp and the
2.x line ucode.
