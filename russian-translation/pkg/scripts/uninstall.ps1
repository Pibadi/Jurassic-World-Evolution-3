# Удаление русского перевода Jurassic World Evolution 3: возвращает оригинальные английские файлы из копии.
param([string]$GamePath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
Set-Console
try {
  $m = Get-Manifest
  if (-not $GamePath) { $GamePath = Find-Game } else { $GamePath = Resolve-Game $GamePath }
  if (-not $GamePath) { throw 'Игра не найдена. Укажите папку, где лежит JWE3.exe.' }
  $GamePath = [IO.Path]::GetFullPath($GamePath).TrimEnd('\'); Assert-GameClosed
  $ru = @(Get-State $GamePath $m | Where-Object { $_.state -in 'ru', 'oldru' })
  if (-not $ru.Count) { Write-Host ''; Write-Host 'Перевода в игре нет, возвращать нечего.' -ForegroundColor Green; exit 0 }
  Write-Step 'Возврат оригинальных файлов'
  $bak = Join-Path $script:Home_ 'backup'; $lost = @()
  foreach ($s in $ru) {
    $src = Join-Path $bak $s.rel
    if (-not (Test-Path -LiteralPath $src) -or (Get-Sha $src) -ne $s.file.orig) { $lost += $s.rel; continue }
    Copy-Item -LiteralPath $src -Destination (Join-Path $GamePath $s.rel) -Force
  }
  if ($lost.Count) {
    throw ("Нет копии части оригиналов ($($lost.Count) файл(ов)). Верните их через Steam: правая кнопка по игре, «Свойства», «Установленные файлы», «Проверить целостность файлов».")
  }
  Write-Host ''; Write-Host 'Перевод удалён, игра снова на английском.' -ForegroundColor Green; exit 0
} catch { Write-Host ''; Write-Host ('Ошибка: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }
