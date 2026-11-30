# Game Coverage

Which games get the fast graphics path, and which still fall back to the slow one. Last measured 2026-11-29 (arMLEt `53dcafd`; Space Station Silicon Valley, Cruis'n Exotica, Battle for Naboo and Rogue Squadron rechecked with `3a50e20`).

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
| 90 % or more | 481 | Fast path |
| Between 50 % and 90 % | 0 | |
| 50 % or less | 0 | [Mostly on the fallback](#mostly-on-the-fallback) |

## Mostly On The Fallback

No title is left here: every game of the sweep has a native path for its graphics ucode now.

A sweep of all 484 titles on 2026-11-30 (30 s from boot each) found 97.7 % of all graphics tasks on the fast path. About twenty titles ran a ucode that arMLEt had to learn from the game itself and check against the fallback before switching it on, so their first launch ran partly on the fallback (NBA Showtime, NBA Courtside 2, Star Wars: Shadows of the Empire, Fighter Destiny 2 and Command & Conquer among them). Those ucodes are built in since the sweep: all 24 titles concerned run on the fast path from the first launch, every task but the first.

Space Station Silicon Valley, which switches to a second ucode in the middle of every frame, and Cruis'n Exotica, whose F3DEX 2.08 has a command of its own, moved to the fast path after the sweep (each rechecked on its own, all tasks native).

Star Wars: Rogue Squadron (two regional titles) has a native path of its own since the sweep: every task of the title, the intro and the hangar runs natively, with the fallback's pictures and about a sixth less RSP time on an RK3566 handheld. It is not bit-exact and has not been checked in a mission yet.

World Driver Championship and Stunt Racer 64 (Boss Game Studios' ucode, which also decodes and mixes the games' audio) have a native path of their own since the sweep: every task runs natively, the audio comes out bit for bit as on the fallback and the pictures match it to texel-edge noise. On an RK3566 handheld the RSP time is a quarter (World Driver Championship, menus and a race) to a third (Stunt Racer 64, menus) lower. The triangles are not bit-exact, and Stunt Racer 64 has not been checked in a race yet.

Eikou no Saint Andrews, Morita Shougi 64, Pachinko 365 Nichi and Tetris 64 (SETA's own Fast3D-like ucode) run natively since the sweep, through an adapter onto the Fast3D code: all tasks native. Tetris 64 and Morita Shougi 64 give the fallback's pictures exactly; Saint Andrews and Pachinko 365 Nichi differ in shading by a few levels in their 3D scenes. Those two were short of full speed on an RK3566 handheld with the fallback and are at it, or nearly, now (30 % and 38 % less RSP time).

Star Wars Episode I: Battle for Naboo shares its ucode with Indiana Jones and runs 97 % of its tasks natively (rechecked on its own). Parts of its terrain and particle code still run slowly, so a few frames cost more than on the fallback. Both games use a triangle path that is slightly inexact (texture fractions) because the exact one was slower than the fallback on the handhelds.

Indiana Jones and the Infernal Machine is on the fast path in the measured minute (96 % of its tasks). A later scene uses a lighting routine that is not implemented yet, and runs mostly on the fallback.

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
(`testing.md`).
