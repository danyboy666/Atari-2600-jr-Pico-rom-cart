# Bank switching

Implemented in the firmware (inherited from PlusCart-Pico). **Not tested on a
console.**

## Supported

| Type | Sizes | Where |
| --- | --- | --- |
| 2K, 4K, 4KSC | 2/4 KB | standard emulator |
| F8, F6, F4 | 8/16/32 KB | standard emulator |
| FE | 8 KB | `_emulate_FE_cartridge` |
| 3F | 8 KB | `_emulate_3F_cartridge` |
| 3E | 8/12/16 KB | `_emulate_3E_cartridge` |
| E0 | 8 KB | `_emulate_E0_cartridge` |
| 0840 | 8 KB | `_emulate_0840_cartridge` |
| CV | 2/4 KB | `_emulate_CV_cartridge` |
| F0 | 8–64 KB | `_emulate_F0_cartridge` |
| FA | 12 KB | `_emulate_FA_cartridge` |
| E7 | 8/12/16 KB | `_emulate_E7_cartridge` |
| DPC | 10495 B | `_emulate_DPC_cartridge` |
| 3E+ | up to 64 KB | `_emulate_3EPlus_cartridge` |
| UA | 8 KB | `_emulate_UA_cartridge` |
| Supercharger | 8448 multiples | `_emulate_ar_cartridge` |
| DF, BF, SB, ACE, ELF | large | separate files |

Every size in the current ROM set maps to one of these. Nothing falls through.

## How the type is chosen

`identify_cartridge()` in `src/main.cpp` checks the file extension first, then
falls back to size and content heuristics. `.a26`, `.bin` and `.rom` are treated
as "unknown, detect it", so they always take the heuristic path.

8 KB and 32 KB are the least certain, because several schemes share those sizes.
A wrong guess shows up as wrong graphics or a hang, not as a load error.

## Limits

- **DPC+ is detected but not emulated.** Homebrew only; nothing in this set uses
  it. A DPC+ file would be identified and then do nothing.
- **Supercharger multi-tape games** are stored one file per tape
  (`Dragonstomper`, `... (tape 2)`, `... (tape 3)`). Load the tapes in order.
- **8 KB and 32 KB depend on heuristics** and can be misidentified.

## Testing it

Pick one title per scheme and check it runs. The quickest checks for bank
switching specifically, since graphics visibly change when banks switch:

| Scheme | Title |
| --- | --- |
| F8 | Centipede |
| E0 | Ghostbusters |
| 3F | Miner 2049er |
| FE | Robot Tank |
| F4 | Fatal Run |
| DPC | Pitfall II |

If one misbehaves, note the file name and size. That identifies the scheme, and
the heuristic in `identify_cartridge()` can be adjusted.
