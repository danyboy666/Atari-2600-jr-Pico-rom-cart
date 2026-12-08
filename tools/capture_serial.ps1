# Capture the cart's boot log over USB CDC.
#
# The firmware waits for the host to attach before touching storage, so run
# this as soon as the Pico reappears after a flash -- it opens the port, and
# everything printed from that moment on is captured.
#
# Usage:  .\capture_serial.ps1 -Port COM3 -Seconds 25

param(
    [string]$Port = 'COM3',
    [int]$Seconds = 25,
    [string]$Out = 'serial.log'
)

$ErrorActionPreference = 'SilentlyContinue'

$sp = $null
$deadline = (Get-Date).AddSeconds($Seconds)

# Try to grab the port as soon as it exists.
while ((Get-Date) -lt $deadline) {
    try {
        $sp = New-Object System.IO.Ports.SerialPort $Port, 115200, 'None', 8, 'One'
        $sp.ReadTimeout = 300
        $sp.DtrEnable = $true
        $sp.RtsEnable = $true
        $sp.Open()
        break
    }
    catch {
        if ($sp) { try { $sp.Close() } catch { } }
        $sp = $null
        Start-Sleep -Milliseconds 250
    }
}

if (-not $sp -or -not $sp.IsOpen) {
    "could not open $Port" | Out-File -Append -Encoding ascii $Out
    exit 1
}

"--- attached to $Port ---" | Out-File -Append -Encoding ascii $Out

$text = ''
while ((Get-Date) -lt $deadline) {
    try {
        $chunk = $sp.ReadExisting()
        if ($chunk) { $text += $chunk }
    }
    catch { }
    Start-Sleep -Milliseconds 100
}

try { $sp.Close() } catch { }

$text | Out-File -Append -Encoding ascii $Out
Write-Output $text
