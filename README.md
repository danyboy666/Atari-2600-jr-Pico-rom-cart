# Atari 2600 Jr. internal cart

A Raspberry Pi Pico cartridge that lives inside an Atari 2600 Jr., wired in
parallel with the cartridge slot. ROMs are stored on the Pico's flash and appear
on a PC as a normal USB drive. A switch cuts the Pico off when you want to use a
real cartridge.

Firmware is based on [PlusCart-Pico](https://github.com/gtortone/PlusCart-Pico)
(GPL-3.0).

## Status

Working and tested:

- USB drive: appears a few seconds after flashing, stays until you unplug it.
- ROMs copied over USB survive a firmware reflash.
- 452 ROMs on the 4 MB build, 438 KB free.

Not built or tested yet:

- The wiring to a console. `docs/wiring.md` is a plan, not a build record.
- Cartridge emulation, bank switching and `/RES` timing on real hardware.

## Builds

| PlatformIO env | Board | ROM space | Use for |
| --- | --- | --- | --- |
| `pico` | official Pico | 1.49 MB | 1 kΩ resistors |
| `pico4mb` | 4 MB RP2040 clone | 3.37 MB | 1 kΩ resistors |
| `pico-buf` | official Pico | 1.49 MB | 74LVC245A buffers |
| `pico4mb-buf` | 4 MB RP2040 clone | 3.37 MB | 74LVC245A buffers |

Buffers fitted means you must flash the `-buf` build. Resistors work with any
build, but the plain one is the right choice.

```sh
cd firmware
/home/dferron/.venvs/platformio/bin/pio run -e pico4mb
```

Flash: hold BOOTSEL, plug in USB, drag `.pio/build/<env>/firmware.uf2` onto
`RPI-RP2`. No power cycle needed afterwards.

## Using it

1. Plug the Pico into a PC. A drive appears; the whole drive is the ROM folder.
2. Copy `.a26` / `.bin` files into `rom\`, or into subfolders.
3. Unplug. The cartridge starts.

Names must be 32 characters or shorter. Zips are not supported.

Details: `docs/usage.md`.

## Wiring it

Print `docs/print/wiring-2mb.pdf` or `docs/print/wiring-4mb.pdf` and work from
that at the bench. It has the parts list, wire list, continuity check, reset
stage and switch.

Summary: A0–A12 to GP0–GP12, D0–D7 to GP13–GP20, `/RES` to GP21, each bus line
through 1 kΩ. Power comes from the cartridge slot through a Schottky diode into
VSYS.

## Repository

```
firmware/        PlatformIO project
docs/            usage, wiring, hardware, ROMs, bank switching, troubleshooting
docs/print/      print-ready wiring sheets (PDF)
tools/           flashing and ROM-copy scripts
```

Documentation index:

| File | Contents |
| --- | --- |
| `docs/usage.md` | flashing, ROMs, the real-cartridge switch |
| `docs/wiring.md` | slot pinout, Pico pins, reset stage, power, switch |
| `docs/print/*.pdf` | the same, as a printable checklist |
| `docs/hardware.md` | bill of materials, enclosure |
| `docs/roms.md` | folder layout, naming rules, filling the card |
| `docs/level-shifting.md` | 1 kΩ vs 74LVC245A, and parts that do not work |
| `docs/bankswitching.md` | supported cartridge types and limits |
| `docs/troubleshooting.md` | known failures and fixes |
| `CHANGELOG.md` | release history |

## Notes

No ROM images are in this repository; `docs/` only lists titles.

This project was written with AI assistance (an AI coding agent working under
the owner's direction, iterated against real hardware). Treat the code and docs
as reviewed rather than audited. Anything unconfirmed by a file, datasheet or
measurement is marked as untested.

License: GPL-3.0, inherited from PlusCart-Pico. Cartridge-slot geometry
reference: [UnoCart-2600](https://github.com/robinhedwards/UnoCart-2600).
