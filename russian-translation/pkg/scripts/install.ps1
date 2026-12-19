# Установка русского перевода Jurassic World Evolution 3.
# Заменяет английские файлы текста (Loc.ovl) переведёнными. Перед этим кладёт копию оригиналов в «Документы\JWE3-Russian\backup».
param([string]$GamePath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Console
$done = @()
try {
  Write-Step 'Проверки'
  $m = Get-Manifest
  if (-not $GamePath) { $GamePath = Find-Game } else { $GamePath = Resolve-Game $GamePath }
  if (-not $GamePath) { throw 'Игра не найдена. Укажите папку, где лежит JWE3.exe.' }
  $GamePath = [IO.Path]::GetFullPath($GamePath).TrimEnd('\'); Write-Ok $GamePath
  Assert-GameClosed
  foreach ($f in $m.files) { if (-not (Test-Path -LiteralPath (Join-Path $script:Files $f.rel))) { throw 'Архив распакован не полностью. Распакуйте его целиком и повторите.' } }
  $states = @(Get-State $GamePath $m)
  $other = @($states | Where-Object state -eq 'other')
  if ($other.Count) {
    throw ("Версия игры отличается от той, под которую сделан перевод (сборка Steam $($m.build)). Ничего не изменено. " +
      'Скорее всего, игра обновилась: нужна новая версия перевода. Файлы: ' + (($other | ForEach-Object rel) -join ', '))
  }
  $todo = @($states | Where-Object { $_.state -in 'orig', 'oldru' })
  $skip = @($states | Where-Object state -eq 'missing').Count
  if ($skip) { Write-Ok "Дополнений не установлено: $skip файл(ов) пропущено" }
  if (-not $todo.Count) { Write-Host ''; Write-Host 'Перевод уже установлен, менять нечего.' -ForegroundColor Green; Save-GamePath $GamePath; exit 0 }

  Write-Step 'Копия оригинальных файлов'
  $bak = Join-Path $script:Home_ 'backup'
  foreach ($s in $todo) {
    $src = Join-Path $GamePath $s.rel; $dst = Join-Path $bak $s.rel
    if ((Test-Path -LiteralPath $dst) -and (Get-Sha $dst) -eq $s.file.orig) { continue }
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Force
    if ((Get-Sha $dst) -ne $s.file.orig) { throw "Копия не совпала с оригиналом: $($s.rel)" }
  }
  Write-Ok $bak

  Write-Step 'Установка перевода'
  $i = 0
  foreach ($s in $todo) {
    $i++; Write-Host "Файл $i из $($todo.Count)…"
    $to = Join-Path $GamePath $s.rel; $stage = "$to.ru-tmp"
    Copy-Item -LiteralPath (Join-Path $script:Files $s.rel) -Destination $stage -Force
    if ((Get-Sha $stage) -ne $s.file.ru) { Remove-Item -LiteralPath $stage -Force; throw "Файл перевода повреждён: $($s.rel)" }
    Move-Item -LiteralPath $stage -Destination $to -Force; $done += $s; Add-Installed $s.rel $s.file.ru
  }
  Save-GamePath $GamePath
  Write-Host ''; Write-Host "Готово: переведено файлов $($todo.Count). Запускайте игру; язык в игре должен быть английским." -ForegroundColor Green
  exit 0
} catch {
  # Откат: возвращаем оригиналы тех файлов, что уже успели заменить.
  foreach ($s in $done) { try { Copy-Item -LiteralPath (Join-Path (Join-Path $script:Home_ 'backup') $s.rel) -Destination (Join-Path $GamePath $s.rel) -Force } catch { } }
  if ($done.Count) { Write-Host 'Заменённые файлы возвращены, игра как была.' }
  Write-Host ''; Write-Host ('Ошибка: ' + $_.Exception.Message) -ForegroundColor Red; exit 1
}
