$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$script:ticks = 0; $script:padIndex = 0; $script:connected = $false; $script:capture = $null; $script:mask = 0

# teclado na tela e abas, para usar com o controle
function Show-Keyboard($title, $text, [switch]$Secret) {
  $w = New-Object Windows.Window
  $w.Tag = 'grid'; $w.WindowStyle = 'None'; $w.SizeToContent = 'WidthAndHeight'; $w.Background = '#0B0B12'; $w.BorderBrush = '#00F0FF'; $w.BorderThickness = 2
  $w.Owner = $(if ($win.IsVisible) { $win }); $w.WindowStartupLocation = 'CenterScreen'; $w.Topmost = $true; $w.FontFamily = $win.FontFamily
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 20; $w.Content = $p
  $head = New-Object Windows.Controls.TextBlock; $head.Foreground = 'White'; $head.FontSize = 20; $head.Text = $title; [void]$p.Children.Add($head)
  $typedView = New-Object Windows.Controls.TextBlock; $typedView.Foreground = '#FCEE0A'; $typedView.FontSize = 30; $typedView.MinHeight = 40; [void]$p.Children.Add($typedView)
  $keys = New-Object Windows.Controls.Primitives.UniformGrid; $keys.Columns = 10; $keys.Width = 700; [void]$p.Children.Add($keys)
  $state = @{ text = "$text"; ok = $false }
  $draw = { $typedView.Text = if ($Secret) { '*' * $state.text.Length } else { $state.text } }
  foreach ($key in @([string[]][char[]]'1234567890QWERTYUIOPASDFGHJKL-ZXCVBNM_.!') + 'ESPAÇO', 'APAGAR', 'OK', 'SAIR') {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true; $x.Content = $key; $x.Margin = 3; $x.FontSize = 14
    $x.Add_Click({ param($s, $e)
      $k = $s.Content
      if ($k -eq 'OK') { $state.ok = $true; $w.Close() } elseif ($k -eq 'SAIR') { $w.Close() }
      elseif ($k -eq 'APAGAR') { if ($state.text) { $state.text = $state.text.Substring(0, $state.text.Length - 1) } }
      elseif ($state.text.Length -lt 24) { $state.text += $(if ($k -eq 'ESPAÇO') { ' ' } else { $k }) }
      & $draw
    }); [void]$keys.Children.Add($x)
  }
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$keys.Children[0].Focus() })
  & $draw
  $before = $script:dialog; $script:dialog = $w; [void]$w.ShowDialog(); $script:dialog = $before
  if ($state.ok) { $state.text }
}
function Set-Tabs($window, $panel) {
  $tabs = New-Object Windows.Controls.TabControl; $tabs.Background = 'Transparent'; $tabs.BorderThickness = 0
  $pages = [ordered]@{}
  foreach ($name in 'Tela', 'Jogos', 'Som e controle', 'Sistema') { $pages[$name] = New-Object Windows.Controls.StackPanel }
  $current = 'Sistema'
  foreach ($child in @($panel.Children)) {
    if ($child -is [Windows.Controls.TextBlock] -and $child.FontSize -eq 16) {
      $current = switch -Regex ($child.Text) { 'Formato|Tamanho|Apar|Resolu' { 'Tela'; break } 'Ao abrir|Biblioteca|Pastas|Chave' { 'Jogos'; break } 'Som|Volume|Controle' { 'Som e controle'; break } default { 'Sistema' } }
    }
    if ($child -is [Windows.Controls.Button] -and $child.Content -eq 'Salvar') { continue }
    $panel.Children.Remove($child)
    $target = if ($child.Content -match '^(Sons|Usar controle|Ouvir)' -or ($child -is [Windows.Controls.Slider]) -or $child.Text -match '^Volume') { 'Som e controle' } else { $current }
    [void]$pages[$target].Children.Add($child)
  }
  foreach ($name in $pages.Keys) {
    $item = New-Object Windows.Controls.TabItem; $head = New-Object Windows.Controls.TextBlock; $head.Text = $name; $head.Foreground = 'Black'; $head.Margin = '8,4'
    $item.Header = $head; $item.Content = $pages[$name]; [void]$tabs.Items.Add($item)
  }
  $panel.Children.Insert(0, $tabs); $script:tabs = $tabs
}

