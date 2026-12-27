function Show-Settings {
  if (-not (Test-Pin)) { return }
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.Title = 'Configurações'; $w.Width = 460; $w.SizeToContent = 'Height'; $w.MaxHeight = (Get-Area).Height - 40; $w.Owner = $win; $w.FontFamily = $win.FontFamily; $w.WindowStartupLocation = 'CenterOwner'; $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } }); $w.Background = '#0B0B12'; $w.Foreground = 'White'; $w.FontSize = 14; $w.ResizeMode = 'NoResize'
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 20; $sv = New-Object Windows.Controls.ScrollViewer; $sv.VerticalScrollBarVisibility = 'Auto'; $sv.Content = $p; $w.Content = $sv
  function New-Title($t) { $l = New-Object Windows.Controls.TextBlock; $l.Text = $t; $l.FontSize = 16; $l.FontWeight = 'SemiBold'; $l.Margin = '0,14,0,6'; [void]$p.Children.Add($l) }
  function New-Check($t, $on) { $c = New-Object Windows.Controls.CheckBox; $c.Content = $t; $c.IsChecked = [bool]$on; $c.Margin = '0,4'; $c.Foreground = 'White'; [void]$p.Children.Add($c); $c }
  function New-Combo($items, $value) { $c = New-Object Windows.Controls.ComboBox; foreach ($x in $items) { [void]$c.Items.Add($x) }; $c.SelectedItem = $value; $c.Foreground = 'Black'; [void]$p.Children.Add($c); $c }
  New-Title 'Sistema'
  $boot = New-Check 'Iniciar junto com o Windows' (Get-ItemProperty $runKey -ErrorAction SilentlyContinue).GDV
  New-Title 'Formato'
  $layout = New-Combo @('Tela cheia','Janela','Barra inferior','Canto') $cfg.layout
  New-Title 'Tamanho da interface (%)'
  $zoomBox = New-Combo @(70,80,90,100,115,130,150) ([int]$cfg.scale)
  $det = New-Check 'Mostrar a tela do jogo antes de abrir' $cfg.details
  $intro = New-Check 'Animação ao abrir o jogo' $cfg.intro
  New-Title 'Segurança: novo PIN (vazio mantém o atual)'
  $pin = New-Object Windows.Controls.PasswordBox; [void]$p.Children.Add($pin)
  $pinStart = New-Check 'Pedir PIN ao abrir o GDV' $cfg.pinStart
  $noPin = New-Check 'Remover o PIN' $false
  $esc = New-Check 'Esc esconde a janela (desmarcado: fecha o app)' $cfg.escHides
  $pad = New-Check 'Usar controle' $cfg.controller
  New-Title 'Ao abrir um jogo'
  $launch = New-Combo @('Esconder','Minimizar','Manter aberta') $cfg.onLaunch
  $conf = New-Check 'Confirmar antes de fechar um jogo' $cfg.confirmClose
  New-Title 'Biblioteca'
  $imp = New-Check 'Adicionar jogos novos automaticamente' $cfg.autoImport
  $sort = New-Combo @('Nome','Jogados recentemente') $cfg.sort
  $snd = New-Check 'Sons do GDV ligados' $cfg.sounds
  New-Title 'Aparência e desempenho (tamanho dos blocos)'
  $size = New-Combo @('Pequeno','Médio','Grande') $cfg.size
  $anim = New-Check 'Animações' $cfg.anim
  $perf = New-Check 'Modo desempenho (sem imagem de fundo)' $cfg.performance
  function New-Slider($label, $value) {
    $l = New-Object Windows.Controls.TextBlock; $l.Margin = '0,10,0,2'; [void]$p.Children.Add($l)
    $c = New-Object Windows.Controls.Slider; $c.Minimum = 0; $c.Maximum = 100; $c.TickFrequency = 5; $c.IsSnapToTickEnabled = $true; $c.Value = $value; $c.Tag = @($l, $label)
    $l.Text = "$label $([int]$value)%"
    $c.Add_ValueChanged({ param($s, $e) $s.Tag[0].Text = "$($s.Tag[1]) $([int]$s.Value)%" })
    [void]$p.Children.Add($c); $c
  }
  $volStart = New-Slider 'Volume da abertura:' $cfg.volStart
  $volNav = New-Slider 'Volume da navegação:' $cfg.volNav
  $test = New-Object Windows.Controls.Button; $test.Style = $win.FindResource([Windows.Controls.Button]); $test.Focusable = $true; $test.Content = 'Ouvir abertura'; $test.Margin = '0,8,0,0'
  $test.Add_Click({ Play-Riff $volStart.Value }); [void]$p.Children.Add($test)
  New-Title 'Resolução do GDV (não muda a do monitor)'
  $res = New-Combo @('Automática','1024x576','1280x720','1366x768','1600x900','1920x1080','2560x1440') $cfg.res
  $vid = New-Check 'Prévia na tela principal (baixa os vídeos)' $cfg.video
  $splash = New-Check 'Abertura animada com guitarra' $cfg.splash
  $note = New-Check 'Avisar quando houver atualização' $cfg.notify
  New-Title 'Chave do SteamGridDB (capas automáticas)'
  $keyBox = New-Object Windows.Controls.PasswordBox; $keyBox.Password = $cfg.sgdbKey; [void]$p.Children.Add($keyBox)
  New-Title 'Pastas com jogos sem launcher'
  $list = New-Object Windows.Controls.TextBlock; $list.TextWrapping = 'Wrap'; $list.Text = (@($cfg.folders) -join [Environment]::NewLine); [void]$p.Children.Add($list)
  $addDir = New-Object Windows.Controls.Button; $addDir.Style = $win.FindResource([Windows.Controls.Button]); $addDir.Focusable = $true; $addDir.Content = 'Adicionar pasta de jogos'; $addDir.Margin = '0,6,0,0'
  $addDir.Add_Click({
    $pick = New-Object System.Windows.Forms.FolderBrowserDialog; $pick.Description = 'Escolha a pasta que contém uma subpasta para cada jogo'
    if ($pick.ShowDialog() -eq 'OK') {
      $cfg.folders = @(@($cfg.folders) + $pick.SelectedPath | Where-Object { $_ } | Select-Object -Unique)
      $list.Text = $cfg.folders -join [Environment]::NewLine; $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
      Import-Stores -Silent
    }
  }); [void]$p.Children.Add($addDir)
  New-Title 'Seu nome ou nick'
  $nickBox = New-Object Windows.Controls.TextBox; $nickBox.Text = $cfg.nick; $nickBox.MaxLength = 24; $nickBox.Padding = 4; $nickBox.Foreground = 'Black'; [void]$p.Children.Add($nickBox)
  New-Title 'Abrir na Steam'
  $links = New-Object Windows.Controls.WrapPanel; [void]$p.Children.Add($links)
  $pages = [ordered]@{ 'Configurações'='steam://settings'; 'Downloads'='steam://open/downloads'; 'Amigos'='steam://open/friends'; 'Loja'='steam://store'; 'Biblioteca'='steam://open/games' }
  foreach ($k in $pages.Keys) {
    $b = New-Object Windows.Controls.Button; $b.Style = $win.FindResource([Windows.Controls.Button]); $b.Content = $k; $b.Tag = $pages[$k]; $b.Margin = '0,0,6,6'; $b.Padding = '10,4'
    $b.Add_Click({ param($s, $e) Start-Process $s.Tag }); [void]$links.Children.Add($b)
  }
  New-Title "Atualizações e suporte (versão $version)"
  $hint = New-Object Windows.Controls.TextBlock; $hint.Text = 'Repositório no GitHub (usuario/nome)'; [void]$p.Children.Add($hint)
  $repoBox = New-Object Windows.Controls.TextBox; $repoBox.Text = $cfg.repo; $repoBox.Padding = 4; [void]$p.Children.Add($repoBox)
  foreach ($item in @(@('Verificar atualizações', { $cfg.repo = $repoBox.Text; $cfg.nick = $nickBox.Text.Trim(); $w.Close(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8; Test-Update -Manual }), @('Copiar relatório de erros', { Copy-Report }))) {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true; $x.Content = $item[0]; $x.Margin = '0,8,0,0'; $x.Add_Click($item[1]); [void]$p.Children.Add($x)
  }
  $ok = New-Object Windows.Controls.Button; $ok.Style = $win.FindResource([Windows.Controls.Button]); $ok.Content = 'Salvar'; $ok.Margin = '0,16,0,0'; $ok.Padding = '0,8'; $ok.IsDefault = $true; $ok.Focusable = $true
  $ok.Add_Click({ $w.DialogResult = $true }); [void]$p.Children.Add($ok)
  Set-Tabs $w $p
  $script:dialog = $w
  if (-not $w.ShowDialog()) { return }
  $cfg.layout = $layout.SelectedItem; $cfg.scale = $zoomBox.SelectedItem; $cfg.details = $det.IsChecked; $cfg.intro = $intro.IsChecked; $cfg.pinStart = $pinStart.IsChecked
  if ($noPin.IsChecked) { $cfg.pinHash = '' } elseif ($pin.Password) { $cfg.pinHash = Get-Hash $pin.Password }
  $cfg.escHides = $esc.IsChecked; $cfg.controller = $pad.IsChecked
  $cfg.onLaunch = $launch.SelectedItem; $cfg.confirmClose = $conf.IsChecked; $cfg.autoImport = $imp.IsChecked; $cfg.sort = $sort.SelectedItem; $cfg.repo = $repoBox.Text; $cfg.sounds = $snd.IsChecked; $cfg.sgdbKey = $keyBox.Password; $cfg.size = $size.SelectedItem; $cfg.anim = $anim.IsChecked; $cfg.performance = $perf.IsChecked; $cfg.notify = $note.IsChecked; $cfg.splash = $splash.IsChecked; $cfg.video = $vid.IsChecked; $cfg.volStart = [int]$volStart.Value; $cfg.volNav = [int]$volNav.Value; $cfg.res = $res.SelectedItem
  $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
  if ($boot.IsChecked) { Set-ItemProperty $runKey GDV ('"' + [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName + '"') }
  else { Remove-ItemProperty $runKey GDV -ErrorAction SilentlyContinue }
  Update-Nick; Set-WindowMode; Sort-Games; Show-Games; Show-Tabs; Start-Motion
}

