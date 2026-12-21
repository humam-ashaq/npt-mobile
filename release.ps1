param(
    [string]$Repo = "humam-ashaq/npt-mobile",
    [string]$Tag = "",
    [int]$MinSupportedBuild = 0,
    [string]$Changelog = "",
    [switch]$PreRelease,
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

$ProjectRoot = $PSScriptRoot
$PubspecPath = Join-Path $ProjectRoot "pubspec.yaml"
$KeyPropsPath = Join-Path $ProjectRoot "android\key.properties"
$WorkerDir = Join-Path $ProjectRoot "sync_worker"
$ReleasesDir = Join-Path $ProjectRoot "build\releases"
$D1Database = "npt-sync-db"

# 1. Validasi file & tool dasar
if (-not (Test-Path $PubspecPath)) {
    throw "pubspec.yaml tidak ditemukan di $ProjectRoot. Simpan release.ps1 di root repo npt-mobile."
}
if (-not (Test-Path $KeyPropsPath)) {
    throw "android\key.properties tidak ditemukan. Wajib ada untuk signing APK release."
}
if (-not (Test-Path $WorkerDir)) {
    throw "Folder sync_worker tidak ditemukan di $WorkerDir."
}
if (-not $SkipBuild -and -not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw "Perintah 'flutter' tidak ditemukan di PATH."
}
if (-not (Get-Command npx -ErrorAction SilentlyContinue)) {
    throw "Perintah 'npx' tidak ditemukan di PATH."
}

# 2. Baca version_name & build_number langsung dari pubspec.yaml
$pubspecContent = Get-Content $PubspecPath -Raw
if ($pubspecContent -notmatch "(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$") {
    throw "Format 'version:' di pubspec.yaml tidak sesuai (contoh: version: 3.5.1+9)."
}
$VersionName = $Matches[1]
$BuildNumber = [int]$Matches[2]

if ([string]::IsNullOrWhiteSpace($Tag)) {
    if ($PreRelease) {
        $Tag = "v$VersionName-b$BuildNumber"
    } else {
        $Tag = "v$VersionName"
    }
}
if ($Tag -match "[\s'""]") {
    throw "Tag '$Tag' tidak boleh mengandung spasi atau tanda kutip."
}

Write-Host ""
Write-Host "=== Rilis npt_mobile ===" -ForegroundColor Cyan
Write-Host "Versi   : v$VersionName (Build $BuildNumber)"
Write-Host "Tag     : $Tag"
Write-Host "Repo    : $Repo"
if ($PreRelease) {
    Write-Host "Label   : Pre-release" -ForegroundColor Yellow
}
Write-Host ""

$confirm = Read-Host "Lanjut rilis? Pastikan version di pubspec.yaml sudah dinaikkan [Y/n]"
if ($confirm -match "^[nN]") {
    Write-Host "Dibatalkan."
    exit 0
}

# 3. Input min_supported_build
if ($MinSupportedBuild -le 0) {
    while ($true) {
        $minInput = (Read-Host "min_supported_build (Enter = 1 / opsional; isi $BuildNumber untuk wajib update)").Trim()
        if ([string]::IsNullOrWhiteSpace($minInput)) {
            $MinSupportedBuild = 1
            break
        }
        $parsedMin = 0
        if ([int]::TryParse($minInput, [ref]$parsedMin) -and $parsedMin -ge 1 -and $parsedMin -le $BuildNumber) {
            $MinSupportedBuild = $parsedMin
            break
        }
        Write-Host "Masukkan angka antara 1 sampai $BuildNumber." -ForegroundColor Yellow
    }
}
if ($MinSupportedBuild -gt $BuildNumber) {
    throw "min_supported_build ($MinSupportedBuild) tidak boleh lebih besar dari build_number ($BuildNumber)."
}

# 4. Input changelog
if ([string]::IsNullOrWhiteSpace($Changelog)) {
    Write-Host "Ketik changelog (1 baris per poin; tekan Enter di baris kosong untuk selesai):"
    $lines = New-Object System.Collections.Generic.List[string]
    while ($true) {
        $line = Read-Host
        if ([string]::IsNullOrWhiteSpace($line)) {
            break
        }
        $lines.Add($line.Trim())
    }
    if ($lines.Count -eq 0) {
        $Changelog = "- Pembaruan dan perbaikan bug"
    } else {
        $Changelog = ($lines -join "`n")
    }
}

# 5. Build APK release
New-Item -ItemType Directory -Path $ReleasesDir -Force | Out-Null
$ApkFileName = "npt-mobile-v$VersionName-b$BuildNumber.apk"
$DestApk = Join-Path $ReleasesDir $ApkFileName

if (-not $SkipBuild) {
    $buildStart = Get-Date
    Write-Host ""
    Write-Host "Menjalankan flutter build apk --release ..." -ForegroundColor Cyan
    Push-Location $ProjectRoot
    try {
        & flutter build apk --release
        if ($LASTEXITCODE -ne 0) {
            throw "Build APK gagal (exit code $LASTEXITCODE)."
        }
    } finally {
        Pop-Location
    }

    $candidates = @(
        (Join-Path $ProjectRoot "build\app\outputs\apk\release\npt-mobile-v$VersionName-b$BuildNumber.apk"),
        (Join-Path $ProjectRoot "build\app\outputs\apk\release\npt-mobile-v$VersionName.apk"),
        (Join-Path $ProjectRoot "build\app\outputs\flutter-apk\app-release.apk")
    )

    $sourceApk = $null
    foreach ($candidate in $candidates) {
        if ((Test-Path $candidate) -and ((Get-Item $candidate).LastWriteTime -ge $buildStart.AddSeconds(-5))) {
            $sourceApk = $candidate
            break
        }
    }
    if (-not $sourceApk) {
        $latestReleaseApk = Get-ChildItem -Path (Join-Path $ProjectRoot "build\app\outputs\apk\release") -Filter "*.apk" -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -ge $buildStart.AddSeconds(-5) } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($latestReleaseApk) {
            $sourceApk = $latestReleaseApk.FullName
        }
    }
    if (-not $sourceApk) {
        throw "APK hasil build terbaru tidak ditemukan di build\app\outputs\."
    }

    Copy-Item -Path $sourceApk -Destination $DestApk -Force
} elseif (-not (Test-Path $DestApk)) {
    throw "File $DestApk tidak ditemukan untuk mode -SkipBuild."
}

