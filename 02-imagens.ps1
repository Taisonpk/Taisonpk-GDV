function Get-Img($path, $width) {
  $key = "$path|$width"
  if ($script:imgs.ContainsKey($key)) { return $script:imgs[$key] }
  if (-not $path -or -not (Test-Path -LiteralPath $path)) { return $null }
  try {
    $b = New-Object Windows.Media.Imaging.BitmapImage
    $b.BeginInit(); $b.CacheOption = 'OnLoad'; $b.DecodePixelWidth = $width; $b.UriSource = [Uri]$path; $b.EndInit(); $b.Freeze()
    $script:imgs[$key] = $b
    return $b
  } catch { return $null }
}

$script:ids = @{}
function Get-Safe($name) { $name -replace '[^\w]', '_' }
function Find-AppId($g) {
  if ($g.path -match '^steam://rungameid/(\d+)') { return $Matches[1] }
  $memo = Join-Path $dir ('appid2_' + (Get-Safe $g.name) + '.txt')
  if (Test-Path $memo) { Get-Content $memo -TotalCount 1 }
}
function Get-Details($g) {
  $file = Join-Path $dir ('info_' + (Get-Safe $g.name) + '.json')
  if (Test-Path $file) { try { Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
}
$script:catalog = $null
function Get-EpicImage($g, $kind) {
  if ($g.path -notmatch 'com\.epicgames\.launcher://apps/([^?]+)') { return $null }
  $file = Join-Path $dir "epic_$([Uri]::UnescapeDataString($Matches[1]) -replace '^.*:', '')_$kind.jpg"
  if (Test-Path $file) { $file }
}
function Find-Art($g, $kind) {
  if ($g.$kind -and (Test-Path -LiteralPath $g.$kind)) { return $g.$kind }
  $epic = Get-EpicImage $g $kind
  if ($epic) { return $epic }
  $id = Find-AppId $g
  if (-not $id) { return $null }
  $key = "$id $kind"
  if (-not $script:art.ContainsKey($key)) {
    $file = @{ cover = 'library_600x900.jpg'; logo = 'logo.png'; capsule = 'library_capsule.jpg'; hero = 'library_hero.jpg' }[$kind]
    $cache = if ($steamRoot) { Join-Path $steamRoot 'appcache\librarycache' } else { $dir }
    $f = Join-Path $cache "${id}_$file"
    if (-not (Test-Path $f)) {
      $f = (Get-ChildItem (Join-Path $cache $id) -Recurse -Filter $file -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
    }
    if (-not $f -or -not (Test-Path $f)) { $f = Join-Path $dir "${id}_$file" }
    $script:art[$key] = $f
  }
  $script:art[$key]
}

Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Win {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern uint PrivateExtractIcons(string f, int i, int cx, int cy, IntPtr[] h, uint[] id, uint n, uint fl);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
}
'@
$shell = New-Object -ComObject WScript.Shell
$platforms = [ordered]@{ 'Steam'='#1B6FB0'; 'Epic Games'='#404040'; 'GOG'='#7B2FBF'; 'Ubisoft'='#0070D1'; 'EA'='#E03A3A'; 'Battle.net'='#0E86CA'; 'Riot'='#C8102E'; 'Xbox'='#107C10'; 'Emulador'='#B8620A'; 'PC'='#4A5578' }

function Get-Target($path) {
  if ($path -like '*.lnk') { $l = $shell.CreateShortcut($path); return @($l.TargetPath, $l.Arguments) }
  if ($path -like '*.url' -and (Test-Path -LiteralPath $path)) {
    $u = Select-String -LiteralPath $path -Pattern '^URL=(.+)' | Select-Object -First 1
    if ($u) { return @($u.Matches[0].Groups[1].Value, '') }
  }
  @($path, '')
}

$script:plats = @{}
function Get-Platform($g) {
  if ($g.platform) { return $g.platform }
  if (-not $script:plats.ContainsKey($g.path)) { $script:plats[$g.path] = Resolve-Platform $g }
  $script:plats[$g.path]
}
function Resolve-Platform($g) {
  $t = "$($g.path) $((Get-Target $g.path) -join ' ')"
  switch -Regex ($t) {
    'steam://|steamapps' { return 'Steam' }
    'epicgames|Epic Games' { return 'Epic Games' }
    'goggalaxy|\\GOG' { return 'GOG' }
    'uplay://|Ubisoft' { return 'Ubisoft' }
    'origin2?://|\\EA Games|Electronic Arts' { return 'EA' }
    'battlenet|Battle\.net' { return 'Battle.net' }
    'Riot' { return 'Riot' }
    'XboxGames|shell:AppsFolder' { return 'Xbox' }
    'retroarch|pcsx2|rpcs3|dolphin|yuzu|ppsspp|duckstation|emulat' { return 'Emulador' }
    default { return 'PC' }
  }
}

function Get-Icon($g) {
  $key = "icon $($g.path)"
  if ($script:art.ContainsKey($key)) { return $script:art[$key] }
  $file = $null
  if ($g.path -match '^steam://rungameid/(\d+)') {
    $id = $Matches[1]
    foreach ($hive in 'HKLM:\SOFTWARE', 'HKLM:\SOFTWARE\WOW6432Node') {
      if (-not $file) { $file = (Get-ItemProperty "$hive\Microsoft\Windows\CurrentVersion\Uninstall\Steam App $id" -ErrorAction SilentlyContinue).DisplayIcon }
    }
    if (-not $file -and $steamRoot) {
      $file = (Get-ChildItem (Join-Path $steamRoot "appcache\librarycache\$id") -Filter *.jpg -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -match '^[0-9a-f]{40}$' } | Select-Object -First 1).FullName
    }
  } elseif ($g.path -like '*.url') {
    $m = Select-String -LiteralPath $g.path -Pattern '^IconFile=(.+)' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($m) { $file = $m.Matches[0].Groups[1].Value }
  } elseif ($g.path -like 'com.epicgames*') {
    $folder = Get-GameFolder $g
    foreach ($m in Get-ChildItem "$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests\*.item" -ErrorAction SilentlyContinue) {
      $j = Get-Content $m.FullName -Raw | ConvertFrom-Json
      if ($g.path -match [regex]::Escape($j.AppName) -and $j.LaunchExecutable) { $file = Join-Path $j.InstallLocation $j.LaunchExecutable; break }
    }
    if (-not $file -and $folder) { $file = (Get-ChildItem -LiteralPath $folder -Filter *.exe -Recurse -Depth 5 -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'unins|setup|redist|crash|helper|easyanticheat' } | Sort-Object Length -Descending | Select-Object -First 1).FullName }
  } else { $file = (Get-Target $g.path)[0] }
  $img = $null
  if ($file -and (Test-Path -LiteralPath $file)) {
    if ($file -like '*.jpg') { $img = Get-Img $file 64 }
    else {
      try {
        $h = New-Object IntPtr[] 1; $ids = New-Object uint32[] 1
        [void][Win]::PrivateExtractIcons($file, 0, 256, 256, $h, $ids, 1, 0)
        if ($h[0] -ne [IntPtr]::Zero) { $img = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($h[0], [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions()) }
      } catch {}
    }
  }
  $script:art[$key] = $img
  $img
}

$script:colors = @{}
function Set-Theme($bmp) {
  $r = 60.0; $gr = 90.0; $bl = 180.0
  $known = if ($bmp) { $script:colors[$bmp] }
  if ($known) { $r, $gr, $bl = $known }
  elseif ($bmp) {
    $small = New-Object Windows.Media.Imaging.TransformedBitmap($bmp, (New-Object Windows.Media.ScaleTransform((24 / $bmp.PixelWidth), (24 / $bmp.PixelHeight))))
    $conv = New-Object Windows.Media.Imaging.FormatConvertedBitmap($small, [Windows.Media.PixelFormats]::Bgra32, $null, 0)
    $w = $conv.PixelWidth; $px = New-Object byte[] ($w * $conv.PixelHeight * 4); $conv.CopyPixels($px, $w * 4, 0)
    $sr = 0.0; $sg = 0.0; $sb = 0.0; $sum = 0.0
    for ($p = 0; $p -lt $px.Length; $p += 4) {
      if ($px[$p+3] -lt 128) { continue }
      $weight = [Math]::Max($px[$p], [Math]::Max($px[$p+1], $px[$p+2])) - [Math]::Min($px[$p], [Math]::Min($px[$p+1], $px[$p+2])) + 1
      $sb += $px[$p] * $weight; $sg += $px[$p+1] * $weight; $sr += $px[$p+2] * $weight; $sum += $weight
    }
    if ($sum) { $r = $sr / $sum; $gr = $sg / $sum; $bl = $sb / $sum }
    $script:colors[$bmp] = @($r, $gr, $bl)
  }
  $dark = '{0:X2}{1:X2}{2:X2}' -f [int]($r * 0.25), [int]($gr * 0.25), [int]($bl * 0.25)
  $win.Background = "#$dark"
  $win.Resources['Tema'] = (New-Object Windows.Media.SolidColorBrush([Windows.Media.Color]::FromArgb(235, [int]($r * 0.45), [int]($gr * 0.45), [int]($bl * 0.45)))).psobject.BaseObject
  $ui.Side.Fill.GradientStops[0].Color = [Windows.Media.ColorConverter]::ConvertFromString("#E6$dark")
  $ui.Side.Fill.GradientStops[1].Color = [Windows.Media.ColorConverter]::ConvertFromString("#00$dark")
  $n = 0
  foreach ($a in 'B3', '00', 'F2') { $ui.Shade.Fill.GradientStops[$n].Color = [Windows.Media.ColorConverter]::ConvertFromString("#$a$dark"); $n++ }
}

function Start-Anim($el, $prop, $from, $to, $ms) {
  $a = New-Object Windows.Media.Animation.DoubleAnimation($from, $to, [Windows.Duration][TimeSpan]::FromMilliseconds($ms))
  $el.BeginAnimation($prop, $a)
}

$script:tiles = @{}
function Get-VideoFile($g) {
  if ($g.video -and (Test-Path -LiteralPath $g.video)) { return $g.video }
  $file = Join-Path $dir ("video3_" + ($g.name -replace '[^\w]', '_') + '.mp4')
  if ((Test-Path $file) -and (Get-Item $file).Length -gt 10000) { return $file }
  if ($script:tried[$g.name] -or -not (Test-Online)) { return $null }
  $ffmpeg = (Get-Command ffmpeg.exe -ErrorAction SilentlyContinue).Source
  if (-not $ffmpeg) { $ffmpeg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Links\ffmpeg.exe", "$appDir\ffmpeg.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
  if (-not $ffmpeg) {
    if (-not $script:warned) { $script:warned = $true; Show-Toast 'Para ver os vídeos, instale o FFmpeg' }
    return $null
  }
  $script:tried[$g.name] = $true
  try {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $id = Find-AppId $g
    if (-not $id) { return $null }
    $movie = (Invoke-RestMethod "https://store.steampowered.com/api/appdetails?appids=$id" -TimeoutSec 4)."$id".data.movies | Select-Object -First 1
    if (-not $movie.hls_h264) { Write-Log "Sem vídeo na Steam: $($g.name)"; return $null }
    $part = "$file.part.mp4"
    $arguments = "-y -loglevel error -i `"$($movie.hls_h264)`" -map 0:v:0 -map 0:a:0? -c:v copy -c:a aac -b:a 128k `"$part`""
    $proc = Start-Process $ffmpeg -ArgumentList $arguments -WindowStyle Hidden -PassThru
    $null = $proc.Handle
    $script:download = @{ proc = $proc; part = $part; file = $file; name = $g.name }
  } catch { Write-Log "Vídeo de $($g.name): $_" }
  $null
}
function Test-Converting {
  $d = $script:download
  if (-not $d) { return $false }
  if (-not $d.proc.HasExited) { return $true }
  if ($d.proc.ExitCode -eq 0) { Move-Item -LiteralPath $d.part $d.file -Force } else { Write-Log "FFmpeg falhou em $($d.name): código $($d.proc.ExitCode)"; Remove-Item -LiteralPath $d.part -ErrorAction SilentlyContinue }
  $script:download = $null
  $false
}
function Stop-Video { $ui.Video.Stop(); $ui.Video.Source = $null; $ui.VideoBox.Visibility = 'Collapsed' }
function Set-VideoSound {
  $ui.Video.Volume = $cfg.videoVol / 100
  $ui.Video.IsMuted = $cfg.videoMuted -or -not $cfg.sounds
  $ui.VMute.Content = if ($cfg.videoMuted) { 'ATIVAR SOM' } else { "MUDO ($($cfg.videoVol)%)" }
  $ui.VPause.Content = if ($script:paused) { 'CONTINUAR' } else { 'PAUSAR' }
}
function Change-VideoSound($step) {
  if ($step) { $cfg.videoVol = [Math]::Max(0, [Math]::Min(100, $cfg.videoVol + $step)); $cfg.videoMuted = $false } else { $cfg.videoMuted = -not $cfg.videoMuted }
  $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8
  Set-VideoSound
}
$ui.VPause.Add_Click({ if ($script:ended) { $script:ended = $false; $script:paused = $false; $ui.Video.Position = [TimeSpan]::Zero; $ui.Video.Play(); Set-VideoSound; return }; $script:paused = -not $script:paused; if ($script:paused) { $ui.Video.Pause() } else { $ui.Video.Play() }; Set-VideoSound })
$ui.VMute.Add_Click({ Change-VideoSound 0 })
$ui.VDown.Add_Click({ Change-VideoSound -10 })
$ui.VUp.Add_Click({ Change-VideoSound 10 })
function Play-Video {
  if (-not $cfg.video -or $cfg.performance -or -not $games.Count -or -not $win.IsVisible -or $win.WindowState -eq 'Minimized' -or $cfg.layout -in 'Barra inferior', 'Canto' -or $cfg.view -in 'Lista', 'Grade') { return }
  if (Test-Converting) { $videoTimer.Start(); return }
  $file = Get-VideoFile $games[$script:i]
  if (Test-Converting) { $videoTimer.Start(); return }
  if (-not $file) { return }
  $ui.VideoBox.Visibility = 'Visible'; $ui.Video.Source = [Uri]$file; $script:paused = $false; $script:ended = $false; Set-VideoSound; $ui.Video.Play()
  if ($cfg.anim) { Start-Anim $ui.VideoBox ([Windows.UIElement]::OpacityProperty) 0 1 500 }
}
$script:tried = @{}
Remove-Item (Join-Path $dir "video_*.mp4"), (Join-Path $dir "video2_*.mp4") -ErrorAction SilentlyContinue
$videoTimer = New-Object Windows.Threading.DispatcherTimer
$videoTimer.Interval = [TimeSpan]::FromMilliseconds(350)
$videoTimer.Add_Tick({ $videoTimer.Stop(); Play-Video })
$ui.Video.Add_MediaEnded({ $script:ended = $true; $ui.Video.Pause(); $ui.VPause.Content = 'VER DE NOVO' })
$ui.Video.Add_MediaFailed({ param($s, $e) Write-Log "Vídeo: $($e.ErrorException.Message)"; Stop-Video })
$win.Add_StateChanged({ if ($win.WindowState -eq 'Minimized') { Stop-Video } else { $videoTimer.Start() } })
$win.Add_IsVisibleChanged({ if ($win.IsVisible) { $videoTimer.Start() } else { Stop-Video } })

function Close-Preview {
  $hoverTimer.Stop()
  if ($script:previa -and $script:previa.IsVisible) { $script:previaView.Source = [Uri]'about:blank'; $script:previa.Hide() }
}
function Select-Preview {
  if ($games.Count -and $script:i -lt $ui.Row.Children.Count) { $script:hover = $ui.Row.Children[$script:i]; $hoverTimer.Stop(); $hoverTimer.Start() }
}
function Show-Preview($t) {
  if (-not $script:web -or -not $win.IsVisible -or $win.WindowState -eq 'Minimized' -or -not $win.IsActive -or $script:launching -or ($script:menu -and $script:menu.IsOpen) -or $t.Tag -ge $games.Count) { return }
  $g = $games[$t.Tag]
  try {
    $movie = (Get-Details $g).movies | Select-Object -First 1
    if (-not $movie.hls_h264) { return }
    $nome = [Net.WebUtility]::HtmlEncode($g.name)
    $file = Join-Path $dir 'previa.html'
    Set-Content $file -Encoding UTF8 -Value "<!doctype html><meta charset=utf-8><body style='margin:0;background:#0b0f1a;color:white;font:bold 16px sans-serif;overflow:hidden'><div style='padding:10px'>$nome</div><video id=v autoplay muted loop playsinline style='width:100%'></video><script src='https://cdn.jsdelivr.net/npm/hls.js@1.5.17/dist/hls.min.js'></script><script>const v=document.getElementById('v'),u='$($movie.hls_h264)';if(window.Hls&&Hls.isSupported()){const h=new Hls();h.loadSource(u);h.attachMedia(v)}else v.src=u</script>"
    if (-not $script:previa) {
    $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
    $w.WindowStyle = 'None'; $w.ResizeMode = 'NoResize'; $w.ShowInTaskbar = $false; $w.ShowActivated = $false; $w.Owner = $win; $w.Width = 440; $w.Height = 290; $w.Background = '#0B0F1A'
    $view = New-Object Microsoft.Web.WebView2.WinForms.WebView2
    $options = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
    $options.UserDataFolder = Join-Path $dir 'web'; $options.AdditionalBrowserArguments = '--autoplay-policy=no-user-gesture-required'
    $view.CreationProperties = $options
    $wrap = New-Object System.Windows.Forms.Integration.WindowsFormsHost; $wrap.Child = $view; $w.Content = $wrap
    $script:previa = $w; $script:previaView = $view
    }
    $w = $script:previa; $view = $script:previaView
    $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
    $area = if ($win.WindowState -eq 'Maximized') { Get-Area } else { New-Object Windows.Rect($win.Left, $win.Top, $win.ActualWidth, $win.ActualHeight) }
    $lado = $cfg.view -in 'Lista', 'Grade'
    $w.WindowStartupLocation = 'Manual'
    $w.Left = $area.Left + $area.Width * $(if ($lado) { 0.05 } else { 0.6 })
    $w.Top = $area.Top + $area.Height * $(if ($lado) { 0.2 } else { 0.48 })
    $w.Show()
    $view.Source = [Uri]$file
  } catch { Write-Log "Prévia: $_" }
}
$script:trailers = @{}
$hoverTimer = New-Object Windows.Threading.DispatcherTimer
$hoverTimer.Interval = [TimeSpan]::FromMilliseconds(1100)
$hoverTimer.Add_Tick({ $hoverTimer.Stop(); Close-Preview; Show-Preview $script:hover })
function Get-Hours($g) {
  $seg = [double]$g.seconds
  if ($steamRoot -and $g.path -match '^steam://rungameid/(\d+)') {
    $id = $Matches[1]
    if ($null -eq $script:vdf) { $script:vdf = @(Get-ChildItem (Join-Path $steamRoot 'userdata\*\config\localconfig.vdf') -ErrorAction SilentlyContinue | ForEach-Object { Get-Content $_.FullName -Raw -Encoding UTF8 }) }
    foreach ($v in $script:vdf) {
      if ($v -match "(?s)`"$id`"\s*\{.{0,800}?`"Playtime`"\s+`"(\d+)`"") { $seg = [Math]::Max($seg, [double]$Matches[1] * 60) }
    }
  }
  "$([Math]::Floor($seg / 3600)) h $([Math]::Floor($seg % 3600 / 60)) min jogados"
}
function Show-Games {
  Close-Preview
  $script:lastMove = Get-Date; Stop-Video; $videoTimer.Stop(); $videoTimer.Start()
  $ui.Row.Children.Clear()
  if ($script:i -ge $games.Count) { $script:i = [Math]::Max(0, $games.Count - 1) }
  if ($games.Count -and -not (Test-Match $games[$script:i])) {
    for ($k = 0; $k -lt $games.Count; $k++) { if (Test-Match $games[$k]) { $script:i = $k; break } }
  }
  $before = 0
  for ($k = 0; $k -lt $games.Count; $k++) {
    $g = $games[$k]; $sel = $k -eq $script:i
    $key = "$($g.path)|$($g.name)|$($g.cover)|$($g.seconds)"
    $t = $script:tiles[$key]
    if (-not $t) {
      $t = New-Object Windows.Controls.Border
      $t.Margin = '0,0,14,0'; $t.CornerRadius = 0; $t.VerticalAlignment = 'Top'; $t.Cursor = 'Hand'; $t.BorderThickness = 3; $t.ToolTip = $g.name
      $img = Get-Img (Find-Art $g 'cover') 360; if (-not $img) { $img = Get-Img (Find-Art $g 'capsule') 360 }; if (-not $img) { $img = Get-Img (Find-Art $g 'hero') 600 }; $small = Get-Icon $g
      $c = $null
      if ($img) {
        $brush = New-Object Windows.Media.ImageBrush $img; $brush.Stretch = if ($img.PixelHeight -ge $img.PixelWidth * 1.2) { 'UniformToFill' } else { 'Uniform' }; $t.Background = $brush
        if ($small) { $c = New-Object Windows.Controls.Image; $c.Source = $small; $c.Width = 36; $c.Height = 36; $c.HorizontalAlignment = 'Left'; $c.VerticalAlignment = 'Bottom'; $c.Margin = 8 }
      } else {
        $t.Background = '#22386E'
        if ($small) { $c = New-Object Windows.Controls.Image; $c.Source = $small; $c.Margin = 28 }
        else { $c = New-Object Windows.Controls.TextBlock; $c.Text = $g.name; $c.TextWrapping = 'Wrap'; $c.TextAlignment = 'Center'; $c.VerticalAlignment = 'Center'; $c.Margin = 8 }
      }
      $t.Child = $c
      if ($cfg.view -eq 'Lista') {
        $c = New-Object Windows.Controls.TextBlock; $c.Text = "$($g.name)`n$(Get-Hours $g)"; $c.FontSize = 16; $c.Margin = '14,0'; $c.VerticalAlignment = 'Center'; $c.Foreground = 'White'; $c.TextTrimming = 'CharacterEllipsis'
        $t.Background = '#CC141B33'; $t.Child = $c
      }
      $t.Add_MouseLeftButtonDown({ param($s, $e) if ($e.ClickCount -ge 2) { if (-not $cfg.details) { Start-Game } } else { $script:i = $s.Tag; Show-Games; if ($cfg.details) { Start-Game } } })
      $t.Add_MouseEnter({ param($s, $e) $script:hover = $s; $hoverTimer.Stop(); $hoverTimer.Start() })
      $t.Add_MouseLeave({ Close-Preview; Select-Preview })
      $t.Add_PreviewMouseDown({ Close-Preview })
      $script:tiles[$key] = $t
    }
    $base = @{ 'Pequeno' = 96; 'Médio' = 118; 'Grande' = 132 }[$cfg.size]
    $big = @{ 'Pequeno' = 144; 'Médio' = 180; 'Grande' = 200 }[$cfg.size]
    $t.Tag = $k
    $t.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $null); $t.BeginAnimation([Windows.FrameworkElement]::HeightProperty, $null)
    $t.Width = if ($sel) { $big } else { $base }; $t.Height = $t.Width * 1.5
    $t.Margin = '0,0,14,0'
    if ($cfg.view -eq 'Grade') { $t.Width = $base; $t.Height = $base * 1.5; $t.Margin = '0,0,14,14' }
    if ($cfg.view -eq 'Lista') { $t.Width = 440; $t.Height = 54; $t.Margin = '0,0,0,6' }
    $t.BorderBrush = if ($sel) { '#00F0FF' } else { 'Transparent' }
    $t.Visibility = if (Test-Match $g) { 'Visible' } else { 'Collapsed' }
    if ((Test-Match $g) -and $k -lt $script:i) { $before++ }
    if ($sel -and $cfg.anim -and $cfg.view -notin 'Lista', 'Grade') {
      $glow = New-Object Windows.Media.SolidColorBrush([Windows.Media.ColorConverter]::ConvertFromString('#00F0FF'))
      $ca = New-Object Windows.Media.Animation.ColorAnimation([Windows.Media.ColorConverter]::ConvertFromString('#FF2A6D'), [Windows.Duration][TimeSpan]::FromSeconds(0.9))
      [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($ca, 20); $ca.AutoReverse = $true; $ca.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
      $glow.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty, $ca); $t.BorderBrush = $glow
    }
    [void]$ui.Row.Children.Add($t)
    if ($sel -and $cfg.anim -and $cfg.view -notin 'Lista', 'Grade') {
      Start-Anim $t ([Windows.FrameworkElement]::WidthProperty) $base $big 120
      Start-Anim $t ([Windows.FrameworkElement]::HeightProperty) ($base * 1.5) ($big * 1.5) 120
    }
  }
  $logo = $null; $hero = $null
  if ($games.Count) {
    $g = $games[$script:i]
    $logo = Get-Img (Find-Art $g 'logo') 800
    $hero = Get-Img (Find-Art $g 'hero') 1600
    $ui.Name.Text = $g.name
    if ($cfg.view -eq 'Lista') { $ui.Scroll.ScrollToVerticalOffset([Math]::Max(0, ($before - 3) * 52)) }
    elseif ($cfg.view -eq 'Grade') { $ui.Scroll.UpdateLayout(); $ui.Row.Children[$script:i].BringIntoView() }
    else { $ui.Scroll.ScrollToHorizontalOffset([Math]::Max(0, ($before - 1) * ($base + 14))) }
  } else { $ui.Name.Text = 'Adicione seu primeiro jogo' }
  $ui.Logo.Source = $logo
  if ($cfg.anim) { Start-Slide $ui.Logo 0 30 300 0; Start-Slide $ui.Badge -40 0 300 80 }
  $ui.Hint.Text = "$($cfg.kLeft) / $($cfg.kRight)  escolher     $($cfg.kPlay)  jogar     $($cfg.kMenu)  opções     Ctrl+Alt+$($cfg.kBack)  voltar"
  $ui.Count.Text = if ($games.Count -eq 1) { '1 jogo' } else { "$($games.Count) jogos" }
  if ($cfg.anim) {
    $slide = New-Object Windows.Media.TranslateTransform; $ui.NameBar.RenderTransform = $slide
    Start-Anim $slide ([Windows.Media.TranslateTransform]::XProperty) -80 0 180
  }
  $icon = $null; $plat = $null
  if ($games.Count) {
    $icon = Get-Icon $g; $plat = Get-Platform $g
    if (-not $hero) { $hero = Get-Img (Find-Art $g 'cover') 1920 }
    if (-not $hero) { $hero = $icon }
  }
  $ui.Icon.Source = $icon; $ui.Plat.Text = $plat
  $win.FindName('Horas').Text = if ($games.Count) { "$($g.name)`n$(Get-Hours $g)" } else { '' }
  if ($plat -and $g.seconds) { $ui.Plat.Text = "$plat   •   $([Math]::Floor($g.seconds / 3600)) h $([Math]::Floor($g.seconds % 3600 / 60)) min jogados" }
  $ui.Badge.Visibility = if ($plat) { 'Visible' } else { 'Collapsed' }
  if ($plat) { $ui.Badge.Background = $platforms[$plat] }
  if ($cfg.performance) { $hero = $null }
  $ui.Bg.Source = $hero
  Set-Theme $hero
  if ($cfg.anim) { Start-Anim $ui.Bg ([Windows.UIElement]::OpacityProperty) 0 1 250 }
  Select-Preview
}

function Show-Tabs {
  $ui.Tabs.Children.Clear()
  foreach ($name in $ui.Filter.Items) {
    if ($name -ne 'Todos' -and $name -ne 'Favoritos' -and -not ($games | Where-Object { (Get-Platform $_) -eq $name })) { continue }
    $x = New-Object Windows.Controls.Border; $x.Tag = $name; $x.Background = 'Transparent'; $x.Cursor = 'Hand'; $x.Padding = '4,6'; $x.Margin = '0,0,22,0'; $x.BorderThickness = '0,0,0,3'
    $l = New-Object Windows.Controls.TextBlock; $l.Text = $name.ToUpper(); $l.FontSize = 20; $l.FontWeight = 'Bold'; $l.Foreground = '#B8BCC8'; $x.Child = $l; $x.BorderBrush = 'Transparent'
    if ($name -eq $ui.Filter.SelectedItem) { $l.Foreground = 'White'; $x.BorderBrush = '#1A9FFF' }
    $x.Add_MouseLeftButtonUp({ param($s, $e) $ui.Filter.SelectedItem = $s.Tag })
    [void]$ui.Tabs.Children.Add($x)
  }
}
function Switch-Tab($step) {
  $names = @($ui.Tabs.Children | ForEach-Object { $_.Tag })
  if ($names.Count) { $ui.Filter.SelectedItem = $names[([array]::IndexOf($names, $ui.Filter.SelectedItem) + $step + $names.Count) % $names.Count] }
}
function Start-Loop($el, $prop, $from, $to, $sec) {
  $a = New-Object Windows.Media.Animation.DoubleAnimation($from, $to, [Windows.Duration][TimeSpan]::FromSeconds($sec))
  $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
  [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($a, 24)
  $el.BeginAnimation($prop, $a)
}
function Start-Slide($el, $x, $y, $ms, $delay) {
  $move = New-Object Windows.Media.TranslateTransform; $el.RenderTransform = $move
  foreach ($pair in @(@([Windows.Media.TranslateTransform]::XProperty, $x), @([Windows.Media.TranslateTransform]::YProperty, $y))) {
    $a = New-Object Windows.Media.Animation.DoubleAnimation($pair[1], 0, [Windows.Duration][TimeSpan]::FromMilliseconds($ms))
    $a.BeginTime = [TimeSpan]::FromMilliseconds($delay); $a.EasingFunction = New-Object Windows.Media.Animation.CubicEase
    $move.BeginAnimation($pair[0], $a)
  }
}
function Start-Entrance {
  if (-not $cfg.anim) { return }
  $n = 0
  foreach ($t in $ui.Row.Children) { if ($t.Visibility -eq 'Visible' -and $n -lt 12) { Start-Slide $t 0 90 400 ($n * 60); $n++ } }
  $n = 0
  foreach ($x in $ui.Tabs.Children) { Start-Slide $x -60 0 350 ($n * 50); $n++ }
}
function Start-Motion {
  if (-not $cfg.anim) { $ui.Bg.RenderTransform = $null; $ui.Play.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); return }
  Start-Loop $ui.Play ([Windows.UIElement]::OpacityProperty) 1 0.75 0.9
  if ($cfg.performance) { $ui.Bg.RenderTransform = $null; return }
  $zoom = New-Object Windows.Media.ScaleTransform(1, 1); $ui.Bg.RenderTransformOrigin = '0.5,0.5'; $ui.Bg.RenderTransform = $zoom
  [Windows.Media.RenderOptions]::SetBitmapScalingMode($ui.Bg, 'LowQuality')
}
function Play-Riff($volume) {
  try {
    if ($script:riff) { $script:riff.Close() }
    $script:riff = New-Object Windows.Media.MediaPlayer
    $script:riff.Open([Uri]"$appDir\guitar.wav"); $script:riff.Volume = $volume / 100; $script:riff.Play()
  } catch { Write-Log "Som: $_" }
}
function Show-Splash {
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; Set-OnScreen $w; $w.Background = '#07070D'; $w.Topmost = $true; $w.FontFamily = $win.FontFamily
  $p = New-Object Windows.Controls.StackPanel; $p.VerticalAlignment = 'Center'; $p.HorizontalAlignment = 'Center'; $w.Content = $p
  $logo = New-Object Windows.Controls.Image; $logo.Source = $big; $logo.Width = 220; $logo.Height = 220; $logo.RenderTransformOrigin = '0.5,0.5'
  $text = New-Object Windows.Controls.TextBlock; $text.Text = 'G D V'; $text.FontSize = 96; $text.Foreground = '#E6C877'; $text.HorizontalAlignment = 'Center'
  [void]$p.Children.Add($logo); [void]$p.Children.Add($text)
  $zoom = New-Object Windows.Media.ScaleTransform(1, 1); $logo.RenderTransform = $zoom
  Start-Anim $zoom ([Windows.Media.ScaleTransform]::ScaleXProperty) 3 1 700
  Start-Anim $zoom ([Windows.Media.ScaleTransform]::ScaleYProperty) 3 1 700
  Start-Anim $logo ([Windows.UIElement]::OpacityProperty) 0 1 700
  Start-Slide $text -700 0 600 500
  if ($cfg.sounds) { Play-Riff $cfg.volStart }
  $end = New-Object Windows.Threading.DispatcherTimer; $end.Interval = [TimeSpan]::FromMilliseconds(3000); $end.Tag = $w
  $end.Add_Tick({ param($s, $e) $s.Stop(); $s.Tag.Close() }); $end.Start()
  $w.Add_MouseDown({ param($s, $e) $s.Close() })
  [void]$w.ShowDialog(); $end.Stop()
}
function Test-Match($g) {
  $f = "$($ui.Filter.SelectedItem)"
  ($g.name.IndexOf($ui.Search.Text, [StringComparison]::CurrentCultureIgnoreCase) -ge 0) -and
  ($f -eq '' -or $f -eq 'Todos' -or ($f -eq 'Favoritos' -and $g.favorite) -or (Get-Platform $g) -eq $f)
}
$sound = $null
try {
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter $ms; $count = 900
  $bw.Write([char[]]'RIFF'); $bw.Write([int](36 + $count * 2)); $bw.Write([char[]]'WAVEfmt '); $bw.Write([int]16); $bw.Write([int16]1); $bw.Write([int16]1)
  $bw.Write([int]22050); $bw.Write([int]44100); $bw.Write([int16]2); $bw.Write([int16]16); $bw.Write([char[]]'data'); $bw.Write([int]($count * 2))
  for ($n = 0; $n -lt $count; $n++) { $bw.Write([int16](2500 * (1 - $n / $count) * [Math]::Sin($n * 0.25))) }
  [IO.File]::WriteAllBytes("$dir\click.wav", $ms.ToArray())
  $sound = New-Object Windows.Media.MediaPlayer; $sound.Open([Uri]"$dir\click.wav")
} catch {}
function Move-Sel($d) {
  $k = $script:i
  for ($n = 0; $n -lt $games.Count; $n++) {
    $k = ($k + $d + $games.Count) % $games.Count
    if (Test-Match $games[$k]) { $script:i = $k; if ($cfg.sounds -and $sound) { $sound.Volume = $cfg.volNav / 100; $sound.Position = [TimeSpan]::Zero; $sound.Play() }; Show-Games; return }
  }
}

function Get-GameFolder($g) {
  if ($g.path -match '^steam://rungameid/(\d+)' -and $steamRoot) {
    $id = $Matches[1]; $libs = @($steamRoot)
    $libs += Select-String -Path (Join-Path $steamRoot 'steamapps\libraryfolders.vdf') -Pattern '"path"\s+"(.+)"' -ErrorAction SilentlyContinue | ForEach-Object { $_.Matches[0].Groups[1].Value.Replace('\\','\') }
    foreach ($lib in $libs) {
      $m = Join-Path $lib "steamapps\appmanifest_$id.acf"
      if (Test-Path $m) { $d = [regex]::Match((Get-Content $m -Raw), '"installdir"\s+"(.+?)"').Groups[1].Value; if ($d) { return Join-Path $lib "steamapps\common\$d" } }
    }
    return $null
  }
  $t = (Get-Target $g.path)[0]
  if ($t -like 'com.epicgames.launcher://*') {
    foreach ($f in Get-ChildItem "$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests\*.item" -ErrorAction SilentlyContinue) {
      $j = Get-Content $f -Raw | ConvertFrom-Json
      if ($t -match [regex]::Escape($j.AppName)) { return $j.InstallLocation }
    }
    return $null
  }
  if ($t -notlike '*.exe') { return $null }
  $folder = Split-Path $t
  $blocked = @($env:windir, "$env:windir\System32", $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:USERPROFILE, [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments'), "$env:USERPROFILE\Downloads")
  if ($folder.Length -le 3 -or $blocked -contains $folder) { return $t }
  $folder
}

function Get-GameProcs {
  if (-not $script:folder) { return }
  Get-Process | Where-Object { $_.Path -and ($_.Path -eq $script:folder -or $_.Path.StartsWith($script:folder.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) }
}

function Show-Window { $win.Show(); Set-WindowMode; $win.Topmost = $true; [void]$win.Activate(); $win.Topmost = $false }

$cfgFile = Join-Path $dir 'config.json'
$cfg = @{ nick = ''; videoVol = 40; videoMuted = $false; folders = @(); video = $true; ignored = @(); volStart = 70; volNav = 60; res = 'Automática'; splash = $true; layout = 'Tela cheia'; scale = 100; details = $true; intro = $true; pinHash = ''; pinStart = $false; kQuick = 'F1'; pQuick = 16384; size = 'Médio'; anim = $true; performance = $false; notify = $true; sgdbKey = ''; sounds = $true; pMenu = 32768; repo = ''; kLeft = 'Left'; kRight = 'Right'; kPlay = 'Return'; kHide = 'Escape'; kMenu = 'O'; kBack = 'B'; pLeft = 4; pRight = 8; pPlay = 4096; pHide = 8192; pBack = 48; fullscreen = $true; onLaunch = 'Esconder'; escHides = $true; confirmClose = $true; controller = $true; autoImport = $true; sort = 'Nome' }
if (Test-Path $cfgFile) { (Get-Content $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $cfg[$_.Name] = $_.Value } }
if (-not $cfg.v17) { $cfg.onLaunch = 'Minimizar'; $cfg.v17 = $true }
if (-not $cfg.v21) { $cfg.autoImport = $true; $cfg.v21 = $true }
if (-not $cfg.v30) { $cfg.video = $false; $cfg.details = $true; $cfg.v30 = $true; Remove-Item (Join-Path $dir 'video*.mp4') -ErrorAction SilentlyContinue }
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

function Set-Field($g, $name, $value) { $g | Add-Member -NotePropertyName $name -NotePropertyValue $value -Force; Save-Games }

function Sort-Games {
  if (-not $games.Count) { return }
  $current = $games[$script:i]
  $second = if ($cfg.sort -eq 'Jogados recentemente') { @{ Expression = { "$($_.last)" }; Descending = $true } } else { 'name' }
  $sorted = @($games | Sort-Object @{ Expression = { [bool]$_.favorite }; Descending = $true }, $second)
  $games.Clear(); $games.AddRange($sorted)
  $script:i = [Math]::Max(0, $games.IndexOf($current))
}

function Get-Area {
  $dpi = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero).DpiX / 96
  $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle
  $r = [System.Windows.Forms.Screen]::FromHandle($h).WorkingArea
  New-Object Windows.Rect(($r.X / $dpi), ($r.Y / $dpi), ($r.Width / $dpi), ($r.Height / $dpi))
}
function Set-OnScreen($w) {
  $a = Get-Area
  $w.WindowStartupLocation = 'Manual'; $w.WindowState = 'Normal'
  $w.Left = $a.X; $w.Top = $a.Y; $w.Width = $a.Width; $w.Height = $a.Height
}
function Update-Nick { $win.FindName('Nick').Text = if ($cfg.nick) { "Olá, $($cfg.nick)" } else { 'Definir seu nome' } }
$worker = {
  param($sync, $dir)
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
  function Save-Url($url, $file) {
    if (Test-Path $file) { return }
    try { (New-Object Net.WebClient).DownloadFile($url, "$file.tmp"); Move-Item "$file.tmp" $file -Force; $sync.changed++ }
    catch { Remove-Item "$file.tmp" -ErrorAction SilentlyContinue }
  }
  $catalog = @{}
  try {
    $raw = Get-Content "$env:ProgramData\Epic\EpicGamesLauncher\Data\Catalog\catcache.bin" -Raw -ErrorAction Stop
    foreach ($item in ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($raw)) | ConvertFrom-Json)) { foreach ($release in $item.releaseInfo) { $catalog[$release.appId] = $item.keyImages } }
  } catch {}
  $checked = [DateTime]::MinValue
  while (-not $sync.stop) {
    if ($sync.repo -and ([DateTime]::Now - $checked).TotalMinutes -ge 60) {
      $checked = [DateTime]::Now
      try { $sync.latest = (Invoke-RestMethod "https://api.github.com/repos/$($sync.repo)/releases/latest" -TimeoutSec 8).tag_name } catch {}
    }
    if (-not $sync.queue.Count) { Start-Sleep -Milliseconds 500; continue }
    $g = $sync.queue.Dequeue()
    try {
      $safe = $g.name -replace '[^\w]', '_'
      if ($g.path -match 'com\.epicgames\.launcher://apps/([^?]+)') {
        $app = [Uri]::UnescapeDataString($Matches[1]) -replace '^.*:', ''
        foreach ($pair in @(@('cover', 'DieselGameBoxTall'), @('hero', 'DieselGameBox'), @('logo', 'DieselGameBoxLogo'))) {
          $url = ($catalog[$app] | Where-Object { $_.type -eq $pair[1] } | Select-Object -First 1).url
          if ($url) { Save-Url $url (Join-Path $dir "epic_${app}_$($pair[0]).jpg") }
        }
      }
      if ($g.path -match '^steam://rungameid/(\d+)') { $id = $Matches[1] }
      else {
        $memo = Join-Path $dir "appid2_$safe.txt"
        if (Test-Path $memo) { $id = Get-Content $memo -TotalCount 1 }
        else {
          $name = $g.name -replace '[™®©]', '' -replace '(?i)\s*[-:]?\s*(sunset|deluxe|standard|definitive|ultimate|complete|gold|goty|premium|enhanced)(\s+edition)?\s*$', ''
          $plain = ($name -replace '[^\p{L}\p{Nd}]', '').ToLower()
          $items = (Invoke-RestMethod "https://store.steampowered.com/api/storesearch/?term=$([Uri]::EscapeDataString($name))&l=english&cc=us" -TimeoutSec 8).items
          $id = ($items | Where-Object { ($_.name -replace '[^\p{L}\p{Nd}]', '').ToLower().StartsWith($plain) } | Select-Object -First 1).id
          Set-Content $memo "$id"
        }
      }
      if (-not $id) { continue }
      foreach ($file in 'library_600x900.jpg', 'logo.png', 'library_hero.jpg') { Save-Url "https://cdn.cloudflare.steamstatic.com/steam/apps/$id/$file" (Join-Path $dir "${id}_$file") }
      $info = Join-Path $dir "info_$safe.json"
      if (-not (Test-Path $info)) {
        $data = (Invoke-RestMethod "https://store.steampowered.com/api/appdetails?appids=$id&l=brazilian" -TimeoutSec 8)."$id".data
        if ($data) { $data | Select-Object short_description, movies, screenshots, developers, genres | ConvertTo-Json -Depth 6 | Set-Content $info -Encoding UTF8; $sync.changed++ }
      }
    } catch { $sync.errors = "$($g.name): $_" }
  }
}
function Add-Queue { foreach ($g in @($games.ToArray())) { $sync.queue.Enqueue(@{ name = $g.name; path = $g.path }) } }
$sync = [hashtable]::Synchronized(@{ queue = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue)); changed = 0; stop = $false })
function Set-Nick {
  if ($script:connected) { $typed = Show-Keyboard 'Como quer ser chamado?' $cfg.nick; if ($null -ne $typed) { $cfg.nick = $typed.Trim(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8; Update-Nick }; return }
  Close-Preview
  $w = New-Object Windows.Window
  $w.Title = 'Seu nome ou nick'; $w.Width = 420; $w.SizeToContent = 'Height'; $w.ResizeMode = 'NoResize'; $w.Owner = $win; $w.WindowStartupLocation = 'CenterOwner'; $w.Background = '#0B0B12'; $w.FontFamily = $win.FontFamily
  $p = New-Object Windows.Controls.StackPanel; $p.Margin = 22; $w.Content = $p
  $label = New-Object Windows.Controls.TextBlock; $label.Text = 'Como quer ser chamado?'; $label.Foreground = 'White'; $label.FontSize = 22; [void]$p.Children.Add($label)
  $nameBox = New-Object Windows.Controls.TextBox; $nameBox.Text = $cfg.nick; $nameBox.MaxLength = 24; $nameBox.FontSize = 20; $nameBox.Padding = 6; $nameBox.Margin = '0,12'; $nameBox.Foreground = 'Black'; [void]$p.Children.Add($nameBox)
  $ok = New-Object Windows.Controls.Button; $ok.Style = $win.FindResource([Windows.Controls.Button]); $ok.Focusable = $true; $ok.Content = 'Salvar'; $ok.IsDefault = $true
  $ok.Add_Click({ $w.DialogResult = $true }); [void]$p.Children.Add($ok)
  $w.Add_PreviewKeyDown({ param($s, $e) if ("$($e.Key)" -eq 'Escape') { $s.Close() } })
  $w.Add_ContentRendered({ [void]$nameBox.Focus(); $nameBox.SelectAll() })
  $script:dialog = $w
  if ($w.ShowDialog()) { $cfg.nick = $nameBox.Text.Trim(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8; Update-Nick }
}
function Update-Fit {
  if ($cfg.layout -in 'Barra inferior', 'Canto' -or $win.ActualWidth -lt 100) { return }
  $fit = [double]$cfg.scale / 100 * [Math]::Max(0.45, [Math]::Min(2.0, [Math]::Min($win.ActualWidth / 1850, $win.ActualHeight / 1040)))
  $win.Content.Children[3].LayoutTransform = New-Object Windows.Media.ScaleTransform($fit, $fit)
}
$win.Add_SizeChanged({ Update-Fit })

