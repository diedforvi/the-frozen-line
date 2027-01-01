extends RefCounted
## Pure geometry recipes. All body dimensions are in metres in a right-handed
## mounting frame: +X out of side sheet, +Y up, +Z along side. No scene queries.
const METALS := [
	Color("#64757a"), Color("#737866"), Color("#626e72"),
	Color("#756e64"), Color("#6a7774"), Color("#68777e")]
const DARK := Color("#3d494b")
const IRON := Color("#515d5d")
const SEAM := Color("#454d48")
const OXIDE := Color("#856e57")
const EDGE := Color("#8e9690")
const ZINC := Color("#828b85")
const FAMILIES := 5

static func variant_for(car_index: int, world_seed: int) -> int:
	# A rotation within each five-car block keeps every family represented
	# even when the map seed changes; local RNG never touches gameplay RNG.
	return posmod(car_index + _mix(car_index / FAMILIES, world_seed) % FAMILIES, FAMILIES)

static func _mix(i: int, seed_value: int) -> int:
	var x := ((i + 1) * 73856093) ^ ((seed_value & 0x7fffffff) * 19349663)
	x = (x ^ (x >> 13)) & 0x7fffffff
	return ((x * 1274126177) ^ (x >> 11)) & 0x7fffffff

static func _part(out: Array, shape: StringName, p: Vector3, size: Vector3, ink: Color, orient: Basis = Basis.IDENTITY) -> void:
	out.append([shape, Transform3D(orient.scaled_local(size), p), ink])

static func _panel(out: Array, x: float, y: float, z: float, thick: float, height: float, length_z: float, ink: Color) -> void:
	_part(out, &"plate", Vector3(x,y,z), Vector3(thick,height,length_z), ink)

static func _rod(out: Array, a: Vector3, b: Vector3, diameter: float, ink: Color) -> void:
	var v := b-a
	if v.length_squared() < 0.00000001:
		return
	var orient := Basis(Quaternion(Vector3.UP,v.normalized()))
	_part(out, &"rod", (a+b)*0.5, Vector3(diameter,v.length(),diameter), ink, orient)

static func _bolt(out: Array, x: float, y: float, z: float, r: float = 0.014) -> void:
	_rod(out,Vector3(x-0.007,y,z),Vector3(x+0.003,y,z),r*2.0,ZINC)

static func _clip(out: Array, z: float, high: bool, face: float = 0.075) -> void:
	_panel(out,face*0.52,0,z,face,0.158,0.047,DARK)
	if high:
		_panel(out,face+0.005,0,z,0.012,0.142,0.033,ZINC)
		_bolt(out,face+0.015,0.055,z,0.008)

