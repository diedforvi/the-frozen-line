extends RefCounted
## Pure adapter for the existing route air. It never writes to the game.
## Invoke at the END of the host's normal update_sky() and always pass fresh base
## values, not the previous result. Modes 0..3 are the existing saved weather IDs.
const Cycle = preload("res://addons/veronika_atmosphere/weather/weather_cycle.gd")

## Host-owned weather ids, not ids from the optional preview. In particular host 3
## means mist, whereas standalone preset 3 means spindrift. Calm base 0 spans two
## natural snowfall densities without changing run.d.weather or the event clock.
static func host_mood(seed_value: int, elapsed: float, host_weather: int) -> Dictionary:
	var t := maxf(elapsed, 0.0) if is_finite(elapsed) else 0.0
	match host_weather:
		1: return Cycle.sample_at(seed_value, t, 0)
		2: return Cycle.sample_at(seed_value, t, 3)
		3: return Cycle.sample_at(seed_value, t, 4)
		_:
			var a := Cycle.sample_at(seed_value,t,1)
			var b := Cycle.sample_at(seed_value,t,2)
			var w := smoothstep(-0.88,0.88,sin(t*TAU/132.0+float(posmod(seed_value,270))*TAU/270.0))
			var result := a.duplicate()
			for k in ["snowfall","haze","light_multiplier","gust"]:
				result[k] = lerpf(float(a[k]),float(b[k]),w)
			result.wind = (a.wind as Vector2).lerp(b.wind,w)
			if w >= 0.5:
				result.regime = b.regime
				result.title = b.title
			return result

## Compute render-only values. Does NOT change base wind (used by audio), fog_density,
## clock, saved weather ID, visibility distance, light colour, quality, story or play.
## Disabled / non-exterior / reduced-motion / base snowfall off = exact identity.
## base_sky_affect must be the host’s unmodified baseline (0.08 in audited source).
static func compose(seed_value: int, elapsed: float, weather_id: int,
		base_snow_ratio: float, base_gravity: Vector3, base_sun: float,
		base_sky_affect: float, enabled: bool, exterior: bool, motion: bool, snow_on: bool) -> Dictionary:
	var raw := {"snow_ratio":base_snow_ratio,"gravity":base_gravity,"sun_energy":base_sun,"sky_affect":base_sky_affect}
	if not enabled or not exterior or not motion or not snow_on or weather_id < 0 or weather_id > 3:
		return raw
	var mood := host_mood(seed_value,elapsed,weather_id)
	var g := float(mood.gust)
	var fall := float(mood.snowfall)
	var lateral := mood.wind as Vector2
	# Never increase the current quality-tier snow draw budget/visibility cost.
	raw.snow_ratio = clampf(base_snow_ratio * (0.88 + 0.12*fall),0.0,base_snow_ratio)
	raw.gravity = base_gravity + Vector3(lateral.x,0.0,lateral.y) * (0.16 + 0.28*g)
	raw.sun_energy = base_sun * lerpf(1.0, float(mood.light_multiplier), 0.42)
	# Only distant sky's fog fraction, not density of fog between camera and objects.
	raw.sky_affect = minf(1.0,base_sky_affect + float(mood.haze)*0.12)
	return raw
