# 5 V bus vs 3.3 V Pico

The 2600 cartridge bus is 5 V TTL. RP2040 GPIOs are **not 5 V tolerant**: the
datasheet absolute maximum is IOVDD + 0.3 V = **3.6 V**.

Two directions behave differently:

- **Pico → console:** 3.3 V is fine. TTL inputs need only 2.0 V, and a 3.3 V CMOS
  output delivers ≳ 3.0 V. No 5 V buffer is needed for signal integrity.
- **Console → Pico:** 5 V into a GPIO must be current-limited or buffered.

## The decision for this build

**1 kΩ series resistors on all 21 lines.** They limit the current that flows into
the RP2040's clamp diodes — including when the Pico is unpowered and a real
cartridge drives the bus:

| Series R | Current per line | × 21 lines |
| --- | --- | --- |
| 220 Ω | ~5 mA | ~105 mA — too much |
| **1 kΩ** | **~1.1 mA** | **~23 mA** |
| 4.7 kΩ | ~0.2 mA | ~4 mA |

Rise time at 1 kΩ is ≈ 50 ns (1 kΩ × ~50 pF) against an 838 ns bus cycle, so
timing is unaffected.

**In-spec alternative:** 3 × 74LVC245A — two for A0–A12 (DIR strapped), one for
D0–D7 with **DIR driven by GP22**. LVC has 5 V-tolerant inputs and is high-Z when
unpowered (`Ioff`), which gives real isolation rather than current limiting.

## Parts evaluated and rejected

### BSS138 I²C level-shifter modules

Four-channel boards with 10 kΩ pull-ups.

- **Too slow.** Rise time ≈ 10 kΩ × ~50 pF ≈ **500 ns**, against a bus cycle of
  838 ns where data must be valid ~200–300 ns after the address settles. Result:
  intermittent wrong addresses and corrupted reads.
- **They do not isolate.** With the Pico unpowered, the high side still pulls the
  low side up through the MOSFET body diode, so 5 V reaches the unpowered 3.3 V
  rail anyway.

Not usable on a 1.19 MHz memory bus. Fine for I²C, which is what they are for.

### SN74AHCT125N quad buffer

- **VCC range 4.5–5.5 V**, so it must run at 5 V and its outputs swing to 5 V. It
  therefore **cannot step 5 V down** for the Pico's inputs; it can only drive the
  console.
- **Unidirectional.** This firmware *reads* the data bus: the PlusCart command
  interface receives bytes through `DATA_IN_BYTE` in
  `emulate_firmware_cartridge()`. A one-way buffer breaks the cart's own menu
  protocol.
- **`/OE` cannot come from the slot.** The cartridge edge has **no R/W line**, so
  the cart cannot distinguish a read from a write in hardware; the firmware infers
  it from the address phase. `/OE` would have to be driven by GP22.
- Its inputs float whenever the Pico reads (pin configured as input), and AHCT
  has no bus-hold, so all eight inputs would need pull-downs.

Net effect: two ICs, eight pull-downs and a firmware change, to add a 5 V data
drive that the 6507 does not need, while the read path still goes through a
resistor into the GPIO. Not worth it.

### A12 through an inverter for /CE

Unnecessary. A12 is the enable line, active **high**, and is read directly in
software.

## Summary

| Approach | In spec | Bidirectional | Isolates when off | Parts |
| --- | --- | --- | --- | --- |
| 1 kΩ series resistors | no (clamp-limited) | yes | partially (~1 mA/line) | 21 resistors |
| 3 × 74LVC245A | yes | yes (DIR on GP22) | yes (`Ioff`) | 3 ICs + decoupling |
| BSS138 modules | no | yes, but 500 ns | no | — |
| SN74AHCT125N | no | no | no | — |
