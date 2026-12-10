# Atari 2600 Jr. — internal Pico ROM cart

An RP2040-based cartridge that lives **inside** an Atari 2600 Jr., sits in
parallel with the physical cartridge slot, and serves Atari 2600 ROMs from
internal flash. ROMs are added by plugging the Pico into a PC, where it appears
as a normal drive containing a `rom` folder.

Firmware is a green-Pico/clone adaptation of
[PlusCart-Pico](https://github.com/gtortone/PlusCart-Pico) (GPL-3.0).

> **AI-assisted project.** The firmware adaptation, documentation and tooling
> were produced by an AI coding agent (OpenCode) working under the owner's
> direction, then iterated against real hardware. Code and prose should be
> treated as reviewed-by-owner, not as audited engineering. Any hardware claim
> not confirmed against a file, schematic or datasheet is marked **UNVERIFIED**.
> See [docs/ai-assistance.md](docs/ai-assistance.md), which also reviews an
> external AI conversation about level shifting and corrects its errors.

## Status

| Item | State |
| --- | --- |
| Firmware builds (2 MB and 4 MB boards) | yes |
| Bus remapped for the official Pico (GP23–25, GP29 not available) | yes |
| ROM drive over USB mass storage | **works, verified on Windows 11** |
| ROMs survive a firmware reflash | **yes, verified** |
| ROM capacity | 1.49 MB (2 MB board) / ~3.4 MB (4 MB board) |
| Drive stays mounted with no timeout | yes |
| Wiring to a real console | **not yet done** |
| Cartridge emulation on a real 2600 Jr. | **not yet tested** |
| `/RES` hold timing on hardware | **not yet verified** |

## Two firmware variants

| PlatformIO env | Board | Flash | Filesystem | ROMs |
| --- | --- | --- | --- | --- |
| `pico` | official Raspberry Pi Pico | 2 MB | 1.62 MB | ~1.49 MB usable |
| `pico4mb` | RP2040 USB-C clone ("purple" style) | 4 MB | 3.50 MB | ~3.4 MB usable |
| `pico-buf` | official 2 MB Pico, with a 74LVC245A data buffer | 2 MB | 1.62 MB | ~1.49 MB usable |
| `pico4mb-buf` | 4 MB clone, with a 74LVC245A data buffer | 4 MB | 3.50 MB | ~3.4 MB usable |

The filesystem size must stay a **multiple of 4 KB** — otherwise `_FS_start`
becomes unaligned and `flash_range_erase()` fails. `1664K` and `3584K` satisfy
this; `1.6MB` does not.

The 4 MB variant uses `boot2_generic_03h_4_padded_checksum.S`, because clone
flash parts are usually not W25Q080-compatible.

## Quick start

```sh
cd firmware
/home/dferron/.venvs/platformio/bin/pio run -e pico        # or -e pico4mb
```

Flash: hold BOOTSEL while plugging in USB, then drag
`.pio/build/<env>/firmware.uf2` onto `RPI-RP2`, or run `tools/flash.sh`.

Then:

1. Plug into a PC. A drive appears; the whole drive *is* the ROM folder.

   ```text
   <drive>:\
     US\A-B-C\...      <- ROMs go here
   ```

2. Copy ROMs, then **unplug** — that is what starts the cartridge.
3. Plug into the console and power on: `Offline ROMs -> ... -> game`.

The drive stays mounted for as long as USB is connected. When the cart is
powered from the console there is no USB host, so it boots immediately.

**Right after flashing, no power cycle is needed**: the board reboots itself and
the drive is available within a few seconds, ready for ROMs. First-boot
formatting is now milliseconds (`FF_USE_TRIM` disabled), not minutes.

**Reflashing once the cart is inside the console:** plug USB in, wait for the
drive, then `pio run -e pico4mb -t upload` (the firmware keeps USB alive, so the
1200-baud reset works). If the firmware is wedged, use BOOTSEL — plan for a
reachable BOOT button when mounting. Full procedure, limits and safety notes:
[docs/usage.md](docs/usage.md).

## Pin map (both variants)

| Signal | GPIO |
| --- | --- |
| A0–A12 (A12 = enable, active high) | GP0–GP12 |
| D0–D7 (bidirectional) | GP13–GP20 |
| 6507 `/RES` hold (via NPN) | GP21 |
| spare | GP22, GP26, GP27, GP28 |

Upstream PlusCart-Pico puts the data bus on GP22–GP29, which is impossible on an
official Pico (GP23, GP24, GP25 and GP29 are internal). This remap also avoids
the LED / WS2812 pins that clones often route to GP23–GP25.

## Repository layout

```text
firmware/            PlatformIO project (GPL-3.0, derived from PlusCart-Pico)
  boards/pico4mb.json  4 MB clone board definition
  include/board.h      pin map
docs/
  wiring.md          cartridge-slot wiring, power, /RES, isolation
  level-shifting.md  5 V <-> 3.3 V options and what to avoid
  storage.md         filesystem, capacity, folder layout
  roms.md            curated list and how the card is filled
  usage.md           reflashing over USB and adding/changing ROMs
  bankswitching.md   supported schemes, what this set uses, limits
  troubleshooting.md the USB/storage debugging trail
  hardware.md        BOM and board variants
  ai-assistance.md   AI disclosure + level-shifter advice review
  project-rules.md   hardware rules, accuracy rules, verification status
  design-decisions.md why each choice was made (D1-D15)
  curated-roms.txt   the curated 120-title list (names only)
  full-layout.tsv    exact on-card layout (names only)
tools/               flash and ROM-copy helpers
```

## Documentation index

| Document | Contents |
| --- | --- |
| [docs/usage.md](docs/usage.md) | flashing, the ROM drive, using a real cartridge |
| [docs/wiring.md](docs/wiring.md) | slot pinout, 1 kΩ bus, power, `/RES`, mode switch, bring-up checklist |
| [docs/level-shifting.md](docs/level-shifting.md) | 1 kΩ vs 74LVC245A; why BSS138 and SN74AHCT125N were rejected |
| [docs/hardware.md](docs/hardware.md) | BOM, enclosure and mounting |
| [docs/storage.md](docs/storage.md) | filesystem, capacity, folder layout |
| [docs/roms.md](docs/roms.md) | curated list, naming rules, filling the card |
| [docs/bankswitching.md](docs/bankswitching.md) | supported schemes and the limits |
| [docs/troubleshooting.md](docs/troubleshooting.md) | every failure hit, and its cause |
| [docs/design-decisions.md](docs/design-decisions.md) | why each decision was made (D1–D15) |
| [docs/project-rules.md](docs/project-rules.md) | non-negotiable rules and verification status |
| [docs/ai-assistance.md](docs/ai-assistance.md) | AI disclosure and the level-shifter review |
| [docs/print/](docs/print/) | **print-ready wiring sheets** — `wiring-2mb.pdf`, `wiring-4mb.pdf` (plus HTML source) |
| [CHANGELOG.md](CHANGELOG.md) | release history |

## License and credits

Firmware is derived from [PlusCart-Pico](https://github.com/gtortone/PlusCart-Pico)
by gtortone (GPL-3.0) and keeps that licence. Cartridge-slot break-out geometry
and pinout reference: [UnoCart-2600](https://github.com/robinhedwards/UnoCart-2600)
by Robin Edwards.

**No ROM images are included in this repository.** `docs/` only lists titles.
