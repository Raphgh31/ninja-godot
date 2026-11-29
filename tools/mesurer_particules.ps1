# Coût des particules (étape 3d) sur ce PC : images/s sans limite (vsync coupée), en fenêtre 1344×756 et en plein écran,
# de nuit (le cas le plus chargé : lumière, lucioles, braises) et de jour ; A (effets du JS seuls) puis B, C, D,
# sur le processeur (CPUParticles2D) puis la carte graphique (GPUParticles2D, par défaut). Chaque mesure : 8 s de parcours.
#   powershell -File tools\mesurer_particules.ps1 [-Secondes 8]
param([int]$Secondes = 8)
$g = "C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe"
Set-Location (Split-Path $PSScriptRoot -Parent)
foreach ($h in "nuit", "jour") {
	foreach ($c in @(@('A'), @('B', '--particules-cpu'), @('C', '--particules-cpu'), @('D', '--particules-cpu'), @('B'), @('C'), @('D'))) {
		foreach ($plein in @($false, $true)) {
			$ecran = if ($plein) { @('--fullscreen') } else { @() }
			$r = & $g --path . @ecran --quit-after 99999 res://scenes/potager_zone01.tscn -- --mesure-fps $Secondes --sans-vsync --heure $h --lanterne --particules @c 2>&1 | Select-String "MESURE"
			$m = [regex]::Match("$r", 'images/s=([\d.]+) pire_image=([\d.]+)')
			$fps = [double]$m.Groups[1].Value
			"{0,-5} {1,-22} {2,-12} {3,7:N1} i/s  {4,6:N2} ms/image  pire {5} ms" -f $h, ($c -join ' '), $(if ($plein) { 'plein écran' } else { '1344×756' }), $fps, $(if ($fps) { 1000 / $fps } else { 0 }), $m.Groups[2].Value
		}
	}
}
