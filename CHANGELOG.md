# Changelog

> Note: the documentation was consolidated on 2026-12-10. Some older entries
> below refer to files that no longer exist (`ai-assistance.md`,
> `project-rules.md`, `design-decisions.md`, `storage.md`); their content was
> folded into `README.md`, `docs/wiring.md`, `docs/level-shifting.md` and
> `docs/troubleshooting.md`.

## v1.0.0-4mb — RP2040 4 MB clone

Same firmware as `v1.0.0-2mb`, built for RP2040 boards with **4 MB** of flash
(e.g. the "RP2040 TYPE-C 4MB" purple-style clone).

- Board definition `pico4mb` (`upload.maximum_size = 4194304`).
- Filesystem **3584K** (3.50 MB) → ~3.4 MB of ROM storage.
- Boot stage 2: `boot2_generic_03h_4_padded_checksum.S`, because clone flash
  parts are usually not W25Q080-compatible. **Flashing the 2 MB build onto a
  clone may leave it not booting at all.**
- Sketch headroom 508 KB (firmware currently 264 KB).

Asset: `firmware-pico4mb-4mb.uf2`

## v1.0.0-2mb — official Raspberry Pi Pico (2 MB)

First published build.

- Derived from PlusCart-Pico `45b1605` (GPL-3.0), adapted for the official
  green Pico: bus remapped to `GP0–GP12` (A0–A12), `GP13–GP20` (D0–D7),
  `GP21` (6507 `/RES` hold), because GP23/24/25/29 are internal on that board.
- ROM storage: FatFS on the `_FS` partition, **1664K** (1.62 MB), auto-format,
  no wear-levelling (4 KB clusters), volume 1 564 672 B, ~1.49 MB usable.
- USB mass storage: the drive **is** the ROM folder and stays mounted while the
  cable is connected — no timeout. Unplugging starts the cartridge.
- Single USB enumeration (the CDC-only device is dropped before setup), so
  Windows no longer sees the cart twice.
- `tud_task()` is pumped on core0 while core1 serves the cartridge bus, so USB
  is never starved.
- 6507 `/RES` hold from `setup()`, released in `loop()`.
- Boot trace (`-DDBG_TRACE=1`) to EEPROM plus a 30 s watchdog: a wedged boot is
  recoverable and diagnosable.

Asset: `firmware-pico-2mb.uf2`

## Notes for both releases

- **No ROMs are included.** The repository only lists titles.
- Firmware licence: GPL-3.0, inherited from PlusCart-Pico.
- The `.uf2` must match the board's flash size. 2 MB build on a 2 MB Pico;
  4 MB build on a 4 MB clone.

## v1.0.1 — clone boot fixes (2 MB and 4 MB)

Fixes two bugs found on real hardware (RP2040 USB-C clone, Winbond W25Q32 4 MB).

- **Overclock is now opt-in.** `set_sys_clock_khz(120000, true)` ran before USB
  was configured and left clones unable to enumerate at all. Default is now the
  stock clock; opt in with `-DCART_OC_MHZ=<mhz>`.
- **Watchdog raised from 120 s to 600 s.** The first boot has to create the
  filesystem; 3.5 MB takes minutes, so the 120 s watchdog rebooted the board
  mid-format every time and the drive never appeared. It now formats once and
  mounts instantly afterwards.
- Boot2 for the 4 MB profile stays `boot2_generic_03h_4_padded_checksum.S`.

Verified: 4 MB board mounts a 3,530,752 B volume (3.37 MB), 452 ROMs copied,
438,272 B free.

Assets: `firmware-pico-2mb.uf2`, `firmware-pico4mb-4mb.uf2`

## Documentation update — AI disclosure and operating guide

No firmware change.

- **AI-assistance disclosure** added to `README.md` and a new
  `docs/ai-assistance.md`, which also reviews an external AI (Gemini)
  conversation about level shifting and records what was wrong in it:
  "RP2040 pins are 5 V tolerant" (false, abs max 3.6 V) and "the 2600 supplies
  5 V on pin 20" (false, it is contact 11/23).
- **`docs/usage.md`** — how to reflash over USB once the cart is installed in the
  console (1200-baud touch while the drive is served, or BOOTSEL), how to add or
  change ROMs, name/length/extension limits, and the safety rules.
- **`docs/bankswitching.md`** — every supported scheme with its emulation entry
  point, the size breakdown of the 452-file set, and the known limits (DPC+ has
  no emulation branch; 8 KB and 32 KB rely on heuristics; Supercharger titles
  are one file per tape).

## v1.0.2 — fast first-boot format, cleanup

