Atari 2600 ROMs baked into the cartridge filesystem.

Drop *.bin / *.a26 files (subfolders are allowed) here, then build a single
flashable image containing firmware + ROMs:

    pio run -t buildunified

Result: .pio/build/pico/firmware_with_fs.uf2  (drag onto RPI-RP2)

Alternatively, upload ROMs at runtime over USB serial with
tools/upload_roms.ps1 (Windows) or tools/upload_roms.py.
