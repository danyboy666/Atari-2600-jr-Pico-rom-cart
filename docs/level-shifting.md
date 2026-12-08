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


## The proper method: 3 × 74LVC245A

This is the in-spec build, kept here for when the resistor prototype is revised.

**Part:** 74LVC245A — octal bus transceiver, 3-state outputs.
**Supply:** VCC = **3.3 V** (do not power it from 5 V). Its inputs are 5 V
tolerant, so the console side can sit at 5 V while it runs from 3.3 V.

### Address bus — two chips (13 lines)

| Signal | Connection |
| --- | --- |
| VCC / GND | 3.3 V / GND, 100 nF across each chip |
| B1–B8 | cartridge edge A0–A7 (5 V side) |
| A1–A8 | Pico GP0–GP7 (3.3 V side) |
| DIR | **LOW** (data flows B→A, console → Pico) |
| /OE | **LOW** (always enabled) |

Second chip takes A8–A12 on B1–B5 and GP8–GP12 on A1–A5. Unused B6–B8/A6–A8 are
left unconnected.

### Data bus — one chip (8 lines, bidirectional)

| Signal | Connection |
| --- | --- |
| VCC / GND | 3.3 V / GND, 100 nF |
| A1–A8 | Pico GP13–GP20 |
| B1–B8 | cartridge edge D0–D7 |
| DIR | **GP22** |
| /OE | **LOW** (always enabled; DIR does the switching) |

Direction convention on a '245: **DIR high = A→B** (Pico drives the console),
**DIR low = B→A** (console drives the Pico).

### Direction sequencing (important)

The Pico's pins and the buffer must never drive each other:

| Transition | Order |
| --- | --- |
| read → write | set **DIR = high** first, then make the Pico pins outputs |
| write → read | make the Pico pins **inputs** first, then set **DIR = low** |

Propagation delay is 3–7 ns, irrelevant against an 838 ns bus cycle.

### Firmware support (implemented)

Built with `-DUSE_DATA_BUFFER=1`, which is what the `pico4mb-buf` PlatformIO env
does. `include/cartridge_io.h` then defines:

```c
static inline void data_mode_in(void) {
   sio_hw->gpio_oe_clr = data_gpio_mask;      // release the Pico's pins first
   sio_hw->gpio_clr    = (1u << DATA_DIR_PIN); // then DIR = 0 (B -> A)
}
static inline void data_mode_out(void) {
   sio_hw->gpio_set    = (1u << DATA_DIR_PIN); // DIR = 1 first (A -> B)
   sio_hw->gpio_oe_set = data_gpio_mask;       // then drive the Pico's pins
}
```

`SET_DATA_MODE_IN` / `SET_DATA_MODE_OUT` / `SET_DATA_MODE(m)` map onto those
functions, and `DATA_DIR_PIN` is GP22 (`board.h`). `setup()` initialises GP22 as
an output parked at DIR = 0, so the buffer is never driving the console before
the cartridge starts.

The functions exist rather than `do { } while (0)` macros because several call
sites use the macros **without** a trailing semicolon, inside `if/else` chains.

**Build matrix:**

| Env | Board | Wiring |
| --- | --- | --- |
| `pico` | official 2 MB Pico | 1 kΩ series resistors (default) |
| `pico4mb` | 4 MB clone | 1 kΩ series resistors (default) |
| `pico-buf` | official 2 MB Pico | 3 × 74LVC245A, DIR on GP22 |
| `pico4mb-buf` | 4 MB clone | 3 × 74LVC245A, DIR on GP22 |

Buffers fitted with a non-buffered build is the one broken combination — DIR
would float. Resistors with the buffered build is harmless (GP22 simply toggles
an unconnected pin).

### What this buys over resistors

- 5 V never reaches an RP2040 pin.
- With VCC removed the buffers are high-Z (`Ioff`), so a real cartridge sees an
  untouched bus — real isolation, not just current limiting.
- No 1 kΩ series resistors needed on the bus.

### Alternatives

- **74LVC541A** (unidirectional, non-inverting) for the address side — cheaper
  than a '245 there.
- **74LVC1T45** per line if you prefer single-bit translators; 21 parts, but no
  shared DIR/OE wiring.

## Summary

| Approach | In spec | Bidirectional | Isolates when off | Parts |
| --- | --- | --- | --- | --- |
| **1 kΩ series resistors** (current build) | no (clamp-limited) | yes | partially (~1 mA/line) | 21 resistors |
| **3 × 74LVC245A** (proper build) | yes | yes (DIR on GP22) | yes (`Ioff`) | 3 ICs + decoupling |
| BSS138 modules | no | yes, but 500 ns | no | — |
| SN74AHCT125N | no | no | no | — |
