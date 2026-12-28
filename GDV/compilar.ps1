# Junta os arquivos de src, compila o GDV.exe e gera o instalador na pasta build
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force build | Out-Null
$fontes = @(Get-ChildItem src\0*.ps1 -ErrorAction SilentlyContinue)
if (-not $fontes) { $fontes = @(Get-ChildItem 0*.ps1) }
if ($fontes.Count -ne 6) { throw "Esperava os 6 arquivos 01 a 06, achei $($fontes.Count)" }
$codigo = ($fontes | Sort-Object Name | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join ''
[IO.File]::WriteAllText("$PSScriptRoot\build\app.ps1", $codigo, (New-Object Text.UTF8Encoding $true))
Copy-Item *.dll, *.ttf, OFL.txt, guitar.wav, gdv.ico, gdv.nsi build -Force
$csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:anycpu /win32icon:gdv.ico /resource:build\app.ps1,app.ps1 /r:System.Windows.Forms.dll /r:Microsoft.CSharp.dll /out:build\GDV.exe Launcher.cs
if ($LASTEXITCODE) { throw 'Falha ao compilar o GDV.exe' }
$nsis = "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
if (-not (Test-Path $nsis)) { throw 'Instale o NSIS (nsis.sourceforge.io) e rode de novo' }
& $nsis /V2 build\gdv.nsi
if ($LASTEXITCODE) { throw 'Falha ao gerar o instalador' }
Write-Host 'Pronto: build\GDV-Instalador.exe'
