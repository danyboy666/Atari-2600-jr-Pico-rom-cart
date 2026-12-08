# Extract a curated ROM list onto the cart's drive, one folder per letter.
#
# The TSV has three tab-separated columns per line:
#   <zip name without .zip>   <letter folder>   <output file name without ext>
# The extension is taken from the file inside the archive (.a26/.bin); files
# with no extension get .bin.
#
# Usage:
#   .\copy_curated.ps1 -Tsv ..\docs\curated-roms.tsv -Source "..\..\(1_1) US" -Drive E:

param(
    [Parameter(Mandatory = $true)][string]$Tsv,
    [Parameter(Mandatory = $true)][string]$Source,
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

foreach ($line in Get-Content -LiteralPath $Tsv) {
    if (-not $line.Trim()) { continue }
    $parts = $line -split "`t"
    if ($parts.Count -lt 3) { continue }

    $zipName = $parts[0]
    $letter  = $parts[1]
    $name    = $parts[2]

    $zipPath = Join-Path $Source ($zipName + '.zip')
    $dir     = Join-Path $destRoot $letter
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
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
