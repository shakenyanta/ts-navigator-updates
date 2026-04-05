# ============================================================
# publish.ps1
# ts-navigator のビルド成果物を ts-navigator-updates へコピーし
# latest.json を生成してから GitHub Release を作成するスクリプト
#
# 使い方:
#   cd d:\source\repos\electron3\ts-navigator-updates
#   .\publish.ps1
# ============================================================

$ErrorActionPreference = "Stop"

# --- パス定義 ---
$srcRoot   = "..\ts-navigator"
$nsisDir   = "$srcRoot\src-tauri\target\release\bundle\nsis"
$updateDir = $PSScriptRoot   # ts-navigator-updates フォルダ

# --- バージョンを tauri.conf.json から取得 ---
$conf    = Get-Content "$srcRoot\src-tauri\tauri.conf.json" | ConvertFrom-Json
$version = $conf.version
$tag     = "v$version"

Write-Host "バージョン: $version / タグ: $tag"

# --- コピー対象ファイル名 ---
$zipName = "ts-navigator_${version}_x64-setup.nsis.zip"
$sigName = "${zipName}.sig"
$zipSrc  = "$nsisDir\$zipName"
$sigSrc  = "$nsisDir\$sigName"

# --- ファイル存在確認 ---
if (-not (Test-Path $zipSrc)) {
    Write-Error "ビルド成果物が見つかりません: $zipSrc`n先に 'npm run tauri build' を実行してください。"
}
if (-not (Test-Path $sigSrc)) {
    Write-Error "署名ファイルが見つかりません: $sigSrc`nTAURI_SIGNING_PRIVATE_KEY を設定してビルドしてください。"
}

# --- ts-navigator-updates へコピー ---
Copy-Item $zipSrc "$updateDir\$zipName" -Force
Copy-Item $sigSrc "$updateDir\$sigName" -Force
Write-Host "コピー完了: $zipName / $sigName"

# --- latest.json 生成 ---
$signature = (Get-Content "$updateDir\$sigName" -Raw).Trim()
$pubDate   = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
$assetUrl  = "https://github.com/shakenyanta/ts-navigator-updates/releases/download/${tag}/${zipName}"

$latestJson = [ordered]@{
    version  = $version
    notes    = "ts-navigator $tag リリース"
    pub_date = $pubDate
    platforms = [ordered]@{
        "windows-x86_64" = [ordered]@{
            signature = $signature
            url       = $assetUrl
        }
    }
} | ConvertTo-Json -Depth 5

$latestJson | Set-Content "$updateDir\latest.json" -Encoding UTF8
Write-Host "latest.json 生成完了"
Write-Host $latestJson

# --- git コミット & プッシュ ---
Set-Location $updateDir
git add $zipName $sigName latest.json
git commit -m "release: $tag"
git push origin main

Write-Host ""
Write-Host "=== 次のステップ ==="
Write-Host "GitHub で ts-navigator-updates リポジトリに Release を作成してください:"
Write-Host "  タグ  : $tag"
Write-Host "  Assets: $zipName / $sigName / latest.json"
Write-Host ""
Write-Host "gh CLI がインストール済みであれば、以下のコマンドでも作成できます:"
Write-Host "  gh release create $tag --repo shakenyanta/ts-navigator-updates --title 'ts-navigator $tag' $updateDir\$zipName $updateDir\latest.json"
