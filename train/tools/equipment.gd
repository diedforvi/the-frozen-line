extends "res://train/tools/forge.gd"

const L = preload("res://train/layout.gd")
const R = preload("res://train/ramp.gd")

func border(x: float, y: float, z: float, w: float, h: float, thick: float, code: int):
	for a: float in [-1, 1]:
		box(Vector3(x, y, z + a * (w - thick) * 0.5), Vector3(0.01, h, thick), code)
		box(Vector3(x, y + a * (h - thick) * 0.5, z), Vector3(0.01, thick, w - 2.0 * thick), code)

func door() -> ArrayMesh:
	opaque.grid_step = 0.179
	# Фасад сохранившейся бирюзовой сдвижной двери. Просвет в створке настоящий.
	box(Vector3(0, -0.52, 0), Vector3(0.078, 1.39, 1.557), TEAL, 0.024)
	box(Vector3(0, 1.074, 0), Vector3(0.078, 0.276, 1.557), TEAL, 0.024)
	for a: float in [-1, 1]:
		box(Vector3(0, 0.557, a * 0.617), Vector3(0.078, 0.81, 0.323), TEAL)
		box(Vector3(a * 0.041, 0, 0.743), Vector3(0.017, 2.41, 0.045), PINE)
		border(a * 0.041, 0.556, 0, 1.05, 0.91, 0.076, RUBBER)
		border(a * 0.047, 0.556, 0, 1.066, 0.926, 0.026, BRASS)
		border(a * 0.041, -0.745, 0, 1.23, 0.433, 0.031, PINE)
		border(a * 0.045, -0.745, 0, 1.187, 0.39, 0.012, BRONZE)
		box(Vector3(a * 0.044, -1.097, 0), Vector3(0.018, 0.173, 1.455), GUN)
		for j in 12:
			box(Vector3(a * 0.054, -1.097, -0.664 + j * 0.12), Vector3(0.006, 0.149, 0.052), YELLOW, 0.0, Basis(Vector3.RIGHT, -0.43))
		for y: float in [-0.95, -0.57, 0.125, 0.98]:
			for z: float in [-0.63, 0.63]:
				cyl(Vector3(a * 0.046, y, z), Vector3.RIGHT, 0.013, 0.016, BRASS, 6)
		box(Vector3(a * 0.042, -0.092, 0), Vector3(0.012, 0.1, 1.47), PAPER)
		box(Vector3(a * 0.044, -0.178, 0), Vector3(0.012, 0.019, 1.47), PAPER)
		box(Vector3(a * 0.049, -0.24, 0), Vector3(0.014, 0.36, 0.657), PINE, 0.006)
		box(Vector3(a * 0.057, -0.24, 0), Vector3(0.01, 0.279, 0.593), INK, 0.004)
		for z: float in [-0.199, 0.199]:
			cyl(Vector3(a * 0.076, -0.24, z), Vector3.RIGHT, 0.059, 0.046, BRONZE)
			cyl(Vector3(a * 0.096, -0.24, z), Vector3.RIGHT, 0.043, 0.022, GOLD)
		cyl(Vector3(a * 0.087, -0.24, 0), Vector3.BACK, 0.032, 0.407, YELLOW)
		for z: float in [-0.149, 0.149]:
			cyl(Vector3(a * 0.087, -0.24, z), Vector3.BACK, 0.033, 0.018, BRONZE)
		for z: float in [-0.431, -0.51]:
			beam(Vector3(a * 0.05, -0.24, z + 0.053), Vector3(a * 0.05, -0.183, z), 0.014, 0.016, PAPER)
			beam(Vector3(a * 0.05, -0.24, z + 0.053), Vector3(a * 0.05, -0.297, z), 0.014, 0.016, PAPER)
		letters(Vector3(a * 0.053, 1.105, 0), "СЕВЕРНАЯ МАГИСТРАЛЬ", 0.061, PAPER, a * PI / 2.0, 1.34)
		letters(Vector3(a * 0.053, -0.747, 0), "СТРЕЛА   •   07", 0.091, PAPER, a * PI / 2.0, 1.02)
	pane(Vector3(0,0.557,0),Vector3.BACK*.469,Vector3.UP*.396,Vector3.RIGHT)
	for z: float in [-0.251, 0.251]:
		box(Vector3(0, 0.557, z), Vector3(0.038, 0.784, 0.024), STEEL)
	return mesh()