function Show-Toast($text) {
  $t = New-Object Windows.Window
  $t.WindowStyle = 'None'; $t.AllowsTransparency = $true; $t.Background = 'Transparent'; $t.Topmost = $true
  $t.ShowActivated = $false; $t.ShowInTaskbar = $false; $t.Width = 340; $t.Height = 80
  $area = Get-Area; $t.Left = $area.Right - 360; $t.Top = $area.Bottom - 100
  $b = New-Object Windows.Controls.Border; $b.Background = '#F2141B33'; $b.BorderBrush = '#00C8FF'; $b.BorderThickness = 1; $b.CornerRadius = 16; $b.Padding = 16
  $l = New-Object Windows.Controls.TextBlock; $l.Text = "🎮  $text"; $l.TextWrapping = 'Wrap'; $l.Foreground = 'White'; $l.FontSize = 17; $l.VerticalAlignment = 'Center'
  $b.Child = $l; $t.Content = $b; $t.Show()
  Start-Anim $b ([Windows.UIElement]::OpacityProperty) 0 1 250
  $end = New-Object Windows.Threading.DispatcherTimer; $end.Interval = [TimeSpan]::FromSeconds(3); $end.Tag = $t
  $end.Add_Tick({ param($s, $e) $s.Stop(); $s.Tag.Close() }); $end.Start()
}

