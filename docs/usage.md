# Using the cart

Two things you do with it: **reflash the firmware** and **put ROMs on the card**.
Both happen over the same USB connection.

The cartridge is installed inside the console, so USB access is the only way in.
Plan for that when mounting it — see "Getting to BOOTSEL" below.

---

## 0. Right after flashing — what you should see

**No power cycle is needed.** The UF2 write reboots the board by itself and the
firmware starts immediately.

| Time after the copy finishes | What happens |
| --- | --- |
| ~1 s | board reboots into the new firmware |
| ~2–5 s | the drive appears in Windows/Explorer |
| immediately | ROMs can be copied — no waiting, no dialog |

If the volume has to be created (first boot after a filesystem-size change),
`FF_USE_TRIM` is disabled, so FatFS writes only the boot sector, the FAT and the
root directory instead of erasing the whole region. Older builds erased 3.5 MB
through `CTRL_TRIM`, which took minutes and looked like a dead board. The
mechanism is removed; the exact first-boot time on a blank volume is not yet
measured, but it is now a handful of 4 KB writes rather than ~900 erases.

If no drive appears within ~30 s:

1. Unplug the USB cable and plug it back in once. The drive should appear within
   a few seconds.
2. Still nothing? The firmware did not start — use BOOTSEL (method B below) and
   reflash.

**Building the hardware?** Print `docs/print/wiring-2mb.pdf` (official Pico) or
`docs/print/wiring-4mb.pdf` (4 MB clone) and follow it on the bench. Both are A4,
four pages, with a wire list, the reset stage, the switch and a tick-box build
order.

## 1. Adding or changing ROMs

The card is a plain FAT volume; the whole drive *is* the ROM folder.

1. Plug the Pico into a PC with a **data-capable** USB cable.
2. A drive appears (e.g. `E:`). Nothing to install.
3. Copy `.a26` / `.bin` / `.rom` files into `rom\`, or into any subfolder —
   subfolders show up as submenus on the console.
4. **Unplug the cable.** That is what starts the cartridge. (While the drive is
   mounted the firmware holds the 6507 in reset, so the console shows nothing —
   that is normal.)

Rules and limits:

| Item | Limit |
| --- | --- |
| File name | **32 characters max** (the menu truncates longer names, and a truncated name will not load) |
| Extensions | `.a26`, `.bin`, `.rom` — detected by size/content, not by extension |
| Archives | **not supported** — there is no decompressor; keep `.zip` off the card |
| Cluster size | 4 KB, so every file rounds up to the next 4 KB |
| Path length | 255 characters total |

Current layout on the 4 MB build:

```text
<drive>:\rom\
  US\0-9  US\A-B-C  US\D-E-F  US\G-H-I  US\J-K-L
  US\M-N-O  US\P-Q-R  US\S-T-U  US\V-W-X  US\Y-Z
  Europe-NTSC\  Europe-PAL\  Brazil\  Cassettes\  Light-Gun\  Special\
```

Scripted fills (optional):

```powershell
# docs/full-layout.tsv columns: zip, source subfolder, destination folder, name
.\tools\copy_roms.ps1 -Tsv ..\docs\full-layout.tsv -Root ..\ROMS -Drive E:
```

Free space is shown by Windows. On a full card, copy fewer titles or move to a
board with more flash.

---

## 2. Reflashing the firmware

### Method A — while the cart is running (no button needed)

This works because the firmware keeps USB alive and serves the drive for as
long as the cable is connected.

1. Plug the Pico into the PC.
2. Wait for the drive to appear (it may take a few seconds; the first boot after
   a filesystem change can take minutes).
3. Flash:

   ```sh
   cd firmware
   pio run -e pico4mb -t upload      # or -e pico
   ```

   Match the build to the wiring: `pico` / `pico4mb` for the 1 kΩ resistor
   build, **`pico-buf` / `pico4mb-buf`** if 74LVC245A buffers are fitted
   (DIR on GP22).

   PlatformIO resets the board with the arduino-pico **1200-baud touch** and
   writes the new image. `tools/flash.sh <file.uf2>` also works if the board is
   already in BOOTSEL.

   `UNVERIFIED`: `pio run -t upload` has not been exercised end to end on this
   install; the 1200-baud touch itself has been observed working.

### Method B — BOOTSEL button

Use this when the firmware is hung or USB never appears.

- **Official Pico:** hold **BOOTSEL**, plug USB in, release when `RPI-RP2`
  appears. Drag `firmware.uf2` onto it.
- **Clone with BOOT + RESET:** hold **BOOT**, tap **RESET**, release **BOOT**.
  Same `RPI-RP2` drive appears.

### Getting to BOOTSEL once the cart is inside the console

The board is internal, so decide this at build time:

- leave the Pico's USB port reachable through a cut-out, **and**
- bring the BOOT button (or a momentary switch wired across it) to the outside,
  or
- accept opening the shell for recovery.

Without either, a wedged firmware means opening the console.

---

## 3. Using a real cartridge instead

The internal cart and a physical cartridge must never drive the bus together.
The switch has **two positions** and uses **CH2 and CH3** (`docs/wiring.md` §7):

| Channel | Position INTERNAL | Position REAL CART |
| --- | --- | --- |
| **CH2** | Pico powered | **Pico unpowered** |
| **CH3** | firmware controls `/RES` | **reset stage forced off** |

CH1 is not used by the cart.

**Procedure:** power the console **off** → move the switch → insert or remove the
cartridge → power on.

With CH2 open the Pico is dead and its pins are high-Z; the 1 kΩ series resistors
keep the injection current from the console at about 1 mA per line. That is a
mitigation, not full isolation — full isolation needs the 74LVC245A build, and
that build additionally needs a third channel for `/OE` (or the USB cable
unplugged in REAL CART mode).

## 4. Safety while doing either

- **Power the console off** before switching modes or inserting a cartridge.
- While the drive is mounted the console is held in reset — do not expect a
  picture.
- The cart and a physical cartridge must never drive the bus together; the
  power switch handles that. Power off before flipping it.
- Never leave `.zip` files on the card; the menu lists them and they cannot
  load.
