# Extract a ROM set onto the cart's drive, creating the folder structure.
#
# TSV columns (tab separated), 4 columns:
#   <zip name without .zip>   <source subfolder>   <destination folder>   <output name without ext>
# A 3-column file is also accepted (<zip>, <destination folder>, <name>), in
# which case the zip is looked up directly in -Root.
#
# The extension is taken from the file inside the archive (.a26/.bin); entries
# with no extension get .bin.  Nothing is ever written outside -Drive\rom.
#
# Usage:
#   .\copy_roms.ps1 -Tsv ..\docs\full-layout.tsv -Root ..\ROMS -Drive E:

param(
    [Parameter(Mandatory = $true)][string]$Tsv,
    [Parameter(Mandatory = $true)][string]$Root,
    [Parameter(Mandatory = $true)][string]$Drive
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$destRoot = Join-Path $Drive 'rom'
if (-not (Test-Path -LiteralPath $destRoot)) {
    New-Item -ItemType Directory -Path $destRoot | Out-Null
}

$ok = 0
$fail = 0
$bytes = 0
$rootPath = (Resolve-Path -LiteralPath $Root).Path

foreach ($line in Get-Content -LiteralPath $Tsv) {
    if (-not $line.Trim()) { continue }
    $parts = $line -split "`t"
    if ($parts.Count -eq 4) {
        $zipName = $parts[0]; $srcSub = $parts[1]; $folder = $parts[2]; $name = $parts[3]
        $zipPath = Join-Path (Join-Path $rootPath $srcSub) ($zipName + '.zip')
    }
    elseif ($parts.Count -eq 3) {
        $zipName = $parts[0]; $folder = $parts[1]; $name = $parts[2]
        $zipPath = Join-Path $rootPath ($zipName + '.zip')
    }
    else { continue }

    $dir = Join-Path $destRoot $folder
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
        $entry = $zip.Entries | Where-Object { $_.Name -ne '' } | Select-Object -First 1
        if (-not $entry) { throw 'archive has no file' }

        $ext = [System.IO.Path]::GetExtension($entry.Name)
        if (-not $ext) { $ext = '.bin' }

        $dest = Join-Path $dir ($name + $ext)
        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)

        $bytes += $entry.Length
        $ok++
        $zip.Dispose()
    }
    catch {
        Write-Warning ("FAILED {0}: {1}" -f $zipName, $_.Exception.Message)
        $fail++
    }
}

Write-Output ("copied {0} files, {1} failed, {2} bytes uncompressed" -f $ok, $fail, $bytes)
