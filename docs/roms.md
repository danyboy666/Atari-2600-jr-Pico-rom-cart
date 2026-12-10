# ROMs on the card

No ROM images are in this repository. `docs/` only lists titles; the files live
on your card and in your own archive.

## What is on the card

The 4 MB build currently holds 452 files (2.84 MB), 438 KB free:

| Folder | Files |
| --- | --- |
| US/A-B-C | 71 |
| US/D-E-F | 48 |
| US/G-H-I | 30 |
| US/J-K-L | 21 |
| US/M-N-O | 43 |
| US/P-Q-R | 47 |
| US/S-T-U | 104 |
| US/V-W-X | 17 |
| US/Y-Z | 3 |
| US/0-9 | 1 |
| Europe-NTSC | 16 |
| Europe-PAL | 26 |
| Brazil | 2 |
| Cassettes | 16 |
| Light-Gun | 2 |
| Special | 5 |

`docs/full-layout.tsv` is the exact list: zip name, source folder, destination
folder, output name.

## Naming

The menu truncates names at 32 characters, so longer ones must be shortened:

| Original | On the card |
| --- | --- |
| Pigs in Space starring Miss Piggy | Pigs in Space |
| Smurfs - Rescue in Gargamel's Castle | Smurfs |
| Revenge of the Beefsteak Tomatoes | Beefsteak Tomatoes |

The set's redundant " I" suffix is also dropped: `Pitfall! I` becomes `Pitfall!`,
`Defender I` becomes `Defender`.

Keep the extension from inside the archive. Files with no extension become
`.bin`.

## Sizes and types

Only `.a26` and `.bin` are used. Both map to "detect by content", so the
extension is only a hint.

| Size | Files | Detected as |
| --- | --- | --- |
| 2048 | 43 | 2K |
| 4096 | 251 | 4K |
| 8192 | 96 | F8 / E0 / 3E / 3F / UA / FE / 0840 / E7 |
| 8448 | 13 | Supercharger |
| 10495 | 1 | DPC (Pitfall II) |
| 12288 | 3 | E7 or FA |
| 16384 | 42 | E7 / 3E / F6 |
| 25344 | 1 | Supercharger, 3 tapes |
| 32768 | 1 | F4 (Fatal Run) |
| 33792 | 1 | Supercharger, 4 tapes |

## Filling the card

```powershell
# full-layout.tsv columns: zip, source subfolder, destination folder, name
.\tools\copy_roms.ps1 -Tsv ..\docs\full-layout.tsv -Root ..\ROMS -Drive E:
```

The script creates the folders and takes the extension from inside each archive.
Two archives hold three tapes each (`Dragonstomper`, `Party Mix`); the script
copies only the first, so the remaining tapes were added by hand as
`... (tape 2)` and `... (tape 3)`.
