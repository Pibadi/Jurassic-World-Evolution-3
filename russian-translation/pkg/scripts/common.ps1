# Общие функции установщика русского перевода Jurassic World Evolution 3 (Windows PowerShell 5.1 и PowerShell 7).
$script:AppId = '2958130'
$script:ExeName = 'JWE3.exe'
$script:DataDir = 'Win64\ovldata'
$script:Title = 'Jurassic World Evolution 3 — русский перевод'
$docs = [Environment]::GetFolderPath('MyDocuments'); if (-not $docs) { $docs = $env:USERPROFILE }
$script:Home_ = Join-Path $docs 'JWE3-Russian'
$script:Pkg = Split-Path $PSScriptRoot
$script:Files = Join-Path $script:Pkg 'files'

function Write-Step([string]$t) { Write-Host ''; Write-Host $t -ForegroundColor Cyan }
function Write-Ok([string]$t) { Write-Host "  $t" }
function Read-Json([string]$path) { [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json }
function Get-Sha([string]$path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
function Set-Console { try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) } catch { } }

function Get-Manifest {
  $m = Join-Path $script:Files 'manifest.json'
  if (-not (Test-Path -LiteralPath $m)) { throw 'Архив распакован не полностью. Распакуйте его целиком и повторите.' }
  Read-Json $m
}

function Test-Game([string]$dir) {
  try { [bool]$dir -and (Test-Path -LiteralPath (Join-Path $dir $script:ExeName) -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $dir $script:DataDir) -PathType Container) } catch { $false }
}

function Assert-GameClosed {
  if (@(Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($script:ExeName)) -ErrorAction SilentlyContinue).Count) {
    throw 'Игра запущена. Закройте её и повторите.'
  }
}

