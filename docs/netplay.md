# Netplay

The emulation side of netplay for the bundle: the core's own netplay (input lockstep through a relay server, from
simple64), made deterministic for this fork and its plugins, with the relay server inside the hosting player's
process. How a launcher arranges the session (network, discovery, which ROM) is left to it. For spruce's Netplay app,
that means a hook like its DS one, which only has to pass the two options below.

What each component does for it:

| component | what |
|---|---|
| core (dento) | the settings exchange carries the fork's timing, the RTC base, the ROM's MD5 and a build id; the adaptive DP delay off; the RTC from emulated time; reset refused; `M64CORE_NETPLAY_ACTIVE`; no thread per missing input; POSIX sockets instead of SDL2_net |
| foir | lockstep: every RDP list finishes before `ProcessRDPList` returns; RelaxedPrecision, FastPerspective, TextureLod exact, FrameSkip 0; also live FrameSkip changes now apply |
| arMLEt | the defaults with the probe and the ucode cache off |
| suxty | no auto-load or auto-save; save states, reset and fast-forward refused; Quit works |
| inn | `--netplay-host` / `--netplay-join`, the relay server (`src/netplay_server.c`) |

altru needs nothing: it only reads emulated state.

## Build

Every bundle build has netplay (`bundle/build-bundle.sh` prints its build id).

Both players need **the same binary**: the build id (from the superproject's and components' commits, uncommitted
changes and the target) is checked before the game starts, and so is the ROM (MD5). To pair builds of two targets
(an x86_64 desktop with a handheld), build both with the same `NETPLAY_BUILD_ID_FORCE=<id>`; see "Across targets" below.

## Use

```sh
./mupen64plus --netplay-host ... game.z64                 # player 1; relay server on port 45000 (TCP and UDP)
./mupen64plus --netplay-join 10.0.0.1 ... game.z64        # player 2 (the first free one from 2)
```

| option | default | |
|---|---|---|
| `--netplay-port (port)` | 45000 | TCP and UDP. spruce's Netplay uses 55435, 55437 and 55440 itself |
| `--netplay-players (n)` | 2 | host: registrations to wait for before the game starts |
| `--netplay-wait (s)` | 60 | host: longest wait for the players (then it starts with those there); client: how long to keep trying to connect |
| `--netplay-delay (n)` | 2 | host: input delay in frames, at least 1 |

Exit code 15: netplay could not start (no connection, no free player, a different ROM or build than player 1's).

What a launcher hook needs to do:
- pass `--netplay-host` (host) or `--netplay-join <peer>` (client);
- keep the network up (spruce's "Disable WiFi in game" would cut it);
- nothing about `M64P_AUTOLOAD`: suxty ignores it during netplay.

Player 1's save files (EEPROM, SRAM, FlashRAM, Controller Pak) are sent to the others at start, and only player 1
writes its saves. Save states, reset, fast-forward and pause are refused during netplay. The in-game menu still
opens, but this player's emulation stops while it is up, so the others wait; after 10 s they drop the connection.

## What was checked, and what was not

Test ROMs, x86_64 (this repository's `x86_64` target, LTO), two instances over 127.0.0.1:
- **Sessions:** the CPU test ROM below and krom's `CPUADD` ran with no desync.
- **Stalls:** the same held with the client frozen 0.3 s out of every 1.5 s.
- **Real inputs:** a throwaway build sent wall-clock-driven presses from the client (not committed). With them the
  test ROM's CP0 state depends on the input, and the players still matched.
- **Detection:** in another throwaway build the client corrupted its CP0 sync data from VI 1200 on; the server
  reported "desynced at VI 1200".
- **Refusals:** a different ROM is refused with both MD5s in the message. When a player is killed, the others log
  "player 2 has disconnected".

Mario Kart 64 (USA), 2026-12-01:
- **x86_64, two instances over 127.0.0.1:** headless, scripted virtual pads (uinput) took both players through the
  menus into a 2P Mario GP race and a 2P VS race with each player steering differently. No desync; the two players'
  screenshots at the same frame were byte-identical (53 of 53 pairs in the VS race).
- **rgdsplus (aarch64) hosting, x86_64 desktop joining over the LAN:** with `NETPLAY_BUILD_ID_FORCE`, 2 players
  (≈ 3.5 min) and 4 players (three desktop clients, ≈ 4.5 min). Both ran at full speed (16.67 ms a frame on every
  player). Driving and items (a red shell) looked the same on every screen.

Across targets: the server reports a desync at the first check (VI 0) because the CP0 registers differ, not
necessarily the game. The desktop runs the old dynarec and aarch64 the new one, and they count cycles differently
(Count, Random). The server only logs the first mismatch, so the logs say nothing about later drift; judge such
sessions by eye. Running every player on the same CPU core (`--emumode 1`) would make the check meaningful across
targets; not tried.

Not checked:
- two devices (same target, the case the build id is for);
- what lockstep costs foir in frame time on the devices;
- the rg35xxsp build at run time;
- a session over Wi-Fi.

Known issue: a client whose host has gone does not exit on SIGTERM (suxty's save-and-quit on the signal waits);
SIGKILL ends it.

The determinism audit behind these changes: foir's workers wrote RDRAM while the game's CPU ran (`DeferredDrain`).
arMLEt's validator chose native vs JIT by thread timing and per-device cache. The core's adaptive DP delay followed
the wall clock. None of the fork's timing options were sent to the other players.

## Test kit (`bundle/netplay/`)

```sh
bundle/netplay/make-test-rom.sh CPUADD.N64 PADTEST.z64      # needs binutils-mips-linux-gnu; CPUADD.N64 from github.com/PeterLemon/N64 (CPUTest/CPU/ADD)
bundle/netplay/run-localhost.sh out/x86_64/mupen64plus-pow2 ext/mupen64plus-core-dento/data PADTEST.z64 40 1
```

`padtest.s` sets up the VI and polls controllers 1 and 2 through the PIF. The pause between polls and CP0 Compare
depend on the buttons read, so players that disagree about an input diverge where the desync check looks.
`run-localhost.sh` runs a host and a client (each on its own Xvfb when there is no `DISPLAY`). Its last argument
freezes the client periodically. Any `desynced` / `de-synced` line in its summary is a failure.

## Protocol

The core fork's netplay version is `0x504F0001`; upstream's is 1. The settings message is 88 bytes instead of 24,
so this front-end and server do not interoperate with simple64 / RMG / gopher64 servers, and the other way round.
`ConfigSendNetplayConfig` / `ConfigReceiveNetplayConfig` (plugin settings over the session's TCP connection) are
not served by this relay; none of the bundle's plugins use them.
