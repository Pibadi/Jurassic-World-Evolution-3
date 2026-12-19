# Окно установки русского перевода Jurassic World Evolution 3.
# Само ищет игру, даёт указать папку вручную, ставит, обновляет и удаляет перевод. Работу делают install.ps1 и uninstall.ps1.
param([switch]$Remove, [string]$Shot)  # -Shot файл.png: отрисовать окно в картинку и закрыть (для проверки вида)
$ErrorActionPreference = 'Stop'
try {
  . (Join-Path $PSScriptRoot 'common.ps1')
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  [Windows.Forms.Application]::EnableVisualStyles()
  $amber = [Drawing.Color]::FromArgb(242, 178, 60); $dark = [Drawing.Color]::FromArgb(14, 22, 17); $panel = [Drawing.Color]::FromArgb(28, 42, 33)
  $light = [Drawing.Color]::FromArgb(226, 232, 220); $dim = [Drawing.Color]::FromArgb(150, 166, 150); $good = [Drawing.Color]::FromArgb(130, 210, 120); $bad = [Drawing.Color]::FromArgb(240, 120, 100)
  $ui = @{ game = $null; proc = $null; line = $null; err = $null; last = ''; fail = ''; job = ''; summary = '' }
  $m = $null; try { $m = Get-Manifest } catch { }

  $form = New-Object Windows.Forms.Form
  $form.Text = $script:Title; $form.ClientSize = New-Object Drawing.Size 720, 480; $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false
  $form.StartPosition = 'CenterScreen'; $form.BackColor = $dark; $form.ForeColor = $light; $form.Font = New-Object Drawing.Font 'Segoe UI', 10; $form.AllowDrop = $true; $form.AutoScaleMode = 'None'

  function Add-Label([int]$x, [int]$y, [int]$w, [int]$h, $color, [single]$size = 10, $on = $form, [string]$style = 'Regular') {
    $l = New-Object Windows.Forms.Label; $l.SetBounds($x, $y, $w, $h); $l.ForeColor = $color; $l.BackColor = [Drawing.Color]::Transparent
    $l.Font = New-Object Drawing.Font 'Segoe UI', $size, ([Drawing.FontStyle]$style); $on.Controls.Add($l); $l
  }
  function Add-Button([int]$x, [int]$y, [int]$w, [int]$h, [bool]$main, $do) {
    $b = New-Object Windows.Forms.Button; $b.SetBounds($x, $y, $w, $h); $b.FlatStyle = 'Flat'; $b.Cursor = 'Hand'; $b.FlatAppearance.BorderColor = $amber
    if ($main) { $b.BackColor = $amber; $b.ForeColor = $dark; $b.Font = New-Object Drawing.Font 'Segoe UI', 13, ([Drawing.FontStyle]::Bold) } else { $b.BackColor = $panel; $b.ForeColor = $light }
    $b.Add_Click($do); $form.Controls.Add($b); $b
  }

  $head = New-Object Windows.Forms.PictureBox; $head.SetBounds(0, 0, 720, 170); $head.SizeMode = 'StretchImage'; $head.BackColor = $panel; $form.Controls.Add($head)
  $pic = Join-Path $PSScriptRoot 'header.jpg'; if (Test-Path -LiteralPath $pic) { $head.Image = [Drawing.Image]::FromFile($pic) }
  $title = Add-Label 24 70 670 44 $amber 22 $head 'Bold'; $about = Add-Label 28 118 670 40 $light 10 $head
  $title.Text = 'Русский перевод'
  $about.Text = 'Jurassic World Evolution 3 · интерфейс, описания, субтитры и дополнения' + $(if ($m) { " · версия $($m.version)" } else { '' })

  $where = Add-Label 24 188 660 24 $dim; $where.Text = 'Папка игры'
  $box = New-Object Windows.Forms.TextBox; $box.SetBounds(28, 216, 530, 28); $box.BackColor = $panel; $box.ForeColor = $light; $box.BorderStyle = 'FixedSingle'; $box.Font = New-Object Drawing.Font 'Segoe UI', 11; $form.Controls.Add($box)
  $state = Add-Label 24 252 670 76 $dim
  $bar = New-Object Windows.Forms.ProgressBar; $bar.SetBounds(28, 352, 664, 14); $bar.Style = 'Marquee'; $bar.Visible = $false; $form.Controls.Add($bar)
  $note = Add-Label 24 400 672 72 $dim 9.5
  $note.Text = "Перед установкой копия оригинальных файлов сохраняется в «Документы\JWE3-Russian», удаление возвращает их обратно.`r`n" +
    "Язык в игре оставьте английским. После обновления игры в Steam перевод слетит: запустите установщик снова (или поставьте новую версию перевода, если игра изменилась)."

  function Show-State([string]$text, $color) { $state.Text = $text; $state.ForeColor = $color }
  function Update-View {
    $busy = $null -ne $ui.proc; $sum = $ui.summary
    $go.Text = $(switch ($sum) { '' { 'Указать игру…' } 'installed' { 'Переустановить' } 'partial' { 'Доустановить' } 'update' { 'Обновить перевод' } 'other' { 'Проверить файлы в Steam' } default { 'Установить перевод' } })
    $go.Visible = -not $busy -and $sum -ne 'installed'
    $drop.Visible = -not $busy -and $sum -in 'installed', 'partial', 'update'
    $pick.Enabled = -not $busy; $box.Enabled = -not $busy; $bar.Visible = $busy
    if ($busy -or $ui.job) { return }
    $play.Visible = $sum -eq 'installed'
    switch ($sum) {
      '' { Show-State "Игра не нашлась сама. Нажмите «Указать игру…» и выберите файл JWE3.exe.`r`nГде он: в Steam правой кнопкой по игре, «Управление», «Просмотреть локальные файлы»." $amber }
      'installed' { Show-State 'Игра найдена, перевод уже установлен. Можно запускать игру или удалить перевод.' $good }
      'update' { Show-State 'В игре стоит прошлая версия перевода. Нажмите «Обновить перевод».' $amber }
      'partial' { Show-State 'Перевод установлен не полностью (например, после покупки дополнения). Нажмите «Доустановить».' $amber }
      'other' { Show-State ("Файлы игры отличаются от той версии, под которую сделан перевод (сборка Steam $($m.build)).`r`n" +
          'Если игра обновилась — нужна новая версия перевода. Если файлы повреждены — проверьте их через Steam и запустите установщик снова.') $bad }
      default { Show-State 'Игра найдена. Осталось нажать «Установить перевод».' $good }
    }
  }
  function Set-Game([string]$path, [bool]$typed) {
    $ui.job = ''; $ui.game = Resolve-Game $path; $ui.summary = ''
    if ($ui.game) { if (-not $typed) { $box.Text = $ui.game }; if ($m) { $ui.summary = Get-Summary @(Get-State $ui.game $m) } else { $ui.summary = 'broken' } }
    Update-View
    if ($ui.summary -eq 'broken') { Show-State 'Архив распакован не полностью. Распакуйте его целиком и запустите Install.cmd снова.' $bad; $go.Visible = $false }
    elseif (-not $ui.game -and $path) { Show-State "В этой папке игры нет. Нужна та, где лежит файл JWE3.exe.`r`nВ Steam: правая кнопка по игре, «Управление», «Просмотреть локальные файлы»." $bad }
  }
  function Start-Job_([string]$file, [string]$job) {
    $ui.job = $job; $ui.fail = ''; $ui.last = ''; $play.Visible = $false
    $i = New-Object Diagnostics.ProcessStartInfo
    $i.FileName = Join-Path $PSHOME 'powershell.exe'; if (-not (Test-Path -LiteralPath $i.FileName)) { $i.FileName = 'powershell.exe' }
    $i.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -GamePath "{1}"' -f (Join-Path $PSScriptRoot $file), $ui.game
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
    $i.StandardOutputEncoding = New-Object Text.UTF8Encoding $false; $i.StandardErrorEncoding = New-Object Text.UTF8Encoding $false
    $ui.proc = [Diagnostics.Process]::Start($i); $ui.line = $ui.proc.StandardOutput.ReadLineAsync(); $ui.err = $ui.proc.StandardError.ReadToEndAsync()
    Show-State 'Подождите немного…' $light; Update-View; $clock.Start()
  }
  function Stop-Job_ {
    $clock.Stop(); $code = $ui.proc.ExitCode; $err = $ui.err.Result; $ui.proc.Dispose(); $ui.proc = $null; $job = $ui.job
    $ui.summary = Get-Summary @(Get-State $ui.game $m); Update-View
    if ($code -ne 0) { $why = $(if ($ui.fail) { $ui.fail } elseif ($err) { $err.Trim() } else { $ui.last }); Show-State ('Не получилось: ' + $why) $bad; return }
    if ($job -eq 'remove') { Show-State 'Перевод удалён, игра снова на английском. Копия оригиналов осталась в «Документы\JWE3-Russian».' $good; return }
    $play.Visible = $true
    Show-State "Готово! Перевод установлен. Запускайте игру — язык в её настройках оставьте английским." $good
  }

  $pick = Add-Button 570 214 122 32 $false {
    $d = New-Object Windows.Forms.OpenFileDialog; $d.Title = 'Укажите файл JWE3.exe'; $d.Filter = 'JWE3.exe|JWE3.exe|*.exe|*.exe'; $d.CheckFileExists = $true
    foreach ($s in $ui.game, $box.Text) { if ($s -and (Test-Path -LiteralPath $s -PathType Container -ErrorAction SilentlyContinue)) { $d.InitialDirectory = $s; break } }
    if ($d.ShowDialog($form) -eq 'OK') { Set-Game $d.FileName $false }
  }; $pick.Text = 'Выбрать…'
  $go = Add-Button 28 334 380 52 $true {
    if (-not $ui.game) { $pick.PerformClick() }
    elseif ($ui.summary -eq 'other') { Start-Process "steam://validate/$($script:AppId)" }
    else { Start-Job_ 'install.ps1' 'install' }
  }
  $drop = Add-Button 424 334 268 52 $false {
    if ([Windows.Forms.MessageBox]::Show($form, 'Удалить перевод и вернуть оригинальные английские файлы?', $script:Title, 'YesNo', 'Question') -eq 'Yes') { Start-Job_ 'uninstall.ps1' 'remove' }
  }; $drop.Text = 'Удалить перевод'
  $play = Add-Button 28 334 380 52 $true { Start-Process "steam://rungameid/$($script:AppId)"; $form.Close() }; $play.Text = 'Запустить игру'; $play.Visible = $false; $play.BringToFront()
  $clock = New-Object Windows.Forms.Timer; $clock.Interval = 60
  $clock.Add_Tick({
    while ($ui.line -and $ui.line.IsCompleted) {
      $s = $ui.line.Result; if ($null -eq $s) { $ui.line = $null; break }
      $s = $s.Trim(); if ($s) { $ui.last = $s; if ($s -match '^Ошибка: (.+)$') { $ui.fail = $Matches[1] } elseif (-not $ui.fail) { Show-State $s $light } }
      $ui.line = $ui.proc.StandardOutput.ReadLineAsync()
    }
    if (-not $ui.line -and $ui.proc.HasExited) { Stop-Job_ }
  })
  $box.Add_TextChanged({ if ($box.Focused) { Set-Game $box.Text $true } })
  $form.Add_DragEnter({ if ($_.Data.GetDataPresent([Windows.Forms.DataFormats]::FileDrop)) { $_.Effect = 'Copy' } })
  $form.Add_DragDrop({ if (-not $ui.proc) { Set-Game (@($_.Data.GetData([Windows.Forms.DataFormats]::FileDrop))[0]) $false } })
  $form.Add_FormClosing({ if ($ui.proc) { $_.Cancel = $true } })
  $form.Add_Shown({ $form.Activate(); Show-State 'Ищу игру…' $light; $form.Refresh(); Set-Game (Find-Game) $false; if ($Remove -and $drop.Visible) { $drop.Focus() } else { $go.Focus() }
    if ($Shot) { $form.Refresh(); $b = New-Object Drawing.Bitmap $form.Width, $form.Height; $form.DrawToBitmap($b, (New-Object Drawing.Rectangle 0, 0, $form.Width, $form.Height)); $b.Save($Shot); $form.Close() } })
  Update-View
  [Windows.Forms.Application]::Run($form)
} catch {
  # Окно не открылось: то же самое в консоли.
  $file = $(if ($Remove) { 'uninstall.ps1' } else { 'install.ps1' })
  Start-Process powershell.exe -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -NoExit -File "{0}"' -f (Join-Path $PSScriptRoot $file))
}
