# Builds a clean folder (and a .zip) with only the files the live website needs,
# ready to upload to Vercel by hand.
#
#   Run from the project folder:   powershell -ExecutionPolicy Bypass -File .\make-upload.ps1
#   Result:                        upload\woodhouse-grill\   and   upload\woodhouse-grill.zip

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$src  = Join-Path $root 'site'
$out  = Join-Path $root 'upload\woodhouse-grill'
$zip  = Join-Path $root 'upload\woodhouse-grill.zip'

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
if (Test-Path $zip) { Remove-Item $zip -Force }
New-Item -ItemType Directory -Force $out | Out-Null

function Copy-Part($rel, $filter = '*') {
  $from = Join-Path $src $rel
  $to   = Join-Path $out $rel
  New-Item -ItemType Directory -Force $to | Out-Null
  Copy-Item (Join-Path $from $filter) $to -Force
}

Copy-Item (Join-Path $src 'index.html') $out
Copy-Part 'css'
Copy-Part 'js'
Copy-Part 'assets\dishes3d'
Copy-Part 'assets\press'
Copy-Part 'assets\logo' '*.webp'      # the PNG/JPG logo files are source material only

# Vercel settings for when this folder itself is the site root
$vercel = @'
{
  "$schema": "https://openapi.vercel.sh/vercel.json",
  "cleanUrls": true,
  "headers": [
    {
      "source": "/assets/(.*)",
      "headers": [{ "key": "Cache-Control", "value": "public, max-age=604800, stale-while-revalidate=86400" }]
    },
    {
      "source": "/(css|js)/(.*)",
      "headers": [{ "key": "Cache-Control", "value": "public, max-age=3600, must-revalidate" }]
    }
  ]
}
'@
[IO.File]::WriteAllText((Join-Path $out 'vercel.json'), $vercel, (New-Object Text.UTF8Encoding $false))

Compress-Archive -Path (Join-Path $out '*') -DestinationPath $zip

$files = Get-ChildItem $out -Recurse -File
$kb = [math]::Round(($files | Measure-Object Length -Sum).Sum / 1KB)
Write-Host "Ready: $($files.Count) files, $kb KB"
Write-Host "  Folder: $out"
Write-Host "  Zip:    $zip"
