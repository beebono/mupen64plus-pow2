# Core Fork (dento)

What `mupen64plus-core-dento` changes against upstream mupen64plus-core, and why. Options are in the `Core` config section.

## Options

| Option | Default | Upstream | What it sets |
|---|---|---|---|
| `RspResumeDelay` | 262144 | 1000 | Cycles before a graphics task the RSP plugin left unfinished (waiting for the CPU) is resumed on the next SP status write |
| `RspGfxTaskDelay` | 0 (= 1000) | 1000 | Cycles between the end of a graphics task and its SP interrupt. Experimental |
| `RdpFullSyncDelay` | 600000 | 4000 | Cycles between the end of a graphics task and its DP (full sync) interrupt |
| `RdpFullSyncDelayMax` | 900000 | none | The full sync delay rises towards this while the emulator is behind real time |
| `RdpClockScale` | 250 | none | With foir: the DP interrupt comes this many percent of foir's estimate of the RDP's time after the task |
| `RdpClockScaleMax` | 400 | none | The scale rises towards this while the emulator is behind real time |

## RSP Task Timing

- **`RspResumeDelay`.** Gauntlet Legends resumed its unfinished task about 800 times per frame at 1000; at the default it is 4-6 times,
  31.3 -> 20.5 us per primitive on the RK3566. Only a task left unfinished is affected, and no other game tested leaves one.
- **`RspGfxTaskDelay`.** It changes the game's pacing, not the cost per primitive. Above 32000 the Rare games (Conker, Jet Force
  Gemini) stop rendering: their RSP watchdog is on the SP interrupt.

## RDP Time

With an instant RDP, a game that starts its next frame when the last one is drawn draws more frames than the console did (Gauntlet
Legends: one per VI, where the console managed about every second one) and runs slow. The DP interrupt is therefore delayed to stand in
for the RDP's drawing time. The Rare games are unaffected (their watchdog is on the SP interrupt).

- **Fixed delay (`RdpFullSyncDelay`).** It must stay under one VI (811000 cycles): at 900000 every 60 fps game (Mischief Makers, Dr.
  Mario, Ridge Racer, Pilotwings, Smash ...) halves its frames. At 600000 none of 66 games changed its drawn frames in game, only a few
  boot sequences and Gauntlet (full speed on the RK3566, 26.8 -> 17.9 ms/VI on the H700).
- **Adaptive delay (`RdpFullSyncDelayMax`).** While the emulator is behind real time the delay rises 4000 a VI towards the maximum, so
  the game draws fewer frames, as it did on a console too slow for it, instead of running in slow motion. It falls back 20000 per
  second of VIs with slack; a game that keeps up never leaves the minimum. Hot Wheels (race) and the Pokemon Snap zoom go from
  24-27 ms/VI to full speed at half the frames on both devices. A game marginally behind (Pilotwings' intro) hunts between 60 and 30
  frames. Max <= Delay makes it fixed, which the equivalence harness sets (the delay would otherwise depend on the wall clock).
- **Estimated delay (`RdpClockScale`, `RdpClockScaleMax`).** foir exports `RdpSyncClocks`: an estimate of the RDP clocks of the
  commands before each full sync, from the primitives' shapes (area by cycle type plus setup; foir `docs/design.md`). The DP interrupt
  comes `RdpClockScale` percent of that after the task, rising towards `RdpClockScaleMax` while behind, at the same rates as above.
  `RdpFullSyncDelay(Max)` remain the fallback for a video plugin without the export, and the fixed / adaptive switch. A game with two
  full syncs a frame paid the constant twice: Mario Party 2 ran at 40 fps instead of 60 in its double-sync scenes, 60 with the
  estimate. At 250 % Gauntlet's ~325k-clock frames get about the old 600000; F-Zero X, Mario Tennis, Super Mario 64 and Hot Wheels'
  race draw the same frames as with the constant.

## Dynarec (arm64)

- **Conditional block exits are linked** through their stub. Upstream left them unlinked because `b.cond` reaches only 1 MB, so every
  taken one called the C linker: 6.7 % of Banjo-Tooie's emulation thread.
- **The indirect-jump lookup** reads a compact shadow of the block hash table (one cache line, no list entry to chase): 5.3 -> 2.6 %.
- Together 34.0 -> 32.2 ms per drawn VI in Banjo-Tooie on the RK3566, 36.5 -> 34.7 on the H700; Mario Tennis 30.4 -> 29.4 on the
  H700. Bit-exact (the same code runs).
- **Dirty blocks** verified since their pages were last written skip the `memcmp`, and loop-invariant register lookups are hoisted
  out of the host-register loops.
- **FPU rounding mode.** `CTC1` always stores `fcr31`, and the host rounding mode is loaded from it at power-on and at a savestate
  load. A C helper read a stale mode before (Mario Party 3's star blown up over the screen).

## Plugin Interface

- **Built-in plugin table** (`M64P_STATIC_PLUGINS`): the plugin API is resolved from a table instead of `dlsym`, for the bundle. No OSD.
- **`FullSyncDelivered`**: an optional video-plugin entry point, called before a DP interrupt is delivered and before a savestate.
  foir uses it to finish a frame behind the game (`DeferredDrain`) instead of at the full sync.
- **`RdpSyncClocks`**: the optional video-plugin export read for the estimated delay above.

## Netplay ([netplay.md](netplay.md))

- **Settings exchange** (version `0x504F0001`, 88 bytes): player 1's `RspResumeDelay`, `RspGfxTaskDelay`, `RdpFullSyncDelay` and
  `RdpClockScale` go with upstream's six. So do its clock (the RTC base), the ROM's MD5 and a build id, which the others check before the game
  starts.
- **Fixed delay.** The adaptive DP delay is off during netplay: it follows each player's own wall clock. The minimums are the values.
- **RTC.** The cart, Transfer Pak and 64DD RTC run from player 1's clock plus emulated time.
- **Reset** is refused during netplay, like save states and pause.
- **`M64CORE_NETPLAY_ACTIVE`** (query only) tells the plugins to pin their emulation-visible options.
- **Missing inputs** are waited for on the emulation thread (socket poll), not with a thread per missing event.
- **Sockets.** Netplay uses POSIX sockets, not SDL2_net (Windows or `NETPLAY_SDL_NET=1` keep SDL_net).

