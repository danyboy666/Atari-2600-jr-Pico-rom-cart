# Wiring the Pico to the console

Status: **planned, not yet built.** Everything below is derived from files
(`firmware/include/board.h`, the UnoCart breakout EAGLE file) and datasheets.
Anything not measured on the actual console is marked **UNVERIFIED**.

## 1. Cartridge slot pinout

24-contact, 0.1" pitch, dual-sided edge connector. Two published numbering
conventions exist and they are **mirrored**: the same physical contact is
"pin 1" in one and "pad 13" in the other.

| Deathskull / ACM numbering | UnoCart `2600SMALL` numbering | Signal |
| --- | --- | --- |
| 1 | 13 | A7 |
| 2 | 14 | A6 |
| 3 | 15 | A5 |
| 4 | 16 | A4 |
| 5 | 17 | A3 |
| 6 | 18 | A2 |
| 7 | 19 | A1 |
| 8 | 20 | A0 |
| 9 | 21 | D0 |
| 10 | 22 | D1 |
| 11 | 23 | D2 |
| 12 | 24 | GND |
| 13 | 1 | D3 |
| 14 | 2 | D4 |
| 15 | 3 | D5 |
| 16 | 4 | D6 |
| 17 | 5 | D7 |
| 18 | 6 | A12 / enable (active **high**) |
| 19 | 7 | A10 |
| 20 | 8 | A11 |
| 21 | 9 | A9 |
| 22 | 10 | A8 |
| 23 | 11 | +5 V |
| 24 | 12 | GND |

**There is no `/RES` on the cartridge slot.**

Because the numbering is ambiguous, trust the **silkscreen of the UnoCart
breakout** or a continuity test, never a pin-number table alone.

## 2. UnoCart cartridge-slot breakout

Reference hardware: `robinhedwards/UnoCart-2600/pcbs/cartridge_slot_breakout`
(the board the upstream PlusCart-Pico project uses). Parsed from `breakout.brd`:

| Header | Pads | Signals |
| --- | --- | --- |
| JP3 (1×12) | 1→12 | A0 … A11 |
| JP4 (1×1) | 1 | A12 |
| JP2 (1×8) | 1→8 | D0 … D7 |
| JP1 (1×2) | 1, 2 | +5 V, GND |

Silkscreen order is reversed relative to pad numbers: the 12-pin header reads
**A11 … A0** left→right with A12 on the separate single pad, the 8-pin header
reads **D7 … D0**, and **GND** sits above **+5 V**.

Board facts: 47.75 × 41.4 mm, 2-layer, 1.6 mm, OSH Park design rules, 1.524 mm
pads on 2.54 mm pitch, tapered nose plus a notch at x ≈ 35–39 mm that keys the
board against the slot's centre divider.

## 3. Pico connections

| Signal | GPIO | Direction |
| --- | --- | --- |
| A0–A12 | GP0–GP12 | console → Pico |
| D0–D7 | GP13–GP20 | bidirectional |
| 6507 `/RES` | GP21 | Pico → console |
| spare | GP22, GP26, GP27, GP28 | — |

`firmware/include/cartridge_io.h` reads all 13 address lines as one SIO word and
flips the eight data pins with `gpio_oe_set/clr`, i.e. the firmware assumes the
data pins connect straight to the bus (or through something with DIR).

## 4. Power

```text
slot +5V ──▶ 1N5819 / BAT85 (Schottky) ──▶ Pico VSYS
                                          + 100 µF and 100 nF to GND
slot GND ─────────────────────────────────▶ Pico GND (short, thick)
```

- Never feed 5 V into the Pico's `3V3` pin.
- The Schottky stops the Pico's USB supply from back-feeding the console rail
  when the console is off.
- VSYS absolute maximum is 5.5 V; the 2600 5 V rail is fine.
- USB and console power together are safe: the Pico's USB VBUS→VSYS diode
  blocks reverse current.

## 5. `/RES` hold

The 6507 has no reset line on the cartridge slot, so this is a wire soldered to
the CPU: **6507 pin 1** (`/RES`), 28-pin DIP. Pin 2 = VSS, pin 4 = VCC.

```text
GP21 ──1k──┐
           ├── base 2N3904  (emitter → GND, collector → 6507 pin 1)
3V3 ──10k──┘
```

- GP21 **high** = reset held, GP21 **low** = console runs.
- With the Pico unpowered, 3V3 is 0 V, the transistor is off and a physical
  cartridge boots normally.
- Firmware asserts this from `setup()` and releases it in `loop()`.

**UNVERIFIED:** that the 6507 on a Jr. tolerates the extra load, and the actual
release timing.

## 6. Isolation from the physical cartridge slot

The internal cart is wired in parallel with the slot, so both would drive the
bus if a real cartridge were inserted.

- A **power switch on the Pico's +5 V feed is mandatory**.
- With 74LVC245 buffers (see `level-shifting.md`) the bus is additionally
  isolated, because LVC parts are high-Z when unpowered.
- Power the console off before flipping the switch or inserting a cartridge.

## 7. Bring-up checklist

1. Wire the slot contacts to a breakout with the **Pico disconnected**; confirm
   a real cartridge still boots.
2. Continuity-check every line against the 6507/TIA; confirm +5 V and GND.
3. Connect GND and +5 V only; measure 5 V at VSYS and 3.3 V at 3V3.
4. Connect A0–A12 and D0–D7 through the chosen protection.
5. Connect the `/RES` stage last; verify GP21 releases the CPU.
6. With the Pico powered off, insert a real cart — it must still boot.
