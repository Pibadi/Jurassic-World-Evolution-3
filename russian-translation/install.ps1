# Ставит собранный русский перевод (out\) в игру. Оригиналы лежат в backup\.
# -Restore возвращает оригинальные английские файлы.
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$game = 'C:\SteamLibrary\steamapps\common\Jurassic World Evolution 3\Win64\ovldata'

# Хеши последней установленной сборки храним у себя, не в папке игры.
function Mark($rel) { Join-Path (Join-Path $root 'state') ($rel + '.hash') }

if (Get-Process JWE3 -ErrorAction SilentlyContinue) { throw 'Игра запущена. Закройте её и повторите.' }

$src = if ($Restore) { Join-Path $root 'backup' } else { Join-Path $root 'out' }
$files = Get-ChildItem $src -Recurse -File -Filter Loc.ovl
if (-not $files) { throw "В $src нет файлов Loc.ovl. Сначала соберите перевод: scripts\build.py" }

foreach ($f in $files) {
    $rel = $f.FullName.Substring($src.Length + 1)
    $dst = Join-Path $game $rel
    $orig = Join-Path (Join-Path $root 'backup') $rel
    if (-not (Test-Path $dst)) { Write-Warning "Нет в игре: $rel"; continue }
    if (-not $Restore) {
        # Если файл в игре не совпадает ни с оригиналом, ни с прошлой нашей сборкой — игра обновилась.
        $cur = (Get-FileHash $dst).Hash
        $known = @((Get-FileHash $orig).Hash)
        if (Test-Path (Mark $rel)) { $known += (Get-Content (Mark $rel)) }
        if ($cur -notin $known) {
            Write-Warning "Игра обновила $rel. Нужно обновить backup и пересобрать перевод (см. README)."
            continue
        }
    }
    Copy-Item $f.FullName $dst -Force
    if ($Restore) { Remove-Item (Mark $rel) -ErrorAction SilentlyContinue }
    else {
        New-Item -ItemType Directory -Force (Split-Path (Mark $rel)) | Out-Null
        (Get-FileHash $dst).Hash | Set-Content (Mark $rel)
    }
    Write-Host "OK  $rel"
}
Write-Host ($(if ($Restore) { 'Оригинал восстановлен.' } else { 'Перевод установлен.' }))
