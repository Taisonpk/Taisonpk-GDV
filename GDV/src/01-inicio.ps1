Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, Microsoft.VisualBasic
trap { Add-Content (Join-Path $env:APPDATA 'MinhaBiblioteca\gdv.log') "$(Get-Date -Format s) $_ $($_.ScriptStackTrace)" -ErrorAction SilentlyContinue; [System.Windows.MessageBox]::Show("Erro: $_") | Out-Null; continue }

$created = $false
$show = New-Object Threading.EventWaitHandle($false, [Threading.EventResetMode]::AutoReset, 'MinhaBibliotecaAbrir', [ref]$created)
if (-not $created) { [void]$show.Set(); return }

$dir = Join-Path $env:APPDATA 'MinhaBiblioteca'
New-Item -ItemType Directory -Force $dir | Out-Null
$db = Join-Path $dir 'jogos.json'
# limpeza: restos da antiga previa em video e registro muito grande
Get-ChildItem (Join-Path $dir '*') -Include 'video*.mp4', 'previa.html' -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
$logPath = Join-Path $dir 'gdv.log'
if ((Test-Path $logPath) -and (Get-Item $logPath).Length -gt 500KB) { Set-Content $logPath (Get-Content $logPath -Tail 200) -Encoding UTF8 }
$script:games = New-Object System.Collections.ArrayList
$script:i = 0
$firstRun = -not (Test-Path $db)
if (-not $firstRun) {
  try { $data = Get-Content $db -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop }
  catch { $data = Get-Content "$db.bak" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json }
  foreach ($g in @($data)) { if ($g) { [void]$games.Add($g) } }
}
function Save-Games {
  # grava num arquivo temporario e so depois troca, para nao corromper a biblioteca
  $tmp = "$db.tmp"
  ConvertTo-Json -InputObject @($games.ToArray()) | Set-Content $tmp -Encoding UTF8 -ErrorAction Stop
  if (Test-Path $db) { [IO.File]::Replace($tmp, $db, "$db.bak") } else { Move-Item $tmp $db }
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="GDV" WindowStyle="None" WindowState="Maximized" Background="#07070D" Foreground="White" FontFamily="Bahnschrift, Segoe UI">
 <Window.Resources><SolidColorBrush x:Key="Tema" Color="#CC1B2848"/>
  <Style TargetType="Button">
   <Setter Property="Focusable" Value="False"/><Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="{DynamicResource Tema}"/><Setter Property="FontWeight" Value="Bold"/>
   <Setter Property="Margin" Value="0,0,12,0"/><Setter Property="FontSize" Value="16"/><Setter Property="Cursor" Value="Hand"/><Setter Property="RenderTransformOrigin" Value="0.5,0.5"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
     <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="#00F0FF" BorderThickness="1,1,1,3" CornerRadius="12,0,12,0" Padding="20,9" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform x:Name="sc"/></Border.RenderTransform><ContentPresenter HorizontalAlignment="Center"/></Border>
     <ControlTemplate.Triggers>
      <EventTrigger RoutedEvent="MouseEnter"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleX" To="1.08" Duration="0:0:0.12"/><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleY" To="1.08" Duration="0:0:0.12"/></Storyboard></BeginStoryboard></EventTrigger>
      <EventTrigger RoutedEvent="MouseLeave"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleX" To="1" Duration="0:0:0.2"/><DoubleAnimation Storyboard.TargetName="sc" Storyboard.TargetProperty="ScaleY" To="1" Duration="0:0:0.2"/></Storyboard></BeginStoryboard></EventTrigger>
      <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF2A6D"/><Setter TargetName="b" Property="BorderThickness" Value="3"/></Trigger>
     </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 <Style x:Key="Menu" TargetType="ContextMenu"><Setter Property="Foreground" Value="White"/><Setter Property="FontSize" Value="15"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ContextMenu"><Border Background="#F2060B18" BorderBrush="#00F0FF" BorderThickness="1,1,1,3" CornerRadius="14,0,14,0" Padding="6"><ItemsPresenter/></Border></ControlTemplate></Setter.Value></Setter></Style>
  <Style x:Key="Item" TargetType="MenuItem"><Setter Property="Foreground" Value="White"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="MenuItem"><Border x:Name="b" Background="Transparent" CornerRadius="8" Padding="16,9"><ContentPresenter ContentSource="Header"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#4000F0FF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid>
  <Image x:Name="Bg" Stretch="UniformToFill" HorizontalAlignment="Center" VerticalAlignment="Center"/>
  <Rectangle x:Name="Side"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#E6050A1C" Offset="0"/><GradientStop Color="#00050A1C" Offset="0.75"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Rectangle x:Name="Shade"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#B3050A1C" Offset="0"/><GradientStop Color="#00050A1C" Offset="0.4"/><GradientStop Color="#F2050A1C" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Grid Margin="64,32">
   <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="372"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Top"><Image x:Name="Brand" Width="68" Height="68"/><TextBlock x:Name="Title" Text="GDV" Foreground="#E6C877" FontSize="34" FontWeight="Bold" Margin="16,0,0,0" VerticalAlignment="Top"/><TextBlock x:Name="Count" FontSize="14" Opacity="0.6" Margin="14,14,0,0" VerticalAlignment="Top"/></StackPanel>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,0,100,0"><Border Background="#CC0B0B12" BorderBrush="#00F0FF" BorderThickness="0,0,0,3" CornerRadius="18,0,18,0" Padding="16,6"><StackPanel Orientation="Horizontal">
     <TextBlock x:Name="Lupa" Text="⌕" FontSize="28" Foreground="White" Background="Transparent" Cursor="Hand" ToolTip="Pesquisar" VerticalAlignment="Center" Margin="0,-4,0,0"/>
     <Grid x:Name="SearchBox" Visibility="Collapsed" Margin="10,0,0,0"><TextBlock x:Name="SearchHint" Text="Buscar jogo..." Opacity="0.5" FontSize="17" VerticalAlignment="Center" Margin="3,0,0,0" IsHitTestVisible="False"/>
      <TextBox x:Name="Search" Width="220" FontSize="17" Background="Transparent" Foreground="White" CaretBrush="#FCEE0A" BorderThickness="0" VerticalContentAlignment="Center">
       <TextBox.Triggers>
        <EventTrigger RoutedEvent="GotKeyboardFocus"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="Width" To="360" Duration="0:0:0.25"/></Storyboard></BeginStoryboard></EventTrigger>
        <EventTrigger RoutedEvent="LostKeyboardFocus"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="Width" To="220" Duration="0:0:0.25"/></Storyboard></BeginStoryboard></EventTrigger>
       </TextBox.Triggers></TextBox></Grid></StackPanel></Border><ComboBox x:Name="Filter" Visibility="Collapsed" Width="150" Margin="10,0,0,0" Foreground="Black"/></StackPanel>
   <TextBlock x:Name="Sys" Visibility="Collapsed" FontSize="13" Opacity="0.6" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,100,0"/>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,56,0,0"><Button x:Name="UpdBtn" Content="⟳ Atualizar GDV" Margin="0,0,12,0" FontSize="14"/><Button x:Name="MenuBtn" Content="☰ Menu" Margin="0,0,12,0" FontSize="14"/>
    <Button x:Name="Min" Visibility="Collapsed" Content="—" Margin="0,0,4,0" FontSize="14"/><Button x:Name="CloseBtn" Visibility="Collapsed" Content="✕" Background="#FF2A6D" Foreground="White" Margin="0" FontSize="14"/>
   </StackPanel>
   <TextBlock x:Name="Clock" FontSize="26" FontWeight="Light" HorizontalAlignment="Right"/>
   <TextBlock x:Name="Nick" Cursor="Hand" ToolTip="Clique para mudar o nome" Foreground="#FCEE0A" FontSize="22" Margin="84,42,0,0" HorizontalAlignment="Left" VerticalAlignment="Top" Background="Transparent"/>
   <StackPanel x:Name="Tabs" Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="0,88,0,0"/>
   <ScrollViewer x:Name="Scroll" Grid.Row="1" Margin="0,16,0,0" HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Disabled">
    <WrapPanel x:Name="Row" Orientation="Horizontal" Margin="0,0,1800,0"/>
   </ScrollViewer>
   <Grid Grid.Row="2" Margin="0,0,0,36">
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <StackPanel VerticalAlignment="Bottom"><Image x:Name="Logo" Stretch="Uniform" MaxWidth="460" MaxHeight="120" HorizontalAlignment="Left" Margin="0,0,0,12"/>
    <Border x:Name="NameBar" Background="#E6060B18" BorderBrush="#00F0FF" BorderThickness="6,1,1,1" CornerRadius="0,18,0,0" Padding="18,4,36,4" HorizontalAlignment="Left"><TextBlock x:Name="Name" Foreground="#E8FBFF" FontSize="28" FontWeight="Bold" TextTrimming="CharacterEllipsis"/></Border></StackPanel>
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
    <Viewbox Visibility="Collapsed" Width="50" Height="62"><Canvas Width="80" Height="100"><Ellipse Canvas.Left="24" Canvas.Top="66" Width="32" Height="32" Fill="#22386E"/><Ellipse Canvas.Left="6" Canvas.Top="6" Width="68" Height="66" Fill="#4B2E83"/><Ellipse Canvas.Left="13" Canvas.Top="22" Width="54" Height="48" Fill="#FFE0C2"/><Path Data="M12,38 Q18,10 44,14 Q64,16 68,40 Q50,36 42,26 Q32,38 12,38 Z" Fill="#4B2E83"/><Ellipse Canvas.Left="23" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="47" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="25" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Ellipse Canvas.Left="49" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Path Data="M35,60 Q40,65 45,60" Stroke="#A0453A" StrokeThickness="2"/><Path Data="M10,44 Q10,2 40,2 Q70,2 70,44" Stroke="#00F0FF" StrokeThickness="6"/><Ellipse Canvas.Left="3" Canvas.Top="34" Width="14" Height="22" Fill="#00F0FF"/><Ellipse Canvas.Left="63" Canvas.Top="34" Width="14" Height="22" Fill="#00F0FF"/><Canvas.RenderTransform><TranslateTransform/></Canvas.RenderTransform><Canvas.Triggers><EventTrigger RoutedEvent="Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.Y)" From="0" To="-6" BeginTime="0:0:0" Duration="0:0:0.8" AutoReverse="True" RepeatBehavior="Forever"/></Storyboard></BeginStoryboard></EventTrigger></Canvas.Triggers></Canvas></Viewbox><Viewbox Visibility="Collapsed" Width="50" Height="62"><Canvas Width="80" Height="100"><Ellipse Canvas.Left="24" Canvas.Top="66" Width="32" Height="32" Fill="#FCEE0A"/><Ellipse Canvas.Left="6" Canvas.Top="6" Width="68" Height="66" Fill="#FF2A6D"/><Ellipse Canvas.Left="13" Canvas.Top="22" Width="54" Height="48" Fill="#FFE0C2"/><Path Data="M12,38 Q18,10 44,14 Q64,16 68,40 Q50,36 42,26 Q32,38 12,38 Z" Fill="#FF2A6D"/><Ellipse Canvas.Left="23" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="47" Canvas.Top="41" Width="10" Height="14" Fill="#1B1B2F"/><Ellipse Canvas.Left="25" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Ellipse Canvas.Left="49" Canvas.Top="43" Width="4" Height="5" Fill="White"/><Path Data="M35,60 Q40,65 45,60" Stroke="#A0453A" StrokeThickness="2"/><Polygon Points="10,28 14,0 34,12" Fill="#FF2A6D"/><Polygon Points="70,28 66,0 46,12" Fill="#FF2A6D"/><Canvas.RenderTransform><TranslateTransform/></Canvas.RenderTransform><Canvas.Triggers><EventTrigger RoutedEvent="Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.Y)" From="0" To="-6" BeginTime="0:0:0.4" Duration="0:0:0.8" AutoReverse="True" RepeatBehavior="Forever"/></Storyboard></BeginStoryboard></EventTrigger></Canvas.Triggers></Canvas></Viewbox><TextBlock x:Name="Horas" FontSize="18" FontWeight="Bold" Foreground="White" VerticalAlignment="Center" Margin="10,0,0,0"/><StackPanel x:Name="Bar" Orientation="Horizontal" Visibility="Collapsed"><Button x:Name="ViewBtn" Content="Modo de ver"/><Button x:Name="AddBtn" Content="Adicionar jogo"/><Button x:Name="Steam" Content="⟳ Atualizar lista de jogos"/><Button x:Name="Config" Content="Configurações"/><Button x:Name="Binds" Content="Controles"/><Button x:Name="Update" Content="Atualizar GDV" Background="#00F0FF" Visibility="Collapsed"/><Button x:Name="Quick" Content="Menu rápido"/><Button x:Name="Quit" Content="Sair"/>
   </StackPanel></StackPanel>
  </Grid>
 </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$appDir = Split-Path ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
if (Test-Path "$appDir\Rajdhani-Bold.ttf") { $win.FontFamily = New-Object Windows.Media.FontFamily((New-Object Uri("$appDir\")), './#Rajdhani') }
# fonte dos titulos e menus
$script:titleFont = $win.FontFamily
if (Test-Path "$appDir\Orbitron.ttf") { $script:titleFont = New-Object Windows.Media.FontFamily((New-Object Uri("$appDir\")), './#Orbitron') }
foreach ($n in 'Name', 'Nick', 'Clock', 'UpdBtn', 'MenuBtn') { $win.FindName($n).FontFamily = $script:titleFont }
# efeito 3D: sombra dura que faz o volume (sem desfoque, fica leve)
function New-Depth($color, $depth, $blur) {
  $e = New-Object Windows.Media.Effects.DropShadowEffect; $e.Color = [Windows.Media.ColorConverter]::ConvertFromString($color); $e.ShadowDepth = $depth; $e.BlurRadius = $blur; $e.Direction = 315; $e.Opacity = 1
  $e.Freeze(); $e
}
$script:depthCover = New-Depth '#005F73' 8 0
$script:depthSelected = New-Depth '#00A7C4' 13 0
$script:depthText = New-Depth '#00798C' 3 0
# imagens reduzidas com mais qualidade e bordas alinhadas aos pixels
[Windows.Media.RenderOptions]::SetBitmapScalingMode($win, [Windows.Media.BitmapScalingMode]::HighQuality)
$win.UseLayoutRounding = $true
[Windows.Media.TextOptions]::SetTextFormattingMode($win, [Windows.Media.TextFormattingMode]::Display)
$win.FindName('Title').FontFamily = $script:titleFont
$ui = @{}
foreach ($n in 'Update','Quick','NameBar','Tabs','Min','CloseBtn','Search','SearchHint','Filter','Sys','Binds','Hint','Brand','Count','Opts','Config','Bg','Side','Shade','Icon','Badge','Plat','Stop','PlatBtn','Logo','LogoBtn','HeroBtn','Clock','Scroll','Row','Name','Play','Cover','Ren','Del','AddBtn','Steam','Quit') { $ui[$n] = $win.FindName($n) }

Add-Type -AssemblyName System.Drawing
$steamRoot = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
$script:art = @{}

$script:imgs = @{}
