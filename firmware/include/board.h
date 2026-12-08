#ifndef BOARD_H_
#define BOARD_H_

#include "pico.h"

#if DBG_SERIAL
#include <SoftwareSerial.h>
#endif

extern char pico_uid[];

// ---------------------------------------------------------------------------
// Official Raspberry Pi Pico (green) mapping.
//
// The stock PlusCart-Pico layout used GP22-GP29 for data, but GP23, GP24,
// GP25 and GP29 are internal on the official Pico and are not broken out.
// This remap keeps both buses contiguous and leaves GP21 free for the
// 6507 /RES hold line.
//
//   A0-A12 : GP0-GP12   (13 contiguous pins, A12 doubles as chip enable)
//   D0-D7  : GP13-GP20  (8 contiguous pins)
//   /RES   : GP21       (open-collector NPN stage, see hardware notes)
//   DATA_DIR: GP22      (only when built with -DUSE_DATA_BUFFER=1)
//   free   : GP22 (unless buffered), GP26, GP27, GP28
// ---------------------------------------------------------------------------

// ADDR GPIO pins       :     GP0 - GP12
#define PINROMADDR    0
#define PINENABLE    12
#define ADDRWIDTH    13

// DATA GPIO pins       :     GP13 - GP20
#define DATAWIDTH     8
#define PINROMDATA   13

// 6507 reset hold      :     GP21 (drives the NPN base through 1k)
#define RESET_HOLD_PIN 21

// Data-bus buffer direction (74LVC245A on D0-D7).
//   Only defined when the firmware is built with -DUSE_DATA_BUFFER=1; the
//   resistor build leaves GP22 untouched.
#if USE_DATA_BUFFER
#define DATA_DIR_PIN  22
#endif

// SD card pins         :     disabled - pins are used by the cartridge bus
#if USE_SD_CARD
#error "SD card support conflicts with the green-Pico bus remap"
#endif

// ESP UART pins        :     disabled - pins are used by the cartridge bus
#if USE_WIFI
#error "WiFi support conflicts with the green-Pico bus remap"
#endif

// UART debug pins      :     disabled - pins are used by the cartridge bus
#if DBG_SERIAL
#error "Debug serial conflicts with the green-Pico bus remap"
#endif

#endif