static func body_recipe(index: int, world_seed: int, high: bool, family_override: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix(index,world_seed)
	var paint: Color = METALS[rng.randi_range(0,METALS.size()-1)]
	var k := rng.randf_range(0.94,1.04)
	var mirror := -1.0 if (rng.randi() & 1) == 1 else 1.0
	var out: Array = []
	var family := variant_for(index,world_seed) if family_override < 0 else posmod(family_override,FAMILIES)
	match family:
		0: # Shallow, latched service cover with two rolled stiffening ribs.
			_panel(out,0.015,0,0,0.030,0.37,0.87*k,SEAM)
			_panel(out,0.038,0,0,0.020,0.33,0.82*k,paint)
			for sy in [-1,1]:
				_panel(out,0.052,float(sy)*0.079,0,0.019,0.022,0.49*k,paint.lightened(0.07))
			for sz in [-1,1]:
				_panel(out,0.056,0,float(sz)*0.34*k,0.027,0.063,0.046,IRON)
				if high:
					for sy in [-1,1]:
						_bolt(out,0.050,float(sy)*0.122,float(sz)*0.32*k)
			if high:
				_panel(out,0.051,-0.142,mirror*0.19*k,0.006,0.012,0.125,OXIDE)
		1: # Two external lines with a real jog and three saddle clamps.
			for band in [-1,1]:
				var y := 0.05*float(band)
				var start := Vector3(0.041,y,-0.60*k)
				var bend_a := Vector3(0.041,y,0.20*k)
				var bend_b := Vector3(0.041,y+0.042,0.28*k)
				var end := Vector3(0.041,y+0.042,0.59*k)
				var col := paint if band < 0 else IRON
				_rod(out,start,bend_a,0.031,col)
				_rod(out,bend_a,bend_b,0.031,col)
				_rod(out,bend_b,end,0.031,col)
			for zz in [-0.48,-0.06,0.46]:
				_clip(out,float(zz)*k,high)
		2: # Vent housing: dark recess, six sloped rain louvres and drip lip.
			_panel(out,0.021,0,0,0.042,0.39,0.67*k,paint.darkened(0.12))
			_panel(out,0.045,0,0,0.014,0.29,0.54*k,DARK)
			for j in range(5):
				_part(out,&"box",Vector3(0.064,0.100-0.053*j,0),Vector3(0.038,0.024,0.50*k),paint,Basis(Vector3.FORWARD,-0.36))
			_panel(out,0.062,0.178,0,0.050,0.025,0.68*k,ZINC)
			if high:
				for sz in [-1,1]:
					for sy in [-1,1]:
						_bolt(out,0.043,float(sy)*0.141,float(sz)*0.286*k,0.010)
		3: # Field repair doubler: overlapping sheet, old primer and rivet rows.
			_panel(out,0.010,0,0,0.020,0.35,1.00*k,paint.darkened(0.22))
			_panel(out,0.027,0.011,-0.047*mirror,0.015,0.29,0.81*k,paint)
			_panel(out,0.039,-0.006,0.267*mirror*k,0.011,0.24,0.11,paint.lightened(0.105))
			if high:
				for sy in [-1,1]:
					for j in range(5):
						_bolt(out,0.037,float(sy)*0.097,(-0.334+j*0.148)*mirror*k,0.010)
				_panel(out,0.037,-0.120,-mirror*0.24,0.004,0.010,0.081,OXIDE)
		4: # A shallow bolted sill stiffener. No handles, labels or gameplay cues.
			_panel(out,0.016,-0.034,0,0.032,0.236,1.11*k,paint.darkened(0.16))
			_panel(out,0.039,0.040,0,0.044,0.029,1.02*k,EDGE)
			_panel(out,0.038,-0.114,0.035*mirror,0.028,0.021,0.91*k,IRON)
			for j in range(3):
				_panel(out,0.051,-0.041,(-0.36+0.35*j)*k,0.052,0.152,0.049,paint)
				if high:
					_bolt(out,0.081,-0.073,(-0.36+0.35*j)*k,0.013)
	return out

static func ground_recipe(index: int, world_seed: int, high: bool) -> Array:
	# 2.6 x 0.54 m cable trough beside the track; never placed automatically.
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix(index+1450,world_seed)
	var out: Array = []
	var n := rng.randi_range(2,3)
	var l := rng.randf_range(0.65,0.82)
	var col := Color("#747c74").darkened(rng.randf_range(0.0,0.13))
	var span := l*float(n)
	_part(out,&"box",Vector3(0,0.031,0),Vector3(0.45,0.084,span+0.03),Color("#555e58"))
	for j in range(n):
		var z := (j-(n-1)*0.5)*l
		var variation := col.lightened(rng.randf_range(0.0,0.08))
		_part(out,&"box",Vector3(0,0.096,z),Vector3(0.50,0.051,l-0.018),variation)
		if high:
			# Embedded assembly marks in each lid are flush and cannot be picked up.
			for sz in [-1,1]:
				_part(out,&"box",Vector3(-0.164,0.123,z+float(sz)*l*0.31),Vector3(0.064,0.004,0.018),IRON)
			var scuff := rng.randf_range(-0.07,0.07)
			_part(out,&"box",Vector3(0.16+scuff,0.122,z-0.09),Vector3(0.024,0.003,0.16),variation.lightened(0.09))
		else:
			# Consume the same draw so layout colours do not shift on LOD change.
			rng.randf_range(-0.07,0.07)
	return out