- **`FF_USE_TRIM` disabled at build time** (`scripts/extra_script.py` patches the
  framework's `ffconf.h`, idempotently). With TRIM on, `f_mkfs()` erased every
  cluster through `CTRL_TRIM` — about 900 × 4 KB erases for a 3.5 MB volume,
  which took minutes and made a freshly flashed board look dead. Formatting now
  only writes the boot sector, FAT and root directory.
- **Drive is ready immediately after flashing**: no power cycle needed, the board
  reboots itself and the drive appears within a few seconds
  (`docs/usage.md` §0).
- Repository cleanup: maintainer-only files (`AGENTS.md`, `opencode.json`,
  `opencode_history.md`, `.env.example`) are gitignored and were removed from the
  repository and its history. Their project-relevant rules are published as
  `docs/project-rules.md`. Superseded layout files removed; `docs/roms.md` now
  points at `docs/full-layout.tsv` and `tools/copy_roms.ps1`.

## Documentation update — wiring decisions, safety, commit policy

No firmware change.

- **`docs/wiring.md` rewritten** around the final decisions: **1 kΩ** series
  resistors (with the injection-current table that justifies it), the mode-switch
  table for CH1/CH2/CH3, the power-off procedure, and a "what is and is not
  isolated" analysis.
- **`docs/level-shifting.md`** now records the parts actually on hand and why they
  were rejected: BSS138 modules (~500 ns rise time from 10 kΩ pull-ups, and their
  body diode does not isolate an unpowered Pico) and SN74AHCT125N (5 V-only VCC,
  unidirectional, and the slot has no R/W line so `/OE` would need a GPIO).
- **`docs/hardware.md`** BOM updated: 21 × 1 kΩ, DPDT mode switch, NPN reset
  stage, Schottky, decoupling; rejected-parts table added.
- **`docs/usage.md`** gained the "using a real cartridge instead" workflow.
- **`docs/project-rules.md`** now lists everything that must never be committed
  (not just `.env`) and the ≥ 1 kΩ rule.

## Documentation update — internal install, Zener guidance, LVC245 method

No firmware change.

- **`docs/wiring.md`**: new §0 "Internal installation" (USB service port through
  the shell opening, BOOTSEL fallback, strain relief); a "do we need Zener
  diodes?" answer — not on the 21 bus lines, optional TVS on `VSYS`; and the mode
  switch now covers **both** 2-pole and 3-pole switches (CH1 power, CH2 reset
  force-off, CH3 buffer `/OE` only for the buffered build).
- **`docs/level-shifting.md`**: the full **3 × 74LVC245A** method documented for
  the later revision — pin-level connections for the address and data buses, DIR
  convention, the read→write / write→read sequencing that prevents contention,
  the `DATA_DIR_PIN` firmware change, and alternatives (74LVC541A, 74LVC1T45).
- **`docs/hardware.md`**: BOM notes for the 2/3-pole switch and the optional VSYS
  TVS; internal mounting section.

## Documentation update — enclosure and mounting

No firmware change.

- **`docs/hardware.md`**: new "Enclosure and mounting" section for the planned
  printed enclosure that snap-anchors to the underside grill — USB port alignment,
  **vent-clearance warning** (the grill is ventilation; do not cover it),
  BOOT-button access, cable strain relief, clip design in PETG, and the two
  mechanical claims that remain **UNVERIFIED** (grill load and console
  temperature).
- **`docs/wiring.md`** §0 cross-references it.

## Documentation update — consolidated design record

No firmware change.

- **`docs/design-decisions.md`** added: D1–D15, each with the decision, the
  reason, the consequence and an honest status. Covers the PlusCart base and pin
  remap, FatFS over LittleFS, mass storage over a serial protocol, the dual-core
  flash rule, stock clock, watchdog and boot trace, `FF_USE_TRIM`, 4 KB
  alignment, 3-letter folders and the 32-character limit, 1 kΩ resistors, the
  mode switch, the `/RES` stage, bankswitching limits, the no-ROMs/no-maintainer
  files policy, and the AI disclosure.
- **`README.md`**: explicit documentation index table linking every document.

## v1.0.3 — buffered data-bus build

- New PlatformIO env **`pico4mb-buf`** (`-DUSE_DATA_BUFFER=1`) for a 74LVC245A on
  the data bus with **DIR driven from GP22**.
- `include/cartridge_io.h`: `SET_DATA_MODE_IN/OUT` now also drive DIR, with the
  ordering that prevents contention (input: release the Pico's pins before
  turning the buffer around; output: turn the buffer around before driving).
  Implemented as inline functions because several call sites use the macros
  without a trailing semicolon.
- `include/board.h`: `DATA_DIR_PIN 22`, defined only for the buffered build.
- `setup()` parks DIR at 0 (read) so the buffer never drives the console before
  the cartridge starts.
- **The default builds are unchanged** — `pico` and `pico4mb` compile the same
  code path as v1.0.2 (identical flash size) and remain the builds for the 1 kΩ
  resistor wiring.

## v1.0.4 — buffered build for the 2 MB Pico

- New PlatformIO env **`pico-buf`**: official 2 MB Pico with a 74LVC245A data-bus
  buffer, DIR on GP22 (`-DUSE_DATA_BUFFER=1`). Same firmware as `pico4mb-buf`,
  1664K filesystem.
- Build matrix is now complete for both boards:

  | Env | Board | Wiring |
  | --- | --- | --- |
  | `pico` | 2 MB Pico | 1 kΩ resistors |
  | `pico4mb` | 4 MB clone | 1 kΩ resistors |
  | `pico-buf` | 2 MB Pico | 74LVC245A |
  | `pico4mb-buf` | 4 MB clone | 74LVC245A |

  Default (resistor) builds remain unchanged.

## Documentation fix — mode switch channels CH2/CH3

- **`docs/usage.md` §3 corrected.** It still carried the *old* pole mapping
  (CH2 = buffers, CH3 = reset) and implied three positions. It now matches
  `docs/wiring.md` §7.
- Switch terminology fixed everywhere: **CH2 and CH3 are channels, not
  positions**. The switch has two positions, **INTERNAL** and **REAL CART**;
  CH1 is unused by the cart.
  - CH2 = Pico +5 V feed
  - CH3 = 6507 `/RES` NPN base → GND (forces the reset stage off)
- Buffered build note added: with 74LVC245A fitted, `/OE` needs a **third**
  channel, so either add one or unplug USB in REAL CART mode (an unpowered LVC
  part is high-Z via `Ioff`).
- Also corrected in `docs/hardware.md` (BOM + wiring table),
  `docs/wiring.md` (power diagram said CH1), `docs/project-rules.md` and
  `docs/design-decisions.md`.

## Printable wiring sheets

- **`docs/print/wiring-2mb.pdf`** and **`docs/print/wiring-4mb.pdf`**: A4,
  four pages each, meant to be printed and followed at the bench.
  - Parts checklist, full wire list ordered by **Pico physical pin** (GPIO,
    physical pin, signal, both slot numbering conventions, series resistor,
    tick box), power, `/RES` stage, CH2/CH3 switch table, tick-box build order,
    firmware table, and a symptom/check table.
  - Pinout verified against the Raspberry Pi Pico datasheet and documentation
    (GP0 = pin 1, GND on 3/8/13/18/23/28/38, VSYS 39, 3V3 36, GP21 = pin 27).
  - The two sheets differ only in board, filesystem size and firmware asset.
- HTML sources (`wiring-2mb.html`, `wiring-4mb.html`) are committed alongside so
  the sheets can be regenerated or edited.

## Printable sheets rebuilt around a physical slot map

- The two numbering conventions (Deathskull/ACM vs UnoCart) are **no longer
  presented as the pinout**. The sheets now describe the connector as **12
  positions × 2 faces**, derived from the UnoCart EAGLE footprint and
  cross-checked against the Deathskull table (they agree once the different
  numbering is accounted for).
- New **"identify it in two minutes"** section: continuity from each finger to the
  6507, with a tick box per line and the 6507 pin numbers
  (A0=5 … A12=17, D0=25 … D7=18, Vcc=4, Vss=2, `/RES`=1).
- Wire list now shows, per signal: GPIO, **Pico physical pin**, slot position,
  face, and the 6507 pin used to verify it.
- `docs/wiring.md` §1 rewritten the same way, with a short note explaining why the
  two published tables differ.
- Regenerated `docs/print/wiring-2mb.pdf` and `wiring-4mb.pdf` (4 pages each).
- Design record: added **D16**.

## Documentation rewrite — plain language, fewer files

Rewritten from scratch for readability. No firmware change.

- Removed four overlapping documents: `ai-assistance.md`, `project-rules.md`,
  `design-decisions.md`, `storage.md`.
- Their content is now in: `README.md` (AI note, short design notes),
  `docs/wiring.md` (the non-negotiable rules), `docs/level-shifting.md` (the
  5 V-tolerance myth), `docs/troubleshooting.md` (the failures).
- `README.md`, `docs/usage.md`, `docs/wiring.md`, `docs/hardware.md`,
  `docs/roms.md`, `docs/level-shifting.md`, `docs/bankswitching.md` and
  `docs/troubleshooting.md` rewritten in short, direct sentences.
- Print sheets: footer simplified, PDFs regenerated.

Documentation set is now eight Markdown files plus the print sheets:

```
README.md                    overview and quick start
CHANGELOG.md                 release history
docs/usage.md                flashing, ROMs, real-cartridge switch
docs/wiring.md               slot map, Pico pins, power, reset, switch
docs/hardware.md             parts, boards, enclosure
docs/roms.md                 what is on the card, naming, filling it
docs/level-shifting.md       1 kΩ vs 74LVC245A, parts that do not work
docs/bankswitching.md        supported types and limits
docs/troubleshooting.md      symptoms and fixes
docs/print/*.pdf             printable wiring checklists
docs/curated-roms.txt        list of curated titles
docs/full-layout.tsv         exact card layout
```
