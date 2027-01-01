function Invoke-Launch {
  if (-not $games.Count) { return }
  $g = $games[$script:i]; $p = $g.path
  try {
    $opt = @{ FilePath = $p; ErrorAction = 'Stop' }
    if ($p -like '*.exe') { $opt.WorkingDirectory = Split-Path $p }
    if ($g.args) {
      if ($p -match '^steam://rungameid/(\d+)') { $opt.FilePath = "steam://run/$($Matches[1])//$([Uri]::EscapeDataString($g.args))/" }
      elseif ($p -match '\.(exe|lnk|bat)$') { $opt.ArgumentList = $g.args }
    }
    Start-Process @opt
    Set-Field $g 'last' (Get-Date -Format 's')
    $script:runningGame = $g; $script:started = Get-Date; $script:seen = $false; $script:gone = 0; $script:byUser = $false; $script:folder = Get-GameFolder $g; $script:running = $g.name
    if ($cfg.onLaunch -eq 'Esconder') { $win.Hide() } elseif ($cfg.onLaunch -eq 'Minimizar') { $win.WindowState = 'Minimized' }
  } catch { Write-Log "Abrir $($g.name): $_"; [System.Windows.MessageBox]::Show("Não foi possível abrir:`n$p`n`n$_") | Out-Null }
}

function Stop-Game {
  if ($cfg.confirmClose -and [System.Windows.MessageBox]::Show("Fechar $($script:running)? O progresso não salvo pode ser perdido.", 'Fechar jogo', 'YesNo') -ne 'Yes') { return }
  $script:byUser = $true
  $procs = @(Get-GameProcs)
  foreach ($x in $procs) { [void]$x.CloseMainWindow() }
  Start-Sleep -Seconds 3
  foreach ($x in $procs) { if (-not $x.HasExited) { Stop-Process -Id $x.Id -Force -ErrorAction SilentlyContinue } }
  $ui.Stop.Visibility = 'Collapsed'
}

