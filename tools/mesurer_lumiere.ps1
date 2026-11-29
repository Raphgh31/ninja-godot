# Coût de la lumière du Potager sur ce PC : images/s sans limite (vsync coupée), en fenêtre 1344×756 et en plein écran,
# sans lumière (étape 2) puis aux heures du jour. Chaque mesure : 8 s de parcours automatique.
#   powershell -File tools\mesurer_lumiere.ps1 [-Secondes 8] [-Options "--sans-calque"]
param([int]$Secondes = 8, [string]$Options = "")
$g = "C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe"
Set-Location (Split-Path $PSScriptRoot -Parent)
$cas = @(@('--sans-lumiere'), @('--heure', 'jour'), @('--heure', 'soir'), @('--heure', 'nuit'))
foreach ($c in $cas) {
	foreach ($plein in @($false, $true)) {
		$ecran = if ($plein) { @('--fullscreen') } else { @() }
		$extra = if ($Options) { $Options.Split(' ') } else { @() }
		$r = & $g --path . @ecran --quit-after 99999 res://scenes/potager_zone01.tscn -- --mesure-fps $Secondes --sans-vsync @c @extra 2>&1 | Select-String "MESURE"
		$m = [regex]::Match("$r", 'images/s=([\d.]+) pire_image=([\d.]+)')
		$fps = [double]$m.Groups[1].Value
		"{0,-16} {1,-12} {2,7:N1} i/s  {3,6:N2} ms/image  pire {4} ms" -f ($c -join ' '), $(if ($plein) { 'plein écran' } else { '1344×756' }), $fps, $(if ($fps) { 1000 / $fps } else { 0 }), $m.Groups[2].Value
	}
}
