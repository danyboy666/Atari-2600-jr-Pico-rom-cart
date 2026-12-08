# Bankswitching

Status: **implemented in the firmware, inherited from PlusCart-Pico, but not yet
verified on real hardware.** Nothing in this file is a hardware-confirmed claim
until it says so.

## Supported schemes

From `include/cartridge_detection.h` and the dispatch chain in
`src/main.cpp` (`launch_cart_core1(_emulate_…)`):

| Scheme | Sizes | Emulation entry point |
| --- | --- | --- |
| 2K | 2 KB | `_emulate_standard_cartridge` |
| 4K | 4 KB | `_emulate_standard_cartridge` |
| 4KSC (Superchip) | 4 KB + RAM | `_emulate_standard_cartridge` |
| F8 / F6 / F4 | 8 / 16 / 32 KB | `_emulate_standard_cartridge` |
| FE | 8 KB | `_emulate_FE_cartridge` |
| 3F | 8 KB | `_emulate_3F_cartridge` |
| 3E | 8/12/16 KB | `_emulate_3E_cartridge` |
| E0 (Parker Bros) | 8 KB | `_emulate_E0_cartridge` |
| 0840 | 8 KB | `_emulate_0840_cartridge` |
| CV | 2/4 KB | `_emulate_CV_cartridge` |
| F0 | 8/16/32/64 KB | `_emulate_F0_cartridge` |
| FA (CBS RAM+) | 12 KB | `_emulate_FA_cartridge` |
| E7 (M-Network) | 8/12/16 KB | `_emulate_E7_cartridge` |
| DPC (Pitfall II) | 10 495 B | `_emulate_DPC_cartridge` |
| 3E+ | ≤ 64 KB | `_emulate_3EPlus_cartridge` |
| UA | 8 KB | `_emulate_UA_cartridge` |
| AR / Supercharger | multiples of 8448 | `_emulate_ar_cartridge` |
| DF / BF / SB / ACE / ELF | large | separate emulation files |

## What this ROM set actually uses

Measured across all 452 files on the card:

| Size | Files | Detected as |
| --- | --- | --- |
| 2 048 | 43 | 2K |
| 4 096 | 251 | 4K |
| 8 192 | 96 | F8 / E0 / 3E / 3F / UA / FE / 0840 / E7 (heuristic) |
| 8 448 | 13 | AR (single-tape Supercharger) |
| 10 495 | 1 | DPC (Pitfall II) |
| 12 288 | 3 | E7 or FA |
| 16 384 | 42 | E7 / 3E / F6 |
| 25 344 | 1 | AR (3 tapes: Survival Island) |
| 32 768 | 1 | 3E / 3F / F4 — *Fatal Run* is F4 |
| 33 792 | 1 | AR (4 tapes: Escape from the Mindmaster) |

Every one of those has a dispatch branch, so no title in the set falls into an
unimplemented scheme.

## How detection works

`identify_cartridge()` (`src/main.cpp`) first tries the **file extension** table,
then falls back to **size plus content heuristics** (the Stella-derived
detector). `.a26`, `.bin` and `.rom` deliberately map to `base_type_None`, so
they always go through the heuristic path.

Consequences:

- An 8 KB title is identified by comparing the file against known patterns. A
  mis-detection shows as **wrong graphics or a hang**, not as a load error.
- 32 KB is the least certain bucket (3E / 3F / F4 / DPC+).

## Known limitations

- **DPC+ is detected but has no emulation branch.** It only appears in homebrew
  titles; nothing in this ROM set uses it. A DPC+ file would be identified and
  then fall through the dispatch chain.
- **Supercharger multi-tape games** are stored as one file per tape
  (`Dragonstomper`, `… (tape 2)`, `… (tape 3)`). Each tape must be selected in
  order, as on the original hardware.
- **Heuristic mis-detection** is possible for 8 KB and 32 KB titles.
- Nothing here has been confirmed on a console yet; the first hardware run is
  the real test.

## How to verify on hardware

1. Boot the cart and pick a title from each size bucket above.
2. For 8 KB, try one F8 (`Centipede`), one E0 (`Ghostbusters`), one 3F
   (`Miner 2049er`) and one FE (`Robot Tank`) — those exercise the four most
   different 8 KB schemes.
3. For bank switching specifically, a title that visibly changes graphics when
   it switches banks (e.g. `Fatal Run` for F4, `Pitfall II` for DPC) is the
   quickest confirmation.
4. If a title misbehaves, note the file name and size — that identifies the
   scheme, and the heuristic in `identify_cartridge()` can be adjusted.
