# Wiring the Pico to the console

Status: **planned, not yet built.** Everything below is derived from files
(`firmware/include/board.h`, the UnoCart breakout EAGLE file) and datasheets.
Anything not measured on the actual console is marked **UNVERIFIED**.

## 0. Internal installation

The cart lives **inside** the shell, under the console, next to an existing
opening large enough to pass a USB cable to the Pico.

What that means in practice:

- **USB is the service port.** With the cable through the opening you get the ROM
  drive and the 1200-baud reset without opening the console. That is the normal
  way to add ROMs and to reflash.
- **BOOTSEL is the fallback** and is not reachable through a cable opening. Bring
  a momentary switch wired across the Pico's BOOT button to somewhere reachable,
  or accept opening the shell if the firmware is ever wedged. Without this, a bad
  flash means opening the console.
- **Strain relief** the USB cable inside the shell so pulling it cannot lift the
  Pico or flex the bus wires.
- Keep the Pico and the wiring clear of the console's shielding and of the
  cartridge slot's own contacts.
- **Power the console off** before plugging or unplugging anything inside.
- Mounting: the planned enclosure is snap-anchored to the underside grill — see
  `docs/hardware.md` for the mechanical requirements (vent clearance, BOOT access,
  strain relief, clip design).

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

**There is no `/RES` and no R/W line on the cartridge slot.** The reset must be
taken to the 6507 itself, and the cartridge cannot tell a read from a write in
hardware.

Because the numbering is ambiguous, trust the **silkscreen of the UnoCart
breakout** or a continuity test, never a pin-number table alone.

## 2. UnoCart cartridge-slot breakout

Reference hardware: `robinhedwards/UnoCart-2600/pcbs/cartridge_slot_breakout`.
Parsed from `breakout.brd`:

| Header | Pads | Signals |
| --- | --- | --- |
| JP3 (1×12) | 1→12 | A0 … A11 |
| JP4 (1×1) | 1 | A12 |
| JP2 (1×8) | 1→8 | D0 … D7 |
| JP1 (1×2) | 1, 2 | +5 V, GND |

Silkscreen order is reversed relative to pad numbers: the 12-pin header reads
**A11 … A0** left→right with A12 on the separate single pad, the 8-pin header
reads **D7 … D0**, and **GND** sits above **+5 V**.

## 3. Pico connections

| Signal | GPIO | Direction |
| --- | --- | --- |
| A0–A12 | GP0–GP12 | console → Pico |
| D0–D7 | GP13–GP20 | bidirectional |
| 6507 `/RES` | GP21 | Pico → console |
| buffer `/OE` (only if buffers fitted) | GP22 | Pico → buffers |
| spare | GP26, GP27, GP28 | — |

`firmware/include/cartridge_io.h` reads all 13 address lines as one SIO word and
flips the eight data pins with `gpio_oe_set/clr`.

## 4. Protection: 1 kΩ series resistors (default build)

**Use 1 kΩ on all 21 lines**, not 220 Ω. This is the choice that makes the
"real cartridge" mode safe.

With the Pico unpowered and a real cartridge in the slot, the console drives 5 V
through the resistors into the RP2040's ESD clamp diodes, which feed the
unpowered 3.3 V rail:

| Series R | Current per line | × 21 lines | Verdict |
| --- | --- | --- | --- |
| 220 Ω | ~5 mA | ~105 mA | too much — can damage or latch the Pico |
| **1 kΩ** | **~1.1 mA** | **~23 mA** | acceptable for a hobby build |
| 4.7 kΩ | ~0.2 mA | ~4 mA | safest, but soft edges |

Timing is unaffected at 1 kΩ: rise time ≈ 1 kΩ × ~50 pF ≈ **50 ns** against an
838 ns bus cycle, and the 6507 needs data ~200–300 ns after the address settles.

3.3 V drive into the 6507 is fine — TTL `VIH` is 2.0 V — so **no 5 V buffer is
required for signal integrity**.

An in-spec alternative is 3 × 74LVC245A (2 for A0–A12, 1 for D0–D7 with DIR on
GP22). See `docs/level-shifting.md` for the full method and for why the parts
already on hand (BSS138 modules, SN74AHCT125N) are not suitable.

### Do we need Zener diodes?

**Not on the 21 bus lines.** The intended clamp is the RP2040's own ESD diodes,
current-limited by the 1 kΩ resistors. Adding 21 Zeners would:

- add ~10–50 pF per line of capacitance, slowing edges for no benefit;
- leak and load the console's drivers;
- protect nothing the internal clamps plus 1 kΩ do not already handle.

