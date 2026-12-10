param(
    [int]$Port = 9123,
    [string]$PrinterName = "",
    [switch]$DryRun
)

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Drawing.Printing

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$archiveDir = Join-Path $repoRoot "data\print"
New-Item -ItemType Directory -Force -Path $archiveDir | Out-Null

function Resolve-EpsonPrinter {
    param([string]$PreferredName)

    if ($PreferredName -and $PreferredName.Trim() -ne "") {
        return $PreferredName.Trim()
    }

    $epsonPrinters = @(Get-Printer -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match 'EPSON' -and $_.Name -notmatch 'Fax'
    })

    if ($epsonPrinters.Count -eq 0) {
        return $null
    }

    # Prefer an online / non-offline USB Epson first, then any online Epson, then first Epson
    $onlineUsb = $epsonPrinters | Where-Object {
        $_.PrinterStatus -ne 'Offline' -and $_.PortName -match '^USB'
    } | Select-Object -First 1
    if ($onlineUsb) { return $onlineUsb.Name }

    $onlineAny = $epsonPrinters | Where-Object {
        $_.PrinterStatus -ne 'Offline'
    } | Select-Object -First 1
    if ($onlineAny) { return $onlineAny.Name }

    return $epsonPrinters[0].Name
}

function Print-A4Image {
    param(
        [string]$ImagePath,
        [string]$TargetPrinter
    )

    $pd = New-Object System.Drawing.Printing.PrintDocument
    $pd.PrinterSettings.PrinterName = $TargetPrinter

    if (-not $pd.PrinterSettings.IsValid) {
        $pd.Dispose()
        throw "Printer '$TargetPrinter' is not valid or not installed."
    }

    $pd.DocumentName = "Photobooth A4 2x4R - " + [System.IO.Path]::GetFileName($ImagePath)
    $pd.PrintController = New-Object System.Drawing.Printing.StandardPrintController
    $pd.DefaultPageSettings.Landscape = $false
    $pd.DefaultPageSettings.Margins = New-Object System.Drawing.Printing.Margins(0, 0, 0, 0)

    # Explicitly select A4 paper size (210 x 297 mm)
    $a4Size = $null
    foreach ($ps in $pd.PrinterSettings.PaperSizes) {
        if ($ps.Kind -eq [System.Drawing.Printing.PaperKind]::A4) {
            $a4Size = $ps
            break
        }
    }
    if ($a4Size) {
        $pd.DefaultPageSettings.PaperSize = $a4Size
    }

    $bitmap = [System.Drawing.Image]::FromFile($ImagePath)
    try {
        $handler = [System.Drawing.Printing.PrintPageEventHandler]{
            param($sender, $e)
            $g = $e.Graphics
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

            # Draw onto exact full A4 PageBounds (1:1 scale; safe margins are baked into the 2480x3508 image)
            $destRect = $e.PageBounds
            $g.DrawImage($bitmap, $destRect)
            $e.HasMorePages = $false
        }
        $pd.add_PrintPage($handler)
        $pd.Print()
    }
    finally {
        $bitmap.Dispose()
        $pd.Dispose()
    }
}

$activePrinter = Resolve-EpsonPrinter -PreferredName $PrinterName
$prefix = "http://127.0.0.1:$Port/"
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
$listener.Start()

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Photobooth Windows Epson A4 Print Bridge" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Listening on : $prefix (DDEV calls host.docker.internal:$Port)"
Write-Host "  Printer      : $(if ($activePrinter) { $activePrinter } else { 'AUTO-DETECT ON PRINT (no Epson detected yet)' })"
Write-Host "  Paper layout : A4 Portrait (2x 4R stacked top & bottom)"
Write-Host "  Dry-run mode : $DryRun"
Write-Host "  Archive dir  : $archiveDir"
Write-Host "  Press Ctrl+C to stop." -ForegroundColor Yellow
Write-Host ""

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $req = $ctx.Request
        $res = $ctx.Response

        $statusCode = 200
        $payload = @{}

        try {
            if ($req.HttpMethod -eq "GET" -and $req.Url.AbsolutePath -eq "/health") {
                $detected = Resolve-EpsonPrinter -PreferredName $PrinterName
                $payload = @{
                    status  = "ok"
                    printer = $detected
                    dryRun  = [bool]$DryRun
                }
            }
            elseif ($req.HttpMethod -eq "POST" -and $req.Url.AbsolutePath -eq "/print") {
                $ms = New-Object System.IO.MemoryStream
                $req.InputStream.CopyTo($ms)
                $bytes = $ms.ToArray()
                $ms.Dispose()

                if ($bytes.Length -lt 100) {
                    throw "Empty or invalid image payload received."
                }

                $stamp = Get-Date -Format "yyyyMMdd_HHmmss_fff"
                $outFile = Join-Path $archiveDir ("a4_print_" + $stamp + ".jpg")
                [System.IO.File]::WriteAllBytes($outFile, $bytes)

                $targetPrinter = Resolve-EpsonPrinter -PreferredName $PrinterName
                $ts = Get-Date -Format "HH:mm:ss"

                if ($DryRun) {
                    Write-Host "[$ts] [DRY-RUN] Saved A4 sheet ($($bytes.Length) bytes) -> $outFile (would print to: $targetPrinter)" -ForegroundColor Green
                    $payload = @{
                        status  = "dry_run"
                        printer = $targetPrinter
                        file    = $outFile
                    }
                }
                else {
                    if (-not $targetPrinter) {
                        throw "No Epson printer found in Windows Printers. Connect your Epson printer or pass -PrinterName."
                    }
                    Write-Host "[$ts] Printing A4 (2x 4R) -> '$targetPrinter' ($outFile)..." -ForegroundColor Green
                    Print-A4Image -ImagePath $outFile -TargetPrinter $targetPrinter
                    Write-Host "[$ts] Sent to Epson spooler successfully!" -ForegroundColor Green
                    $payload = @{
                        status  = "printed"
                        printer = $targetPrinter
                        file    = $outFile
                    }
                }
            }
            else {
                $statusCode = 404
                $payload = @{ status = "error"; error = "Not found" }
            }
        }
        catch {
            $statusCode = 500
            $errMsg = $_.Exception.Message
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] ERROR: $errMsg" -ForegroundColor Red
            $payload = @{ status = "error"; error = $errMsg }
        }

        $json = ($payload | ConvertTo-Json -Compress)
        $outBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
        $res.StatusCode = $statusCode
        $res.ContentType = "application/json"
        $res.ContentLength64 = $outBytes.Length
        $res.OutputStream.Write($outBytes, 0, $outBytes.Length)
        $res.OutputStream.Close()
    }
}
finally {
    if ($listener.IsListening) {
        $listener.Stop()
    }
    $listener.Close()
}
