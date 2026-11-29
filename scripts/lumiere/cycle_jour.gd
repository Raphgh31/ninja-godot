# L'heure du monde : portage EXACT de DayCycle (src/game/daylight.js du jeu JS).
# 5 minutes de jour, 3 de nuit, fondus de 30 s ; t en secondes depuis l'aube (0 … 480).
class_name CycleJour
extends RefCounted

const JOUR := 300.0
const NUIT := 180.0
const RAMPE := 30.0
const LEN := JOUR + NUIT

var t := 20.0

static func ss(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func update(dt: float) -> void:
	t = fposmod(t + dt, LEN)

## 0 le jour, 1 la nuit.
func night() -> float:
	var h := RAMPE / 2.0
	var a := JOUR - h
	var b := JOUR + h
	var c := LEN - h
	if t < h:
		return 1.0 - ss((t + h) / RAMPE)
	if t < a:
		return 0.0
	if t < b:
		return ss((t - a) / RAMPE)
	if t < c:
		return 1.0
	return 1.0 - ss((t - c) / RAMPE)

## Le matin (0 … 1) : il monte à la fin de la nuit, plein au lever du soleil, s'efface 1 min 30 après l'aube.
func dawn() -> float:
	var tt := t - LEN if t > LEN - 40.0 else t
	return ss((tt + 18.0) / 22.0) * (1.0 - ss((tt - 25.0) / 65.0))

## Le matin, où en est le soleil : 0 sur l'horizon, 1 déjà haut.
func sunrise() -> float:
	var tt := t - LEN if t > LEN - 40.0 else t
	return clampf((tt + 18.0) / 110.0, 0.0, 1.0)

## Le soir (0 … 1) : l'heure dorée puis le coucher.
func eve() -> float:
	var a := JOUR - 95.0
	if t < a or t > JOUR + 40.0:
		return 0.0
	return ss((t - a) / 70.0) * (1.0 - ss((t - JOUR - 6.0) / 26.0))

## Le soir, la course du soleil : 0 encore haut, 1 couché.
func sunset() -> float:
	return clampf((t - (JOUR - 95.0)) / 112.0, 0.0, 1.0)

func dusk() -> float:
	return maxf(dawn(), eve())

## Se place à un moment : matin, midi (jour), soir, nuit, aube (mêmes valeurs que set() du JS).
func regler(quand: String) -> void:
	var m := {"matin": 12.0, "midi": 150.0, "jour": 150.0, "soir": JOUR - 22.0, "nuit": JOUR + 60.0, "aube": LEN - 6.0}
	if m.has(quand):
		t = m[quand]