**One Zener/TVS on `VSYS` is reasonable** (optional): a 5.6 V part
(SMAJ5.0A or similar) across VSYS to GND guards against spikes on the console's
5 V rail. It is not required for the cart to work.

## 5. Power

```text
slot +5V ──▶ switch CH1 ──▶ 1N5819 / BAT85 ──▶ Pico VSYS
                                              + 100 µF and 100 nF to GND
slot GND ─────────────────────────────────────▶ Pico GND (short, thick)
```

- Never feed 5 V into the Pico's `3V3` pin.
- The Schottky stops the Pico's USB supply from back-feeding the console rail.
- VSYS absolute maximum is 5.5 V; the 2600 5 V rail is fine.
- USB and console power together are safe: the Pico's VBUS→VSYS diode blocks
  reverse current.

## 6. `/RES` hold

The 6507 has no reset line on the cartridge slot, so this is a wire soldered to
the CPU: **6507 pin 1** (`/RES`), 28-pin DIP. Pin 2 = VSS, pin 4 = VCC.

```text
GP21 ──1k──┐
           ├── base 2N3904  (emitter → GND, collector → 6507 pin 1)
3V3 ──10k──┘
```

- GP21 **high** = reset held, GP21 **low** = console runs.
- **Pico unpowered → 3V3 is 0 V → base low → transistor off → `/RES` floats to
  the console's pull-up → a real cartridge boots normally.** The stage fails
  safe.
- The firmware holds reset from `setup()` until the ROM drive session ends, then
  releases it in `loop()`.

**UNVERIFIED:** the 6507's tolerance of the extra collector load and the actual
release timing.

## 7. Mode switch — internal cart vs real cartridge

The internal cart and a physical cartridge must never drive the bus together.
The switch removes **power**, not just software.

| Pole | Wiring | Position **INTERNAL** | Position **REAL CART** |
| --- | --- | --- | --- |
| **CH1** | slot +5 V → Schottky → `VSYS` | closed: Pico powered | **open: Pico unpowered** |
| **CH2** | 6507 `/RES` NPN base → GND | open: firmware controls reset | **closed: transistor forced off** |
| **CH3** | buffer `/OE` (only if LVC245 fitted) | to GND: buffers enabled | to 3V3: buffers tri-stated |

**If your switch has only 2 poles** (DPDT): use CH1 and CH2. That is complete for
the resistor build — CH3 exists only for the buffered build, and with resistors
there is nothing to tri-state.

**If it has 3 poles**: add CH3 as above. It costs nothing and is ready if you
later fit the 74LVC245A buffers.

- **CH1** is mandatory. With it open the Pico is dead, its GPIOs are high-Z, and
  the 1 kΩ resistors keep injection at ~1 mA per line.
- **CH2** matters if the Pico is powered from USB while a real cart is inserted:
  it guarantees the NPN cannot hold the console in reset regardless of firmware
  state. Worth fitting even in the resistor build.
- **CH3** only applies if 74LVC245A buffers are fitted; with resistors only it
  is unused.

### Operating procedure (print this inside the shell)

> 1. Power the console **off**.
> 2. Move the switch to the position you want.
> 3. Insert or remove the cartridge.
> 4. Power the console on.

### What is and is not isolated

| Condition | Bus state |
| --- | --- |
| INTERNAL, Pico powered | Pico drives the bus through 1 kΩ; console held in reset while the drive is served |
| INTERNAL, Pico unpowered (CH1 open) | Pico pins high-Z; ~1 mA per line into its clamps — acceptable, not zero |
| REAL CART, Pico powered from USB | CH3 forces the reset stage off; Pico pins must be configured as inputs by firmware |
| REAL CART, Pico unpowered | Fully passive bus, only the resistor leakage |

The residual ~1 mA per line is the reason for 1 kΩ. It is a mitigation, not full
isolation; full isolation needs the LVC245 build.

## 8. Bring-up checklist

1. Wire the slot contacts to a breakout with the **Pico disconnected**; confirm a
   real cartridge still boots.
2. Continuity-check every line against the 6507/TIA; confirm +5 V and GND.
3. Connect GND and +5 V only; measure 5 V at VSYS and 3.3 V at 3V3.
4. Connect A0–A12 and D0–D7 through 1 kΩ.
5. Connect the `/RES` stage last; verify GP21 low releases the CPU.
6. Insert a real cart with the Pico switched **off** → it must still boot.
7. Switch to INTERNAL, power on, confirm the menu appears on the console.