$script:beat = Get-Date
$timer.Add_Tick({
  $gap = ((Get-Date) - $script:beat).TotalMilliseconds; $script:beat = Get-Date
  if ($gap -gt 700 -and $win.IsActive -and -not ($script:dialog -and $script:dialog.IsVisible)) { Write-Log "Travada de $([int]$gap) ms. Última ação: $script:action" }
  $vk = [Windows.Input.KeyInterop]::VirtualKeyFromKey([Windows.Input.Key]$cfg.kBack)
  if ($show.WaitOne(0) -or (([Win]::GetAsyncKeyState(0x11) -band 0x8000) -and ([Win]::GetAsyncKeyState(0x12) -band 0x8000) -and ([Win]::GetAsyncKeyState($vk) -band 0x8000))) { Show-Window }
  if (($script:ticks++ % 20) -eq 0 -and $win.IsVisible) {
    $on = @(Get-GameProcs).Count -gt 0
    $ui.Stop.Visibility = if ($on) { 'Visible' } else { 'Collapsed' }
    $ui.Stop.Content = "Fechar $($script:running)"
  }
  $ui.Clock.Text = Get-Date -Format 'HH:mm'
  $s = New-Object Pad+State; $found = $false
  if ($script:connected -and [Pad]::Get($script:padIndex, [ref]$s) -eq 0) { $found = $true }
  elseif ($script:connected -or ($script:ticks % 30) -eq 1) { foreach ($n in 0..3) { if ([Pad]::Get($n, [ref]$s) -eq 0) { $found = $true; $script:padIndex = $n; break } } }
  if ($found -ne $script:connected) {
    $script:connected = $found
    Show-Toast $(if ($found) { 'Controle conectado' } else { 'Controle desconectado' })
  }
  if (-not $found) { $script:prev = 0; return }
  $b = [int]$s.buttons
  if ($s.lx -lt -16000) { $b = $b -bor 4 }
  if ($s.lx -gt 16000) { $b = $b -bor 8 }
  if ($s.ly -gt 16000) { $b = $b -bor 1 }
  if ($s.ly -lt -16000) { $b = $b -bor 2 }
  $new = $b -band (-bnot $script:prev); $script:prev = $b
  if ($script:capture) {
    if ($script:capture -like 'p*') {
      if ($b) { $script:mask = $script:mask -bor $b } elseif ($script:mask) { Set-Bind $script:mask; $script:mask = 0 }
    }
    return
  }
  if (-not $cfg.controller) { return }
  if (($b -band $cfg.pBack) -eq $cfg.pBack -and ($new -band $cfg.pBack)) { Show-Window; return }
  $inMenu = $script:menu -and $script:menu.IsOpen
  $inDialog = $script:dialog -and $script:dialog.IsActive
  if ($inMenu -or $inDialog) {
    if ($inDialog -and ($new -band 768) -and $script:tabs) { $script:tabs.SelectedIndex = ($script:tabs.SelectedIndex + $(if ($new -band 512) { 1 } else { 3 })) % 4 }
    $keys = if ($inMenu -or $script:dialog.Tag -eq 'grid') { @{ 1='{UP}'; 2='{DOWN}'; 4='{LEFT}'; 8='{RIGHT}'; 4096=$(if ($inMenu) { '{ENTER}' } else { ' ' }); 8192='{ESC}' } } else { @{ 1='+{TAB}'; 2='{TAB}'; 4='{LEFT}'; 8='{RIGHT}'; 4096=' '; 8192='{ESC}' } }
    foreach ($bit in @($keys.Keys)) { if ($new -band $bit) { [System.Windows.Forms.SendKeys]::SendWait($keys[$bit]) } }
    return
  }
  if (-not $win.IsActive) { return }
  if ($new -band 64) { [void]$win.Dispatcher.BeginInvoke([Action]{ $typed = Show-Keyboard 'Buscar jogo' $ui.Search.Text; if ($null -ne $typed) { $win.FindName('SearchBox').Visibility = 'Visible'; $ui.Search.Text = $typed } }); return }
  if ($new -band 256) { Switch-Tab -1; return }
  if ($new -band 512) { Switch-Tab 1; return }
  if ($new -band $cfg.pMenu) { Show-GameMenu; return }
  if ($new -band $cfg.pQuick) { [void]$win.Dispatcher.BeginInvoke([Action]{ Show-Quick }); return }
  if (($new -band $cfg.pLeft) -and ($b -band $cfg.pLeft) -eq $cfg.pLeft) { Move-Sel -1 }
  if (($new -band $cfg.pRight) -and ($b -band $cfg.pRight) -eq $cfg.pRight) { Move-Sel 1 }
  if (($new -band $cfg.pPlay) -and ($b -band $cfg.pPlay) -eq $cfg.pPlay) { [void]$win.Dispatcher.BeginInvoke([Action]{ Start-Game }) }
  if (($new -band $cfg.pHide) -and ($b -band $cfg.pHide) -eq $cfg.pHide) { $win.Hide() }
})

$actions = [ordered]@{ kLeft='Teclado: anterior'; kRight='Teclado: próximo'; kPlay='Teclado: jogar'; kMenu='Teclado: opções do jogo'; kHide='Teclado: esconder ou fechar'; kBack='Teclado: voltar (Ctrl+Alt+)'
  kQuick='Teclado: menu rápido'; pQuick='Controle: menu rápido'; pMenu='Controle: opções do jogo'; pLeft='Controle: anterior'; pRight='Controle: próximo'; pPlay='Controle: jogar'; pHide='Controle: esconder'; pBack='Controle: voltar ao GDV' }
$padNames = @{ 1='↑'; 2='↓'; 4='←'; 8='→'; 16='Start'; 32='Back'; 64='L3'; 128='R3'; 256='LB'; 512='RB'; 4096='A'; 8192='B'; 16384='X'; 32768='Y' }

function Update-Binds {
  foreach ($btn in $script:bindButtons) {
    $key = $btn.Tag
    $value = if ($key -like 'p*') { ($padNames.Keys | Sort-Object | Where-Object { $cfg[$key] -band $_ } | ForEach-Object { $padNames[$_] }) -join ' + ' } else { $cfg[$key] }
    if ($script:capture -eq $key) { $value = 'pressione...' }
    $btn.Content = "$($actions[$key]):   $value"
  }
}

