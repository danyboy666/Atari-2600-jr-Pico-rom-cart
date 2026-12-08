# ROM sets

**No ROM images are stored in this repository.** Everything here is a list of
titles and tooling; the images live on your own card and in your own archive.

## What the card holds

Two files describe the sets (names only):

- `docs/curated-roms.txt` — the curated 120-title list, in tiers.
- `docs/full-layout.tsv` — the exact card layout actually written
  (`zip`, source folder, destination folder, name).

The curated list was built from the AtariAge top-100 community vote,
Atarimania's ratings and GamesRadar's list, then filtered to
**US retail releases only** — no homebrews, prototypes or pirates.

## Measured set sizes

| Folder | ROMs | Raw | With 4 KB clusters |
| --- | --- | --- | --- |
| (1_1) US | 385 | 2294 KB | 2380 KB |
| (1_2) Europe (NTSC) | 16 | 136 KB | 136 KB |
| (1_3) Europe (non-NTSC) | 26 | 108 KB | 108 KB |
| (1_4) Brazil | 2 | 8 KB | 8 KB |
| (1_5) Cassettes | 12 | 173 KB | 212 KB |
| (1_6) Light Gun | 2 | 32 KB | 32 KB |
| (1_7) Special Releases | 5 | 22 KB | 24 KB |
| **total** | **448** | **2.71 MB** | **2.83 MB** |

Only the 4 MB board can hold all of it (~3.4 MB usable). The 2 MB board fits
~248 ROMs (measured: 1.43 MB of data, 12 KB free).

## Naming rules

- Menu names are truncated at **32 characters**, so long titles must be
  shortened. Examples already applied:
  `Pigs in Space starring Miss Piggy` → `Pigs in Space`,
  `Smurfs - Rescue in Gargamel's Castle` → `Smurfs`,
  `Revenge of the Beefsteak Tomatoes` → `Beefsteak Tomatoes`.
- The scene set's redundant ` I` suffix is stripped:
  `Pitfall! I` → `Pitfall!`, `Defender I` → `Defender`, `River Raid I` → `River Raid`.
- Keep the extension from inside the archive (`.a26` / `.bin`). Extension-less
  entries get `.bin`.

## Extensions and cartridge types

Only `.a26`, `.bin` and `.rom` are used, and all three map to `base_type_None`
in `src/cartridge_detection.cpp` — the extension is a hint, and the type is
detected from file size and content:

| Size | Detected as |
| --- | --- |
| 2048 | 2K |
| 4096 | 4K |
| 8192 | F8 / E0 / 3E / 3F / UA / FE / 0840 / E7 (heuristic) |
| 10495 | DPC (Pitfall II) |
| 12288 | E7 or FA |
| 16384 | E7 / 3E / F6 |

The 8 KB titles depend on heuristics; a mis-detection shows as wrong graphics,
not as a load failure. Zipped ROMs are **not** supported — there is no
decompressor in the firmware.

## Filling the card

```powershell
# docs/full-layout.tsv columns: zip, source subfolder, destination folder, name
.\tools\copy_roms.ps1 -Tsv ..\docs\full-layout.tsv -Root ..\ROMS -Drive E:
```

The script takes the extension from inside each archive and creates the group
folders. Verify afterwards with `Get-ChildItem -Recurse | Measure-Object`.
