#!/usr/bin/env bash
# Copy firmware.uf2 to the RPI-RP2 bootloader drive on Windows, from WSL.
# Usage: ./tools/flash.sh [path-to-uf2]
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UF2="${1:-$HERE/../firmware/.pio/build/pico/firmware.uf2}"

if [[ ! -f "$UF2" ]]; then
  echo "UF2 not found: $UF2" >&2
  exit 1
fi

WIN_UF2="$(wslpath -w "$UF2")"

powershell.exe -NoProfile -Command "
  \$vol = Get-Volume | Where-Object { \$_.FileSystemLabel -eq 'RPI-RP2' } | Select-Object -First 1;
  if (-not \$vol) { Write-Error 'RPI-RP2 drive not found. Hold BOOTSEL and replug the Pico.'; exit 1 }
  \$dest = \$vol.DriveLetter + ':\firmware.uf2';
  Copy-Item -LiteralPath '$WIN_UF2' -Destination \$dest -Force;
  Write-Output ('Flashed to ' + \$dest)
"
