# Project rules

These are the rules this project is built and reviewed against. They are the
public version of the maintainer's working notes.

## Hardware rules (non-negotiable)

- RP2040 GPIOs are **3.3 V** (absolute maximum 3.6 V); the Atari cartridge bus is
  **5 V TTL**. Never propose a direct connection without addressing protection:
  220–470 Ω series resistors, or 74LVC245A buffers.
- The data bus **D0–D7 is bidirectional**. The firmware reads it for the PlusCart
  command hotspot (`DATA_IN_BYTE` in `emulate_firmware_cartridge()`), so data
  cannot be buffered one-way. A 74LVC245A used here needs **DIR driven by a
  GPIO** (GP22 is free).
- On an **official Pico**, GP23, GP24, GP25 and GP29 are internal and must never
  be assigned. The bus is therefore remapped to GP0–GP21.
- **Never** allow the internal cart and a physical cartridge to drive the bus at
  the same time. Power switching is part of the design, not an option.
- Keep the **Schottky diode** between Atari +5 V and `VSYS`; USB power must not
  back-feed the console.
- An **unpowered Pico must not hold the 6507 `/RES` line low**. Use the NPN
  open-collector stage (GP21 → 1 kΩ → 2N3904, 10 kΩ to 3V3).
- **Power the console off** before changing the mode switch or inserting a
  cartridge.
- **Flash erase/program disables XIP.** Never do it while the other core is
  executing from flash, or the RP2040 hard-faults. All flash work happens with
  core1 idle.
- The filesystem size must be a **multiple of 4 KB** (`1664K`, `3584K`), or
  `_FS_start` becomes unaligned and `flash_range_erase()` fails.
- Clone boards may not tolerate a PLL/clock change before USB is configured; the
  overclock is opt-in (`-DCART_OC_MHZ`) and the stock clock is the default.

## Accuracy rules

- **Verify pinouts, do not recall them.** Read `firmware/include/board.h`, the
  cited schematic, or the datasheet before stating a GPIO mapping.
- Mark any hardware claim not confirmed against a file, schematic, photo or
  datasheet as **UNVERIFIED**.
- Do not silently change the wiring table; record the change and the reason.
- Prefer citing file paths and line numbers over general statements.
- If two sources disagree, record the conflict instead of quietly picking one.
  Example: the cartridge slot has two mirrored pin numberings in circulation
  (see `docs/wiring.md`).

## Conventions

- **No ROM images in this repository.** `ROMS/`, `firmware/data/*.bin` and all
  `*.bin` are ignored; `docs/` lists titles only.
- Keep secrets local. `.env` and `.env.*` are never committed.
- Maintainer-only working files — agent instructions, local logs, tool config —
  are not part of this repository and are gitignored.
- Docs in Markdown; firmware in C++ under PlatformIO.

## Verification status

Confirmed on hardware:

- USB mass storage: drive enumerates, ROMs copied, ROMs survive a reflash.
- 4 MB clone: Winbond W25Q32 detected, 3.37 MB volume, 452 ROMs on the card.
- Boot fixes: opt-in overclock, 600 s watchdog.

**Not yet confirmed:**

- Cartridge emulation on a real 2600 Jr.
- `/RES` hold timing.
- Bank switching (implemented, inherited from upstream — see
  `docs/bankswitching.md`).
- `pio run -t upload` end to end on an installed cart.
