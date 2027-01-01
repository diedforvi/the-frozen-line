## Чистая партитура коротких бытовых жестов. Ничего не ищет и не изменяет в актёре.
## Все углы локальные, в радианах: XYZ = наклон/поворот/крен. Для позы с руками вниз.
extends RefCounted

const MOTIFS := [&"tuck_collar", &"straighten_cuff", &"look_down"]
const ZERO := {"head": Vector3.ZERO, "arm_l": Vector3.ZERO, "arm_r": Vector3.ZERO, "forearm_l": Vector3.ZERO, "forearm_r": Vector3.ZERO}

static func phase_for(station: StringName, key: StringName, seed_value: int) -> float:
	# Stable small hash independent of Godot's global RNG and String.hash implementation.
	var h := 17
	for byte in (str(station) + "|" + str(key) + "|" + str(seed_value)).to_utf8_buffer():
		h = (h * 127 + int(byte)) % 1000003
	return float(h) / 1000003.0

static func _bell(t: float, start: float, top: float, hold: float, stop: float) -> float:
	return smoothstep(start, top, t) * (1.0 - smoothstep(hold, stop, t))

static func sample(motif: StringName, elapsed: float, phase: float) -> Dictionary:
	var period := lerpf(14.0, 22.0, phase)
	var t := fposmod(maxf(elapsed, 0.0) + phase * period, period)
	var a := _bell(t, 0.0, 1.15, 2.4, 3.75)
	var b := _bell(t, 0.6, 1.55, 2.5, 3.35)
	var c := _bell(t, 1.35, 1.7, 2.25, 2.85)
	var p := ZERO.duplicate()
	match motif:
		&"tuck_collar":
			# Одной рукой прикрывает воротник со стороны ветра, коротко прижимает шов.
			p.head = Vector3(-0.12 * b, 0.10 * b, 0.06 * c)
			p.arm_l = Vector3(0.66 * a, 0.02 * b, 0.32 * b)
			p.forearm_l = Vector3(2.49 * b + 0.05 * c, -0.07 * c, 0.12 * c)
			p.arm_r = Vector3(0.06 * a, 0, -0.035 * a)
			p.forearm_r = Vector3(0.08 * b, 0, 0)
		&"straighten_cuff":
			# Взгляд на рукав, небольшое касание и поправка варежки.
			p.head = Vector3(-0.12 * a, -0.12 * b, -0.04 * b)
			p.arm_l = Vector3(0.30 * a, -0.05 * a, 0.41 * a)
			p.forearm_l = Vector3(0.81 * a, 0, 0.16 * a)
			p.arm_r = Vector3(0.088 * b, -0.10 * b, -0.341 * b)
			p.forearm_r = Vector3(0.967 * b + 0.03 * c, -0.128 * b, -0.594 * b - 0.020 * c)
		&"look_down":
			# Глазами следит за работой, коротко поднимает подбородок.
			p.head = Vector3(-0.15 * a + 0.035 * c, 0.14 * b, 0.035 * b)
			p.arm_l = Vector3(0.07 * b, 0, -0.035 * b)
			p.arm_r = Vector3(0.05 * a, 0, 0.025 * a)
	return p
