# Собирает архив перевода с установщиком: release\JWE3-RU-<версия>\ и .zip рядом.
# Берёт собранные файлы из out\, контрольные суммы оригиналов из backup\, сборку Steam из appmanifest.
param([Parameter(Mandatory)][string]$Version, [string]$Library = 'C:\SteamLibrary')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$name = "JWE3-RU-$Version"; $dst = Join-Path $root "release\$name"
if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
New-Item -ItemType Directory -Force "$dst\scripts", "$dst\files" | Out-Null
Copy-Item "$root\pkg\Install.cmd", "$root\pkg\Uninstall.cmd", "$root\pkg\README.txt" $dst
Copy-Item "$root\pkg\scripts\*" "$dst\scripts"
$acf = Get-Content (Join-Path $Library 'steamapps\appmanifest_2958130.acf') -Raw
$build = [regex]::Match($acf, '"buildid"\s*"(\d+)"').Groups[1].Value
$files = @()
foreach ($f in Get-ChildItem "$root\out" -Recurse -File -Filter Loc.ovl) {
  $rel = $f.FullName.Substring("$root\out".Length + 1)
  $orig = Join-Path "$root\backup" $rel
  if (-not (Test-Path $orig)) { throw "нет оригинала для $rel" }
  $to = Join-Path "$dst\files" "Win64\ovldata\$rel"; New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
  Copy-Item $f.FullName $to
  $files += [ordered]@{ rel = "Win64\ovldata\$rel"; orig = (Get-FileHash $orig).Hash; ru = (Get-FileHash $f.FullName).Hash }
}
$man = [ordered]@{ version = $Version; build = $build; files = $files }
[IO.File]::WriteAllText("$dst\files\manifest.json", (ConvertTo-Json $man -Depth 5), (New-Object Text.UTF8Encoding $false))
$zip = "$dst.zip"; if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path $dst -DestinationPath $zip
"${name}: файлов перевода $($files.Count), сборка Steam $build"
"$zip ($([math]::Round((Get-Item $zip).Length / 1MB, 1)) МБ)"
