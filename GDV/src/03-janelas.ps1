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

function Show-GameMenu([switch]$AtMouse) {
  if (-not $games.Count) { return }
  $menu = New-Object Windows.Controls.ContextMenu; $menu.Style = $win.FindResource("Menu")
  Add-MenuItem $menu $(if ($cfg.details) { 'Abrir página do jogo' } else { 'Jogar' }) { Start-Game }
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
  Add-MenuItem $menu 'Desinstalar (abre o Windows)' {
    $name = $games[$script:i].name
    try { Start-Process 'ms-settings:appsfeatures' } catch { Start-Process 'appwiz.cpl' }
    Show-Toast "Procure $name na lista de aplicativos do Windows"
  }
  $script:menu = $menu; $menu.FontFamily = $script:titleFont; $menu.FontSize = 13
  if ($AtMouse) { $menu.Placement = 'MousePoint' } else { $menu.PlacementTarget = $win.FindName('MenuBtn') }
  $menu.IsOpen = $true
}

$version = '6.9.2'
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
    if ([System.Windows.MessageBox]::Show("Versão $new disponível. Atualizar agora? O GDV fecha e reabre sozinho.", 'GDV', 'YesNo') -ne 'Yes') { return }
    $file = Join-Path $env:TEMP 'GDV-Instalador.exe'
    (New-Object Net.WebClient).DownloadFile($asset.browser_download_url, $file)
    if ($asset.digest -and ("sha256:$((Get-FileHash $file -Algorithm SHA256).Hash)" -ne $asset.digest)) { Remove-Item $file; throw 'O arquivo baixado não confere com o publicado.' }
    # instala em silencio na mesma pasta do GDV (o /D precisa ser o ultimo e sem aspas)
    $pasta = Split-Path ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
    Start-Process $file -ArgumentList '/S', "/D=$pasta"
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
  $roots = @($cfg.folders) + @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { foreach ($sub in 'Games', 'Jogos', 'Epic Games', 'Program Files\Epic Games') { "$($_.Name)$sub" } }) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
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
# $true = instalado, $false = desinstalado, $null = nao da para ter certeza (entao nao mexe)
function Get-StoreState {
  $state = @{ steam = $null; epic = $null }
  $root = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
  if ($root) {
    $vdf = Join-Path $root 'steamapps\libraryfolders.vdf'
    $libs = @($root)
    if (Test-Path $vdf) { $libs += Select-String -Path $vdf -Pattern '"path"\s+"(.+)"' | ForEach-Object { $_.Matches[0].Groups[1].Value.Replace('\\','\') } }
    # se alguma biblioteca estiver num disco desligado, nao remove nada da Steam
    if (-not @($libs | Where-Object { -not (Test-Path -LiteralPath (Join-Path $_ 'steamapps')) }).Count) {
      $state.steam = @($libs | ForEach-Object { Get-ChildItem (Join-Path $_ 'steamapps\appmanifest_*.acf') -ErrorAction SilentlyContinue } | ForEach-Object { $_.BaseName -replace '^appmanifest_' })
    }
  }
  $manifests = "$env:ProgramData\Epic\EpicGamesLauncher\Data\Manifests"
  if (Test-Path $manifests) {
    try {
      $apps = @(Get-ChildItem (Join-Path $manifests '*.item') -ErrorAction SilentlyContinue | ForEach-Object { (Get-Content $_.FullName -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop).AppName })
      $dat = "$env:ProgramData\Epic\UnrealEngineLauncher\LauncherInstalled.dat"
      if (Test-Path $dat) {
        foreach ($item in (Get-Content $dat -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop).InstallationList) {
          if ($item.InstallLocation -and (Test-Path -LiteralPath $item.InstallLocation)) { $apps += $item.AppName }
        }
      }
      $state.epic = @($apps)
    } catch { $state.epic = $null }
  }
  $state
}
function Test-Installed($g, $state) {
  $p = "$($g.path)"
  if ($p -match '^steam://rungameid/(\d+)') {
    # numeros enormes sao atalhos de jogos de fora da Steam: nao tem manifesto
    if ($null -eq $state.steam -or [uint64]$Matches[1] -gt [uint32]::MaxValue) { return $null }
    return ($state.steam -contains $Matches[1])
  }
  if ($p -match '^com\.epicgames\.launcher://apps/([^?]+)') {
    if ($null -eq $state.epic) { return $null }
    return ($state.epic -contains ($Matches[1] -split '%3A')[-1])
  }
  if ($p -match '^uplay://launch/(\d+)') {
    if (-not (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Ubisoft\Launcher')) { return $null }
    return (Test-Path "HKLM:\SOFTWARE\WOW6432Node\Ubisoft\Launcher\Installs\$($Matches[1])")
  }
  if ($p -match '^[A-Za-z]:\\' -or $p.StartsWith('/')) {
    if (Test-Path -LiteralPath $p) { return $true }
    # disco desligado ou removivel: mantem o jogo na lista
    try { $disk = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($p)); if (-not $disk.IsReady -or $disk.DriveType -ne 'Fixed') { return $null } } catch { return $null }
    return $false
  }
  $null
}
# tira da lista os desinstalados e traz de volta os reinstalados (com horas e favoritos)
function Sync-Installed {
  $file = Join-Path $dir 'desinstalados.json'
  $saved = @()
  if (Test-Path $file) { try { $data = Get-Content $file -Raw -Encoding UTF8 | ConvertFrom-Json; $saved = @($data | Where-Object { $_ }) } catch { Write-Log "Desinstalados: $_" } }
  $state = Get-StoreState
  $gone = @($games.ToArray() | Where-Object { $_ -ne $script:runningGame -and (Test-Installed $_ $state) -eq $false })
  $back = @($saved | Where-Object { $s = $_; (Test-Installed $s $state) -eq $true -and @($cfg.ignored) -notcontains $s.path -and -not ($games | Where-Object { $_.path -eq $s.path -or $_.name -eq $s.name }) })
  if (-not $gone.Count -and -not $back.Count) { return @() }
  $keep = @($saved | Where-Object { $s = $_; $back -notcontains $s -and -not ($gone | Where-Object { $_.path -eq $s.path }) }) + $gone
  ConvertTo-Json -InputObject @($keep) | Set-Content $file -Encoding UTF8 -ErrorAction Stop
  foreach ($g in $gone) { [void]$games.Remove($g); Write-Log "$($g.name) foi desinstalado e saiu da lista ($($g.path))" }
  foreach ($g in $back) { [void]$games.Add($g) }
  return $gone
}
function Import-Stores([switch]$Silent) {
  $script:action = 'procurar jogos'
  $old = @($games.ToArray())
  if (-not $Silent -and @($cfg.ignored | Where-Object { $_ }).Count -and [System.Windows.MessageBox]::Show('Trazer de volta os jogos que você removeu?', 'GDV', 'YesNo') -eq 'Yes') { $cfg.ignored = @(); $cfg | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8 }
  $gone = @()
  try { $gone = @(Sync-Installed) } catch { Write-Log "Desinstalados: $_" }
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
  if ($gone.Count -and -not $new.Count) {
    Save-Games; Sort-Games; Show-Games; Show-Tabs
    Show-Toast $(if ($gone.Count -eq 1) { "$($gone[0].name) foi desinstalado e saiu da lista" } else { "$($gone.Count) jogos desinstalados saíram da lista" })
  }
  if ($new.Count) {
    Save-Games; Sort-Games; Show-Games; Show-Tabs
    $names = ($new | Select-Object -First 3 | ForEach-Object { $_.name }) -join ', '
    $text = if ($new.Count -eq 1) { "$names foi adicionado" } else { "$($new.Count) jogos adicionados: $names" }
    Write-Log $text
    Show-Toast $text
  } elseif (-not $Silent -and -not $gone.Count) { [System.Windows.MessageBox]::Show('Nenhum jogo novo encontrado.', 'GDV') | Out-Null }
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

