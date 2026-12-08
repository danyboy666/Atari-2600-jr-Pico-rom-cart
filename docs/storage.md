# Storage

ROMs live in a FAT filesystem on the `_FS` partition. The firmware exports it
over USB mass storage, so a PC sees a normal drive whose contents *are* the
ROM folder.

## Partition sizes

| Env | Flash | `filesystem_size` | `_FS_start` | Volume size | Usable |
| --- | --- | --- | --- | --- | --- |
| `pico` | 2 MB | 1664K | `0x1005f000` | 1 564 672 B | ~1.49 MB |
| `pico4mb` | 4 MB | 3584K | `0x1007f000` | ~3.4 MB | ~3.3 MB |

Reference numbers printed by the build:

```text
pico     : Sketch 0.37MB  Filesystem 1.62MB  FS start 0x1005f000  max sketch 389120
pico4mb  : Sketch 0.50MB  Filesystem 3.50MB  FS start 0x1007f000  max sketch 520192
```

### Alignment rule

`_FS_start` must be **4 KB aligned**. `board_build.filesystem_size` is parsed as
bytes, so `1.6MB` becomes 1 677 721 — not a multiple of 4096 — and the resulting
unaligned `_FS_start` (0x10065667) breaks `flash_range_erase()`. Use `K`
multiples of 4: `1664K`, `3584K`.

## Format and clusters

- `FatFSConfig cfg;` keeps auto-format on and **wear-levelling off**: FTL costs
  capacity and the volume is rewritten rarely.
- Without FTL the sector/cluster size is **4096 bytes**, so every file rounds up
  to the next 4 KB. 146 four-KB ROMs are free; a 2 KB ROM still costs 4 KB.
- A root directory holds 128 entries; each 3-letter group folder needs a cluster
  (4 KB), plus another whenever it exceeds 128 entries (long names use several
  32-byte entries each).

## Drive behaviour

| Situation | Behaviour |
| --- | --- |
| Plugged into a PC | drive appears and **stays** (no timeout) |
| Cable unplugged | `tud_mounted()` goes false → cartridge starts |
| Powered from the console | no USB host → boots immediately |
| After the session | USB is detached so no port is left wedged |

The drive is only exposed **before** the cartridge starts, then
`FatFSUSB.end()` removes it and FatFS is remounted. That is deliberate: see
below.

## Why it is built this way

Two RP2040 rules shaped the design; both produced weeks of "unknown device".

1. **Flash erase/program disables XIP.** If the other core is executing from
   flash at that moment the chip hard-faults. So all flash work happens with
   core1 idle — mount/format/mkdir before the cartridge starts — and the host
   never writes while the bus runs.
2. **`rp2040.idleOtherCore()` cannot park the cartridge core** (it never
   acknowledges). If core1 must ever coexist with host writes, use
   `multicore_lockout_start_blocking()` with `multicore_lockout_victim_init()`
   on the victim; `launch_cart_core1()` already arms that.

## Folder layout on the card

```text
<drive>:\
  US\A-B-C\  US\D-E-F\ ... US\Y-Z\
  Europe-NTSC\   Europe-PAL\   Brazil\
  Cassettes\     Light-Gun\    Special\
```

The menu lists directories as submenus to any depth. Limits:

- total path ≤ 255 chars (`curPath[256]`, `src/main.cpp:108`)
- menu entry names are truncated to **32 chars** (`src/flash.cpp:256`)
