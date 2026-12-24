param(
    [string]$Device = "",
    [string]$ReleaseTag = $(if ($env:NOS5_RELEASE_TAG) { $env:NOS5_RELEASE_TAG } else { "v1-beta.1" }),
    [string]$WorkDir = $(if ($env:NOS5_WORK_DIR) { $env:NOS5_WORK_DIR } else { Join-Path (Get-Location) "nos5-downloads" })
)

$ErrorActionPreference = "Stop"
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {}

$RepoUrl = "https://github.com/darolands/NothingOS5-raven-oriole/releases/download/$ReleaseTag"
$ToolsDir = Join-Path $WorkDir ".tools"
$LogFile = Join-Path $WorkDir "flash.log"

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
New-Item -ItemType Directory -Force -Path $ToolsDir | Out-Null

$TranscriptStarted = $false
try {
    Start-Transcript -Path $LogFile -Append | Out-Null
    $TranscriptStarted = $true
} catch {}

try {
    Write-Host "========================================================" -ForegroundColor Cyan
    Write-Host "  Nothing OS 5.0 (Android 17) - Windows Installer" -ForegroundColor Cyan
    Write-Host "  Release: $ReleaseTag" -ForegroundColor Cyan
    Write-Host "  Repo:    https://github.com/darolands/NothingOS5-raven-oriole" -ForegroundColor Cyan
    Write-Host "========================================================" -ForegroundColor Cyan
    Write-Host ""

    function Download-File {
        param([string]$Url, [string]$OutPath)
        if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
            $prev = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            & curl.exe -fSL -C - -o $OutPath $Url
            $code = $LASTEXITCODE
            $ErrorActionPreference = $prev
            if ($code -ne 0) {
                throw "Download failed for $Url (curl exit code $code)"
            }
        } else {
            $prevProg = $ProgressPreference
            $ProgressPreference = "SilentlyContinue"
            try {
                Invoke-WebRequest -Uri $Url -OutFile $OutPath -UseBasicParsing
            } finally {
                $ProgressPreference = $prevProg
            }
        }
    }

    function Get-Fastboot {
        $cmd = Get-Command fastboot.exe -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }

        $localFb = Join-Path $ToolsDir "platform-tools\fastboot.exe"
        if (Test-Path $localFb) { return $localFb }

        Write-Host "[setup] fastboot.exe not found in PATH. Downloading Google Platform Tools..." -ForegroundColor Yellow
        $zip = Join-Path $ToolsDir "platform-tools-latest-windows.zip"
        Download-File -Url "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -OutPath $zip
        Expand-Archive -Path $zip -DestinationPath $ToolsDir -Force
        Remove-Item -Force $zip
        if (-not (Test-Path $localFb)) {
            throw "Failed to extract fastboot.exe from Platform Tools."
        }
        return $localFb
    }

    function Get-Zstd {
        $cmd = Get-Command zstd.exe -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }

        $found = Get-ChildItem -Path $ToolsDir -Recurse -Filter "zstd.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }

        Write-Host "[setup] zstd.exe not found in PATH. Downloading portable zstd..." -ForegroundColor Yellow
        $zip = Join-Path $ToolsDir "zstd-win64.zip"
        Download-File -Url "https://github.com/meta/zstd/releases/download/v1.6.0/zstd-v1.6.0-win64.zip" -OutPath $zip
        Expand-Archive -Path $zip -DestinationPath $ToolsDir -Force
        Remove-Item -Force $zip
        $found = Get-ChildItem -Path $ToolsDir -Recurse -Filter "zstd.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $found) {
            throw "Failed to extract zstd.exe."
        }
        return $found.FullName
    }

    function Get-FastbootVar {
        param([string]$Fastboot, [string]$VarName)
        $tmpOut = [System.IO.Path]::GetTempFileName()
        $tmpErr = [System.IO.Path]::GetTempFileName()
        try {
            Start-Process -FilePath $Fastboot -ArgumentList @("getvar", $VarName) -NoNewWindow -Wait -RedirectStandardOutput $tmpOut -RedirectStandardError $tmpErr | Out-Null
            $stdout = Get-Content -Raw -Path $tmpOut -ErrorAction SilentlyContinue
            $stderr = Get-Content -Raw -Path $tmpErr -ErrorAction SilentlyContinue
            $out = "$stdout`n$stderr"
        } finally {
            Remove-Item -Force -Path $tmpOut, $tmpErr -ErrorAction SilentlyContinue
        }
        $pattern = "(?mi)(?:^|\s)" + [regex]::Escape($VarName) + ":\s*([^\r\n]+)"
        if ($out -match $pattern) {
            return $Matches[1].Trim()
        }
        return ""
    }

    function Invoke-Fastboot {
        param([string]$Fastboot, [string[]]$FbArgs)
        Write-Host "> fastboot $($FbArgs -join ' ')" -ForegroundColor DarkGray
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & $Fastboot @FbArgs
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($code -ne 0) {
            throw "fastboot failed (exit code $code): fastboot $($FbArgs -join ' ')"
        }
    }

    $Fastboot = Get-Fastboot
    $Zstd = Get-Zstd

    Write-Host "[1/6] Checking connected device in fastboot..."
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $Fastboot devices
    $ErrorActionPreference = $prev

    $DetectedProduct = Get-FastbootVar -Fastboot $Fastboot -VarName "product"
    $Unlocked = Get-FastbootVar -Fastboot $Fastboot -VarName "unlocked"
    $Slot = Get-FastbootVar -Fastboot $Fastboot -VarName "current-slot"

    Write-Host "  product      = $DetectedProduct"
    Write-Host "  unlocked     = $Unlocked"
    Write-Host "  current-slot = $Slot"

    if (-not $DetectedProduct) {
        throw "No device detected in fastboot. Boot into bootloader (Power + Volume Down), check the USB cable, and install the Google USB Driver."
    }
    if ($Device -and ($Device -ne $DetectedProduct)) {
        throw "ABORTED: Requested device '$Device', but connected device is '$DetectedProduct'."
    }
    $Device = $DetectedProduct

    if ($Device -ne "oriole" -and $Device -ne "raven") {
        throw "ABORTED: Unsupported device '$Device'. Only 'oriole' (Pixel 6) and 'raven' (Pixel 6 Pro) are supported."
    }
    if ($Unlocked -ne "yes") {
        throw "ABORTED: Bootloader is not unlocked."
    }

    $SysZst = "system-$Device.img.zst"
    $SextZst = "system_ext.img.zst"
    $ProdZst = "product.img.zst"
    $VbmetaImg = "vbmeta-$Device.img"
    $RequiredFiles = @($SysZst, $SextZst, $ProdZst, $VbmetaImg)

    Write-Host ""
    Write-Host "WARNING: This will:" -ForegroundColor Yellow
    Write-Host "  - Download pre-patched Nothing OS 5.0 images for $Device (~3.5 GiB)"
    Write-Host "  - Resize and flash system_a, system_ext_a, and product_a"
    Write-Host "  - Flash vbmeta_a with --disable-verity --disable-verification"
    Write-Host "  - ERASE userdata and metadata (full wipe)"
    Write-Host "  - Leave bootloader, radio, vendor, kernel, and slot B untouched"
    Write-Host ""
    Write-Host "Make sure stock CP3A.261005.002.A2 is already installed on your $Device."
    Write-Host "Do NOT flash on a daily driver. NEVER relock the bootloader with this port installed."
    Write-Host ""

    $Expected = "ERASE $Device NOS5"
    $Confirm = Read-Host "Type EXACTLY '$Expected' to continue"
    if ($Confirm -ne $Expected) {
        Write-Host "Cancelled."
        exit 1
    }

    Write-Host ""
    Write-Host "[2/6] Downloading pre-patched images from GitHub Release $ReleaseTag..."
    $SumsPath = Join-Path $WorkDir "SHA256SUMS.txt"
    Download-File -Url "$RepoUrl/SHA256SUMS.txt" -OutPath $SumsPath
    foreach ($f in $RequiredFiles) {
        Write-Host "  -> Downloading $f..."
        Download-File -Url "$RepoUrl/$f" -OutPath (Join-Path $WorkDir $f)
    }

    Write-Host ""
    Write-Host "[3/6] Verifying SHA-256 checksums..."
    $ExpectedHashes = @{}
    foreach ($line in Get-Content $SumsPath) {
        if ($line -match "^([0-9a-fA-F]{64})\s+\*?(.+)$") {
            $ExpectedHashes[$Matches[2].Trim()] = $Matches[1].ToLower()
        }
    }
    foreach ($f in $RequiredFiles) {
        if (-not $ExpectedHashes.ContainsKey($f)) {
            throw "Missing checksum entry for $f in SHA256SUMS.txt"
        }
        $filePath = Join-Path $WorkDir $f
        $actual = (Get-FileHash -Path $filePath -Algorithm SHA256).Hash.ToLower()
        if ($actual -ne $ExpectedHashes[$f]) {
            throw "SHA-256 mismatch for $f! Expected $($ExpectedHashes[$f]), got $actual"
        }
        Write-Host "  OK: $f" -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "[4/6] Decompressing images..."
    $SysImg = Join-Path $WorkDir "system-$Device.img"
    $SextImg = Join-Path $WorkDir "system_ext.img"
    $ProdImg = Join-Path $WorkDir "product.img"
    $VbmetaPath = Join-Path $WorkDir $VbmetaImg

    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $Zstd -d -f (Join-Path $WorkDir $SysZst) -o $SysImg
    if ($LASTEXITCODE -ne 0) { $ErrorActionPreference = $prev; throw "Failed to decompress $SysZst" }
    & $Zstd -d -f (Join-Path $WorkDir $SextZst) -o $SextImg
    if ($LASTEXITCODE -ne 0) { $ErrorActionPreference = $prev; throw "Failed to decompress $SextZst" }
    & $Zstd -d -f (Join-Path $WorkDir $ProdZst) -o $ProdImg
    if ($LASTEXITCODE -ne 0) { $ErrorActionPreference = $prev; throw "Failed to decompress $ProdZst" }
    $ErrorActionPreference = $prev

    function Invoke-FastbootOptional {
        param([string]$Fastboot, [string[]]$FbArgs)
        Write-Host "> fastboot $($FbArgs -join ' ') (optional)" -ForegroundColor DarkGray
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & $Fastboot @FbArgs 2>&1 | Out-Null
        $ErrorActionPreference = $prev
    }

    Write-Host ""
    Write-Host "[5/6] Flashing $Device (slot A)..."
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("set_active", "a")
    Invoke-FastbootOptional -Fastboot $Fastboot -FbArgs @("snapshot-update", "cancel")
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("reboot", "fastboot")

    # Free any slot-B logical partitions in super (common after flashing stock to both slots)
    foreach ($p in @("product_b", "system_b", "system_ext_b", "vendor_b", "vendor_dlkm_b", "product_b-cow", "system_b-cow", "system_ext_b-cow", "vendor_b-cow", "vendor_dlkm_b-cow", "product_a-cow", "system_a-cow", "system_ext_a-cow", "vendor_a-cow", "vendor_dlkm_a-cow")) {
        Invoke-FastbootOptional -Fastboot $Fastboot -FbArgs @("delete-logical-partition", $p)
    }

    $SysSize = (Get-Item $SysImg).Length.ToString()
    $SextSize = (Get-Item $SextImg).Length.ToString()
    $ProdSize = (Get-Item $ProdImg).Length.ToString()

    # Shrink product_a first to free room in super before growing system_a / system_ext_a
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("resize-logical-partition", "product_a", $ProdSize)
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("resize-logical-partition", "system_a", $SysSize)
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("resize-logical-partition", "system_ext_a", $SextSize)

    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("-S", "16M", "flash", "system_a", $SysImg)
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("-S", "16M", "flash", "system_ext_a", $SextImg)
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("-S", "16M", "flash", "product_a", $ProdImg)

    Write-Host ""
    Write-Host "[6/6] Disabling AVB verification and formatting userdata (fastboot -w)..."
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("reboot", "bootloader")
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("--disable-verity", "--disable-verification", "flash", "vbmeta_a", $VbmetaPath)
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("-w")
    Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("set_active", "a")

    Write-Host ""
    Write-Host "========================================================" -ForegroundColor Green
    Write-Host "  DONE! Nothing OS 5.0 flashed to $Device (slot A)." -ForegroundColor Green
    Write-Host "  Log saved to: $LogFile" -ForegroundColor Green
    Write-Host "========================================================" -ForegroundColor Green

    $RebootResp = Read-Host "Reboot to System now? [y/N]"
    if ($RebootResp -match "^[yYsS]$") {
        Invoke-Fastboot -Fastboot $Fastboot -FbArgs @("reboot")
    } else {
        Write-Host "Device remains in fastbootd. Reboot with: fastboot reboot"
    }
}
catch {
    Write-Host ""
    Write-Host "ERROR: $_" -ForegroundColor Red
    exit 1
}
finally {
    if ($TranscriptStarted) {
        try { Stop-Transcript | Out-Null } catch {}
    }
}
