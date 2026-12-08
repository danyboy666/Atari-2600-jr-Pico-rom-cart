# Firmware — green-Pico PlusCart adaptation

Base: [gtortone/PlusCart-Pico](https://github.com/gtortone/PlusCart-Pico) @
`45b1605` (GPL-3.0), adapted for the **official green Raspberry Pi Pico**.

## Status

| Item | State |
| --- | --- |
| Builds for `pico` environment | yes |
| Bus remapped to green-Pico pins | yes |
| SD card / WiFi / debug UART removed | yes |
| Storage: FatFS + `/rom` on the internal flash partition | yes — **1.49 MB** |
| USB mass storage (drag-and-drop ROMs) | **works — verified on Windows** |
| ROMs survive a firmware reflash | **yes (verified)** |
| ROM set | 248 titles, 3-letter folders, drive full |
| 6507 `/RES` hold on boot | added, unverified on a console |
| Cartridge emulation on a real Atari | **not yet tested** |

## Using the cart

1. Plug the Pico into a PC with a USB data cable.
2. A drive appears — the whole drive *is* the ROM folder:

```text
<drive>:\
  rom\            <- drop *.bin / *.a26 (subfolders become submenus)
  System Volume Information\
```

3. Copy ROMs into `rom\`, then **eject the drive or unplug the cable**.
4. Plug into the console and power on: `Offline ROMs -> rom -> game`.

The drive stays mounted for as long as the USB cable is connected — no timeout.
Unplugging is what starts the cartridge; when the cart is powered from the
console there is no USB host, so it boots immediately.

## Why it is built this way

Two RP2040 rules drove the design; both caused weeks of "unknown device":

1. **Flash erase/program turns XIP off.** If the other core executes from flash
   at that moment the chip hard-faults. So all flash work (mount, format, and
   every host write) happens with core1 idle: the drive is only exposed
   *before* the cartridge starts, then removed.
2. **`rp2040.idleOtherCore()` cannot park the cartridge core** — our core1 loop
   never acknowledges it, so core0 blocks and USB dies. If core1 ever needs to
   coexist with host writes, use `multicore_lockout_start_blocking()` with
   `multicore_lockout_victim_init()` on the victim (see `launch_cart_core1()`).

## Green-Pico pin map

The stock PlusCart-Pico data bus (GP22–GP29) is impossible on the official Pico:
GP23, GP24, GP25 and GP29 are internal. The remap keeps both buses contiguous:

| Signal | GPIO | Notes |
| --- | --- | --- |
| A0–A11 | GP0–GP11 | address bus |
| A12 / cart enable | GP12 | also `PINENABLE` |
| D0–D7 | GP13–GP20 | data bus |
| 6507 `/RES` hold | GP21 | drives 2N3904 base via 1 kΩ |
| On-board LED | GP25 | internal, not used for the bus |
| Free | GP22, GP26, GP27, GP28 | spare (microSD candidate) |

## Reset-hold circuit

```
GP21 ──1k──┐
           ├── base 2N3904 (emitter → GND, collector → 6507 /RES)
3V3 ──10k──┘
```

The 10 kΩ pull-up holds the 6507 in reset from power-on until the firmware
releases GP21. With the Pico unpowered, 3V3 is 0 V, the transistor is off and a
physical cartridge boots normally.

## Build

```sh
cd firmware
/home/dferron/.venvs/platformio/bin/pio run -e pico            # firmware only
/home/dferron/.venvs/platformio/bin/pio run -t buildunified    # firmware + data/
```

`firmware.uf2` is what you normally flash. `buildunified` additionally bakes
`firmware/data/` into the filesystem — only needed to pre-seed ROMs, since the
drive handles that now.

## Flash

Put the Pico in BOOTSEL (hold the button while plugging USB) and drag
`firmware.uf2` onto `RPI-RP2`, or:

```sh
./tools/flash.sh
```

While the firmware is serving the drive it also accepts the arduino-pico
1200-baud touch, so `pio run -t upload` works during that window.

## Debugging

- `tools/watch_serial.ps1 -Port COM3 -Seconds 60` — attaches to CDC and prints
  the boot log, re-attaching across reboots.
- Boot tracing to EEPROM is compiled out; build with `-DDBG_TRACE=1` to record
  stage numbers (read back as `trace from last boot: N`).

## Known limitations

- The cartridge path has never been run on a real 2600 Jr.
- The drive is only exposed before the cartridge starts (see above).
- No on-console "USB busy" indicator; the console is simply held in reset.
