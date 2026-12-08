# Hardware / BOM

## Board variants

| Variant | Board | Flash | Notes |
| --- | --- | --- | --- |
| 2 MB | official Raspberry Pi Pico | 2 MB | GP23/24/25/29 internal, so the bus is remapped |
| 4 MB | RP2040 USB-C clone ("purple" style, `RP2040 TYPE-C 4MB`) | 4 MB | needs `boot2_generic_03h_4_padded_checksum.S` |

Both use the same pin map, so the same wiring works for either.

## Bill of materials

### Common

| Qty | Part | Purpose |
| --- | --- | --- |
| 1 | UnoCart-2600 cartridge-slot breakout PCB | mates with the console slot (2-layer, 1.6 mm, OSH Park rules) |
| 1 | Pico (2 MB) or 4 MB clone | the cartridge |
| 1 | 2N3904 (or similar NPN) | `/RES` open-collector stage |
| 1 | 1 kΩ | NPN base resistor |
| 1 | 10 kΩ | NPN base pull-up to 3V3 (keeps reset released when unpowered) |
| 1 | 1N5819 or BAT85 Schottky | console +5 V → VSYS reverse protection |
| 1 | 100 µF electrolytic + 100 nF ceramic | VSYS decoupling |
| 1 | SPDT switch | cuts Pico power when a physical cart is used |
| — | 24-way ribbon or 23 wires, headers | slot breakout to Pico |

### Option A — series resistors (simple)

| Qty | Part |
| --- | --- |
| 21 | 220 Ω – 470 Ω resistors (A0–A12, D0–D7) |

### Option B — buffered (in spec, recommended)

| Qty | Part | Purpose |
| --- | --- | --- |
| 2 | 74LVC245A | A0–A11 and A12, 5 V → 3.3 V |
| 1 | 74LVC245A | D0–D7 bidirectional, DIR from GP22 |
| 3 | 100 nF | one per buffer, close to VCC |

Option B needs the `DATA_DIR_PIN` firmware change described in
`level-shifting.md`.

## Mechanical notes

- The breakout sticks out of the slot; with 0.1" headers fitted it is ~8.5 mm
  tall, so the shell will not close. Fine for bring-up; for the finished
  install, solder wires straight to the header pads.
- The board is keyed by its tapered nose and the notch at x ≈ 35–39 mm. It only
  fits one way — check `insertion.jpg` in the UnoCart repo.
- `UNVERIFIED`: clearance inside a Jr. shell, and whether the internal wiring
  disturbs the cartridge slot's own contacts.

## Reference parts already evaluated and rejected

| Part | Why not |
| --- | --- |
| BSS138 I²C level-shifter modules | ~500 ns rise times from 10 kΩ pull-ups, too slow for an 838 ns bus cycle |
| SN74AHCT125N | 5 V-only and unidirectional; cannot step 5 V down, and the data bus must be readable |