# Игрок может указать что угодно рядом с игрой: сам JWE3.exe, папку внутри игры, папку Steam или библиотеку.
function Resolve-Game([string]$path) {
  if (-not $path) { return $null }
  try {
    $p = [IO.Path]::GetFullPath($path.Trim().Trim('"').Replace('/', '\'))
    if (Test-Path -LiteralPath $p -PathType Leaf) { $p = Split-Path $p }
    $up = $p; for ($i = 0; $i -lt 5 -and $up; $i++) { if (Test-Game $up) { return $up.TrimEnd('\') }; $up = Split-Path $up }
    foreach ($sub in 'Jurassic World Evolution 3', 'common\Jurassic World Evolution 3', 'steamapps\common\Jurassic World Evolution 3', 'Steam\steamapps\common\Jurassic World Evolution 3', 'SteamLibrary\steamapps\common\Jurassic World Evolution 3') {
      $q = Join-Path $p $sub; if (Test-Game $q) { return $q }
    }
  } catch { }
  $null
}

function Get-SteamGame([string]$steam) {
  $libs = @($steam)
  foreach ($vdf in 'steamapps\libraryfolders.vdf', 'config\libraryfolders.vdf') {
    $vdf = Join-Path $steam $vdf
    if (Test-Path -LiteralPath $vdf) { $libs += [regex]::Matches([IO.File]::ReadAllText($vdf), '"(?:path|\d+)"\s*"([^"]+[\\/][^"]*)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' } }
  }
  foreach ($l in $libs | Select-Object -Unique) {
    try {
      $dir = 'Jurassic World Evolution 3'; $acf = Join-Path $l "steamapps\appmanifest_$($script:AppId).acf"
      if (Test-Path -LiteralPath $acf) { $m = [regex]::Match([IO.File]::ReadAllText($acf), '"installdir"\s*"([^"]+)"'); if ($m.Success) { $dir = $m.Groups[1].Value } }
      $p = Join-Path $l "steamapps\common\$dir"; if (Test-Game $p) { return $p }
    } catch { }
  }
  $null
}

# Папка игры. По порядку: прошлый выбор, Steam из реестра и запущенный, обычные места на всех дисках.
function Find-Game {
  $note = Join-Path $script:Home_ 'game.txt'
  if (Test-Path -LiteralPath $note) { try { $p = [IO.File]::ReadAllText($note).Trim(); if (Test-Game $p) { return $p } } catch { } }
  $steam = @()
  foreach ($k in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'), @('HKLM:\SOFTWARE\Valve\Steam', 'InstallPath'))) {
    try { $steam += (Get-ItemProperty -LiteralPath $k[0] -Name $k[1] -ErrorAction Stop).($k[1]) } catch { }
  }
  try { $steam += Get-Process -Name steam -ErrorAction SilentlyContinue | Where-Object { $_.Path } | ForEach-Object { Split-Path $_.Path } } catch { }
  foreach ($s in $steam | Where-Object { $_ } | ForEach-Object { $_ -replace '/', '\' } | Select-Object -Unique) { $p = Get-SteamGame $s; if ($p) { return $p } }
  foreach ($d in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -in 'Fixed', 'Removable' -and $_.IsReady }) {
    $r = $d.RootDirectory.FullName
    foreach ($sub in 'SteamLibrary', 'Steam', 'Games\Steam', 'Games\SteamLibrary', 'Program Files (x86)\Steam', 'Program Files\Steam') {
      $s = Join-Path $r $sub; if (Test-Path -LiteralPath $s) { $p = Get-SteamGame $s; if ($p) { return $p } }
    }
  }
  $null
}
function Save-GamePath([string]$GamePath) { try { New-Item -ItemType Directory -Force -Path $script:Home_ | Out-Null; [IO.File]::WriteAllText((Join-Path $script:Home_ 'game.txt'), $GamePath) } catch { } }

# Состояние каждого файла перевода в игре: orig (английский той версии, под которую сделан перевод), ru (наш перевод),
# other (другая версия игры — Steam обновил файл), missing (нет файла: нет DLC).
# oldru — прошлая версия перевода, которую ставил этот установщик (её хеш записан в installed.json): её можно обновить.
function Get-Installed {
  $p = Join-Path $script:Home_ 'installed.json'; $h = @{}
  if (Test-Path -LiteralPath $p) { try { (Read-Json $p).PSObject.Properties | ForEach-Object { $h[$_.Name] = @($_.Value) } } catch { } }
  $h
}
function Add-Installed([string]$rel, [string]$hash) {
  $h = Get-Installed; if (-not $h.ContainsKey($rel)) { $h[$rel] = @() }
  if ($h[$rel] -notcontains $hash) { $h[$rel] += $hash }
  New-Item -ItemType Directory -Force -Path $script:Home_ | Out-Null
  [IO.File]::WriteAllText((Join-Path $script:Home_ 'installed.json'), (ConvertTo-Json $h -Depth 4), (New-Object Text.UTF8Encoding($false)))
}
function Get-State([string]$GamePath, $manifest) {
  $old = Get-Installed
  foreach ($f in $manifest.files) {
    $p = Join-Path $GamePath $f.rel
    $s = if (-not (Test-Path -LiteralPath $p)) { 'missing' } else {
      $h = Get-Sha $p
      if ($h -eq $f.ru) { 'ru' } elseif ($h -eq $f.orig) { 'orig' } elseif ($old.ContainsKey($f.rel) -and $old[$f.rel] -contains $h) { 'oldru' } else { 'other' }
    }
    [pscustomobject]@{ rel = $f.rel; state = $s; file = $f }
  }
}
function Get-Summary($states) {
  $s = @($states | Where-Object { $_.state -ne 'missing' })
  if (-not $s.Count) { return 'nogame' }
  if (@($s | Where-Object state -eq 'other').Count) { return 'other' }
  if (@($s | Where-Object state -eq 'oldru').Count) { return 'update' }
  if (@($s | Where-Object state -eq 'orig').Count -eq 0) { return 'installed' }
  if (@($s | Where-Object state -eq 'ru').Count) { return 'partial' }
  'clean'
}
