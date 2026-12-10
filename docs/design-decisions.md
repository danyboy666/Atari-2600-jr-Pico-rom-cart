# Design decisions

A record of the choices behind this cart and the reason for each. Written so a
future revision does not have to rediscover them. Status is stated honestly:
**verified** means observed on hardware, **unverified** means designed but not
yet proven.

---

## D1 — Base firmware: PlusCart-Pico, remapped for the official Pico

**Decision:** use [PlusCart-Pico](https://github.com/gtortone/PlusCart-Pico)
`45b1605` (GPL-3.0) and remap the bus.

**Why:** it already implements the cartridge emulation, the menu and the
PlusCart command protocol. Upstream puts the data bus on GP22–GP29, which is
impossible on an official Pico — GP23, GP24, GP25 and GP29 are internal.

**Result:** `A0–A12` = GP0–GP12, `D0–D7` = GP13–GP20, `/RES` = GP21. Same map for
both board variants. **Verified** (firmware builds and runs).

---

## D2 — Storage: FatFS on internal flash, not LittleFS

**Decision:** FatFS (wear-levelling off) on the `_FS` partition.

**Why:** USB mass storage exports raw sectors, so the volume has to be a real
FAT filesystem. LittleFS cannot be exported. Upstream's LittleFS worked but was
a dead end for drag-and-drop.

**Consequence:** 4 KB clusters, so every file rounds up to the next 4 KB.
**Verified.**

---

## D3 — ROM transfer: USB mass storage, not a serial protocol

**Decision:** the drive *is* the ROM folder. The serial uploader was built,
used, then deleted.

**Why:** a serial uploader needs a host script and a boot window; a drive works
from Explorer on any OS. The earlier attempt failed because of the dual-core
flash rule (D4), not because mass storage was impossible.

**Verified** on Windows 11: files copied, ROMs survive a reflash.

---

## D4 — The drive is exposed only before the cartridge starts

**Decision:** mount the filesystem, serve the drive, then remove the MSC
interface and remount before the bus loop begins.

**Why:** **flash erase/program disables XIP.** If the other core is executing
from flash at that moment, the RP2040 hard-faults. That produced weeks of
"unknown device" failures. Every flash operation therefore happens with core1
idle.

**Consequence:** the drive is available while a PC is attached (no timeout) and
disappears when the cable is unplugged — that transition is what starts the
cartridge.

**Verified.**

---

## D5 — Stock clock by default, overclock opt-in

**Decision:** `-DCART_OC_MHZ=<mhz>` opts in; the default is the stock 133 MHz.

**Why:** `set_sys_clock_khz(120000, true)` before USB was configured left the
4 MB clone unable to enumerate at all. The stage probe showed the frequency is
harmless *after* USB is up, so the problem is ordering — but the simplest safe
default is not to change it.

**Verified** on the clone (boots at stock clock).

---

## D6 — Watchdog 600 s plus an optional boot trace

**Decision:** a 600 s watchdog during setup, petted in the USB loops; a
`-DDBG_TRACE=1` build writes stage numbers to EEPROM.

**Why:** a 120 s watchdog rebooted the board mid-format, so the drive never
appeared and the board looked dead. The trace made an otherwise invisible hang
diagnosable.

**Verified** (the watchdog was the cause of the "dead board" symptom).

---

## D7 — `FF_USE_TRIM` disabled

**Decision:** patch the framework's `ffconf.h` at build time to `FF_USE_TRIM 0`.

**Why:** with TRIM on, `f_mkfs()` issues a 4 KB erase per cluster — ~900 erases
for a 3.5 MB volume — taking minutes while USB is not yet up. With it off,
formatting writes only the boot sector, FAT and root directory.

**Consequence:** old data stays in unreferenced clusters. Harmless.

**Mechanism verified; exact first-boot timing on a blank volume unverified.**

---

## D8 — Filesystem size must be 4 KB aligned

**Decision:** `1664K` (2 MB board) and `3584K` (4 MB board).

**Why:** `1.6MB` parses to 1 677 721 bytes, which makes `_FS_start`
(`0x10065667`) unaligned, and `flash_range_erase()` fails.

**Verified.**

---

## D9 — Three-letter folders, 32-character names, no archives

**Decision:** `US/A-B-C … US/Y-Z` plus flat region folders.

**Why:** the menu truncates names at 32 characters (`flash.cpp:256`) and there is
no decompressor, so long names and `.zip` files cannot work. Grouping by three
letters keeps each folder to a few menu pages; single-letter folders cost a 4 KB
directory cluster each.

**Verified** on the card (452 files).

---

## D10 — 1 kΩ series resistors for the current build

**Decision:** 1 kΩ on all 21 lines, not 220 Ω.

**Why:** with the Pico unpowered and a real cartridge inserted, the console drives
5 V through the resistors into the RP2040's clamp diodes:

| R | per line | × 21 | verdict |
| --- | --- | --- | --- |
| 220 Ω | ~5 mA | ~105 mA | can damage or latch the chip |
| **1 kΩ** | **~1.1 mA** | **~23 mA** | acceptable |
| 4.7 kΩ | ~0.2 mA | ~4 mA | safest, soft edges |

Timing is unaffected (1 kΩ × ~50 pF ≈ 50 ns against an 838 ns cycle), and 3.3 V
already drives the 6507 (TTL `VIH` = 2.0 V).

**Unverified** — not built yet.

---

## D11 — Mode switch removes power, not just software

**Decision:** **CH2** cuts the Pico's +5 V; **CH3** forces the `/RES` stage off.
The switch has two positions (INTERNAL / REAL CART); CH1 is unused. Buffers would
need a third channel for `/OE`, so the buffered build relies on the USB cable
being unplugged in REAL CART mode.

**Why:** the internal cart and a physical cartridge must never drive the bus
together. Cutting power is the only state that cannot be undone by firmware.
Two poles are enough for the resistor build.

**Unverified** — not built yet.

---

## D12 — `/RES` hold via NPN, fail-safe

**Decision:** GP21 → 1 kΩ → 2N3904 base, 10 kΩ to 3V3, collector to 6507 pin 1.

**Why:** the cartridge slot has no `/RES`, so it must be taken to the CPU. With
the Pico unpowered, 3V3 is 0 V, the transistor is off and a real cartridge boots
normally — the stage fails safe.

**Unverified** — timing not measured.

---

## D13 — Bankswitching: inherited, with known limits

**Decision:** keep upstream's emulation and detection; do not rewrite it.

**Why:** every scheme used by this ROM set has a dispatch branch (2K, 4K, F8, F6,
F4, FE, 3F, 3E, E0, 0840, CV, F0, FA, E7, DPC, 3E+, UA, AR).

**Limits:** DPC+ is detected but has no emulation branch (homebrew only); 8 KB and
32 KB rely on content heuristics; Supercharger titles are one file per tape.
**Unverified on hardware.**

---

## D14 — No ROMs, no maintainer files, in the repository

**Decision:** `.gitignore` covers secrets, ROM images, maintainer files
(`AGENTS.md`, `opencode.json`, `opencode_history.md`), build output, local scratch
and OS junk.

**Why:** ROM images are copyrighted, and the maintainer's working files are not
part of the project. A later commit does not unpublish something, so the
repository history was rewritten once to remove files that had been committed.

**Verified** (all four return 404).

---

## D15 — AI-assisted development, disclosed

**Decision:** state it plainly in `README.md` and `docs/ai-assistance.md`.

**Why:** the firmware adaptation, documentation and tooling were produced by an
AI agent under the owner's direction and iterated against hardware. Several early
AI-generated explanations were wrong and are recorded as such — including an
external chat's claims that the RP2040 is 5 V tolerant and that the 2600 supplies
5 V on pin 20.

**Consequence:** code and prose are reviewed-by-owner, not audited engineering.
Hardware claims are marked **UNVERIFIED** where they are not backed by a file,
schematic or datasheet.

---

## D16 — Describe the slot physically, verify by continuity

**Decision:** stop presenting two competing pin-numbering conventions as if they
were the pinout. Describe the connector as 12 **positions** × 2 **faces**, and
make the build sheets require a one-time continuity check against the 6507.

**Why:** the 2600 edge connector has two rows of identical fingers, and published
tables number them differently — Deathskull/ACM like a DIP (1→12 one row, 13→24
back along the other), UnoCart like two independent rows. Both describe the same
metal; the labels just differ. That produced real confusion at the bench.

**Consequence:** the position/face table (derived from the UnoCart EAGLE footprint
and cross-checked against Deathskull) tells you which two signals share a
position; the continuity table tells you which physical finger that is on *your*
console. `/RES` is excluded because it is not on the slot at all.

**Unverified:** the position numbering assumes the UnoCart footprint's orientation;
the face/end mapping must be established with a meter.
