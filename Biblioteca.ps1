Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, Microsoft.VisualBasic
trap { Add-Content (Join-Path $env:APPDATA 'MinhaBiblioteca\gdv.log') "$(Get-Date -Format s) $_ $($_.ScriptStackTrace)" -ErrorAction SilentlyContinue; [System.Windows.MessageBox]::Show("Erro: $_") | Out-Null; continue }

$created = $false
$show = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::AutoReset, 'MinhaBibliotecaAbrir', [ref]$created)
if (-not $created) { [void]$show.Set(); return }

$dir = Join-Path $env:APPDATA 'MinhaBiblioteca'
New-Item -ItemType Directory -Force $dir | Out-Null
$db = Join-Path $dir 'jogos.json'
$script:games = New-Object System.Collections.ArrayList
$script:i = 0
$firstRun = -not (Test-Path $db)
if (-not $firstRun) {
  try { $data = Get-Content $db -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop }
  catch { $data = Get-Content "$db.bak" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json }
  foreach ($g in @($data)) { if ($g) { [void]$games.Add($g) } }
}
function Save-Games { if (Test-Path $db) { Copy-Item $db "$db.bak" -Force }; ConvertTo-Json -InputObject @($games.ToArray()) | Set-Content $db -Encoding UTF8 }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="GDV" WindowStyle="None" WindowState="Maximized" Background="#07070D" Foreground="White" FontFamily="Bahnschrift, Segoe UI">
 <Window.Resources><SolidColorBrush x:Key="Tema" Color="#CC1B2848"/>
  <Style TargetType="Button">
   <Setter Property="Focusable" Value="False"/><Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="{DynamicResource Tema}"/><Setter Property="FontWeight" Value="Bold"/>
   <Setter Property="Margin" Value="0,0,12,0"/><Setter Property="FontSize" Value="16"/><Setter Property="Cursor" Value="Hand"/><Setter Property="RenderTransformOrigin" Value="0.5,0.5"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
     <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="#00F0FF" BorderThickness="4,0,0,0" Padding="22,10" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform x:Name="sc"/></Border.RenderTransform><ContentPresenter HorizontalAlignment="Center"/></Border>
     <ControlTemplate.Triggers>
      <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleX" To="1.08" Duration="0:0:0.12"/><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleY" To="1.08" Duration="0:0:0.12"/></Storyboard></BeginStoryboard></EventTrigger>
      <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleX" To="1" Duration="0:0:0.2"/><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleY" To="1" Duration="0:0:0.2"/></Storyboard></BeginStoryboard></EventTrigger>
      <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF2A6D"/><Setter TargetName="b" Property="BorderThickness" Value="10,0,0,0"/></Trigger>
     </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 <Style x:Key="Menu" TargetType="ContextMenu"><Setter Property="Foreground" Value="White"/><Setter Property="FontSize" Value="15"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ContextMenu"><Border Background="{DynamicResource Tema}" BorderBrush="#40FFFFFF" BorderThickness="1" CornerRadius="12" Padding="6"><ItemsPresenter/></Border></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Item" TargetType="MenuItem"><Setter Property="Foreground" Value="White"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="MenuItem"><Border x:Name="b" Background="Transparent" CornerRadius="8" Padding="16,9"><ContentPresenter ContentSource="Header"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#33FFFFFF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid>
  <Image x:Name="Bg" Stretch="UniformToFill" HorizontalAlignment="Center" VerticalAlignment="Center"/>
  <Rectangle x:Name="Side"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#E6050A1C" Offset="0"/><GradientStop Color="#00050A1C" Offset="0.75"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Rectangle x:Name="Shade"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#B3050A1C" Offset="0"/><GradientStop Color="#00050A1C" Offset="0.4"/><GradientStop Color="#F2050A1C" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Grid Margin="64,32">
   <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="290"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Top"><Image x:Name="Brand" Width="46" Height="46"/><TextBlock Text="G D V" Foreground="#E6C877" FontSize="30" FontWeight="Bold" Margin="12,0,32,0" VerticalAlignment="Center"/><TextBlock x:Name="Count" FontSize="16" Opacity="0.6" VerticalAlignment="Center"/></StackPanel>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,0,100,0"><Border Background="#CC0B0B12" BorderBrush="#00F0FF" BorderThickness="0,0,0,3" CornerRadius="18,0,18,0" Padding="16,6"><StackPanel Orientation="Horizontal">
     <TextBlock x:Name="Lupa" Text="⌕" FontSize="28" Foreground="White" Background="Transparent" Cursor="Hand" ToolTip="Pesquisar" VerticalAlignment="Center" Margin="0,-4,0,0"/>
     <Grid x:Name="SearchBox" Visibility="Collapsed" Margin="10,0,0,0"><TextBlock x:Name="SearchHint" Text="Buscar jogo..." Opacity="0.5" FontSize="17" VerticalAlignment="Center" Margin="3,0,0,0" IsHitTestVisible="False"/>
      <TextBox x:Name="Search" Width="220" FontSize="17" Background="Transparent" Foreground="White" CaretBrush="#FCEE0A" BorderThickness="0" VerticalContentAlignment="Center">
       <TextBox.Triggers>
        <EventTrigger RoutedEvent="GotKeyboardFocus"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="Width" To="360" Duration="0:0:0.25"/></Storyboard></BeginStoryboard></EventTrigger>
        <EventTrigger RoutedEvent="LostKeyboardFocus"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="Width" To="220" Duration="0:0:0.25"/></Storyboard></BeginStoryboard></EventTrigger>
       </TextBox.Triggers></TextBox></Grid></StackPanel></Border><ComboBox x:Name="Filter" Visibility="Collapsed" Width="150" Margin="10,0,0,0" Foreground="Black"/></StackPanel>
   <TextBlock x:Name="Sys" Visibility="Collapsed" FontSize="13" Opacity="0.6" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,100,0"/>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,56,0,0"><Button x:Name="UpdBtn" Content="⟳ Atualizar" Margin="0,0,12,0" FontSize="14"/><Button x:Name="MenuBtn" Content="☰ Menu" Margin="0,0,12,0" FontSize="14"/>
    <Button x:Name="Min" Visibility="Collapsed" Content="—" Margin="0,0,4,0" FontSize="14"/><Button x:Name="CloseBtn" Visibility="Collapsed" Content="✕" Background="#FF2A6D" Foreground="White" Margin="0" FontSize="14"/>
   </StackPanel>
   <TextBlock x:Name="Clock" FontSize="26" FontWeight="Light" HorizontalAlignment="Right"/>
   <TextBlock x:Name="Nick" Cursor="Hand" ToolTip="Clique para mudar o nome" Foreground="#FCEE0A" FontSize="22" Margin="0,58,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Background="Transparent"/>
   <StackPanel x:Name="Tabs" Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="300,6,0,0"/>
   <ScrollViewer x:Name="Scroll" Grid.Row="1" Margin="0,16,0,0" HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Disabled">
    <WrapPanel x:Name="Row" Orientation="Horizontal" Margin="0,0,1800,0"/>
   </ScrollViewer>
   <Grid Grid.Row="2" Margin="0,0,0,36">
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <StackPanel VerticalAlignment="Bottom"><Image x:Name="Logo" Stretch="Uniform" MaxWidth="460" MaxHeight="120" HorizontalAlignment="Left" Margin="0,0,0,12"/>
    <Border x:Name="NameBar" Background="White" BorderBrush="#FF2A6D" BorderThickness="10,0,0,0" Padding="18,4,36,4" HorizontalAlignment="Left"><TextBlock x:Name="Name" Foreground="Black" FontSize="34" FontWeight="Bold" TextTrimming="CharacterEllipsis"/></Border></StackPanel>
    <StackPanel x:Name="VideoBox" Grid.RowSpan="2" HorizontalAlignment="Right" VerticalAlignment="Center" Visibility="Collapsed">
     <Border Width="500" Height="281" BorderBrush="#00F0FF" BorderThickness="2" Background="Black"><MediaElement x:Name="Video" LoadedBehavior="Manual" UnloadedBehavior="Stop" Stretch="Uniform"/></Border>
     <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,8,0,0">
      <Button x:Name="VPause" Content="PAUSAR" FontSize="13" Margin="0,0,4,0"/><Button x:Name="VMute" FontSize="13" Margin="0,0,4,0"/><Button x:Name="VDown" Content="VOL −" FontSize="13" Margin="0,0,4,0"/><Button x:Name="VUp" Content="VOL +" FontSize="13" Margin="0"/>
     </StackPanel></StackPanel>
    <StackPanel Grid.Row="1">
    <StackPanel Orientation="Horizontal" Margin="0,20,0,0" Visibility="Collapsed">
     <Image x:Name="Icon" Width="44" Height="44" Margin="0,0,14,0"/>
     <Border x:Name="Badge" CornerRadius="8" Padding="14,5" VerticalAlignment="Center"><TextBlock x:Name="Plat" FontSize="16" FontWeight="SemiBold"/></Border>
    </StackPanel>
    <StackPanel Orientation="Horizontal" Margin="0,20,0,0" Visibility="Collapsed">
     <Button x:Name="Stop" Content="Fechar jogo" Background="#FF2A6D" Foreground="White" Visibility="Collapsed"/>
     <Button x:Name="Play" Content="Jogar" Background="#FCEE0A" FontWeight="Bold" FontSize="20" MinWidth="240"/>
     <Button x:Name="Opts" Content="Opções do jogo"/><StackPanel Visibility="Collapsed"><Button x:Name="Cover" Content="Trocar capa"/><Button x:Name="LogoBtn" Content="Trocar logo"/><Button x:Name="HeroBtn" Content="Trocar fundo"/>
     <Button x:Name="Ren" Content="Renomear"/><Button x:Name="PlatBtn" Content="Mudar plataforma"/><Button x:Name="Del" Content="Remover"/></StackPanel>
    </StackPanel>
    </StackPanel>
   </Grid>
   <TextBlock x:Name="Hint" Grid.Row="3" HorizontalAlignment="Right" VerticalAlignment="Center" Opacity="0.55" FontSize="14"/>
   <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Left">
    <Viewbox Width="50" Height="62" Margin="0,0,6,0" IsHitTestVisible="False"><Canvas Width="80" Height="100"><Ellipse Canvas.Left="24" Canvas.Top="66" Width="32" Height="32" Fill="#22386E"/><Ellipse Canvas.Left="6" Canvas.Top="6" Width="68" Height="66" Fill="#4B2E83"/><Ellipse Canvas.Left="13" Canvas.Top="22" Width="54" Height="48" Fill="#FFE0C2"/><Path Data="M12,38 Q18,10 44,14 Q64,16 68,40 Q50,36 42,26 Q32,38 12,38 Z" Fill="#4B2E83"/><Ellipse Canvas.Left="23" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="47" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="25" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Ellipse Canvas.Left="49" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Path Data="M35,60 Q40,65 45,60" Stroke="#A0453A" StrokeThickness="2"/><Path Data="M10,44 Q10,2 40,2 Q70,2 70,44" Stroke="#00F0FF" StrokeThickness="6"/><Ellipse Canvas.Left="3" Canvas.Top="34" Width="14" Height="22" Fill="#00F0FF"/><Ellipse Canvas.Left="63" Canvas.Top="34" Width="14" Height="22" Fill="#00F0FF"/><Canvas.RenderTransform><TranslateTransform/></Canvas.RenderTransform><Canvas.Triggers><EventTrigger RoutedEvent="Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.Y)" From="0" To="-6" BeginTime="0:0:0" Duration="0:0:0.8" AutoReverse="True" RepeatBehavior="Forever"/></Storyboard></BeginStoryboard></EventTrigger></Canvas.Triggers></Canvas></Viewbox><Viewbox Width="50" Height="62" Margin="0,0,6,0" IsHitTestVisible="False"><Canvas Width="80" Height="100"><Ellipse Canvas.Left="24" Canvas.Top="66" Width="32" Height="32" Fill="#FCEE0A"/><Ellipse Canvas.Left="6" Canvas.Top="6" Width="68" Height="66" Fill="#FF2A6D"/><Ellipse Canvas.Left="13" Canvas.Top="22" Width="54" Height="48" Fill="#FFE0C2"/><Path Data="M12,38 Q18,10 44,14 Q64,16 68,40 Q50,36 42,26 Q32,38 12,38 Z" Fill="#FF2A6D"/><Ellipse Canvas.Left="23" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="47" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="25" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Ellipse Canvas.Left="49" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Path Data="M35,60 Q40,65 45,60" Stroke="#A0453A" StrokeThickness="2"/><Polygon Points="10,28 14,0 34,12" Fill="#FF2A6D"/><Polygon Points="70,28 66,0 46,12" Fill="#FF2A6D"/><Canvas.RenderTransform><TranslateTransform/></Canvas.RenderTransform><Canvas.Triggers><EventTrigger RoutedEvent="Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.Y)" From="0" To="-6" BeginTime="0:0:0.4" Duration="0:0:0.8" AutoReverse="True" RepeatBehavior="Forever"/></Storyboard></BeginStoryboard></EventTrigger></Canvas.Triggers></Canvas></Viewbox><TextBlock x:Name="Horas" FontSize="18" FontWeight="Bold" Foreground="White" VerticalAlignment="Center" Margin="10,0,0,0"/><StackPanel x:Name="Bar" Orientation="Horizontal" Visibility="Collapsed"><Button x:Name="ViewBtn" Content="Modo de ver"/><Button x:Name="AddBtn" Content="Adicionar jogo"/><Button x:Name="Steam" Content="Importar jogos"/><Button x:Name="Config" Content="Configurações"/><Button x:Name="Binds" Content="Controles"/><Button x:Name="Update" Content="Atualizar GDV" Background="#00F0FF" Visibility="Collapsed"/><Button x:Name="Quick" Content="Menu rápido"/><Button x:Name="Quit" Content="Sair"/>
   </StackPanel></StackPanel>
  </Grid>
 </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$appDir = Split-Path ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
