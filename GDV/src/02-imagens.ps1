# guarda o logo e o fundo de cada jogo, para procurar so uma vez
$script:shown = @{}
function Get-ShownArt($g) {
  $key = "$($g.path)|$($g.name)|$($g.cover)|$($g.logo)|$($g.hero)"
  if (-not $script:shown.ContainsKey($key)) {
    $t = [Diagnostics.Stopwatch]::StartNew()
    $logoPath = Find-Art $g 'logo'; $a = $t.ElapsedMilliseconds
    $logo = Get-Img $logoPath 800; $b = $t.ElapsedMilliseconds
    $heroPath = Find-Art $g 'hero'; $c = $t.ElapsedMilliseconds
    $hero = Get-Img $heroPath 1600
    if (-not $hero) { $hero = Get-Img (Find-Art $g 'cover') 1920 }
    if ($t.ElapsedMilliseconds -gt 300) { Write-Log "Detalhe das imagens ($($g.name)): achar logo $a; abrir logo $b; achar fundo $c; fim $($t.ElapsedMilliseconds) | logo=$logoPath | fundo=$heroPath" }
    $script:shown[$key] = @{ logo = $logo; hero = $hero }
  }
  $script:shown[$key]
}
function Show-Art {
  $script:action = 'carregar imagens'; $clock = [Diagnostics.Stopwatch]::StartNew(); $steps = ''
  $logo = $null; $hero = $null
  if ($games.Count) {
    $g = $games[$script:i]
    $found = Get-ShownArt $g; $logo = $found.logo; $hero = $found.hero
    $ui.Name.Text = $g.name
  } else { $ui.Name.Text = 'Adicione seu primeiro jogo' }
  $steps += "imagens $($clock.ElapsedMilliseconds); "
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
    if (-not $hero) { $hero = $icon }
  }
  $ui.Icon.Source = $icon; $ui.Plat.Text = $plat
  $steps += "icone $($clock.ElapsedMilliseconds); "
  $win.FindName('Horas').Text = if ($games.Count) { "$($g.name)`n$(Get-Hours $g)" } else { '' }
  if ($plat -and $g.seconds) { $ui.Plat.Text = "$plat   •   $([Math]::Floor($g.seconds / 3600)) h $([Math]::Floor($g.seconds % 3600 / 60)) min jogados" }
  $steps += "horas $($clock.ElapsedMilliseconds); "
  $ui.Badge.Visibility = if ($plat) { 'Visible' } else { 'Collapsed' }
  if ($plat) { $ui.Badge.Background = $platforms[$plat] }
  $steps += "selo $($clock.ElapsedMilliseconds); "
  if ($cfg.performance) { $hero = $null }
  $ui.Bg.Source = $hero
  $steps += "fundo $($clock.ElapsedMilliseconds); "
  Set-Theme $hero
  $steps += "cor $($clock.ElapsedMilliseconds)"
  if ($cfg.anim) { Start-Anim $ui.Bg ([Windows.UIElement]::OpacityProperty) 0 1 250 }
  if ($clock.ElapsedMilliseconds -gt 300) { Write-Log "Lento: imagens ($($games[$script:i].name)), ms acumulados: $steps" }
}
$artTimer = New-Object Windows.Threading.DispatcherTimer
$artTimer.Interval = [TimeSpan]::FromMilliseconds(220)
$artTimer.Add_Tick({ $artTimer.Stop(); Show-Art })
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
    # so procura dentro da pasta do jogo se ela existir: sem isso o PowerShell 5.1 vasculha a pasta de cima inteira
    if (-not (Test-Path $f) -and (Test-Path -LiteralPath (Join-Path $cache $id) -PathType Container)) {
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
  if ($dark -eq $script:lastDark) { return }
  $script:lastDark = $dark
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
$script:hours = @{}
function Get-Hours($g) {
  $seg = [double]$g.seconds
  if ($steamRoot -and $g.path -match '^steam://rungameid/(\d+)') {
    $id = $Matches[1]
    if ($script:hours.ContainsKey($id)) { $seg = [Math]::Max($seg, $script:hours[$id]) } else {
    $steam = 0
    if ($null -eq $script:vdf) { $script:vdf = @(Get-ChildItem (Join-Path $steamRoot 'userdata\*\config\localconfig.vdf') -ErrorAction SilentlyContinue | ForEach-Object { Get-Content $_.FullName -Raw -Encoding UTF8 }) }
    foreach ($v in $script:vdf) {
      if ($v -match "(?s)`"$id`"\s*\{.{0,800}?`"Playtime`"\s+`"(\d+)`"") { $steam = [Math]::Max($steam, [double]$Matches[1] * 60) }
    }
    $script:hours[$id] = $steam; $seg = [Math]::Max($seg, $steam)
    }
  }
  "$([Math]::Floor($seg / 3600)) h $([Math]::Floor($seg % 3600 / 60)) min jogados"
}
function Show-Games {
  $script:action = 'mostrar jogos'; $watchTime = [Diagnostics.Stopwatch]::StartNew()
  Show-GamesCore
  if ($watchTime.ElapsedMilliseconds -gt 300) { Write-Log "Lento: mostrar jogos levou $($watchTime.ElapsedMilliseconds) ms (jogo: $($games[$script:i].name))" }
}
# ---- genero, subgeneros (marcadores da Steam) e previa ao passar o mouse ----
$script:meta = @{}; $script:captions = @{}; $script:tagTried = @{}; $script:tagTask = $null
function Get-GameInfo($g) {
  if (-not $script:meta.ContainsKey($g.name)) {
    $d = Get-Details $g
    $genres = @($d.genres.description | Where-Object { $_ })
    $tags = @()
    $file = Join-Path $dir ('tags_' + (Get-Safe $g.name) + '.json')
    if (Test-Path $file) { try { $read = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json; $tags = @($read | Where-Object { $_ -and $genres -notcontains $_ }) } catch {} }
    $script:meta[$g.name] = @{ details = $d; genres = $genres; tags = $tags }
  }
  $script:meta[$g.name]
}
function Set-Caption($g) {
  $c = $script:captions[$g.name]; if (-not $c) { return }
  $info = Get-GameInfo $g
  $c[0].Text = @($info.genres | Select-Object -First 2) -join ' · '
  $c[1].Text = @($info.tags | Select-Object -First 3) -join ' · '
  # sem texto, nao mostra a faixa escura vazia
  foreach ($line in $c) { $line.Visibility = if ($line.Text -and $cfg.view -ne 'Lista') { 'Visible' } else { 'Collapsed' } }
}
function Set-Captions { foreach ($g in $games) { Set-Caption $g } }
function ConvertFrom-StorePage($html) {
  @([regex]::Matches($html, 'class="app_tag"[^>]*>\s*([^<]+?)\s*</a>') | ForEach-Object { [Net.WebUtility]::HtmlDecode($_.Groups[1].Value) } | Select-Object -First 8)
}
# baixa os marcadores um jogo por vez, sem travar a tela
$tagTimer = New-Object Windows.Threading.DispatcherTimer; $tagTimer.Interval = [TimeSpan]::FromSeconds(2)
$tagTimer.Add_Tick({
  if ($script:tagTask) {
    if (-not $script:tagTask.IsCompleted) { return }
    $task = $script:tagTask; $g = $script:tagGame; $script:tagTask = $null
    if ($task.IsFaulted -or $task.IsCanceled) { return }
    try {
      ConvertTo-Json -InputObject @(ConvertFrom-StorePage $task.Result) | Set-Content (Join-Path $dir ('tags_' + (Get-Safe $g.name) + '.json')) -Encoding UTF8
      $script:meta.Remove($g.name); Set-Caption $g
    } catch { Write-Log "Marcadores de $($g.name): $_" }
    return
  }
  if ($script:runningGame) { return }
  foreach ($g in $games) {
    if ($script:tagTried[$g.name] -or (Test-Path (Join-Path $dir ('tags_' + (Get-Safe $g.name) + '.json')))) { continue }
    $id = Find-AppId $g; if (-not $id) { continue }
    $script:tagTried[$g.name] = $true
    try {
      [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
      $wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8
      $wc.Headers['Cookie'] = 'birthtime=0; wants_mature_content=1; lastagecheckage=1-0-1990'
      $script:tagGame = $g; $script:tagTask = $wc.DownloadStringTaskAsync("https://store.steampowered.com/app/$id/?l=brazilian")
    } catch { Write-Log "Marcadores de $($g.name): $_" }
    return
  }
})
$tagTimer.Start()

$script:peek = $null; $script:peekView = $null; $script:peekTile = $null; $script:peekAction = ''; $script:peekPage = 0
function Close-Peek {
  $hoverTimer.Stop(); $peekTimer.Stop()
  if ($script:peek -and $script:peek.IsVisible) {
    $active = $script:peek.IsActive
    try { $script:peekView.Source = [Uri]'about:blank' } catch {}
    $script:peek.Hide(); if ($active) { [void]$win.Activate() }
  }
}
function Test-Cursor($element) {
  if (-not $element -or -not $element.IsVisible) { return $false }
  $a = $element.PointToScreen((New-Object Windows.Point 0, 0)); $b = $element.PointToScreen((New-Object Windows.Point $element.ActualWidth, $element.ActualHeight))
  $m = [System.Windows.Forms.Cursor]::Position
  $m.X -ge $a.X -and $m.X -le $b.X -and $m.Y -ge $a.Y -and $m.Y -le $b.Y
}
function New-PeekWindow {
  $w = New-Object Windows.Window
  $w.WindowStyle = 'None'; $w.ResizeMode = 'NoResize'; $w.ShowInTaskbar = $false; $w.ShowActivated = $false; $w.Owner = $win; $w.Width = 440; $w.Height = 470; $w.Background = '#060B18'; $w.BorderBrush = '#00F0FF'; $w.BorderThickness = 1
  $view = New-Object Microsoft.Web.WebView2.WinForms.WebView2
  $options = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
  # as mesmas opcoes da pagina do jogo: o WebView2 exige isso para a mesma pasta
  $options.UserDataFolder = Join-Path $dir 'web'; $options.AdditionalBrowserArguments = '--autoplay-policy=no-user-gesture-required'
  $view.CreationProperties = $options
  $view.Add_CoreWebView2InitializationCompleted({ param($s, $e) if (-not $e.IsSuccess) { Write-Log "Prévia: $($e.InitializationException.Message)" } })
  $view.Add_WebMessageReceived({ param($s, $e) $script:peekAction = $e.TryGetWebMessageAsString() })
  $wrap = New-Object System.Windows.Forms.Integration.WindowsFormsHost; $wrap.Child = $view; $w.Content = $wrap
  $script:peek = $w; $script:peekView = $view
}
function Show-Peek($tile) {
  $g = $games[$tile.Tag]; if (-not $g) { return }
  $info = Get-GameInfo $g; $d = $info.details
  if (-not $script:peek) { New-PeekWindow }
  $movie = @($d.movies) | Where-Object { $_.hls_h264 } | Select-Object -First 1
  $hero = Find-Art $g 'hero'; $image = if ($hero) { ([Uri]$hero).AbsoluteUri }
  $tags = (@($info.genres) + @($info.tags) | Select-Object -First 7 | ForEach-Object { "<i>$(ConvertTo-Text $_)</i>" }) -join ''
  $date = if ($d.release_date.date) { "<small>Lançamento: $(ConvertTo-Text $d.release_date.date)</small>" }
  $media = if ($movie) { '<video id="v" muted autoplay loop playsinline></video>' } else { "<img src='$image' onerror='this.remove()'>" }
  $play = if ($movie) { "const v=document.getElementById('v'),u='$($movie.hls_h264)';v.muted=true;if(window.Hls&&Hls.isSupported()){const h=new Hls();h.loadSource(u);h.attachMedia(v)}else v.src=u;" }
  $html = @"
<!doctype html><html lang="pt-BR"><meta charset="utf-8"><style>
body{margin:0;background:#060b18;color:#acb2b8;font:14px Segoe UI,sans-serif;overflow:hidden;cursor:pointer}
.m{aspect-ratio:16/9;background:#000}.m>*{width:100%;height:100%;object-fit:cover}
div.t{padding:10px 14px}h2{margin:0;color:#00f0ff;font-size:18px;text-transform:uppercase;letter-spacing:1px}p{display:-webkit-box;-webkit-line-clamp:4;-webkit-box-orient:vertical;overflow:hidden;color:#c6d4df}
i{display:inline-block;background:#67c1f533;color:#67c1f5;border-radius:2px;padding:2px 7px;margin:0 4px 4px 0;font-style:normal;font-size:12px}
</style><div class="m">$media</div><div class="t"><h2>$(ConvertTo-Text $g.name)</h2>$date<p>$(ConvertTo-Text $d.short_description)</p>$tags</div>
<script src="https://cdn.jsdelivr.net/npm/hls.js@1.5.17/dist/hls.min.js"></script>
<script>$play
const send=m=>window.chrome.webview.postMessage(m);
onclick=()=>send('open'); oncontextmenu=e=>{e.preventDefault();send('menu')};</script></html>
"@
  # alterna entre dois arquivos para o WebView2 sempre recarregar
  $script:peekPage = 1 - $script:peekPage
  $file = Join-Path $dir "hover$($script:peekPage).html"
  Set-Content $file $html -Encoding UTF8
  # centraliza sobre o cartaz, sem sair da janela
  $scale = [Windows.PresentationSource]::FromVisual($win).CompositionTarget.TransformFromDevice
  $pos = $scale.Transform($tile.PointToScreen((New-Object Windows.Point 0, 0)))
  $start = $scale.Transform($win.PointToScreen((New-Object Windows.Point 0, 0)))
  $script:peek.Left = [Math]::Max($start.X, [Math]::Min($pos.X + ($tile.ActualWidth - $script:peek.Width) / 2, $start.X + $win.ActualWidth - $script:peek.Width))
  $script:peek.Top = [Math]::Max($start.Y, [Math]::Min($pos.Y - 20, $start.Y + $win.ActualHeight - $script:peek.Height))
  $script:peekAction = ''; $script:peekTile = $tile
  $script:peekView.Source = [Uri]$file
  $script:peek.Show(); $peekTimer.Start()
}
# so abre se o mouse ficar parado no cartaz por meio segundo
$hoverTimer = New-Object Windows.Threading.DispatcherTimer; $hoverTimer.Interval = [TimeSpan]::FromMilliseconds(600)
$hoverTimer.Add_Tick({
  $hoverTimer.Stop()
  if (-not $script:web -or $cfg.performance -or -not $win.IsActive -or ($script:dialog -and $script:dialog.IsVisible) -or ($script:menu -and $script:menu.IsOpen) -or $script:runningGame) { return }
  if (Test-Cursor $script:hoverTile) { try { Show-Peek $script:hoverTile } catch { Write-Log "Prévia: $_"; Close-Peek } }
})
$peekTimer = New-Object Windows.Threading.DispatcherTimer; $peekTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$peekTimer.Add_Tick({
  $action = $script:peekAction; $script:peekAction = ''
  if ($action) {
    $k = $script:peekTile.Tag; Close-Peek; $script:i = $k; Show-Games
    if ($action -eq 'menu') { Show-GameMenu -AtMouse } else { Start-Game }
    return
  }
  if (-not ($win.IsActive -or $script:peek.IsActive) -or ($script:dialog -and $script:dialog.IsVisible) -or -not ((Test-Cursor $script:peekTile) -or (Test-Cursor $script:peek.Content))) { Close-Peek }
})

function Show-GamesCore {
  Close-Peek
  $script:lastMove = Get-Date; 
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
      $t.Margin = '0,0,14,0'; $t.CornerRadius = 0; $t.VerticalAlignment = 'Top'; $t.Cursor = 'Hand'; $t.BorderThickness = 3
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
      $t.Add_MouseEnter({ param($s, $e) $script:hoverTile = $s; $hoverTimer.Stop(); $hoverTimer.Start() })
      $t.Add_MouseLeave({ $hoverTimer.Stop() })
      $t.Add_PreviewMouseDown({ Close-Peek })
      $t.Add_MouseLeftButtonDown({ param($s, $e) if ($e.ClickCount -ge 2) { if (-not $cfg.details) { Start-Game } } else { $script:i = $s.Tag; Show-Games; if ($cfg.details) { Start-Game } } })
      $t.Add_MouseRightButtonUp({ param($s, $e) $e.Handled = $true; $script:i = $s.Tag; Show-Games; Show-GameMenu -AtMouse })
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
    # cartaz em cima, genero e subgeneros embaixo
    $box = $t.Parent
    if (-not $box) {
      $box = New-Object Windows.Controls.StackPanel; $box.VerticalAlignment = 'Top'; [void]$box.Children.Add($t)
      foreach ($style in @(@('#00F0FF', 15), @('#FFFFFF', 14))) {
        $line = New-Object Windows.Controls.TextBlock; $line.Foreground = $style[0]; $line.FontSize = $style[1]; $line.TextWrapping = 'Wrap'; $line.MaxHeight = 44; $line.Background = '#E6060B18'; $line.Padding = '6,2'; $line.TextTrimming = 'CharacterEllipsis'; $line.HorizontalAlignment = 'Left'
        [void]$box.Children.Add($line)
      }
    }
    $box.Margin = $t.Margin; $t.Margin = '0'; $box.Visibility = $t.Visibility
    $flat = $cfg.performance -or $cfg.view -eq 'Lista'
    # volume 3D feito com borda grossa embaixo e a direita: nao embaca como as sombras
    if (-not $flat) {
      $t.BorderThickness = if ($sel) { '3,3,10,10' } else { '1,1,7,7' }
      $t.BorderBrush = if ($sel) { '#00F0FF' } else { '#005F73' }
    }
    # espaco para o volume nao encostar no cartaz vizinho nem no texto
    if ($cfg.view -ne 'Lista') { $box.Margin = "0,6,$($box.Margin.Right + 10),$($box.Margin.Bottom)"; $box.Children[1].Margin = '0,14,0,0' } else { $box.Children[1].Margin = '0' }
    foreach ($line in $box.Children[1], $box.Children[2]) { $line.Width = $t.Width; $line.Visibility = if ($cfg.view -eq 'Lista') { 'Collapsed' } else { 'Visible' } }
    $script:captions[$g.name] = @($box.Children[1], $box.Children[2]); Set-Caption $g
    [void]$ui.Row.Children.Add($box)
    if ($sel -and $cfg.anim -and $cfg.view -notin 'Lista', 'Grade') {
      Start-Anim $t ([Windows.FrameworkElement]::WidthProperty) $base $big 120
      Start-Anim $t ([Windows.FrameworkElement]::HeightProperty) ($base * 1.5) ($big * 1.5) 120
    }
  }
  # a altura segue o tamanho das capas, para o nome do jogo selecionado caber inteiro
  $big = @{ 'Pequeno' = 144; 'Médio' = 180; 'Grande' = 200 }[$cfg.size]
  $ui.Scroll.Parent.RowDefinitions[1].Height = New-Object Windows.GridLength ($big * 1.5 + 150)
  if ($games.Count) {
    $g = $games[$script:i]; $ui.Name.Text = $g.name
    if ($cfg.view -eq 'Lista') { $ui.Scroll.ScrollToVerticalOffset([Math]::Max(0, ($before - 3) * 52)) }
    elseif ($cfg.view -eq 'Grade') { $ui.Scroll.UpdateLayout(); $ui.Row.Children[$script:i].BringIntoView() }
    else { $ui.Scroll.ScrollToHorizontalOffset([Math]::Max(0, ($before - 1) * ($base + 24))) }
  } else { $ui.Name.Text = 'Adicione seu primeiro jogo' }
  $artTimer.Stop(); $artTimer.Start()
}

function Show-Tabs {
  $ui.Tabs.Children.Clear()
  foreach ($name in $ui.Filter.Items) {
    if ($name -ne 'Todos' -and $name -ne 'Favoritos' -and -not ($games | Where-Object { (Get-Platform $_) -eq $name })) { continue }
    $x = New-Object Windows.Controls.Border; $x.Tag = $name; $x.Background = 'Transparent'; $x.Cursor = 'Hand'; $x.Padding = '4,6'; $x.Margin = '0,0,22,0'; $x.BorderThickness = '0,0,0,3'
    $l = New-Object Windows.Controls.TextBlock; $l.Text = $name.ToUpper(); $l.FontFamily = $script:titleFont; $l.FontSize = 15; $l.FontWeight = 'Bold'; $l.Foreground = '#C9D6EA'; $x.Child = $l; $x.BorderBrush = 'Transparent'
    if ($name -eq $ui.Filter.SelectedItem) { $l.Foreground = '#00F0FF'; $x.BorderBrush = '#00F0FF' }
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

$script:procsAt = [DateTime]::MinValue
function Get-GameProcs {
  if (-not $script:folder -or -not $script:runningGame) { return }
  if (((Get-Date) - $script:procsAt).TotalSeconds -lt 2.5 -and $script:procsFor -eq $script:folder) { return $script:procs }
  $script:procsAt = Get-Date; $script:procsFor = $script:folder
  $script:procs = @(Get-Process | Where-Object { $_.Path -and ($_.Path -eq $script:folder -or $_.Path.StartsWith($script:folder.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) })
  $script:procs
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
        if ($data) { $data | Select-Object short_description, movies, screenshots, developers, genres, release_date | ConvertTo-Json -Depth 6 | Set-Content $info -Encoding UTF8; $sync.changed++ }
      }
    } catch { $sync.errors = "$($g.name): $_" }
  }
}
function Add-Queue { foreach ($g in @($games.ToArray())) { $sync.queue.Enqueue(@{ name = $g.name; path = $g.path }) } }
$sync = [hashtable]::Synchronized(@{ queue = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue)); changed = 0; stop = $false })
function Set-Nick {
  if ($script:connected) { $typed = Show-Keyboard 'Como quer ser chamado?' $cfg.nick; if ($null -ne $typed) { $cfg.nick = $typed.Trim(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8; Update-Nick }; return }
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