function New-Overlay($g) {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; Set-OnScreen $w; $w.ShowInTaskbar = $false; $w.Owner = $win; $w.FontFamily = $win.FontFamily; $w.Background = $win.Background
  $grid = New-Object Windows.Controls.Grid; $w.Content = $grid
  $bg = New-Object Windows.Controls.Image; $bg.Source = $ui.Bg.Source; $bg.Stretch = 'UniformToFill'; $bg.Opacity = 0.45; [void]$grid.Children.Add($bg)
  $p = New-Object Windows.Controls.StackPanel; $p.VerticalAlignment = 'Center'; $p.HorizontalAlignment = 'Center'; [void]$grid.Children.Add($p)
  $logo = Get-Img (Find-Art $g 'logo') 800
  if ($logo) { $t = New-Object Windows.Controls.Image; $t.Source = $logo; $t.MaxWidth = 620; $t.MaxHeight = 280 }
  else { $t = New-Object Windows.Controls.TextBlock; $t.Text = $g.name; $t.FontSize = 56; $t.Foreground = 'White'; $t.HorizontalAlignment = 'Center' }
  [void]$p.Children.Add($t)
  @{ window = $w; panel = $p; title = $t }
}
function New-Image($source, $width, $height) {
  $i = New-Object Windows.Controls.Image; $i.Source = $source; $i.Stretch = 'Uniform'; $i.Width = $width; $i.Height = $height; $i
}
function Show-Details($g) {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; Set-OnScreen $w; $w.ShowInTaskbar = $false; $w.Owner = $win; $w.Background = $win.Background; $w.FontFamily = $win.FontFamily; $w.Foreground = 'White'
  $box = New-Object Windows.Controls.Viewbox; $w.Content = $box
  $canvas = New-Object Windows.Controls.Grid; $canvas.Width = 1920; $canvas.Height = 1080; $box.Child = $canvas
  $bg = New-Image $ui.Bg.Source 1920 1080; $bg.Stretch = 'UniformToFill'; $bg.Opacity = 0.25; [void]$canvas.Children.Add($bg)
  $main = New-Object Windows.Controls.StackPanel; $main.Orientation = 'Horizontal'; $main.HorizontalAlignment = 'Center'; $main.VerticalAlignment = 'Center'; [void]$canvas.Children.Add($main)
  $left = New-Object Windows.Controls.StackPanel; [void]$main.Children.Add($left)
  $logo = Get-Img (Find-Art $g 'logo') 800
  if ($logo) { $head = New-Image $logo 600 180 } else { $head = New-Object Windows.Controls.TextBlock; $head.Text = $g.name; $head.FontSize = 56; $head.Height = 180 }
  $head.HorizontalAlignment = 'Left'; [void]$left.Children.Add($head)
  $frame = New-Object Windows.Controls.Border; $frame.Width = 1220; $frame.Height = 686; $frame.Background = 'Black'; $frame.BorderBrush = '#00F0FF'; $frame.BorderThickness = 2; $frame.Margin = '0,20,0,0'; [void]$left.Children.Add($frame)
  $video = $null
  $file = $null
  if ($file) {
    $video = New-Object Windows.Controls.MediaElement; $video.LoadedBehavior = 'Manual'; $video.Stretch = 'Uniform'
    $video.Source = [Uri]$file; $video.Volume = $cfg.videoVol / 100; $video.IsMuted = $cfg.videoMuted -or -not $cfg.sounds; $frame.Child = $video
  } else { $frame.Child = New-Image (Get-Img (Find-Art $g 'hero') 1600) 1216 682 }
  $right = New-Object Windows.Controls.StackPanel; $right.Width = 440; $right.Margin = '50,0,0,0'; $right.VerticalAlignment = 'Center'; [void]$main.Children.Add($right)
  $cover = Get-Img (Find-Art $g 'cover') 600
  if (-not $cover) { $cover = Get-Icon $g }
  [void]$right.Children.Add((New-Image $cover 360 500))
  $detailText = New-Object Windows.Controls.TextBlock; $detailText.FontSize = 24; $detailText.Margin = '0,20'; $detailText.TextAlignment = 'Center'
  $last = if ($g.last) { ([datetime]$g.last).ToString('dd/MM/yyyy HH:mm') } else { 'nunca pelo GDV' }
  $detailText.Text = "$($g.name)`n$(Get-Platform $g)`nTempo jogado: $([Math]::Floor($g.seconds / 3600)) h $([Math]::Floor($g.seconds % 3600 / 60)) min`nÚltima vez: $last"
  $detailText.TextWrapping = 'Wrap'; [void]$right.Children.Add($detailText)
  $row = New-Object Windows.Controls.WrapPanel; $row.HorizontalAlignment = 'Center'; [void]$right.Children.Add($row)
  $labels = @('Jogar'); if ($video) { $labels += 'Pausar', 'Som' }; $labels += 'Opções', 'Voltar'
  $script:detailPaused = $false
  foreach ($label in $labels) {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true; $x.Content = $label; $x.FontSize = 22; $x.Margin = 6; $x.MinWidth = 130
    if ($label -eq 'Jogar') { $x.MinWidth = 390; $x.Background = '#FCEE0A'; $x.Foreground = 'Black' }
    $x.Add_Click({ param($s, $e)
      if ($s.Content -in 'Pausar', 'Continuar') { $script:detailPaused = -not $script:detailPaused; if ($script:detailPaused) { $video.Pause(); $s.Content = 'Continuar' } else { $video.Play(); $s.Content = 'Pausar' } }
      elseif ($s.Content -eq 'Som') { $video.IsMuted = -not $video.IsMuted }
      else { $script:choice = $s.Content; $w.Close() }
    }); [void]$row.Children.Add($x)
  }
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$row.Children[0].Focus(); if ($video) { $video.Play() } })
  if ($cfg.anim) { Start-Anim $canvas ([Windows.UIElement]::OpacityProperty) 0 1 300 }
  $script:choice = ''; $script:dialog = $w; [void]$w.ShowDialog()
  if ($video) { $video.Stop(); $video.Source = $null }
  $script:choice
}
$script:web = $false
try {
  Add-Type -AssemblyName WindowsFormsIntegration
  Add-Type -Path "$appDir\Microsoft.Web.WebView2.Core.dll"
  Add-Type -Path "$appDir\Microsoft.Web.WebView2.WinForms.dll"
  $script:web = $true
} catch { Write-Log "WebView2: $_" }