if (Test-Path "$appDir\Rajdhani-Bold.ttf") { $win.FontFamily = New-Object Windows.Media.FontFamily((New-Object Uri("$appDir\")), './#Rajdhani') }
$ui = @{}
foreach ($n in 'Update','Quick','NameBar','Tabs','Min','CloseBtn','VideoBox','Video','VPause','VMute','VDown','VUp','Search','SearchHint','Filter','Sys','Binds','Hint','Brand','Count','Opts','Config','Bg','Side','Shade','Icon','Badge','Plat','Stop','PlatBtn','Logo','LogoBtn','HeroBtn','Clock','Scroll','Row','Name','Play','Cover','Ren','Del','AddBtn','Steam','Quit') { $ui[$n] = $win.FindName($n) }

Add-Type -AssemblyName System.Drawing
$steamRoot = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
$script:art = @{}

$script:imgs = @{}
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
function Find-AppId($g) {
  if ($g.path -match '^steam://rungameid/(\d+)') { return $Matches[1] }
  if ($script:ids.ContainsKey($g.name)) { return $script:ids[$g.name] }
  $memo = Join-Path $dir ('appid2_' + ($g.name -replace '[^\w]', '_') + '.txt')
  if (Test-Path $memo) { $found = Get-Content $memo -TotalCount 1; $script:ids[$g.name] = $found; return $found }
  if (-not (Test-Online)) { return $null }
  $found = $null
  try {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $name = $g.name -replace '[™®©]', '' -replace "(?i)\s*[-:–]?\s*(sunset|deluxe|standard|definitive|ultimate|complete|gold|goty|game of the year|digital|premium|enhanced|anniversary)(\s+edition)?\s*$", ''
    $plain = ($name -replace '[^\p{L}\p{Nd}]', '').ToLower()
    $items = (Invoke-RestMethod "https://store.steampowered.com/api/storesearch/?term=$([Uri]::EscapeDataString($name))&l=english&cc=us" -TimeoutSec 4).items
    $found = ($items | Where-Object { $other = ($_.name -replace '[^\p{L}\p{Nd}]', '').ToLower(); $other -eq $plain -or $other.StartsWith($plain) -or ($other.Length -gt 5 -and $plain.StartsWith($other)) } | Select-Object -First 1).id
    Set-Content $memo "$found"
  } catch { Write-Log "Busca de $($g.name): $_" }
  $script:ids[$g.name] = $found
  $found
}
$script:catalog = $null
function Get-EpicImage($g, $kind) {
  if ($g.path -notmatch 'com\.epicgames\.launcher://apps/([^?]+)') { return $null }
  $app = [Uri]::UnescapeDataString($Matches[1]) -replace '^.*:', ''
  $file = Join-Path $dir "epic_${app}_$kind.jpg"
  if (Test-Path $file) { return $file }
  if ($null -eq $script:catalog) {
    $script:catalog = @{}
    try {
      $raw = Get-Content "$env:ProgramData\Epic\EpicGamesLauncher\Data\Catalog\catcache.bin" -Raw -ErrorAction Stop
      foreach ($item in ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($raw)) | ConvertFrom-Json)) {
        foreach ($release in $item.releaseInfo) { $script:catalog[$release.appId] = $item.keyImages }
      }
    } catch { Write-Log "Catálogo da Epic: $_" }
  }
  $type = @{ cover = 'DieselGameBoxTall'; hero = 'DieselGameBox'; logo = 'DieselGameBoxLogo' }[$kind]
  $url = ($script:catalog[$app] | Where-Object { $_.type -eq $type } | Select-Object -First 1).url
  if (-not $url -or -not (Test-Online)) { return $null }
  try { [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; (New-Object Net.WebClient).DownloadFile($url, $file); return $file }
  catch { if (Test-Path $file) { Remove-Item $file }; Write-Log "Imagem da Epic: $_"; return $null }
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
    if (-not $f -or -not (Test-Path $f)) {
      $f = Join-Path $dir "${id}_$file"
      if (-not (Test-Path $f) -and -not (Test-Path "$f.none") -and (Test-Online)) {
        try { [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; (New-Object Net.WebClient).DownloadFile("https://cdn.cloudflare.steamstatic.com/steam/apps/$id/$file", $f) }
        catch { if (Test-Path $f) { Remove-Item $f }; if ("$_" -match '404') { New-Item "$f.none" -ItemType File -Force | Out-Null } }
      }
    }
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
  if ($script:previa) { $script:previaView.Dispose(); $script:previa.Close(); $script:previa = $null }
}
function Select-Preview {
  if ($games.Count -and $script:i -lt $ui.Row.Children.Count) { $script:hover = $ui.Row.Children[$script:i]; $hoverTimer.Stop(); $hoverTimer.Start() }
}
function Show-Preview($t) {
  if (-not $script:web -or -not $win.IsVisible -or $win.WindowState -eq 'Minimized' -or -not $win.IsActive -or $script:launching -or ($script:menu -and $script:menu.IsOpen) -or $t.Tag -ge $games.Count) { return }
  $g = $games[$t.Tag]
  try {
    if (-not $script:trailers.ContainsKey($g.name)) {
      $id = Find-AppId $g
      $script:trailers[$g.name] = if ($id) { (Invoke-RestMethod "https://store.steampowered.com/api/appdetails?appids=$id" -TimeoutSec 4)."$id".data.movies | Select-Object -First 1 }
    }
    $movie = $script:trailers[$g.name]
    if (-not $movie.hls_h264) { return }
    $nome = [Net.WebUtility]::HtmlEncode($g.name)
    $file = Join-Path $dir 'previa.html'
    Set-Content $file -Encoding UTF8 -Value "<!doctype html><meta charset=utf-8><body style='margin:0;background:#0b0f1a;color:white;font:bold 16px sans-serif;overflow:hidden'><div style='padding:10px'>$nome</div><video id=v autoplay muted loop playsinline style='width:100%'></video><script src='https://cdn.jsdelivr.net/npm/hls.js@1.5.17/dist/hls.min.js'></script><script>const v=document.getElementById('v'),u='$($movie.hls_h264)';if(window.Hls&&Hls.isSupported()){const h=new Hls();h.loadSource(u);h.attachMedia(v)}else v.src=u</script>"
    $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
    $w.WindowStyle = 'None'; $w.ResizeMode = 'NoResize'; $w.ShowInTaskbar = $false; $w.ShowActivated = $false; $w.Owner = $win; $w.Width = 440; $w.Height = 290; $w.Background = '#0B0F1A'
    $view = New-Object Microsoft.Web.WebView2.WinForms.WebView2
    $options = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
    $options.UserDataFolder = Join-Path $dir 'web'; $options.AdditionalBrowserArguments = '--autoplay-policy=no-user-gesture-required'
    $view.CreationProperties = $options
    $wrap = New-Object System.Windows.Forms.Integration.WindowsFormsHost; $wrap.Child = $view; $w.Content = $wrap
    $area = if ($win.WindowState -eq 'Maximized') { Get-Area } else { New-Object Windows.Rect($win.Left, $win.Top, $win.ActualWidth, $win.ActualHeight) }
    $lado = $cfg.view -in 'Lista', 'Grade'
    $w.WindowStartupLocation = 'Manual'
    $w.Left = $area.Left + $area.Width * $(if ($lado) { 0.05 } else { 0.6 })
    $w.Top = $area.Top + $area.Height * $(if ($lado) { 0.2 } else { 0.48 })
    $script:previa = $w; $script:previaView = $view
    $w.Show()
    $view.Source = [Uri]$file
  } catch { Write-Log "Prévia: $_" }
}
$script:trailers = @{}
$hoverTimer = New-Object Windows.Threading.DispatcherTimer
$hoverTimer.Interval = [TimeSpan]::FromMilliseconds(600)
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
  Start-Loop $zoom ([Windows.Media.ScaleTransform]::ScaleXProperty) 1 1.08 14
  Start-Loop $zoom ([Windows.Media.ScaleTransform]::ScaleYProperty) 1 1.08 14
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
function Set-Nick {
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

function Set-WindowMode {
  $area = Get-Area
  $compact = $cfg.layout -eq 'Barra inferior' -or $cfg.layout -eq 'Canto'
  $f = [double]$cfg.scale / 100
  if ($compact) { $f *= 0.6 }
  $win.WindowState = 'Normal'
  $win.WindowStyle = if ($cfg.layout -eq 'Janela') { 'SingleBorderWindow' } else { 'None' }
  $win.Content.Children[3].LayoutTransform = New-Object Windows.Media.ScaleTransform($f, $f)
  $ui.Logo.MaxHeight = if ($compact) { 60 } else { 120 }
  $ui.Name.FontSize = if ($compact) { 24 } else { 34 }
  $ui.Hint.Visibility = if ($compact) { 'Collapsed' } else { 'Visible' }
  if ($compact) {
    $win.Height = [Math]::Min($area.Height, 780 * $f)
    $win.Width = if ($cfg.layout -eq 'Canto') { [Math]::Min($area.Width, 1400 * $f) } else { $area.Width }
    $win.Left = $area.Right - $win.Width; $win.Top = $area.Bottom - $win.Height
  } elseif ($cfg.res -match '^(\d+)x(\d+)$') {
    $dpi = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero).DpiX / 96
    $win.Width = [Math]::Min($area.Width, [int]$Matches[1] / $dpi); $win.Height = [Math]::Min($area.Height, [int]$Matches[2] / $dpi)
    $win.Left = $area.Left + ($area.Width - $win.Width) / 2; $win.Top = $area.Top + ($area.Height - $win.Height) / 2
    $fit = $f * [Math]::Max(0.45, [Math]::Min($win.Width / 1850, $win.Height / 1040))
    $win.Content.Children[3].LayoutTransform = New-Object Windows.Media.ScaleTransform($fit, $fit)
  } else { $win.WindowState = 'Maximized' }
  Update-Fit
}

function Add-MenuItem($menu, $text, $action) {
  $m = New-Object Windows.Controls.MenuItem; $m.Header = $text; $m.Style = $win.FindResource("Item"); $m.Add_Click($action); [void]$menu.Items.Add($m)
}

function Show-GameMenu {
  if (-not $games.Count) { return }
  $menu = New-Object Windows.Controls.ContextMenu; $menu.Style = $win.FindResource("Menu")
  $fav = if ($games[$script:i].favorite) { 'Remover dos favoritos' } else { 'Adicionar aos favoritos' }
  Add-MenuItem $menu $fav { Set-Field $games[$script:i] 'favorite' (-not $games[$script:i].favorite); Sort-Games; Show-Games }
  Add-MenuItem $menu 'Opções de inicialização...' {
    $v = [Microsoft.VisualBasic.Interaction]::InputBox('Argumentos (ex.: -windowed). Digite um espaço para limpar.', 'Opções de inicialização', "$($games[$script:i].args)")
    if ($v) { Set-Field $games[$script:i] 'args' $v.Trim() }
  }
  Add-MenuItem $menu 'Abrir pasta do jogo' {
    $f = Get-GameFolder $games[$script:i]
    if ($f -like '*.exe') { $f = Split-Path $f }
    if ($f -and (Test-Path -LiteralPath $f)) { Start-Process explorer.exe "`"$f`"" }
  }
  Add-MenuItem $menu 'Buscar capa na internet' { Get-Art }
  Add-MenuItem $menu 'Trocar vídeo' { $d = New-Object Microsoft.Win32.OpenFileDialog; $d.Filter = 'Vídeos|*.mp4;*.wmv'; if ($d.ShowDialog($win)) { Set-Field $games[$script:i] 'video' $d.FileName; Show-Games } }
  foreach ($b in 'Cover','LogoBtn','HeroBtn','Ren','PlatBtn','Del') {
    $m = New-Object Windows.Controls.MenuItem; $m.Header = $ui[$b].Content; $m.Tag = $ui[$b]; $m.Style = $win.FindResource("Item")
    $m.Add_Click({ param($s, $e) $s.Tag.RaiseEvent((New-Object Windows.RoutedEventArgs([Windows.Controls.Button]::ClickEvent))) })
    [void]$menu.Items.Add($m)
  }
  $script:menu = $menu; $menu.PlacementTarget = $win.FindName('MenuBtn'); $menu.IsOpen = $true
}

$version = '3.9'
if (-not $cfg.repo) { $cfg.repo = 'Taisonpk/Taisonpk-GDV' }
$logFile = Join-Path $dir 'gdv.log'
function Write-Log($text) { Add-Content $logFile "$(Get-Date -Format s) $text" -Encoding UTF8 }

function Copy-Report {
  $errors = $Error | Select-Object -First 20 | ForEach-Object { "$_ (linha $($_.InvocationInfo.ScriptLineNumber))" }
  $log = Get-Content $logFile -Tail 30 -ErrorAction SilentlyContinue
  $text = (@("GDV $version | $([Environment]::OSVersion.VersionString)", '--- log ---') + $log + '--- Epic ---' + $script:epicReport + '--- erros recentes ---' + $errors) -join "`r`n"
  if ($env:USERNAME) { $text = $text -replace [regex]::Escape($env:USERNAME), 'USUARIO' }
  [Windows.Clipboard]::SetText($text)
  [System.Windows.MessageBox]::Show('Relatório copiado. Cole na conversa ou no GitHub.', 'GDV') | Out-Null
}

function Test-Update([switch]$Manual, [switch]$Notify) {
  if ($Notify -and -not $cfg.notify) { return }
  $repo = ($cfg.repo -replace '^https?://github\.com/', '' -replace '\.git/?$', '').Trim().Trim('/')
  if (-not $repo) { if ($Manual) { [System.Windows.MessageBox]::Show('Informe o repositório (usuario/nome) e clique em Salvar primeiro.', 'GDV') | Out-Null }; return }
  if (-not (Test-Online)) { if ($Manual) { [System.Windows.MessageBox]::Show('Sem internet. O GDV continua funcionando offline.', 'GDV') | Out-Null }; return }
  try {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $r = Invoke-RestMethod "https://api.github.com/repos/$repo/releases/latest" -TimeoutSec 5 -ErrorAction Stop
    $new = [version]($r.tag_name -replace '^v', '')
    $asset = $r.assets | Where-Object { $_.name -like 'GDV-Instalador*.exe' } | Select-Object -First 1
    if ($new -le [version]$version -or -not $asset) { if ($Manual) { [System.Windows.MessageBox]::Show("Nenhuma atualização. Versão atual: $version", 'GDV') | Out-Null }; return }
    if ($Notify) { $ui.Update.Visibility = 'Visible'; if ($script:notified -ne "$new") { $script:notified = "$new"; Show-Toast "Nova versão $new do GDV disponível" }; return }
    if ([System.Windows.MessageBox]::Show("Versão $new disponível. Baixar e instalar agora?", 'GDV', 'YesNo') -ne 'Yes') { return }
    $file = Join-Path $env:TEMP 'GDV-Instalador.exe'
    (New-Object Net.WebClient).DownloadFile($asset.browser_download_url, $file)
    if ($asset.digest -and ("sha256:$((Get-FileHash $file -Algorithm SHA256).Hash)" -ne $asset.digest)) { Remove-Item $file; throw 'O arquivo baixado não confere com o publicado.' }
    Start-Process $file
    Exit-App
    $script:updating = $true
  } catch {
    Write-Log "Atualização: $_"
    if ($Manual) { [System.Windows.MessageBox]::Show("Não foi possível verificar: $_", 'GDV') | Out-Null }
  }
}

function Add-Found($name, $path) {
  if ($name -and $path -and @($cfg.ignored) -notcontains $path -and -not ($games | Where-Object { $_.path -eq $path -or $_.name -eq $name })) {
    [void]$games.Add([pscustomobject]@{ name = $name; path = $path; cover = '' })
  }
}
$script:noExe = @{}
$script:epicDirs = @(); $script:epicReport = @()
function Test-Known($folder) { $script:epicDirs -contains ($folder -replace '/', '\').TrimEnd('\') }
function Import-Epic {
  $script:epicDirs = @(); $report = @()
  $data = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Epic Games\EpicGamesLauncher' -ErrorAction SilentlyContinue).AppDataPath
  $places = @("$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests", $(if ($data) { Join-Path $data 'Manifests' })) | Where-Object { $_ -and (Test-Path $_) } | ForEach-Object { $_.TrimEnd('\') } | Select-Object -Unique
  foreach ($f in $places | ForEach-Object { Get-ChildItem "$_\*.item" -ErrorAction SilentlyContinue }) {
    try {
      $j = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
      $dlc = $j.AppCategories -contains 'addons' -or ($j.MainGameAppName -and $j.AppName -ne $j.MainGameAppName -and $j.AppCategories -notcontains 'games')
      $url = "com.epicgames.launcher://apps/$($j.AppName)?action=launch&silent=true"
      $why = if ($dlc) { 'complemento' } elseif ($j.bIsIncompleteInstall) { 'instalação incompleta' } elseif (@($cfg.ignored) -contains $url) { 'removido no GDV' } else { 'ok' }
      $report += "manifesto: $($j.DisplayName) = $why"
      if ($why -ne 'complemento') { $script:epicDirs += ($j.InstallLocation -replace '/', '\').TrimEnd('\') }
      if ($why -eq 'ok') { Add-Found $j.DisplayName $url }
    } catch { $report += "manifesto ilegível: $($f.Name)" }
  }
  $dat = "$env:ProgramData\Epic\UnrealEngineLauncher\LauncherInstalled.dat"
  if (Test-Path $dat) {
    foreach ($item in (Get-Content $dat -Raw -Encoding UTF8 | ConvertFrom-Json).InstallationList) {
      $folder = ($item.InstallLocation -replace '/', '\').TrimEnd('\')
      if ($item.AppName -like 'UE_*' -or -not $folder -or (Test-Known $folder) -or -not (Test-Path -LiteralPath $folder)) { continue }
      $script:epicDirs += $folder
      $name = Split-Path $folder -Leaf
      $report += "lista da Epic: $name"
      Add-Found $name "com.epicgames.launcher://apps/$($item.AppName)?action=launch&silent=true"
    }
  }
  $script:epicReport = @("Epic: pastas de manifesto encontradas = $(@($places).Count)") + $report
}
function Import-Folders {
  $roots = @($cfg.folders) + @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | ForEach-Object { foreach ($sub in 'Games', 'Jogos', 'Epic Games', 'Program Files\Epic Games') { "$($_.Root)$sub" } }) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
  $skip = 'unins|setup|redist|dxsetup|crash|report|helper|updat|dotnet|UnityCrash|benchmark|easyanticheat'
  foreach ($root in $roots) {
    foreach ($folder in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
      $prefix = $folder.FullName + '\'
      if ((Test-Known $folder.FullName) -or $folder.Name -match '^(Launcher|DirectXRedist|Epic Online Services|UE_.*)$') { continue }
      if ($script:noExe[$folder.FullName] -gt (Get-Date) -or ($games | Where-Object { $_.path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) })) { continue }
      $exes = @(Get-ChildItem -LiteralPath $folder.FullName -Filter *.exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch $skip })
      $plain = $folder.Name -replace '\W', ''
      $exe1 = $exes | Sort-Object @{ Expression = { ($_.BaseName -replace '\W', '') -eq $plain }; Descending = $true }, @{ Expression = 'Length'; Descending = $true } | Select-Object -First 1
      if ($exe1) { Add-Found $folder.Name $exe1.FullName } else { $script:noExe[$folder.FullName] = (Get-Date).AddMinutes(10) }
    }
  }
}
function Import-Stores([switch]$Silent) {
  $old = @($games.ToArray())
  if (-not $Silent) { $cfg.ignored = @(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8 }
  try { Import-Steam } catch { Write-Log "Steam: $_" }
  try { Import-Epic } catch { Write-Log "Epic: $_" }
  try { Import-Folders } catch { Write-Log "Pastas: $_" }
  foreach ($k in Get-ChildItem 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games' -ErrorAction SilentlyContinue) {
    $v = Get-ItemProperty $k.PSPath; Add-Found $v.gameName $v.exe
  }
  foreach ($k in Get-ChildItem 'HKLM:\SOFTWARE\WOW6432Node\Ubisoft\Launcher\Installs' -ErrorAction SilentlyContinue) {
    $v = Get-ItemProperty $k.PSPath
    if ($v.InstallDir) { Add-Found (Split-Path $v.InstallDir.TrimEnd('/', '\') -Leaf) "uplay://launch/$($k.PSChildName)/0" }
  }
  $new = @($games.ToArray() | Where-Object { $old -notcontains $_ })
  if ($new.Count) {
    Save-Games; Sort-Games; Show-Games; Show-Tabs
    $names = ($new | Select-Object -First 3 | ForEach-Object { $_.name }) -join ', '
    $text = if ($new.Count -eq 1) { "$names foi adicionado" } else { "$($new.Count) jogos adicionados: $names" }
    Write-Log $text
    Show-Toast $text
  } elseif (-not $Silent) { [System.Windows.MessageBox]::Show('Nenhum jogo novo encontrado.', 'GDV') | Out-Null }
}
function Get-Art {
  if (-not (Test-Online)) { [System.Windows.MessageBox]::Show('Sem internet.', 'GDV') | Out-Null; return }
  if (-not $cfg.sgdbKey) { [System.Windows.MessageBox]::Show('Informe a chave do SteamGridDB em Configurações.', 'GDV') | Out-Null; return }
  $g = $games[$script:i]; $api = 'https://www.steamgriddb.com/api/v2'; $head = @{ Authorization = "Bearer $($cfg.sgdbKey)" }
  try {
    [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $hit = (Invoke-RestMethod "$api/search/autocomplete/$([Uri]::EscapeDataString($g.name))" -Headers $head -TimeoutSec 10).data | Select-Object -First 1
    if (-not $hit) { throw 'Jogo não encontrado.' }
    foreach ($kind in @(@('cover', 'grids', '?dimensions=600x900'), @('hero', 'heroes', ''), @('logo', 'logos', ''))) {
      $url = ((Invoke-RestMethod "$api/$($kind[1])/game/$($hit.id)$($kind[2])" -Headers $head -TimeoutSec 10).data | Where-Object { $_.url -match '\.(png|jpe?g)$' } | Select-Object -First 1).url
      if ($url) {
        $file = Join-Path $dir "sgdb_$($hit.id)_$($kind[0])$([IO.Path]::GetExtension($url))"
        (New-Object Net.WebClient).DownloadFile($url, $file)
        Set-Field $g $kind[0] $file
      }
    }
    Show-Games
  } catch { Write-Log "Capas: $_"; [System.Windows.MessageBox]::Show("Não foi possível buscar: $_", 'GDV') | Out-Null }
}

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
  Stop-Video; $videoTimer.Stop()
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
  $file = if ($cfg.video -and -not (Test-Converting)) { Get-VideoFile $g }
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
  if ($script:choice -ne 'Jogar') { $videoTimer.Start() }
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
function New-GamePage($g) {
  $d = $null; $id = Find-AppId $g
  if ($id -and (Test-Online)) {
    try {
      [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
      $d = (Invoke-RestMethod "https://store.steampowered.com/api/appdetails?appids=$id&l=brazilian" -TimeoutSec 6)."$id".data
    } catch { Write-Log "Página de $($g.name): $_" }
  }
  $hero = Find-Art $g 'hero'; $cover = Find-Art $g 'cover'
  $heroUrl = if ($hero) { ([Uri]$hero).AbsoluteUri }; $coverUrl = if ($cover) { ([Uri]$cover).AbsoluteUri }
  $thumbs = ''
  foreach ($m in @($d.movies)) { if ($m.hls_h264) { $thumbs += "<button onclick=`"video('$($m.hls_h264)')`"><img src='$($m.thumbnail)'><span>▶</span></button>" } }
  foreach ($p in @($d.screenshots) | Select-Object -First 12) { if ($p.path_full) { $thumbs += "<button onclick=`"picture('$($p.path_full)')`"><img src='$($p.path_thumbnail)'></button>" } }
  $first = @($d.movies) | Where-Object { $_.hls_h264 } | Select-Object -First 1
  $start = if ($first) { "video('$($first.hls_h264)')" } else { "picture('$heroUrl')" }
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
</style><main><h1>$(ConvertTo-Text $g.name)</h1><section><div id="stage"></div><div id="list">$thumbs</div></section>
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
 if(window.Hls&&Hls.isSupported()){hls=new Hls(); hls.loadSource(url); hls.attachMedia(v)} else v.src=url }
$start;
</script></html>
"@
  $file = Join-Path $dir 'pagina.html'
  Set-Content $file $html -Encoding UTF8
  $file
}
function Show-Page($g) {
  Stop-Video; $videoTimer.Stop()
  $w = New-Object Windows.Window; $w.Resources['Tema'] = $win.Resources['Tema'].psobject.BaseObject
  $w.WindowStyle = 'None'; Set-OnScreen $w; $w.ShowInTaskbar = $false; $w.Owner = $win; $w.Background = '#07070D'; $w.FontFamily = $win.FontFamily
  $grid = New-Object Windows.Controls.Grid; $w.Content = $grid
  foreach ($height in '*', 'Auto') { $r = New-Object Windows.Controls.RowDefinition; $r.Height = $height; $grid.RowDefinitions.Add($r) }
  $view = New-Object Microsoft.Web.WebView2.WinForms.WebView2
  $options = New-Object Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties
  $options.UserDataFolder = Join-Path $dir 'web'; $options.AdditionalBrowserArguments = '--autoplay-policy=no-user-gesture-required'
  $view.CreationProperties = $options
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
  if ($script:choice -ne 'Jogar') { $videoTimer.Start() }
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
  Close-Preview
  try {
    $g = $games[$script:i]
    if ($cfg.details -and $win.IsVisible) {
      $choice = $null
      if ($script:web) { try { $choice = Show-Page $g } catch { Write-Log "Página: $_"; $script:web = $false } }
      if ($null -eq $choice) { $choice = Show-Details $g }
      if ($choice -eq 'Opções') { Show-GameMenu; return }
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
        $cover = (Get-ChildItem (Join-Path $cache $id) -Recurse -Filter 'library_600x900*.jpg' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
      }
      [void]$games.Add([pscustomobject]@{ name = $name; path = $url; cover = "$cover" })
    }
  }
}

$ui.Play.Add_Click({ Start-Game })
$ui.AddBtn.Add_Click({ Add-Game })
$ui.Steam.Add_Click({ Import-Stores })
$ui.Stop.Add_Click({ Stop-Game })
$win.FindName('UpdBtn').Add_Click({ try { Close-Preview; Test-Update -Manual } catch { [System.Windows.MessageBox]::Show("Atualização: $_") | Out-Null } })
$win.Add_StateChanged({ Close-Preview })
$win.Add_IsVisibleChanged({ Close-Preview })
$win.Add_Activated({ Select-Preview })
$win.FindName('Lupa').Add_MouseLeftButtonUp({ $win.FindName('SearchBox').Visibility = 'Visible'; $win.UpdateLayout(); [void]$ui.Search.Focus() })
$ui.Search.Add_LostKeyboardFocus({ if (-not $ui.Search.Text) { $win.FindName('SearchBox').Visibility = 'Collapsed' } })
$win.FindName('MenuBtn').Add_Click({ try {
  Close-Preview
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
  if ($lado) { Stop-Video }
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
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$script:ticks = 0; $script:padIndex = 0; $script:connected = $false; $script:capture = $null; $script:mask = 0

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

$timer.Add_Tick({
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
    $keys = if ($inMenu) { @{ 1='{UP}'; 2='{DOWN}'; 4096='{ENTER}'; 8192='{ESC}' } } else { @{ 1='+{TAB}'; 2='{TAB}'; 4='{LEFT}'; 8='{RIGHT}'; 4096=' '; 8192='{ESC}' } }
    foreach ($bit in @($keys.Keys)) { if ($new -band $bit) { [System.Windows.Forms.SendKeys]::SendWait($keys[$bit]) } }
    return
  }
  if (-not $win.IsActive) { return }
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
  if (-not $script:seen -or ++$script:gone -lt 2) { return }
  $g = $script:runningGame; $script:runningGame = $null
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
$scan = New-Object Windows.Threading.DispatcherTimer
$scan.Interval = [TimeSpan]::FromSeconds(8)
$scan.Add_Tick({
  if (($script:dialog -and $script:dialog.IsVisible) -or ($script:menu -and $script:menu.IsOpen)) { return }
  $scan.Interval = [TimeSpan]::FromSeconds(45)
  if ($cfg.autoImport) { try { Import-Stores -Silent } catch { Write-Log "Busca de jogos: $_" } }
})
$scan.Start()
$prefetch = New-Object Windows.Threading.DispatcherTimer
$prefetch.Interval = [TimeSpan]::FromSeconds(5)
$prefetch.Add_Tick({
  if (-not $cfg.video -or -not $win.IsVisible -or $win.WindowState -eq 'Minimized' -or ((Get-Date) - $script:lastMove).TotalSeconds -lt 15 -or (Test-Converting)) { return }
  foreach ($g in @($games.ToArray())) {
    if ($script:tried[$g.name] -or (Test-Path (Join-Path $dir ("video3_" + ($g.name -replace '[^\w]', '_') + '.mp4')))) { continue }
    [void](Get-VideoFile $g); return
  }
})
$prefetch.Start()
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
$win.Add_Closed({ $tray.Dispose(); $show.Dispose(); [Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown() })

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
Start-Entrance
Start-Anim $win.Content ([Windows.UIElement]::OpacityProperty) 0 1 600
[Windows.Threading.Dispatcher]::CurrentDispatcher.add_UnhandledException({ param($s, $e) Write-Log $e.Exception; $e.Handled = $true })
Test-Update -Notify
$hourly = New-Object Windows.Threading.DispatcherTimer
$hourly.Interval = [TimeSpan]::FromMinutes(60)
$hourly.Add_Tick({ Test-Update -Notify })
$hourly.Start()
if ($script:updating) { return }
[Windows.Threading.Dispatcher]::Run()
