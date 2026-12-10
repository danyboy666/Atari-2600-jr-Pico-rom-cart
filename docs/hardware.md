# Hardware

## Parts

| Qty | Part | Notes |
| --- | --- | --- |
| 1 | Pico or 4 MB RP2040 clone | clone needs `pico4mb` builds |
| 1 | Cartridge slot breakout | UnoCart-2600 PCB, or a donor cartridge |
| 21 | 1 kΩ resistor | one per bus line |
| 1 | 2N3904 | reset stage |
| 1 | 1 kΩ | NPN base |
| 1 | 10 kΩ | base to 3V3 |
| 1 | 1N5819 or BAT85 | console 5 V to VSYS |
| 1 | 100 µF + 100 nF | VSYS decoupling |
| 1 | DPDT switch, 2 positions | CH2 = power, CH3 = reset off |

Optional: 5.6 V TVS across VSYS to GND for spikes on the console rail.

For the buffered build, add 3 × 74LVC245A and 3 × 100 nF instead of the 21
resistors. See `docs/level-shifting.md`.

## The two boards

| | Official Pico | 4 MB clone |
| --- | --- | --- |
| Flash | 2 MB | 4 MB (Winbond W25Q32, JEDEC `EF 40 16`) |
| ROM space | 1.49 MB | 3.37 MB |
| Boot stage | stock `boot2_w25q080` | `boot2_generic_03h_4_padded_checksum` |
| Default clock | stock | stock |

The clone needs the generic boot2 because its flash is not W25Q080-compatible.
Keep the stock clock: changing the PLL before USB is configured stopped the clone
enumerating at all.

## Enclosure

Planned: a printed box that clips to the underside grill, with the USB port
lined up with an opening in the shell.

- Do not cover the whole grill. It is the console's ventilation, and the Jr. is
  passively cooled. Offset the box or leave most slots open.
- Bring the Pico's BOOT button to the outside, or accept opening the shell after
  a bad flash.
- Strain-relieve the USB cable so pulling it cannot lift the board.
- Clips should engage the grill slots without screws into the shell. Add a finger
  tab so the box can be removed.
- Keep clear of the cartridge slot and the shield.
- PETG for the clips. PLA creeps and snaps after a few insertions.
- 0.4–0.8 mm interference is usually enough; chamfer the lead-in.

Untested: how much load the grill takes, and whether the box affects console
temperature.

## Parts that do not work here

| Part | Why |
| --- | --- |
| BSS138 I²C level shifter modules | ~500 ns rise time from 10 kΩ pull-ups; the bus wants data in ~200–300 ns. Also no isolation when the Pico is off. |
| SN74AHCT125N | 5 V only, so it cannot step 5 V down; unidirectional; needs an `/OE` signal the slot cannot provide. |
