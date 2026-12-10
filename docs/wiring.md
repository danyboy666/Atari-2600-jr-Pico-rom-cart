# Wiring

Planned, not built yet. Print `docs/print/wiring-2mb.pdf` or
`docs/print/wiring-4mb.pdf` and work from that at the bench; this file is the
same information in text.

## Rules

- RP2040 pins are 3.3 V, absolute maximum 3.6 V. The Atari bus is 5 V.
- Every bus line goes through its own **1 kΩ** resistor. 220 Ω lets ~5 mA per
  line flow into the Pico's protection diodes when it is unpowered, about
  105 mA across 21 lines. 1 kΩ gives ~1.1 mA per line and is still fast enough:
  1 kΩ × ~50 pF is about 50 ns, against an 838 ns bus cycle.
- 3.3 V drives the 6507 fine. TTL needs 2.0 V, and the Pico outputs about 3.0 V.
- The data bus is bidirectional. The firmware reads it for its command protocol,
  so data cannot be buffered one way.
- The cartridge slot has no R/W line. Any buffer direction or enable must come
  from the Pico.
- The internal cart and a real cartridge must never drive the bus together.
- An unpowered Pico must not hold `/RES` low.
- Flash erase turns off XIP. Never erase while the other core runs from flash.

## Slot pinout

The socket is two rows of 12 identical fingers. Number the positions 1–12 along
the edge and call the two faces Face 1 and Face 2.

| Position | Face 1 | Face 2 |
| --- | --- | --- |
| 1 | D3 | GND |
| 2 | D4 | D2 |
| 3 | D5 | D1 |
| 4 | D6 | D0 |
| 5 | D7 | A0 |
| 6 | A12 | A1 |
| 7 | A10 | A2 |
| 8 | A11 | A3 |
| 9 | A9 | A4 |
| 10 | A8 | A5 |
| 11 | +5 V | A6 |
| 12 | GND | A7 |

Source: the UnoCart-2600 breakout board file, where pads 1–12 and 13–24 sit on
the same 12 positions on opposite faces. Published tables number this connector
differently (one counts like a DIP, the other numbers each row separately), so
the numbers disagree even though the signals match.

**Which face is Face 1 and which end is position 1 depends on your console.**
Find it once with a meter: console off, continuity from each finger to the 6507
(28-pin DIP).

| Signal | 6507 | | Signal | 6507 |
| --- | --- | --- | --- | --- |
| A0 | 5 | | D0 | 25 |
| A1 | 6 | | D1 | 24 |
| A2 | 7 | | D2 | 23 |
| A3 | 8 | | D3 | 22 |
| A4 | 9 | | D4 | 21 |
| A5 | 10 | | D5 | 20 |
| A6 | 11 | | D6 | 19 |
| A7 | 12 | | D7 | 18 |
| A8 | 13 | | +5 V | 4 |
| A9 | 14 | | GND | 2 |
| A10 | 15 | | **/RES** | **1** |
| A11 | 16 | | | |
| A12 | 17 | | | |

`/RES` is not on the slot. It is a wire to the 6507 itself.

## Pico pins

Pin 1 is the top-left pin with the USB port at the top. Pins 1–20 run down the
left, 21–40 back up the right.

| Signal | GPIO | Pico pin |
| --- | --- | --- |
| A0 | GP0 | 1 |
| A1 | GP1 | 2 |
| A2 | GP2 | 4 |
| A3 | GP3 | 5 |
| A4 | GP4 | 6 |
| A5 | GP5 | 7 |
| A6 | GP6 | 9 |
| A7 | GP7 | 10 |
| A8 | GP8 | 11 |
| A9 | GP9 | 12 |
| A10 | GP10 | 14 |
| A11 | GP11 | 15 |
| A12 | GP12 | 16 |
| D0 | GP13 | 17 |
| D1 | GP14 | 19 |
| D2 | GP15 | 20 |
| D3 | GP16 | 21 |
| D4 | GP17 | 22 |
| D5 | GP18 | 24 |
| D6 | GP19 | 25 |
| D7 | GP20 | 26 |
| `/RES` | GP21 | 27 |
| buffer DIR (optional) | GP22 | 29 |

Free: GP26, GP27, GP28. GND pins: 3, 8, 13, 18, 23, 28, 38. VSYS 39, 3V3 36.

The bus mapping is in `firmware/include/board.h`. Upstream PlusCart-Pico puts
data on GP22–GP29, which does not work on an official Pico: GP23, GP24, GP25 and
GP29 are internal.

## Power

```
slot +5 V (pos. 11 face 1) -- CH2 -- 1N5819 -- Pico VSYS (pin 39)
slot GND (pos. 1 face 2, pos. 12 face 1) ---- Pico GND (pin 38)
                                             100 uF + 100 nF, VSYS to GND
```

The Schottky stops the Pico's USB supply from back-feeding the console. VSYS
takes up to 5.5 V, so the console rail is fine.

## Reset hold

```
GP21 (pin 27) --1k--+
                    +-- base  2N3904    emitter -- GND
  3V3 (pin 36) --10k+                  collector -- 6507 pin 1 (/RES)
```

GP21 high holds the console in reset; low releases it. With the Pico unpowered
the transistor is off, so a real cartridge boots normally.

The firmware holds reset from `setup()` until the ROM drive session ends.

## Mode switch

Two positions, uses CH2 and CH3.

| Channel | INTERNAL | REAL CART |
| --- | --- | --- |
| CH2 | Pico powered | Pico unpowered (open) |
| CH3 | firmware controls `/RES` | NPN base grounded |

Power off before switching.

## Build order

1. Solder the slot breakout with the **Pico disconnected**. A real cartridge must
   still boot.
2. Run the continuity check and write your console's mapping on the printout.
3. Wire GND and +5 V only, through CH2 and the Schottky. Measure 5 V at VSYS and
   3.3 V at pin 36.
4. Wire the 21 bus lines, each through 1 kΩ. Keep them short.
5. Wire the `/RES` stage to 6507 pin 1.
6. Wire CH3. With the Pico unpowered, a real cartridge must boot.
7. Flash the firmware and power on. The menu should appear.

## If a real cartridge will not boot

Check that CH3 grounds the NPN base and that the Pico is unpowered. A Pico
powered from USB with the switch in REAL CART can hold the console in reset, or
drive the bus alongside the cartridge.