function ConvertTo-Text($text) { [Net.WebUtility]::HtmlEncode([Net.WebUtility]::HtmlDecode("$text")) }
# se a busca em segundo plano nao trouxe os videos, tenta de novo ao abrir a pagina
$script:askedDetails = @{}
function Update-Details($g) {
  $d = Get-Details $g
  if (@($d.movies | Where-Object { $_.hls_h264 }).Count -or $script:askedDetails[$g.name]) { return $d }
  $id = Find-AppId $g
  if (-not $id) { Write-Log "Vídeos: $($g.name) não foi encontrado na Steam"; return $d }
  if (-not (Test-Online)) { return $d }
  try {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $data = (Invoke-RestMethod "https://store.steampowered.com/api/appdetails?appids=$id&l=brazilian" -TimeoutSec 6)."$id".data
    $script:askedDetails[$g.name] = $true
    if (-not $data) { Write-Log "Vídeos: a Steam não devolveu dados de $($g.name) (id $id)"; return $d }
    $d = $data | Select-Object short_description, movies, screenshots, developers, genres, release_date
    $d | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $dir "info_$(Get-Safe $g.name).json") -Encoding UTF8
    if (-not @($d.movies | Where-Object { $_.hls_h264 }).Count) { Write-Log "Vídeos: sem trailer compatível para $($g.name) (id $id)" }
  } catch { Write-Log "Vídeos de $($g.name): $_" }
  $d
}
function New-GamePage($g) {
  $d = Update-Details $g
  $hero = Find-Art $g 'hero'; $cover = Find-Art $g 'cover'
  $heroUrl = if ($hero) { ([Uri]$hero).AbsoluteUri }; $coverUrl = if ($cover) { ([Uri]$cover).AbsoluteUri }
  $thumbs = ''
  foreach ($m in @($d.movies)) { if ($m.hls_h264) { $thumbs += "<button onclick=`"video('$($m.hls_h264)')`"><img src='$($m.thumbnail)'><span>▶</span></button>" } }
  foreach ($p in @($d.screenshots) | Select-Object -First 12) { if ($p.path_full) { $thumbs += "<button onclick=`"picture('$($p.path_full)')`"><img src='$($p.path_thumbnail)'></button>" } }
  $first = @($d.movies) | Where-Object { $_.hls_h264 } | Select-Object -First 1
  $start = if ($first) { "video('$($first.hls_h264)')" } else { "picture('$heroUrl')" }
  $aviso = if (-not $first) { '<p>Vídeo indisponível para este jogo. O motivo pode estar no relatório de erros.</p>' }
  $volume = ($cfg.videoVol / 100).ToString([Globalization.CultureInfo]::InvariantCulture)
  $muted = if ($cfg.videoMuted -or -not $cfg.sounds) { 'true' } else { 'false' }
  $hours = "$([Math]::Floor($g.seconds / 3600)) h $([Math]::Floor($g.seconds % 3600 / 60)) min"
  $html = @"
<!doctype html><html lang="pt-BR"><meta charset="utf-8"><style>
body{margin:0;background:#07070d;color:#ddd;font:17px Bahnschrift,Segoe UI,sans-serif}
main{max-width:1400px;margin:auto;padding:24px;display:grid;grid-template-columns:minmax(0,2.4fr) minmax(0,1fr);gap:24px}
h1{grid-column:1/-1;margin:0;color:#fff;border-left:8px solid #ff2a6d;padding-left:14px}
#stage{aspect-ratio:16/9;background:#000;border:2px solid #00f0ff}#stage>*{width:100%;height:100%;object-fit:contain}
#list{display:flex;gap:8px;overflow-x:auto;padding:10px 0}button{position:relative;border:0;padding:0;background:none;cursor:pointer}
button img{height:74px;display:block}button span{position:absolute;inset:0;display:grid;place-items:center;color:#fff;font-size:28px}
aside img{width:100%;max-height:420px;object-fit:contain}dt{color:#00f0ff;margin-top:12px}dd{margin:0}
</style><main><h1>$(ConvertTo-Text $g.name)</h1><section><div id="stage"></div>$aviso<div id="list">$thumbs</div></section>
<aside><img src="$coverUrl" onerror="this.remove()"><p>$(ConvertTo-Text $d.short_description)</p><dl>
<dt>Plataforma</dt><dd>$(Get-Platform $g)</dd><dt>Tempo jogado</dt><dd>$hours</dd>
<dt>Desenvolvedor</dt><dd>$(ConvertTo-Text ($d.developers -join ', '))</dd><dt>Gêneros</dt><dd>$(ConvertTo-Text ($d.genres.description -join ', '))</dd></dl></aside></main>
<script src="https://cdn.jsdelivr.net/npm/hls.js@1.5.17/dist/hls.min.js"></script>
<script>
let hls, volume=$volume, muted=$muted;
const stage=document.getElementById('stage');
function clear(){ if(hls){hls.destroy();hls=null} stage.textContent='' }
function picture(url){ clear(); const i=new Image(); i.src=url; stage.append(i) }
function video(url){ clear(); const v=document.createElement('video'); v.controls=true; v.autoplay=true; v.volume=volume; v.muted=muted;
 v.onvolumechange=()=>{volume=v.volume; muted=v.muted}; stage.append(v);
 if(window.Hls&&Hls.isSupported()){hls=new Hls(); hls.on(Hls.Events.ERROR,(e,d)=>{ if(d.fatal) stage.textContent='Erro no vídeo: '+d.details }); hls.loadSource(url); hls.attachMedia(v)} else v.src=url }
$start;
</script></html>
"@
  $file = Join-Path $dir 'pagina.html'
  Set-Content $file $html -Encoding UTF8
  $file
}
function Show-Page($g) {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; Set-OnScreen $w; $w.ShowInTaskbar = $false; $w.Owner = $win; $w.Background = '#07070D'; $w.FontFamily = $win.FontFamily
  $grid = New-Object Windows.Controls.Grid; $w.Content = $grid
  foreach ($height in '*', 'Auto') { $r = New-Object Windows.Controls.RowDefinition; $r.Height = $height; $grid.RowDefinitions.Add($r) }
  $view = New-Object Microsoft.Web.WebView2.WinForms.WebView2
  $options = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
  $options.UserDataFolder = Join-Path $dir 'web'; $options.AdditionalBrowserArguments = '--autoplay-policy=no-user-gesture-required'
  $view.CreationProperties = $options
  $view.Add_CoreWebView2InitializationCompleted({ param($s, $e) if (-not $e.IsSuccess) { Write-Log "WebView2: $($e.InitializationException.Message)"; $script:web = $false } })
  $wrap = New-Object System.Windows.Forms.Integration.WindowsFormsHost; $wrap.Child = $view; [void]$grid.Children.Add($wrap)
  $row = New-Object Windows.Controls.StackPanel; $row.Orientation = 'Horizontal'; $row.HorizontalAlignment = 'Center'; $row.Margin = 14
  [Windows.Controls.Grid]::SetRow($row, 1); [void]$grid.Children.Add($row)
  foreach ($label in 'Jogar', 'Opções', 'Voltar') {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true; $x.Content = $label; $x.FontSize = 22; $x.MinWidth = 180
    if ($label -eq 'Jogar') { $x.MinWidth = 320; $x.Background = '#FCEE0A'; $x.Foreground = 'Black' }
    $x.Add_Click({ param($s, $e) $script:choice = $s.Content; $w.Close() }); [void]$row.Children.Add($x)
  }
  $view.Source = [Uri](New-GamePage $g)
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$row.Children[0].Focus() })
  $script:choice = ''; $script:dialog = $w
  try { [void]$w.ShowDialog() } finally { $view.Dispose() }
  $script:choice
}
function Show-Intro($g) {
  $o = New-Overlay $g; $w = $o.window
  $zoom = New-Object Windows.Media.ScaleTransform(1, 1); $o.title.RenderTransformOrigin = '0.5,0.5'; $o.title.RenderTransform = $zoom
  Start-Anim $zoom ([Windows.Media.ScaleTransform]::ScaleXProperty) 0.6 1.15 1500
  Start-Anim $zoom ([Windows.Media.ScaleTransform]::ScaleYProperty) 0.6 1.15 1500
  Start-Anim $o.panel ([Windows.UIElement]::OpacityProperty) 0 1 600
  $end = New-Object Windows.Threading.DispatcherTimer; $end.Interval = [TimeSpan]::FromMilliseconds(1600); $end.Tag = $w
  $end.Add_Tick({ param($s, $e) $s.Stop(); $s.Tag.Close() }); $end.Start()
  [void]$w.ShowDialog()
}
function Start-Game {
  if ($script:launching -or -not $games.Count -or -not (Test-Match $games[$script:i])) { return }
  $script:launching = $true
  Close-Peek
  try {
    if ($artTimer.IsEnabled) { $artTimer.Stop(); Show-Art }
    $g = $games[$script:i]
    if ($cfg.details -and $win.IsVisible) {
      $choice = $null
      if ($script:web) { try { $choice = Show-Page $g } catch { Write-Log "Página: $_"; $script:web = $false } }
      if ($null -eq $choice) { $choice = Show-Details $g }
      if ($choice -eq 'Opções') {
        # espera a pagina fechar: se o menu abrir junto, a volta do foco o fecha
        $later = New-Object Windows.Threading.DispatcherTimer; $later.Interval = [TimeSpan]::FromMilliseconds(250)
        $later.Add_Tick({ param($s, $e) $s.Stop(); [void]$win.Activate(); Show-GameMenu }); $later.Start()
        return
      }
      if ($choice -ne 'Jogar') { return }
    }
    if ($cfg.intro) { Show-Intro $g }
    Invoke-Launch
  } finally { $script:launching = $false }
}

# PIN
function Get-Hash($text) { [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes("GDV:$text"))) }
function Test-Pin {
  if (-not $cfg.pinHash) { return $true }
  if ($script:connected) { return (Get-Hash (Show-Keyboard 'Digite o PIN' '' -Secret)) -eq $cfg.pinHash }
  $w = New-Object Windows.Window; $w.Title = 'Digite o PIN e pressione Enter'; $w.Width = 340; $w.SizeToContent = 'Height'; $w.WindowStartupLocation = 'CenterScreen'; $w.Topmost = $true
  $box = New-Object Windows.Controls.PasswordBox; $box.Margin = 16; $box.FontSize = 24; $w.Content = $box
  $box.Add_KeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Return') { $w.DialogResult = $true } elseif ("$($e.Key)" -eq 'Escape') { $w.Close() } })
  $w.Add_ContentRendered({ [void]$box.Focus() })
  if (-not $w.ShowDialog()) { return $false }
  if ((Get-Hash $box.Password) -eq $cfg.pinHash) { return $true }
  Start-Sleep -Seconds 2
  [System.Windows.MessageBox]::Show('PIN incorreto.', 'GDV') | Out-Null; return $false
}
function Test-Online { [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable() }

function Select-File($filter) {
  $d = New-Object Microsoft.Win32.OpenFileDialog
  $d.Filter = $filter; $d.DereferenceLinks = $false
  if ($d.ShowDialog($win)) { $d.FileName }
}

function Add-Game {
  $f = Select-File 'Jogos e atalhos|*.exe;*.lnk;*.url;*.bat'
  if ($f) {
    [void]$games.Add([pscustomobject]@{ name = [IO.Path]::GetFileNameWithoutExtension($f); path = $f; cover = '' })
    $script:i = $games.Count - 1; Save-Games; Show-Games
  }
}

function Import-Steam {
  $root = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
  if (-not $root) { return }
  $libs = @($root)
  $vdf = Join-Path $root 'steamapps\libraryfolders.vdf'
  if (Test-Path $vdf) {
    $libs += Select-String -Path $vdf -Pattern '"path"\s+"(.+)"' | ForEach-Object { $_.Matches[0].Groups[1].Value.Replace('\\','\') }
  }
  foreach ($lib in $libs) {
    foreach ($m in Get-ChildItem (Join-Path $lib 'steamapps\appmanifest_*.acf') -ErrorAction SilentlyContinue) {
      $txt = Get-Content $m.FullName -Raw -Encoding UTF8
      $id = [regex]::Match($txt, '"appid"\s+"(\d+)"').Groups[1].Value
      $name = [regex]::Match($txt, '"name"\s+"(.+?)"').Groups[1].Value
      $url = "steam://rungameid/$id"
      $state = [regex]::Match($txt, '"StateFlags"\s+"(\d+)"').Groups[1].Value
      if (($state -and -not ([int]$state -band 4)) -or @($cfg.ignored) -contains $url) { continue }
      if (-not $id -or $name -match 'Redistributable|Proton|Steam Linux|SteamVR' -or ($games | Where-Object { $_.path -eq $url })) { continue }
      $cache = Join-Path $root 'appcache\librarycache'
      $cover = Join-Path $cache "${id}_library_600x900.jpg"
      if (-not (Test-Path $cover)) {
        $cover = (Get-ChildItem -LiteralPath (Join-Path $cache $id) -Recurse -Filter 'library_600x900*.jpg' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
      }
      [void]$games.Add([pscustomobject]@{ name = $name; path = $url; cover = "$cover" })
    }
  }
}

$ui.Play.Add_Click({ Start-Game })
$ui.AddBtn.Add_Click({ Add-Game })
$ui.Steam.Add_Click({ Import-Stores })
$ui.Stop.Add_Click({ Stop-Game })
$win.FindName('UpdBtn').Add_Click({ try { Test-Update -Manual } catch { [System.Windows.MessageBox]::Show("Atualização: $_") | Out-Null } })
$win.FindName('Lupa').Add_MouseLeftButtonUp({ $win.FindName('SearchBox').Visibility = 'Visible'; $win.UpdateLayout(); [void]$ui.Search.Focus() })
$ui.Search.Add_LostKeyboardFocus({ if (-not $ui.Search.Text) { $win.FindName('SearchBox').Visibility = 'Collapsed' } })
$win.FindName('MenuBtn').Add_Click({ try {
  $menu = New-Object Windows.Controls.ContextMenu; $menu.Style = $win.FindResource('Menu')
  if ($games.Count -and $ui.Plat.Text) { Add-MenuItem $menu $ui.Plat.Text {}; $menu.Items[0].IsEnabled = $false }
  $itens = @($ui.Play, $ui.Stop, $ui.Opts) + @($win.FindName('Bar').Children)
  foreach ($b in $itens) {
    if ($b -eq $ui.Stop -and -not @(Get-GameProcs).Count) { continue }
    if ($b -ne $ui.Stop -and $b.Visibility -ne 'Visible') { continue }
    $m = New-Object Windows.Controls.MenuItem; $m.Header = $b.Content; $m.Tag = $b; $m.Style = $win.FindResource('Item')
    $m.Add_Click({ param($s, $e) $s.Tag.RaiseEvent((New-Object Windows.RoutedEventArgs([Windows.Controls.Button]::ClickEvent))) })
    [void]$menu.Items.Add($m)
  }
  $script:menu = $menu; $menu.PlacementTarget = $win.FindName('MenuBtn'); $menu.IsOpen = $true
} catch { Write-Log "Menu: $_"; [System.Windows.MessageBox]::Show("Menu: $_") | Out-Null } })
function Set-View {
  $lado = $cfg.view -in 'Lista', 'Grade'
  $ui.Row.Orientation = if ($cfg.view -eq 'Lista') { 'Vertical' } else { 'Horizontal' }
  $ui.Row.Margin = if ($lado) { '0' } else { '0,0,1800,0' }
  $ui.Scroll.HorizontalScrollBarVisibility = if ($cfg.view -eq 'Grade') { 'Disabled' } else { 'Hidden' }
  $ui.Scroll.VerticalScrollBarVisibility = if ($lado) { 'Hidden' } else { 'Disabled' }
  $ui.Scroll.HorizontalAlignment = if ($lado) { 'Right' } else { 'Stretch' }
  $ui.Scroll.Width = if ($lado) { if ($cfg.view -eq 'Grade') { 600 } else { 450 } } else { [double]::NaN }
  [Windows.Controls.Grid]::SetRowSpan($ui.Scroll, $(if ($lado) { 2 } else { 1 }))
  $win.FindName('ViewBtn').Content = "Ver: $(if ($cfg.view) { $cfg.view } else { 'Fileira' })"
}
$win.FindName('ViewBtn').Add_Click({
  $cfg.view = switch ($cfg.view) { 'Lista' { 'Grade' } 'Grade' { 'Fileira' } default { 'Lista' } }
  $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
  $script:tiles = @{}; Set-View; Show-Games
})
$ui.PlatBtn.Add_Click({
  if (-not $games.Count) { return }
  $keys = @($platforms.Keys)
  $next = $keys[([array]::IndexOf($keys, (Get-Platform $games[$script:i])) + 1) % $keys.Count]
  $games[$script:i] | Add-Member -NotePropertyName platform -NotePropertyValue $next -Force
  Save-Games; Show-Games
})
$ui.Opts.Add_Click({ Show-GameMenu })
$ui.Config.Add_Click({ Show-Settings })
function Exit-App { $script:quit = $true; $win.Close() }
function Show-CloseChoice {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; $w.ResizeMode = 'NoResize'; $w.SizeToContent = 'WidthAndHeight'; $w.Background = '#0B0B12'; $w.BorderBrush = '#00F0FF'; $w.BorderThickness = 2
  $w.WindowStartupLocation = 'CenterScreen'; $w.Topmost = $true; $w.FontFamily = $win.FontFamily
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 28; $w.Content = $p
  $title = New-Object Windows.Controls.TextBlock; $title.Text = 'O que deseja fazer?'; $title.Foreground = 'White'; $title.FontSize = 26; $title.Margin = '0,0,0,18'; [void]$p.Children.Add($title)
  $row = New-Object Windows.Controls.StackPanel; $row.Orientation = 'Horizontal'; [void]$p.Children.Add($row)
  foreach ($label in 'Minimizar', 'Fechar o app', 'Cancelar') {
    $x = New-Object Windows.Controls.Button; $x.Style = $win.FindResource([Windows.Controls.Button]); $x.Focusable = $true; $x.Content = $label
    $x.Add_Click({ param($s, $e) $script:closeChoice = $s.Content; $w.Close() }); [void]$row.Children.Add($x)
  }
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$row.Children[0].Focus() })
  $script:closeChoice = ''; $script:dialog = $w; [void]$w.ShowDialog()
  if ($script:closeChoice -eq 'Minimizar') { $win.WindowState = 'Minimized' }
  elseif ($script:closeChoice -eq 'Fechar o app') { Exit-App }
}
$win.Add_Closing({ param($s, $e) if (-not $script:quit) { $e.Cancel = $true; [void]$win.Dispatcher.BeginInvoke([Action]{ Show-CloseChoice }) } })
$ui.Min.Add_Click({ $win.WindowState = 'Minimized' })
$ui.CloseBtn.Add_Click({ Show-CloseChoice })
$ui.Quit.Add_Click({ Show-CloseChoice })
function Set-Art($kind) {
  if (-not $games.Count) { return }
  $f = Select-File 'Imagens|*.jpg;*.jpeg;*.png'
  if ($f) { $games[$script:i] | Add-Member -NotePropertyName $kind -NotePropertyValue $f -Force; Save-Games; Show-Games }
}
$ui.Cover.Add_Click({ Set-Art 'cover' })
$ui.LogoBtn.Add_Click({ Set-Art 'logo' })
$ui.HeroBtn.Add_Click({ Set-Art 'hero' })
$ui.Ren.Add_Click({
  if ($games.Count) {
    $n = [Microsoft.VisualBasic.Interaction]::InputBox('Novo nome:', 'Renomear', $games[$script:i].name)
    if ($n) { $games[$script:i].name = $n; Save-Games; Show-Games }
  }
})
$ui.Del.Add_Click({
  if ($games.Count -and (Test-Pin) -and [System.Windows.MessageBox]::Show("Remover $($games[$script:i].name) da biblioteca? O jogo continua instalado.", 'Remover', 'YesNo') -eq 'Yes') {
    $cfg.ignored = @(@($cfg.ignored) + $games[$script:i].path); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
    $games.RemoveAt($script:i); Save-Games; Show-Games
  }
})
$win.Add_PreviewKeyDown({ param($s, $e)
  if ($ui.Search.IsKeyboardFocused) { if ("$($e.Key)" -eq 'Return' -or "$($e.Key)" -eq 'Escape') { [void]$win.Focus(); [Windows.Input.Keyboard]::ClearFocus(); [void]$win.Focus(); $e.Handled = $true }; return }
  $k = "$($e.Key)"
  if ($k -eq $cfg.kLeft) { Move-Sel -1 }
  elseif ($k -eq $cfg.kRight) { Move-Sel 1 }
  elseif ($k -eq $cfg.kPlay) { Start-Game }
  elseif ($k -eq $cfg.kQuick) { Show-Quick }
  elseif ($k -eq $cfg.kMenu) { Show-GameMenu }
  elseif ($k -eq $cfg.kHide) { if ($cfg.escHides) { $win.Hide() } else { Exit-App } }
  else { return }
  $e.Handled = $true
})
$script:wheel = 0; $script:lastWheel = [DateTime]::MinValue
$win.Add_PreviewMouseWheel({ param($s, $e)
  if ($ui.Filter.IsDropDownOpen) { return }
  $e.Handled = $true
  $script:wheel += $e.Delta
  if ([Math]::Abs($script:wheel) -lt 120 -or ([DateTime]::Now - $script:lastWheel).TotalMilliseconds -lt 90) { return }
  $dir2 = if ($script:wheel -gt 0) { -1 } else { 1 }
  $script:wheel = 0; $script:lastWheel = [DateTime]::Now
  Move-Sel $dir2
})

# Controle (padrão XInput)
Add-Type @'
using System.Runtime.InteropServices;
public static class Pad {
  [StructLayout(LayoutKind.Sequential)] public struct State { public uint packet; public ushort buttons; public byte lt, rt; public short lx, ly, rx, ry; }
  [DllImport("xinput1_4.dll", EntryPoint="XInputGetState")] public static extern uint Get(uint i, out State s);
}
'@
$script:prev = 0
