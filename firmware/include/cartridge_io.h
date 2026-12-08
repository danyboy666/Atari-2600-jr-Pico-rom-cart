#ifndef CARTRIDGE_IO_H
#define CARTRIDGE_IO_H

#include <stdint.h>
#include "pico/stdlib.h"
#include "hardware/structs/sio.h"
#include "board.h"

#define SWCHA          0x280
#define SWCHB          0x282

#define RESET_ADDR addr = addr_prev = 0xffff;

// Used to control exit function
extern uint16_t EXIT_SWCHB_ADDR;

extern volatile uint16_t* const ADDR_IDR;
extern volatile uint8_t* const DATA_IDR;
extern volatile uint8_t* const DATA_ODR;
extern volatile uint16_t* const DATA_MODER;

#define ADDR_GPIO_MASK  (0xFFF << PINROMADDR)
#define A12_GPIO_MASK   (0x1 << PINENABLE)
#define DATA_GPIO_MASK  (0xFF << PINROMDATA)

extern const uint32_t addr_gpio_mask;
extern const uint32_t data_gpio_mask;

#define ADDR_IN (sio_hw->gpio_in & addr_gpio_mask) >> PINROMADDR
#define DATA_OUT(v) sio_hw->gpio_togl = (sio_hw->gpio_out ^ (v << PINROMDATA)) & data_gpio_mask
#define DATA_IN ((sio_hw->gpio_in & data_gpio_mask) >> PINROMDATA)
#define DATA_IN_BYTE DATA_IN

#if USE_DATA_BUFFER
// 74LVC245A on the data bus. The Pico still drives/reads its own pins; the
// buffer relays them. DIR selects the direction:
//   DIR = 1 : A -> B   (Pico drives the console)
//   DIR = 0 : B -> A   (console drives the Pico)
//
// Ordering avoids contention between the Pico and the buffer:
//   to input  -> release the Pico's pins FIRST, then turn the buffer around
//   to output -> turn the buffer around FIRST, then drive the Pico's pins
//
// These are functions, not do/while macros, because several call sites use the
// macros without a trailing semicolon (inside if/else chains).
static inline void data_mode_in(void) {
   sio_hw->gpio_oe_clr = data_gpio_mask;
   sio_hw->gpio_clr = (1u << DATA_DIR_PIN);
}

static inline void data_mode_out(void) {
   sio_hw->gpio_set = (1u << DATA_DIR_PIN);
   sio_hw->gpio_oe_set = data_gpio_mask;
}

static inline void data_mode_mask(uint32_t m) {
   sio_hw->gpio_oe_togl = (sio_hw->gpio_oe ^ (m << PINROMDATA)) & data_gpio_mask;
   if (m) {
      sio_hw->gpio_set = (1u << DATA_DIR_PIN);
   } else {
      sio_hw->gpio_clr = (1u << DATA_DIR_PIN);
   }
}

#define SET_DATA_MODE_IN    data_mode_in();
#define SET_DATA_MODE_OUT   data_mode_out();
#define SET_DATA_MODE(m)    data_mode_mask(m);
#else
#define SET_DATA_MODE_IN    sio_hw->gpio_oe_clr = data_gpio_mask;
#define SET_DATA_MODE_OUT   sio_hw->gpio_oe_set = data_gpio_mask;
#define SET_DATA_MODE(m)    sio_hw->gpio_oe_togl = (sio_hw->gpio_oe ^ (m << PINROMDATA)) & data_gpio_mask
#endif

#endif // CARTRIDGE_IO_H
