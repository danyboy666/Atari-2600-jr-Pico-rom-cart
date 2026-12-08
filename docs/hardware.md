# Hardware / BOM

## Board variants

| Variant | Board | Flash | Notes |
| --- | --- | --- | --- |
| 2 MB | official Raspberry Pi Pico | 2 MB | GP23/24/25/29 internal, so the bus is remapped |
| 4 MB | RP2040 USB-C clone (`RP2040 TYPE-C 4MB`) | 4 MB | Winbond W25Q32 confirmed by JEDEC `EF 40 16`; needs `boot2_generic_03h_4_padded_checksum.S` |

Both use the same pin map, so the same wiring works for either.

## Bill of materials

### Common

| Qty | Part | Purpose |
| --- | --- | --- |
| 1 | UnoCart-2600 cartridge-slot breakout PCB | mates with the console slot (2-layer, 1.6 mm, OSH Park rules) |
| 1 | Pico (2 MB) or 4 MB clone | the cartridge |
| 1 | 2N3904 (or similar NPN) | `/RES` open-collector stage |
| 1 | 1 kΩ | NPN base resistor |
| 1 | 10 kΩ | NPN base pull-up to 3V3 (reset released when unpowered) |
| 1 | 1N5819 or BAT85 Schottky | console +5 V → VSYS reverse protection |
| 1 | 100 µF electrolytic + 100 nF ceramic | VSYS decoupling |
| 1 | **DPDT switch** (3-pole if available) | internal cart / real cartridge selection — see `docs/wiring.md` §7. 2 poles is enough for the resistor build; the 3rd is only for buffers |
| 1 | 5.6 V TVS/Zener on `VSYS` (optional) | guards against spikes on the console's 5 V rail |
| — | 24-way ribbon or 23 wires, headers | slot breakout to Pico |

### Bus protection (choose one)

| Option | Parts | When to use |
| --- | --- | --- |
| **A — resistors** (current build) | 21 × **1 kΩ** | simple, proven, ~1 mA/line into an unpowered Pico |
| B — buffered (later revision) | 3 × 74LVC245A + 3 × 100 nF | in-spec, true isolation when unpowered; DIR on GP22. Flash the buffered build (`pico-buf` on the 2 MB Pico, `pico4mb-buf` on the 4 MB clone). Full wiring in `docs/level-shifting.md` |

Do **not** substitute 220 Ω for option A if a real cartridge can be inserted
with the Pico unpowered — that raises the injection current to ~5 mA per line.

## Mode switch wiring

| Pole | Connection |
| --- | --- |
| CH1 | slot +5 V → Schottky → Pico `VSYS` (on/off) |
| CH2 | buffer `/OE` → GND (enabled) / 3V3 (tri-stated) — option B only |
| CH3 | 6507 `/RES` NPN base → GND (forces the reset stage off) |

Positions and the operating procedure are in `docs/wiring.md` §7.

## Internal mounting

The cart is installed under the shell, beside an opening that passes a USB cable
to the Pico.

- USB is the service port: ROM transfers and the 1200-baud reflash both work
  through it.
- BOOTSEL is not reachable through a cable opening — fit a momentary switch
  across the Pico's BOOT button, or accept opening the shell after a bad flash.
- Strain-relieve the cable so it cannot lift the board.
- Keep the wiring clear of the console shielding and the slot contacts.

## Enclosure and mounting

Planned: a printed enclosure for the Pico and its wiring, **snap-anchored to the
underside grill** of the console rather than screwed to the shell.

Design requirements:

| Requirement | Why |
| --- | --- |
| USB port aligned with the existing cable opening | the cable is the service port for ROMs and reflashing |
| **Do not cover the whole vent area** | the underside grill is ventilation; the Jr. is passively cooled. Offset the enclosure or leave the majority of the slots open |
| BOOT button reachable, or a remote momentary switch | BOOTSEL is the only recovery path if the firmware is wedged |
| Cable strain relief inside the enclosure | pulling the cable must not lift the board or flex the bus wires |
| Clips engage the grill slots, no screws into the shell | avoids drilling and preserves the case |
| Finger tab / tool slot for removal | clips should release without prying against the shell |
| Clearance from the cartridge slot and its flap | the slot must stay unobstructed |
| No metal contact with the shield or slot contacts | short protection |

Printing notes:

- **PETG over PLA** for the clips: PLA creeps and snaps after a few insertion
  cycles. If using PLA, make the clips thicker and rely on a slight interference
  fit rather than a living hinge.
- ~0.4–0.8 mm interference on the clip is usually enough; chamfer the lead-in.
- Keep the board supported on standoffs so the USB connector takes no mechanical
  load.

`UNVERIFIED`: that the underside grill can take the clip load without cracking,
and that the enclosure does not measurably raise console temperature. Check both
before finalising the print.

## Mechanical notes

- The breakout sticks out of the slot; with 0.1" headers fitted it is ~8.5 mm
  tall, so the shell will not close. For the finished install, solder wires
  straight to the header pads.
- The board is keyed by its tapered nose and the notch at x ≈ 35–39 mm; it only
  fits one way.
- Bring the Pico's **BOOT button** (or a momentary switch across it) and USB port
  to the outside of the shell, or accept opening the console for recovery.
- `UNVERIFIED`: clearance inside a Jr. shell, and whether the internal wiring
  disturbs the slot's own contacts.

## Rejected parts

| Part | Why |
| --- | --- |
| BSS138 I²C level-shifter modules | ~500 ns rise times from 10 kΩ pull-ups (too slow for an 838 ns cycle), and their body diode does not isolate an unpowered Pico |
| SN74AHCT125N | 5 V-only VCC so it cannot step 5 V down; unidirectional, and the slot has no R/W line so `/OE` would need a GPIO |