func steps() -> ArrayMesh:
	for j in R.COUNT:
		var center := R.tread(j)
		box(center - Vector3.UP * R.TREAD.y * 0.5, R.TREAD, GUN, 0.015)
		box(center + Vector3.RIGHT * 0.119, R.EDGE, YELLOW, 0.005)
		for i in 3:
			box(center + Vector3(-0.098 + 0.066 * i, 0.001, 0), Vector3(0.027, 0.012, 1.283), SILVER)
	for side: float in [-1, 1]:
		var z := side * R.RAIL_OFFSET
		beam(Vector3(R.RAIL_START.x, R.RAIL_START.y, z), Vector3(R.RAIL_STOP.x, R.RAIL_STOP.y, z),
			R.RAIL_WIDTH, R.RAIL_DEPTH, STEEL, 0.017)
		for j in 5:
			cyl(R.bolt(j, side), Vector3.BACK, R.BOLT_R, R.BOLT_T, SILVER, 6)
	return mesh()

func false_wall(side: float) -> ArrayMesh:
	indoor = true
	box(Vector3(side * 0.351, 2.122, 0), Vector3(0.702, 2.437, 0.109), WALNUT, 0.012)
	for j in 4:
		box(Vector3(side * (0.092 + float(j) * 0.171), 2.108, 0.057), Vector3(0.161, 2.36, 0.024), CHESTNUT, 0.008)
	for y: float in [1.01, 1.65, 2.242, 3.2]:
		box(Vector3(side * 0.352, y, 0.079), Vector3(0.68, 0.073, 0.029), MAHOGANY, 0.006)
		box(Vector3(side * 0.352, y - 0.043, 0.08), Vector3(0.68, 0.009, 0.025), GOLD)
	box(Vector3(side * 0.351, 2.752, 0.072), Vector3(0.54, 0.696, 0.035), OAK, 0.014)
	box(Vector3(side * 0.351, 2.752, 0.092), Vector3(0.492, 0.638, 0.015), CHESTNUT)
	box(Vector3(side * 0.351, 1.34, 0.072), Vector3(0.54, 0.413, 0.035), OAK, 0.014)
	box(Vector3(side * 0.351, 1.34, 0.092), Vector3(0.492, 0.364, 0.015), CHESTNUT)
	if side < 0:
		rose(Vector3(-0.26, 1.95, 0.085))
	else:
		box(Vector3(0.33, 1.95, 0.079), Vector3(0.44, 0.19, 0.034), BRONZE, 0.007)
		box(Vector3(0.33, 1.95, 0.099), Vector3(0.403, 0.158, 0.011), PINE)
		letters(Vector3(0.33, 1.955, 0.11), "АРХИВ", 0.055, BRASS)
	return mesh()

func rose(c: Vector3):
	cyl(c, Vector3.BACK, 0.16, 0.051, BRONZE, 16)
	cyl(c + Vector3.BACK * 0.03, Vector3.BACK, 0.146, 0.025, GOLD, 16)
	cyl(c + Vector3.BACK * 0.046, Vector3.BACK, 0.123, 0.014, INK, 24)
	for j in 8:
		var r := Vector3.RIGHT.rotated(Vector3.BACK, PI * j / 4.0)
		var t := Vector3(-r.y, r.x, 0.0)
		var p := c + Vector3.BACK * 0.059
		tri(p + r * (0.114 if not j % 2 else 0.078), p + t * 0.025, p - t * 0.025, Vector3.BACK, BRASS)
	cyl(c + Vector3.BACK * 0.061, Vector3.BACK, 0.027, 0.022, JEWEL, 8)

