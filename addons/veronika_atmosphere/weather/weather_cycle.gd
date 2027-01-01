extends RefCounted
## Pure, stateless weather model. No saves, global RNG, time-of-day or physics dependencies.
## Values are descriptive / cosmetic: never use them to gate an interaction.

const PERIOD := 92.0
const BLEND := 28.0
const NAMES := ["Ясное окно", "Редкий снег", "Ровный снег", "Позёмка", "Морозная дымка"]
# snowfall, horizontal drift, distant haze, multiplicative light hint
const MOODS := [
	Vector4(0.025, 0.13, 0.04, 1.0),
	Vector4(0.23, 0.32, 0.21, 0.985),
	Vector4(0.61, 0.51, 0.47, 0.958),
	Vector4(0.86, 0.84, 0.61, 0.932),
	Vector4(0.065, 0.08, 0.96, 0.974)
]
const WEIGHTED := [0, 1, 2, 4, 3, 0, 2, 1, 3, 2, 4, 1]

# Bit-mixer intentionally constrained to 31 bits; use local pure noise, no global rand calls.
static func _mix(seed_value: int, step: int, salt: int) -> int:
	var n: int = ((seed_value & 0x7fffffff) ^ ((step & 0x7fffffff) * 65599)) & 0x7fffffff
	n = ((n ^ salt) * 1103515245 + 12345) & 0x7fffffff
	n = (n ^ (n >> 15)) & 0x7fffffff
	n = (n * 48271) & 0x7fffffff
	return n ^ (n >> 13)

static func _regime(seed_value: int, step: int) -> int:
	return WEIGHTED[_mix(seed_value, step, 913) % WEIGHTED.size()]

static func _angle(seed_value: int, salt: int) -> float:
	return TAU * float(_mix(seed_value, 0, salt) % 65536) / 65536.0

## preview_id -1: natural cycle; 0..4: exact regime for look-development and tests.
static func sample_at(seed_value: int, seconds: float, preview_id: int = -1) -> Dictionary:
	var t := maxf(seconds, 0.0) if is_finite(seconds) else 0.0
	var epoch := floori(t / PERIOD)
	var local_t := fposmod(t, PERIOD)
	var previous := _regime(seed_value, maxi(0, epoch - 1))
	var current := _regime(seed_value, epoch)
	var weight := smoothstep(0.0, BLEND, local_t)
	if preview_id >= 0:
		previous = clampi(preview_id, 0, NAMES.size() - 1)
		current = previous
		weight = 1.0
	var p: Vector4 = MOODS[previous].lerp(MOODS[current], weight)
	var phi := _angle(seed_value, 17077)
	var psi := _angle(seed_value, 39105)
	var wave := sin(t * 0.24 + phi) * 0.58 + sin(t * 0.093 + psi) * 0.42
	var gust := smoothstep(0.32, 0.91, wave)
	var angle := 0.36 * sin(t * 0.015 + phi) + 0.18 * sin(t * 0.058 + psi) + phi
	var wind := Vector2(cos(angle), sin(angle)) * p.y * lerpf(0.72, 1.26, gust)
	return {
		"regime": previous if weight < 0.50 else current,
		"title": NAMES[previous if weight < 0.50 else current],
		"snowfall": p.x, "wind": wind, "gust": gust * p.y, "haze": p.z,
		"light_multiplier": p.w, "cycle_seconds": t
	}

## Absolute, continuous advection for the optional visual mesh. A seek or identical
## seed/time reproduces it. No delta*time accumulation; never derived from mutable
## game RNG, nor multiplied by a changing speed at a large elapsed time.
static func drift_at(seed_value: int, seconds: float) -> Vector2:
	var t := maxf(seconds, 0.0) if is_finite(seconds) else 0.0
	var phi := _angle(seed_value, 17077)
	var psi := _angle(seed_value, 39105)
	var axis := Vector2(cos(phi), sin(phi))
	var perp := Vector2(-axis.y, axis.x)
	var a := 0.63 * t + 0.82 * (sin(0.24 * t + phi) - sin(phi))
	var b := 1.6 * (sin(0.093 * t + psi) - sin(psi))
	return axis * a + perp * b
