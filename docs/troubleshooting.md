# Troubleshooting

Failures actually hit while building this.

| Symptom | Cause | Fix |
| --- | --- | --- |
| Windows: "device descriptor request failed" | Flash erase ran while the other core was executing from flash | All flash work happens with core1 idle |
| Board vanishes from USB | Firmware detached USB on purpose, or crashed after detaching | Power-cycle. The drive session ends when you unplug |
| Drive disappears after a minute | Session used to end on a host "unplug" event that never arrives | Now `while (tud_mounted())`, no timeout |
| COM port open hangs, then "access denied" | Firmware not pumping `tud_task()` | Pump it while serving; USB is detached before the bus loop |
| Volume is 376 KB instead of 1.5 MB | Filesystem partition too small, and 26 single-letter folders cost 4 KB each | Enlarge the partition; use 3-letter folders |
| Filesystem start unaligned, erase fails | `1.6MB` is 1 677 721 bytes, not a multiple of 4096 | Use `1664K` or `3584K` |
| Clone does not boot at all | `boot2_w25q080` does not match clone flash | `boot2_generic_03h_4_padded_checksum.S` |
| Clone boots but never enumerates | 120 MHz overclock set before USB was configured | Leave the stock clock; overclock is opt-in |
| Drive never appears after flashing | 120 s watchdog rebooted the board mid-format | Watchdog is 600 s; formatting no longer erases the volume (`FF_USE_TRIM` off) |
| ROM listed but will not load | Name longer than 32 characters was truncated | Shorten the file name |
| `.zip` appears in the menu and does nothing | No decompressor in the firmware | Keep archives off the card |
| Black screen instead of the menu | `/RES` held, because the drive session is active | Unplug USB so the session ends |

## Recovery

| Situation | How |
| --- | --- |
| Firmware hung, no USB | Hold BOOTSEL while plugging in, drag the UF2 |
| Firmware serving the drive | 1200-baud touch works: `pio run -t upload` |
| Volume unreadable | Firmware reformats if the mount fails |
| Repeated mount failures | `wipe_fs_partition()` erases the whole partition before reformatting |

## Debug output

`tools/watch_serial.ps1 -Port COM3 -Seconds 60` prints the boot log and
re-attaches across reboots.

Build with `-DDBG_TRACE=1` to write setup stages to EEPROM (address 0x1F0). The
next boot prints `trace from last boot: N`, which names the stage that failed. A
watchdog reboots a wedged setup so the trace is always readable.
