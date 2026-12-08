# Continuously read the cart's USB CDC port, surviving device re-enumeration.
#
# Start this, then unplug/replug the Pico: the boot log is captured because the
# firmware only starts work once a host has attached.
#
# Usage: .\watch_serial.ps1 -Port COM3 -Seconds 120 -Out serial.log

param(
    [string]$Port = 'COM3',
    [int]$Seconds = 120,
    [string]$Out = 'serial.log',
    [int]$Baud = 115200
)

$ErrorActionPreference = 'SilentlyContinue'
$deadline = (Get-Date).AddSeconds($Seconds)

"--- watching $Port for $Seconds s ---" | Out-File -Append -Encoding ascii $Out

while ((Get-Date) -lt $deadline) {
    $sp = $null
    try {
        $sp = New-Object System.IO.Ports.SerialPort $Port, $Baud, 'None', 8, 'One'
        $sp.ReadTimeout = 200
        $sp.WriteTimeout = 500
        $sp.DtrEnable = $true
        $sp.RtsEnable = $true
        $sp.Open()
    }
    catch {
        if ($sp) { try { $sp.Close() } catch { } }
        Start-Sleep -Milliseconds 250
        continue
    }

    "(re)attached $(Get-Date -Format HH:mm:ss)" | Out-File -Append -Encoding ascii $Out

    $fails = 0
    while ((Get-Date) -lt $deadline -and $fails -lt 5) {
        try {
            $chunk = $sp.ReadExisting()
            if ($chunk) {
                # Flush as it arrives so nothing is lost if we get killed.
                $chunk | Out-File -Append -Encoding ascii $Out
                Write-Output -NoNewline $chunk
            }
            $fails = 0
        }
        catch {
            $fails++
        }
        Start-Sleep -Milliseconds 80
    }

    try { $sp.Close() } catch { }
    "detached $(Get-Date -Format HH:mm:ss)" | Out-File -Append -Encoding ascii $Out
    Start-Sleep -Milliseconds 300
}
