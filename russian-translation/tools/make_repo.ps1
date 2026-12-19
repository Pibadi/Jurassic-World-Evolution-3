# Переносит в папку репозитория (..\jwe3-github\russian-translation) всё, что относится к переводу и публикуется:
# строки перевода, словарь, скрипты сборки, установщик. Оригинальные файлы игры (backup, data\en, out) не публикуются.
$ErrorActionPreference = 'Stop'
$src = Split-Path $PSScriptRoot
$dst = Join-Path (Split-Path $src) 'jwe3-github\russian-translation'
if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
New-Item -ItemType Directory -Force "$dst\scripts", "$dst\tools", "$dst\data" | Out-Null
Copy-Item "$src\glossary.md" $dst
Copy-Item "$src\install.ps1" $dst
Copy-Item "$src\pkg" "$dst\pkg" -Recurse
Copy-Item "$src\data\ru" "$dst\data\ru" -Recurse
foreach ($f in 'common', 'export', 'validate', 'build', 'make_batch', 'check_batches', 'terms', 'analyze') { Copy-Item "$src\scripts\$f.py" "$dst\scripts" }
foreach ($f in 'make_release.ps1', 'make_header.ps1', 'make_images.py', 'make_repo.ps1') { Copy-Item "$src\tools\$f" "$dst\tools" }
Copy-Item "$src\repo-README.md" "$dst\README.md"
"готово: $dst"
