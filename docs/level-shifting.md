# 5 V bus vs 3.3 V Pico

The 2600 cartridge bus is 5 V TTL. RP2040 GPIOs are **not 5 V tolerant**: the
datasheet absolute maximum is IOVDD + 0.3 V = **3.6 V**. Community projects run
them directly and survive because of the internal clamp diodes plus series
resistance, but that is outside specification, not "officially tolerated".

Two directions behave differently:

- **Pico → console:** 3.3 V is fine. TTL inputs need only 2.0 V, and a 3.3 V
  CMOS output delivers ≳ 3.0 V.
- **Console → Pico:** 5 V into a GPIO must be limited or buffered.

## Options

### A. Series resistors (simple)

220–470 Ω in series on all 21 lines. Limits clamp-diode current to a few mA.
Cheap, no extra parts, no firmware change, and it is what most Pico cart builds
do. Still outside the datasheet limit, so it is a mitigation, not compliance.

### B. 74LVC245A transceivers (recommended)

VCC = 3.3 V, inputs 5 V tolerant, outputs 3.3 V.

- **Address (A0–A12):** two 74LVC245A as unidirectional 5 V→3.3 V buffers
  (13 channels). DIR strapped, /OE low.
- **Data (D0–D7):** one 74LVC245A, **DIR driven by a GPIO** (GP22 is free).

The data DIR cannot be strapped: this firmware *reads* the data bus. The PlusCart
command interface receives bytes through `DATA_IN_BYTE` inside
`emulate_firmware_cartridge()`, so a one-way buffer would break the cart's own
menu protocol.

Firmware change needed:

```c
// include/cartridge_io.h
#define DATA_DIR_PIN 22
#define SET_DATA_MODE_IN    do { sio_hw->gpio_oe_clr = data_gpio_mask; \
                                 gpio_put(DATA_DIR_PIN, 0); } while (0)
#define SET_DATA_MODE_OUT   do { gpio_put(DATA_DIR_PIN, 1); \
                                 sio_hw->gpio_oe_set = data_gpio_mask; } while (0)
```

Propagation delay of a 74LVC245A is 3–7 ns against an 838 ns bus cycle, so the
cost is irrelevant. Also note LVC parts are high-Z when unpowered (`Ioff`), which
is what makes parallel-with-the-slot wiring safe.

## What not to use

### BSS138 I²C level-shifter modules

Four-channel boards with 10 kΩ pull-ups. The rise time is RC ≈ 10 kΩ × ~50 pF ≈
500 ns, against an 838 ns cycle and a 1.19 MHz CPU. Marginal at best, unreliable
in practice. These are designed for I²C, not a memory bus.

### SN74AHCT125N

- VCC range is 4.5–5.5 V, so it must run at 5 V and its outputs swing 5 V — it
  **cannot** step 5 V down for the Pico's inputs.
- Its inputs are TTL-threshold, so a 3.3 V signal in gives a 5 V output: usable
  for data **out** only.
- One-way only. With the resistor tap needed for reads, it adds parts and
  complexity for no benefit over a 74LVC245A.

## Summary

| Approach | In spec | Bidirectional | Parts |
| --- | --- | --- | --- |
| Series resistors | no | yes | 21 resistors |
| 74LVC245A ×3 | yes | yes (DIR on GP22) | 3 ICs + decoupling |
| BSS138 modules | no | yes (slow) | — |
| SN74AHCT125N | no | no | — |