function Set-Bind($value) {
  $key = $script:capture
  foreach ($other in @($actions.Keys)) { if ($other -ne $key -and $other[0] -eq $key[0] -and $other -ne 'kBack' -and $key -ne 'kBack' -and $cfg[$other] -eq $value) { $cfg[$other] = $cfg[$key] } }
  $cfg[$key] = $value; $script:capture = $null
  $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
  Update-Binds
}

function Show-Binds {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.Title = 'Controles'; $w.Width = 440; $w.SizeToContent = 'Height'; $w.Owner = $win; $w.FontFamily = $win.FontFamily; $w.WindowStartupLocation = 'CenterOwner'; $w.Background = '#0B0B12'; $w.ResizeMode = 'NoResize'
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 20; $w.Content = $p
  $script:bindButtons = @()
  foreach ($key in $actions.Keys) {
    $btn = New-Object Windows.Controls.Button; $btn.Style = $win.FindResource([Windows.Controls.Button]); $btn.Tag = $key; $btn.Margin = '0,0,0,6'
    $btn.Add_Click({ param($s, $e) $script:capture = $s.Tag; $script:mask = 0; Update-Binds })
    [void]$p.Children.Add($btn); $script:bindButtons += $btn
  }
  $w.Add_PreviewKeyDown({ param($s, $e)
    if ($script:capture -like 'k*' -and "$($e.Key)" -ne 'System') { Set-Bind "$($e.Key)"; $e.Handled = $true }
  })
  Update-Binds
  [void]$w.ShowDialog()
  $script:capture = $null; Show-Games
}
$ui.Binds.Add_Click({ Show-Binds })