# 6. Hitung ukuran & SHA-256 huruf kecil (anti kepotong)
$apkItem = Get-Item $DestApk
$FileSizeBytes = $apkItem.Length
$Sha256 = (Get-FileHash $apkItem.FullName -Algorithm SHA256).Hash.ToLower()
if ($Sha256.Length -ne 64 -or $Sha256 -notmatch "^[0-9a-f]{64}$") {
    throw "Hash SHA-256 tidak valid: $Sha256"
}

$StorageKey = "$Tag/$ApkFileName"
$DownloadUrl = "https://github.com/$Repo/releases/download/$Tag/$ApkFileName"

# 7. Simpan file SQL UTF-8 tanpa BOM & LF line ending
$changelogSql = $Changelog -replace "'", "''"
$sqlContent = "INSERT INTO app_releases (version_name, build_number, min_supported_build, storage_type, storage_key, download_url, sha256, file_size_bytes, changelog, is_active, created_at)`n" +
    "VALUES ('$VersionName', $BuildNumber, $MinSupportedBuild, 'github_public', '$StorageKey', '$DownloadUrl', '$Sha256', $FileSizeBytes, '$changelogSql', 1, strftime('%Y-%m-%dT%H:%M:%fZ','now'));`n"

$SqlFile = Join-Path $ReleasesDir "insert-b$BuildNumber.sql"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SqlFile, $sqlContent, $Utf8NoBom)

# 8. Buka Explorer & form GitHub Releases dengan field terisi otomatis
$releaseTitle = "v$VersionName (Build $BuildNumber)"
$releaseBody = $Changelog + "`n`n- Build number: " + [char]96 + $BuildNumber + [char]96 + "`n- SHA-256: " + [char]96 + $Sha256 + [char]96
$ghUrl = "https://github.com/$Repo/releases/new?tag=$([uri]::EscapeDataString($Tag))&title=$([uri]::EscapeDataString($releaseTitle))&body=$([uri]::EscapeDataString($releaseBody))"
if ($PreRelease) {
    $ghUrl = "$ghUrl&prerelease=1"
}

Write-Host ""
Write-Host "=== APK Siap Diunggah ===" -ForegroundColor Green
Write-Host "File   : $DestApk"
Write-Host "Ukuran : $FileSizeBytes bytes ($([math]::Round($FileSizeBytes / 1MB, 2)) MB)"
Write-Host "SHA256 : $Sha256"
Write-Host "URL    : $DownloadUrl"
Write-Host "SQL    : $SqlFile"
Write-Host ""

Start-Process explorer.exe -ArgumentList "/select,`"$DestApk`""
Start-Process $ghUrl

# 9. Tunggu Publish, cek URL publik, lalu daftarkan ke D1
while ($true) {
    $next = Read-Host "Seret APK ke tab GitHub -> klik Publish release -> lalu tekan Enter (atau ketik n untuk keluar)"
    if ($next -match "^[nN]") {
        Write-Host "SQL tersimpan di: $SqlFile"
        Write-Host "Setelah publish di GitHub, jalankan manual dari sync_worker:"
        Write-Host "npx wrangler d1 execute $D1Database --remote --file=`"$SqlFile`" --yes"
        exit 0
    }

    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        Write-Host "Memeriksa akses publik URL rilis ..." -ForegroundColor Cyan
        $httpCode = (& curl.exe -s -L -H "Range: bytes=0-0" -o NUL -w "%{http_code}" "$DownloadUrl").Trim()
        if ($httpCode -ne "200" -and $httpCode -ne "206") {
            Write-Host "URL mengembalikan HTTP $httpCode. Pastikan rilis sudah di-Publish (bukan Draft), nama file '$ApkFileName', dan repo publik." -ForegroundColor Yellow
            continue
        }
        Write-Host "OK: URL dapat diakses publik (HTTP $httpCode)." -ForegroundColor Green
    } else {
        Write-Host "Peringatan: curl.exe tidak ditemukan, melewati cek URL otomatis." -ForegroundColor Yellow
    }

    break
}

Write-Host ""
Write-Host "Mendaftarkan rilis ke D1 ($D1Database) ..." -ForegroundColor Cyan
Push-Location $WorkerDir
try {
    & npx wrangler d1 execute $D1Database --remote --file="$SqlFile" --yes
    if ($LASTEXITCODE -ne 0) {
        throw "INSERT ke D1 gagal. File SQL tersimpan di $SqlFile"
    }

    & npx wrangler d1 execute $D1Database --remote --command "SELECT version_name, build_number, min_supported_build, length(sha256) AS sha_len, is_active FROM app_releases WHERE build_number = $BuildNumber;"
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "Selesai! Rilis v$VersionName (Build $BuildNumber) sudah aktif di D1." -ForegroundColor Green