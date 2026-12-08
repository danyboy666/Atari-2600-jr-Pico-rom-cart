# Project rules

These are the rules this project is built and reviewed against. They are the
public version of the maintainer's working notes.

## What must never be committed

Not just `.env`. The repository must stay free of all of the following:

| Category | Examples |
| --- | --- |
| Secrets | `.env`, `.env.*`, `*.pem`, `*.key`, tokens, API keys |
| ROM images | `ROMS/`, `*.bin`, `*.a26`, `*.zip` from a ROM set, `firmware/data/*.bin` |
| Maintainer-only files | `AGENTS.md`, `opencode.json`, `opencode_history.md`, `.opencode/`, `.opencode-workspace/`, `opencode-logs/`, `ai_scratchpad.md` |
| Build output | `.pio/`, `*.uf2`, `*.elf`, `*.hex`, `*.map` |
| Local scratch | `serial*.log`, `.probe*`, `.hashes.txt`, `captures/`, `Nouveau dossier/` |
| OS junk | `.DS_Store`, `Thumbs.db`, `desktop.ini` |

All of these are in `.gitignore`. If something slips in, remove it from the
repository **and its history** — a later commit does not unpublish it.

## Hardware rules (non-negotiable)

- RP2040 GPIOs are **3.3 V** (absolute maximum 3.6 V); the Atari cartridge bus is
  **5 V TTL**. Never propose a direct connection without protection.
- **Series resistors must be ≥ 1 kΩ** when a real cartridge can be inserted with
  the Pico unpowered. 220 Ω lets ~5 mA per line flow into the RP2040's clamp
  diodes (~105 mA across 21 lines), which can damage or latch the chip. 1 kΩ
  gives ~1.1 mA per line and still passes an 838 ns bus cycle.
- The data bus **D0–D7 is bidirectional**. The firmware reads it for the PlusCart
  command hotspot (`DATA_IN_BYTE` in `emulate_firmware_cartridge()`), so data
  cannot be buffered one-way. A 74LVC245A used here needs **DIR driven by a
  GPIO** (GP22 is free).
- The cartridge slot has **no R/W line**, so any buffer enable must be driven by
  the Pico, never taken from the slot.
- On an **official Pico**, GP23, GP24, GP25 and GP29 are internal and must never
  be assigned. The bus is therefore remapped to GP0–GP21.
- **Never** allow the internal cart and a physical cartridge to drive the bus at
  the same time. The mode switch removes **power** (channel CH2); that is
  mandatory. CH3 forces the `/RES` stage off; the switch has two positions.
- Keep the **Schottky diode** between Atari +5 V and `VSYS`; USB power must not
  back-feed the console.
- An **unpowered Pico must not hold the 6507 `/RES` line low**. The NPN stage
  fails safe: with 3V3 at 0 V the transistor is off.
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

- Docs in Markdown; firmware in C++ under PlatformIO.
- Remote: `danyboy666/Atari-2600-jr-Pico-rom-cart` — nothing else.
- `docs/` lists ROM titles only; it never contains ROM data.

## Verification status

Confirmed on hardware:

- USB mass storage: drive enumerates, ROMs copied, ROMs survive a reflash.
- 4 MB clone: Winbond W25Q32, 3.37 MB volume, 452 ROMs on the card.
- Boot fixes: opt-in overclock, 600 s watchdog, `FF_USE_TRIM` off.

**Not yet confirmed:**

- Cartridge emulation on a real 2600 Jr.
- `/RES` hold timing.
- Bank switching (implemented, inherited from upstream — see
  `docs/bankswitching.md`).
- `pio run -t upload` end to end on an installed cart.
- Any of the wiring in `docs/wiring.md` — it has not been built yet.
