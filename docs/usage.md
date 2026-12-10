# Using the cart

## After flashing

No power cycle. The board reboots itself and the drive appears within a few
seconds.

If nothing appears after ~30 seconds, unplug and replug the USB cable once. If it
still does not appear, the firmware did not start: hold BOOTSEL, plug in, and
reflash.

## Putting ROMs on the card

1. Plug the Pico into a PC with a data cable.
2. A drive appears. The whole drive is the ROM folder.
3. Copy files into `rom\` or any subfolder. Subfolders show up as submenus on the
   console.
4. Unplug the cable. That is what starts the cartridge.

While the drive is mounted the console is held in reset, so the screen stays
blank. That is normal.

Limits:

- File names: 32 characters maximum. Longer names get truncated in the menu and
  will not load.
- Extensions: `.a26`, `.bin`, `.rom`. The type is detected from the file, not the
  name.
- No zips. There is no decompressor.
- 4 KB clusters, so a 2 KB ROM still uses 4 KB.

Scripted copy:

```powershell
.\tools\copy_roms.ps1 -Tsv ..\docs\full-layout.tsv -Root ..\ROMS -Drive E:
```

## Reflashing

**With the cart installed and working:** plug USB in, wait for the drive, then

```sh
cd firmware
pio run -e pico4mb -t upload
```

The firmware keeps USB alive, so the 1200-baud reset works. Untested end to end
on an installed cart.

**If the firmware is stuck:** hold BOOTSEL while plugging USB in, then drag the
`.uf2` onto `RPI-RP2`. On a clone with BOOT and RESET buttons: hold BOOT, tap
RESET, release BOOT.

BOOTSEL is not reachable through a USB cut-out. Fit a switch across the BOOT
button, or you will have to open the console after a bad flash.

## Using a real cartridge

The internal cart and a real cartridge must never drive the bus at the same time.
A two-position switch does it. The two channels used are CH2 and CH3; CH1 is
unused.

| Channel | INTERNAL | REAL CART |
| --- | --- | --- |
| CH2 | Pico powered | Pico unpowered |
| CH3 | firmware controls `/RES` | reset stage forced off |

Procedure: power the console off, move the switch, insert or remove the
cartridge, power on.

With CH2 open the Pico is off and its pins are high impedance. The 1 kΩ series
resistors limit what the console can push into it to about 1 mA per line. That
is a mitigation, not full isolation.

If 74LVC245A buffers are fitted you also need to stop them driving the bus in
REAL CART mode. There is no spare switch channel for that, so unplug the USB
cable: with the Pico unpowered the buffers go high impedance on their own.

## Safety

- Power the console off before changing the switch or inserting a cartridge.
- Never feed 5 V into the Pico's 3V3 pin.
- Do not leave zips on the card; the menu lists them and they cannot load.