func pickup(kind: int) -> ArrayMesh:
	indoor = true
	if kind == L.FREIGHT:
		box(Vector3.ZERO, Vector3(0.545, 0.357, 0.462), OAK, 0.032)
		for y: float in [-0.13, 0.068, 0.157]:
			box(Vector3(0, y, 0), Vector3(0.558, 0.023, 0.472), WALNUT)
		for x: float in [-0.185, 0.185]:
			box(Vector3(x, 0, 0), Vector3(0.044, 0.389, 0.485), GOLD, 0.008)
		box(Vector3(0, 0.055, 0.254), Vector3(0.111, 0.127, 0.045), BRONZE, 0.012)
		cyl(Vector3(0, 0.057, 0.28), Vector3.BACK, 0.019, 0.015, JEWEL, 8)
	elif kind == L.DINER or kind == 8:
		# Бархатная подставка с часами и штурманский компас в тайнике.
		box(Vector3(0, -0.101, 0), Vector3(0.48, 0.111, 0.408), MAHOGANY, 0.023)
		box(Vector3(0, -0.081, 0), Vector3(0.484, 0.016, 0.411), BRASS)
		box(Vector3(0, -0.033, 0), Vector3(0.432, 0.03, 0.355), PINE)
		for x: float in [-0.122, 0.122]:
			beam(Vector3(x, -0.03, 0), Vector3(x, 0.127, -0.063), 0.023, 0.033, GOLD)
		if kind == 8:
			rose(Vector3(0, 0.105, -0.041))
		else:
			cyl(Vector3(0, 0.103, 0), Vector3.BACK, 0.153, 0.048, GOLD, 20)
			cyl(Vector3(0, 0.103, 0.027), Vector3.BACK, 0.13, 0.018, PAPER, 20)
			for i in 12:
				var a := i * TAU / 12
				cyl(Vector3(cos(a) * 0.107, 0.103 + sin(a) * 0.107, 0.042), Vector3.BACK, 0.008, 0.01, WALNUT, 6)
			rod(Vector3(0.058, 0.144, 0.043), Vector3(0.0, 0.103, 0.043), 0.009, INK)
			rod(Vector3(0.0, 0.103, 0.044), Vector3(-0.08, 0.181, 0.044), 0.008, INK)
			ring(Vector3(0, 0.283, 0), Vector3.BACK, 0.036, 0.012, 0.023, BRASS)
			cyl(Vector3(0, 0.103, 0.048), Vector3.BACK, 0.018, 0.017, JEWEL)
	elif kind == L.TANK:
		box(Vector3(0, -0.135, 0), Vector3(0.536, 0.1, 0.338), NAVY, 0.015)
		for i in 3:
			var x := -0.173 + i * 0.173
			cyl(Vector3(x, 0.008, 0), Vector3.UP, 0.071, 0.248, [JADE, JEWEL, AMBER][i])
			cyl(Vector3(x, 0.15, 0), Vector3.UP, 0.058, 0.046, BRASS, 8)
			cyl(Vector3(x, 0.05, 0), Vector3.UP, 0.072, 0.057, PAPER)
		box(Vector3(0, -0.043, 0), Vector3(0.539, 0.05, 0.346), GOLD, 0.008)
	elif kind == L.ENGINE:
		box(Vector3(0, -0.089, 0), Vector3(0.46, 0.15, 0.39), PAPER, 0.013)
		box(Vector3(-0.227, -0.089, 0), Vector3(0.052, 0.181, 0.41), BERRY, 0.014)
		for y: float in [-0.169, -0.009]:
			box(Vector3(0, y, 0), Vector3(0.476, 0.021, 0.408), BERRY, 0.009)
		box(Vector3(0.167, -0.089, 0), Vector3(0.043, 0.188, 0.414), WALNUT)
		ring(Vector3(0.056, 0.024, -0.09), Vector3.UP, 0.058, 0.021, 0.032, BRASS)
		rod(Vector3(0.056, 0.024, -0.04), Vector3(0.056, 0.024, 0.143), 0.015, BRASS)
		box(Vector3(0.077, 0.024, 0.115), Vector3(0.072, 0.03, 0.026), GOLD)
		cyl(Vector3(0, -0.084, 0.211), Vector3.BACK, 0.015, 0.025, JEWEL)
	else:
		var cloth: int = {L.MAIL: BERRY, L.PASSENGER: TEAL, L.LUGGAGE: MAPLE, L.WORKSHOP: YELLOW}[kind]
		var trim := WALNUT if kind != L.WORKSHOP else GUN
		box(Vector3.ZERO, Vector3(0.492, 0.325, 0.363), cloth, 0.039)
		box(Vector3(0, 0.066, 0), Vector3(0.498, 0.024, 0.369), trim, 0.008)
		pipe([Vector3(-0.064, 0.16, 0), Vector3(-0.064, 0.226, 0), Vector3(0.064, 0.226, 0), Vector3(0.064, 0.16, 0)], 0.016, trim)
		for a: float in [-1, 1]:
			box(Vector3(a * 0.147, 0, 0), Vector3(0.039, 0.337, 0.371), trim, 0.008)
			for b: float in [-1, 1]:
				box(Vector3(a * 0.147, 0.053, b * 0.193), Vector3(0.055, 0.066, 0.024), GOLD, 0.004)
				box(Vector3(a * 0.147, 0.053, b * 0.207), Vector3(0.031, 0.033, 0.009), HIDE)
				box(Vector3(a * 0.206, -0.13, b * 0.153), Vector3(0.079, 0.069, 0.065), BRASS, 0.014)
			box(Vector3(0, -0.012, a * 0.19), Vector3(0.151, 0.094, 0.012), PAPER)
			cyl(Vector3(0, -0.012, a * 0.201), Vector3.BACK, 0.024, 0.015, JEWEL, 8)
		if kind == L.MAIL:
			box(Vector3(-0.25, 0.002, 0), Vector3(0.016, 0.13, 0.216), WHITE)
			for z: float in [-0.1, 0.1]:
				rod(Vector3(-0.26, 0.06, z), Vector3(-0.26, -0.011, 0), 0.006, RED, 6)
	return mesh()