$timer.Start()
$info = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
$slow = New-Object Windows.Threading.DispatcherTimer
$slow.Interval = [TimeSpan]::FromSeconds(30)
$slow.Add_Tick({
  if ($script:runningGame -and @(Get-GameProcs).Count) { Set-Field $script:runningGame 'seconds' ([int]$script:runningGame.seconds + 30) }
  $text = "RAM $([int](100 - 100 * $info.AvailablePhysicalMemory / $info.TotalPhysicalMemory))%"
  $power = [System.Windows.Forms.SystemInformation]::PowerStatus
  if ($power.BatteryLifePercent -le 1 -and "$($power.BatteryChargeStatus)" -notmatch 'NoSystemBattery') { $text += "   Bateria $([int]($power.BatteryLifePercent * 100))%" }
  $ui.Sys.Text = $text
})
$slow.Start()
function Watch-Game {
  if (-not $script:runningGame) { return }
  if (@(Get-GameProcs).Count) { $script:seen = $true; $script:gone = 0; return }
  if (-not $script:seen) { if (((Get-Date) - $script:started).TotalMinutes -ge 4) { $script:runningGame = $null }; return }
  if (++$script:gone -lt 2) { return }
  $g = $script:runningGame; $script:runningGame = $null
  $script:hours = @{}; $script:vdf = $null  # rele as horas da Steam
  Show-Games
  $ui.Stop.Visibility = 'Collapsed'; Show-Window
  if ($script:byUser) { return }
  $crash = Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000, 1002; StartTime = $script:started } -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -and $_.Message.IndexOf($script:folder, [StringComparison]::OrdinalIgnoreCase) -ge 0 } | Select-Object -First 1
  if (-not $crash) { return }
  Write-Log "O jogo $($g.name) fechou com erro:`r`n$($crash.Message)"
  Show-Window
  if ([System.Windows.MessageBox]::Show("$($g.name) fechou sozinho ($($crash.TimeCreated.ToString('HH:mm'))).`n`n$($crash.Message)`n`nCopiar o relatório?", 'Relatório de erro', 'YesNo') -eq 'Yes') { Copy-Report }
}
$watch = New-Object Windows.Threading.DispatcherTimer
$watch.Interval = [TimeSpan]::FromSeconds(3)
$watch.Add_Tick({ Watch-Game })
$watch.Start()
$script:stamp = ''; $script:fullScan = [DateTime]::MinValue
function Get-StoreStamp {
  $places = @("$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests")
  if ($steamRoot) {
    $places += Join-Path $steamRoot 'steamapps'
    $places += Select-String -Path (Join-Path $steamRoot 'steamapps\libraryfolders.vdf') -Pattern '"path"\s+"(.+)"' -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.Matches[0].Groups[1].Value.Replace('\\','\') 'steamapps' }
  }
  ($places | ForEach-Object { (Get-Item -LiteralPath $_ -ErrorAction SilentlyContinue).LastWriteTimeUtc.Ticks }) -join ';'
}
$scan = New-Object Windows.Threading.DispatcherTimer
$scan.Interval = [TimeSpan]::FromSeconds(8)
$scan.Add_Tick({
  if (($script:dialog -and $script:dialog.IsVisible) -or ($script:menu -and $script:menu.IsOpen)) { return }
  $scan.Interval = [TimeSpan]::FromSeconds(10)
  if ($cfg.autoImport) { $stamp = Get-StoreStamp
    if (($stamp -ne $script:stamp -and ((Get-Date) - $script:fullScan).TotalSeconds -ge 20) -or ((Get-Date) - $script:fullScan).TotalMinutes -ge 10) {
      $script:stamp = $stamp; $script:fullScan = Get-Date
      try { Import-Stores -Silent } catch { Write-Log "Busca de jogos: $_" }
    } }
})
$scan.Start()
$win.AllowDrop = $true
$win.Add_Drop({ param($s, $e)
  foreach ($item in @($e.Data.GetData([Windows.DataFormats]::FileDrop))) {
    if ($item -match '\.(exe|lnk|url|bat)$') { $cfg.ignored = @(@($cfg.ignored) | Where-Object { $_ -ne $item }); Add-Found ([IO.Path]::GetFileNameWithoutExtension($item)) $item }
  }
  Save-Games; Sort-Games; Show-Games; Show-Tabs
})

function Show-Quick {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; $w.ResizeMode = 'NoResize'; $w.ShowInTaskbar = $false; $w.Owner = $win; $w.FontFamily = $win.FontFamily; $w.Background = '#0B0B12'
  $area = Get-Area; $w.Width = 320; $w.Height = $area.Height; $w.Left = $area.Right - 320; $w.Top = $area.Top
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 20; $w.Content = $p
  $title = New-Object Windows.Controls.TextBlock; $title.Text = 'Menu rápido'; $title.FontSize = 24; $title.Foreground = 'White'; $title.Margin = '0,0,0,16'; [void]$p.Children.Add($title)
  $items = @(
    @('Configurações', 'cfg', 0), @('Controles', 'binds', 0),
    @('Suspender', 'sleep', 0), @('Reiniciar o PC', 'r', 0), @('Desligar o PC', 's', 0), @('Voltar', 'back', 0))
  foreach ($item in $items) {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true
    $x.Content = $item[0]; $x.Tag = $item; $x.Margin = '0,0,0,8'
    $x.Add_Click({ param($s, $e)
      $action = $s.Tag[1]
      if ($action -eq 'vol') { [Win]::keybd_event($s.Tag[2], 0, 0, [UIntPtr]::Zero); [Win]::keybd_event($s.Tag[2], 0, 2, [UIntPtr]::Zero); return }
      if ($action -in 'r', 's' -and [System.Windows.MessageBox]::Show("$($s.Content)?", 'GDV', 'YesNo') -ne 'Yes') { return }
      $script:next = $action; $w.Close()
    })
    [void]$p.Children.Add($x)
  }
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$p.Children[1].Focus() })
  $script:next = ''; $script:dialog = $w; [void]$w.ShowDialog()
  switch ($script:next) {
    'cfg' { Show-Settings }
    'binds' { Show-Binds }
    'sleep' { [void][System.Windows.Forms.Application]::SetSuspendState('Suspend', $false, $false) }
    'r' { shutdown.exe /r /t 0 }
    's' { shutdown.exe /s /t 0 }
  }
}
$ui.Quick.Add_Click({ Show-Quick })
$ui.Update.Add_Click({ Test-Update -Manual })
foreach ($x in @('Todos','Favoritos') + @($platforms.Keys)) { [void]$ui.Filter.Items.Add($x) }
$ui.Filter.SelectedIndex = 0
$ui.Filter.Add_SelectionChanged({ Show-Games; Show-Tabs; Start-Entrance })
Show-Tabs; Start-Motion
$ui.Search.Add_TextChanged({ $ui.SearchHint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }; Show-Games })

