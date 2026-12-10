# 5 V bus, 3.3 V Pico

RP2040 pins are 3.3 V, absolute maximum 3.6 V. The Atari bus is 5 V.

- Pico to console: fine. TTL needs 2.0 V and the Pico gives about 3.0 V.
- Console to Pico: needs current limiting or a buffer.

## Resistors (current build)

1 kΩ on all 21 lines. The Pico's own protection diodes do the clamping, and the
resistor sets the current:

| Resistor | Per line | 21 lines |
| --- | --- | --- |
| 220 Ω | ~5 mA | ~105 mA |
| 1 kΩ | ~1.1 mA | ~23 mA |
| 4.7 kΩ | ~0.2 mA | ~4 mA |

1 kΩ is the compromise: low enough current to be safe with the Pico unpowered,
fast enough for the bus (about 50 ns rise time against an 838 ns cycle).

## 74LVC245A (buffered build)

Three chips, VCC = 3.3 V, inputs tolerate 5 V.

**Address, two chips:**

| Pin | Connect |
| --- | --- |
| B1–B8 | slot A0–A7 (or A8–A12 on the second chip) |
| A1–A8 | GP0–GP7 (or GP8–GP12) |
| DIR | low (console to Pico) |
| /OE | low (enabled) |

**Data, one chip:**

| Pin | Connect |
| --- | --- |
| A1–A8 | GP13–GP20 |
| B1–B8 | slot D0–D7 |
| DIR | GP22 |
| /OE | low |

DIR high means Pico to console, low means console to Pico.

Order matters when switching direction:

- Going to output: set DIR high first, then make the Pico's pins outputs.
- Going to input: make the Pico's pins inputs first, then set DIR low.

Otherwise the Pico and the buffer drive each other.

The firmware handles this when built with `-DUSE_DATA_BUFFER=1` (env
`pico-buf` / `pico4mb-buf`). Without the flag, DIR is never driven and the buffer
direction is undefined, so buffers must use the buffered build.

## What not to use

**BSS138 modules.** 10 kΩ pull-ups give about 500 ns rise time; the bus needs data
valid in 200–300 ns. They also do not isolate an unpowered Pico, because the
MOSFET body diode still conducts into the 3.3 V rail.

**SN74AHCT125N.** It runs at 5 V, so its outputs are 5 V and it cannot step down
for the Pico's inputs. It is unidirectional, which breaks the firmware's command
protocol that reads D0–D7. Its `/OE` would have to come from a GPIO, because the
cartridge slot has no R/W line. And its inputs float during reads.

A common AI answer claims the RP2040 is 5 V tolerant, or that 5 V is on slot pin
20. Both are wrong. The datasheet limit is 3.6 V, and 5 V is at position 11,
Face 1.
