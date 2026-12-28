# Confere o que foi compilado antes de publicar. Rode depois do compilar.ps1
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
foreach ($f in 'build\app.ps1', 'build\GDV.exe', 'build\GDV-Instalador.exe') { if (-not (Test-Path $f)) { throw "Faltou gerar $f" } }
$erros = $null
[void][Management.Automation.Language.Parser]::ParseFile((Resolve-Path build\app.ps1).Path, [ref]$null, [ref]$erros)
if ($erros) { $erros | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Message)" }; throw 'O codigo tem erro de sintaxe' }
# le o cabecalho do GDV.exe para ver se ele nao ficou preso em 32 bits
$d = [IO.File]::ReadAllBytes((Resolve-Path build\GDV.exe).Path)
$pe = [BitConverter]::ToInt32($d, 60)
$secoes = [BitConverter]::ToUInt16($d, $pe + 6); $opcional = [BitConverter]::ToUInt16($d, $pe + 20)
$clr = [BitConverter]::ToUInt32($d, $pe + 24 + 208)
$pos = $null
for ($k = 0; $k -lt $secoes; $k++) {
  $s = $pe + 24 + $opcional + 40 * $k
  $tam = [BitConverter]::ToUInt32($d, $s + 8); $ini = [BitConverter]::ToUInt32($d, $s + 12); $arq = [BitConverter]::ToUInt32($d, $s + 20)
  if ($clr -ge $ini -and $clr -lt $ini + $tam) { $pos = $arq + $clr - $ini }
}
if ($null -eq $pos) { throw 'GDV.exe nao parece um programa .NET' }
if ([BitConverter]::ToUInt32($d, $pos + 16) -band 2) { throw 'GDV.exe saiu 32 bits: a pagina dos jogos ficaria preta' }
if ([Text.Encoding]::ASCII.GetString($d) -notmatch 'app\.ps1') { throw 'O codigo nao foi colocado dentro do GDV.exe' }
# nada pode ser definido depois que o app comeca a abrir telas
$codigo = Get-Content build\app.ps1 -Raw
$inicio = $codigo.IndexOf('if ($cfg.pinStart')
if ($inicio -lt 0) { throw 'Nao achei o inicio do app para conferir' }
if ($codigo.Substring($inicio) -match '(?m)^function ') { throw 'Ha funcao definida depois do inicio do app' }
$app = [regex]::Match((Get-Content build\app.ps1 -Raw), '\$version = ''([\d.]+)''').Groups[1].Value
$nsi = [regex]::Match((Get-Content gdv.nsi -Raw), '"DisplayVersion" "([\d.]+)"').Groups[1].Value
if (-not $app -or $app -ne $nsi) { throw "Versoes diferentes: codigo '$app', gdv.nsi '$nsi'" }
Write-Host "Tudo certo: versao $app"
