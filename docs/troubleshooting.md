# Troubleshooting

Every entry here is a failure actually hit while building this cart.

| Symptom | Cause | Fix |
| --- | --- | --- |
| Windows shows **"USB device not recognised / device descriptor request failed"** | Flash erase/program ran while the other core executed from flash → hard fault | Do all flash work with core1 idle; never let the host write while the bus runs |
| Device vanishes from USB entirely | Firmware detached USB on purpose, or crashed after `USB.disconnect()` | Check the LED/trace; power-cycle. The drive session ends by design when the cable is unplugged |
| Drive appears, then disappears after ~1 minute | Session logic keyed off the `onPlug` callback, which Windows never fires on a normal mount | Session is now `while (tud_mounted())` with **no timeout** |
| `COM3` open hangs, then every later open gives **access denied** | Firmware never pumped `tud_task()`, so a control transfer never completed and the handle wedged | Pump `tud_task()` on core0; the final firmware detaches USB before the bus loop so no port is left half-open |
| Drive reports 376 KB instead of 1.5 MB | Filesystem partition too small, plus 26 single-letter folders each costing a 4 KB cluster | Enlarge `filesystem_size`; use 3-letter groups (26→10 folders frees ~64 KB) |
| `_FS_start` unaligned, erases fail | `1.6MB` = 1 677 721 bytes, not a multiple of 4096 | Use `1664K` / `3584K` |
| 4 MB clone does not boot at all (no USB) | `boot2_w25q080` does not match clone flash | `boot2_generic_03h_4_padded_checksum.S` |
| ROM listed in the menu but fails to load | Name longer than 32 chars was truncated | Shorten the file name |
| `.zip` shows in the menu and does nothing | No decompressor in the firmware | Keep archives off the ROM folder |
| Cart shows a black screen instead of the menu | `/RES` held (drive session active), or Pico wiring | Unplug USB so the session ends; check GP21 |

## Diagnostic tools

- `tools/watch_serial.ps1 -Port COM3 -Seconds 60` — attaches to CDC and prints
  the boot log, re-attaching across reboots.
- **Boot trace**: build with `-DDBG_TRACE=1`; each setup stage is written to
  EEPROM address 0x1F0 and reported on the next boot as
  `trace from last boot: N`. A watchdog reboots the board if setup wedges, so a
  hang is always recoverable and reportable.
- **LED codes**: `led_code()` blinks the on-board LED as a stage marker if the
  build is instrumented.

## Recovery

| Situation | Recovery |
| --- | --- |
| Firmware hangs, USB dead | Hold BOOTSEL while plugging in, drag the UF2 |
| Firmware serving the drive | 1200-baud touch also works: `pio run -t upload` |
| Volume unreadable | The firmware re-formats automatically if mount fails |
| Volume mount keeps failing | `wipe_fs_partition()` erases the whole FS region before reformatting |
