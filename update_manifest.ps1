# ==============================================================================
# manifest.js 自動生成スクリプト
# フォルダ内の画像・PDF・スピーチ原稿をスキャンし、manifest.js を書き出します。
# 新しい画像やPDFを追加した後に実行してください（update_manifest.bat から実行可能）。
# ==============================================================================

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$extOrder = @('.webp', '.png', '.jpg', '.jpeg')

function Pick-ByExtOrder {
    param([hashtable]$Map)
    foreach ($ext in $extOrder) {
        if ($Map.ContainsKey($ext)) {
            return $Map[$ext]
        }
    }
    return ""
}

# 1. kyounoohanasi/ のスキャン (MMDD.ext / MMDDsmall.ext)
$kyouMap = @{}
$kyouDir = Join-Path $root "kyounoohanasi"
if (Test-Path $kyouDir) {
    Get-ChildItem -Path $kyouDir -File | ForEach-Object {
        $ext = $_.Extension.ToLowerInvariant()
        if ($extOrder -contains $ext) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
            if ($base -match '^(\d{4})(small)?$') {
                $id = $Matches[1]
                $isSmall = [bool]$Matches[2]
                if (-not $kyouMap.ContainsKey($id)) {
                    $kyouMap[$id] = @{ largeExts = @{}; smallExts = @{} }
                }
                $relPath = "kyounoohanasi/$($_.Name)"
                if ($isSmall) {
                    $kyouMap[$id].smallExts[$ext] = $relPath
                } else {
                    $kyouMap[$id].largeExts[$ext] = $relPath
                }
            }
        }
    }
}

$kyouOut = [ordered]@{}
foreach ($id in ($kyouMap.Keys | Sort-Object)) {
    $large = Pick-ByExtOrder -Map $kyouMap[$id].largeExts
    $small = Pick-ByExtOrder -Map $kyouMap[$id].smallExts
    if ($large -or $small) {
        $kyouOut[$id] = [ordered]@{
            large = $large
            small = $small
        }
    }
}

# 2. yume/ のスキャン (yume{N}.ext / yume{N}small.ext)
$yumeMap = @{}
$yumeDir = Join-Path $root "yume"
if (Test-Path $yumeDir) {
    Get-ChildItem -Path $yumeDir -File | ForEach-Object {
        $ext = $_.Extension.ToLowerInvariant()
        if ($extOrder -contains $ext) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
            if ($base -match '^yume(\d+)(small)?$') {
                $num = [int]$Matches[1]
                $isSmall = [bool]$Matches[2]
                if (-not $yumeMap.ContainsKey($num)) {
                    $yumeMap[$num] = @{ largeExts = @{}; smallExts = @{} }
                }
                $relPath = "yume/$($_.Name)"
                if ($isSmall) {
                    $yumeMap[$num].smallExts[$ext] = $relPath
                } else {
                    $yumeMap[$num].largeExts[$ext] = $relPath
                }
            }
        }
    }
}

$yumeOut = [ordered]@{}
foreach ($num in ($yumeMap.Keys | Sort-Object)) {
    $large = Pick-ByExtOrder -Map $yumeMap[$num].largeExts
    $small = Pick-ByExtOrder -Map $yumeMap[$num].smallExts
    if ($large) {
        $yumeOut["$num"] = [ordered]@{
            large = $large
            small = $small
        }
    }
}

# 3. yumespeech/ および yume/ のスキャン (yume{N}.txt / .text、空ファイルは除外、yumespeech優先)
$speechMap = @{}
$speechExtOrder = @('.txt', '.text')
foreach ($dirName in @('yumespeech', 'yume')) {
    $speechDir = Join-Path $root $dirName
    if (Test-Path $speechDir) {
        Get-ChildItem -Path $speechDir -File | ForEach-Object {
            $ext = $_.Extension.ToLowerInvariant()
            if ($speechExtOrder -contains $ext) {
                $base = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
                if ($base -match '^(yume\d+)$') {
                    $id = $Matches[1]
                    if ($_.Length -gt 0) {
                        $content = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8).Trim()
                        if ($content.Length -gt 0) {
                            if (-not $speechMap.ContainsKey($id)) {
                                $speechMap[$id] = @{}
                            }
                            if (-not $speechMap[$id].ContainsKey($ext)) {
                                $speechMap[$id][$ext] = $content
                            }
                        }
                    }
                }
            }
        }
    }
}

$speechOut = [ordered]@{}
foreach ($id in ($speechMap.Keys | Sort-Object { [int]($_ -replace '\D', '') })) {
    foreach ($ext in $speechExtOrder) {
        if ($speechMap[$id].ContainsKey($ext)) {
            $speechOut[$id] = $speechMap[$id][$ext]
            break
        }
    }
}

# 4. TEXT/ のスキャン (TEXT{N}.pdf) と サムネイルスキャン
$thumbMap = @{}
$thumbDir = Join-Path $root "all_pdf_resized_pngs_20pct"
if (Test-Path $thumbDir) {
    Get-ChildItem -Path $thumbDir -File | ForEach-Object {
        $ext = $_.Extension.ToLowerInvariant()
        if ($extOrder -contains $ext) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
            if ($base -match '^(.+?)_page_001$') {
                $key = $Matches[1]
                if (-not $thumbMap.ContainsKey($key)) {
                    $thumbMap[$key] = @{}
                }
                $thumbMap[$key][$ext] = "all_pdf_resized_pngs_20pct/$($_.Name)"
            }
        }
    }
}

$thumbOut = [ordered]@{}
foreach ($key in ($thumbMap.Keys | Sort-Object)) {
    $picked = Pick-ByExtOrder -Map $thumbMap[$key]
    if ($picked) {
        $thumbOut[$key] = $picked
    }
}

$pdfOut = [ordered]@{}
$textDir = Join-Path $root "TEXT"
if (Test-Path $textDir) {
    $pdfItems = @()
    Get-ChildItem -Path $textDir -Filter "*.pdf" -File | ForEach-Object {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
        if ($base -match '^TEXT(\d+)$') {
            $pdfItems += [PSCustomObject]@{
                vol = [int]$Matches[1]
                id = $base
                path = "TEXT/$($_.Name)"
            }
        }
    }
    foreach ($item in ($pdfItems | Sort-Object vol)) {
        $pdfOut[$item.id] = [ordered]@{
            vol = $item.vol
            pdfPath = $item.path
            imgPath = if ($thumbOut.Contains($item.id)) { $thumbOut[$item.id] } else { "" }
        }
    }
}

$manifest = [ordered]@{
    generatedAt = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
    kyounoohanasi = $kyouOut
    yume = $yumeOut
    yumespeech = $speechOut
    textPdfs = $pdfOut
}

$json = $manifest | ConvertTo-Json -Depth 6 -Compress
$jsContent = "// Auto-generated by update_manifest.ps1 - Do not edit manually`nwindow.SITE_MANIFEST = $json;`n"

$outPath = Join-Path $root "manifest.js"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, $jsContent, $utf8NoBom)

Write-Host "manifest.js を生成しました:" -ForegroundColor Green
Write-Host "  kyounoohanasi: $($kyouOut.Count) 日分"
Write-Host "  yume:          $($yumeOut.Count) 話分"
Write-Host "  yumespeech:    $($speechOut.Count) 件"
Write-Host "  textPdfs:      $($pdfOut.Count) 件"
Write-Host ""
Write-Host "完了しました！ git add . -> git commit -> git push でGitHubに反映できます。" -ForegroundColor Cyan