$tray = New-Object System.Windows.Forms.NotifyIcon
$exe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$tray.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe); $tray.Text = 'GDV (Ctrl+Alt+B)'; $tray.Visible = $true
$tray.ContextMenu = New-Object System.Windows.Forms.ContextMenu
[void]$tray.ContextMenu.MenuItems.Add('Abrir', [EventHandler]{ Show-Window })
[void]$tray.ContextMenu.MenuItems.Add('Sair', [EventHandler]{ Exit-App })
$tray.Add_DoubleClick({ Show-Window })
$win.Add_Closed({ if ($sync) { $sync.stop = $true }; $tray.Dispose(); $show.Dispose(); [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() })

if ($cfg.pinStart -and -not (Test-Pin)) { $tray.Dispose(); return }
if ($firstRun) { Import-Steam; Save-Games }
Set-WindowMode
Sort-Games
Set-View
Show-Games
$big = Get-Icon ([pscustomobject]@{ path = $exe })
$win.Icon = $big; $ui.Brand.Source = $big
if ($cfg.splash) { Show-Splash }
$win.Show()
Update-Nick
$win.FindName('Nick').Add_MouseLeftButtonUp({ Set-Nick })
if (-not $cfg.nick) { Set-Nick }
$sync.repo = ($cfg.repo -replace '^https?://github\.com/', '' -replace '\.git/?$', '').Trim().Trim('/')
$background = [PowerShell]::Create(); [void]$background.AddScript($worker.ToString()).AddArgument($sync).AddArgument($dir); [void]$background.BeginInvoke()
Add-Queue
$script:applied = 0; $script:lastApply = Get-Date; $script:count = $games.Count
$refresh = New-Object Windows.Threading.DispatcherTimer
$refresh.Interval = [TimeSpan]::FromSeconds(3)
$refresh.Add_Tick({
  if ($games.Count -ne $script:count) { $script:count = $games.Count; Add-Queue }
  if ($sync.latest -and -not $script:notified -and $cfg.notify -and [version]($sync.latest -replace '^v', '') -gt [version]$version) {
    $script:notified = $sync.latest; $ui.Update.Visibility = 'Visible'; Show-Toast "Nova versão $($sync.latest) do GDV disponível"
  }
  if ($sync.changed -eq $script:applied -or -not $win.IsActive -or ($script:dialog -and $script:dialog.IsVisible) -or ($script:menu -and $script:menu.IsOpen)) { return }
  if ((((Get-Date) - $script:lastApply).TotalSeconds -lt 20 -and $sync.queue.Count) -or ((Get-Date) - $script:lastMove).TotalSeconds -lt 3) { return }
  $script:applied = $sync.changed
  $script:shown = @{}
  $script:meta = @{}; Set-Captions
  foreach ($k in @($script:art.Keys)) { if ($k -notlike 'icon *' -and -not ($script:art[$k] -and (Test-Path -LiteralPath $script:art[$k]))) { $script:art.Remove($k) } }
  foreach ($k in @($script:tiles.Keys)) { if ($script:tiles[$k].Background -isnot [Windows.Media.ImageBrush]) { $script:tiles.Remove($k) } }
  $script:lastApply = Get-Date; Show-Games
})
$refresh.Start()

Start-Entrance
Start-Anim $win.Content ([Windows.UIElement]::OpacityProperty) 0 1 600
[Windows.Threading.Dispatcher]::CurrentDispatcher.add_UnhandledException({ param($s, $e) Write-Log "Erro: $($e.Exception.Message) | $(($e.Exception.StackTrace -split "`n" | Select-Object -First 2) -join ' ')"; $e.Handled = $true })
if ($script:updating) { return }
[Windows.Threading.Dispatcher]::Run()
