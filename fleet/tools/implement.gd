extends "res://train/tools/forge.gd"

func link(outer: bool) -> ArrayMesh:
	# Продольная ось звена −Z. Телескопический привод сохраняет поперечник.
	if not outer:
		box(Vector3(0, 0, -0.354), Vector3(0.198, 0.222, 0.711), ENAMEL, 0.028)
		box(Vector3(0, 0, -0.807), Vector3(0.128, 0.149, 0.374), GUN, 0.017)
		for a: float in [-1, 1]:
			box(Vector3(a * 0.103, 0.024, -0.31), Vector3(0.009, 0.104, 0.447), LOWER)
			for i in 4:
				box(Vector3(a * 0.113, 0.023, -0.427 + i * 0.077), Vector3(0.014, 0.089, 0.037), YELLOW, 0.0, Basis(Vector3.RIGHT, -0.427))
			cyl(Vector3(0.069 * a, -0.115, -0.318), Vector3.BACK, 0.045, 0.548, STEEL, 10)
			cyl(Vector3(0.069 * a, -0.115, -0.718), Vector3.BACK, 0.027, 0.447, CHROME, 10)
		box(Vector3(0, 0, -0.672), Vector3(0.232, 0.257, 0.062), GUN, 0.012)
		box(Vector3(0, 0, -0.938), Vector3(0.205, 0.259, 0.047), LOWER, 0.012)
	else:
		box(Vector3(0, 0.011, -0.287), Vector3(0.155, 0.142, 0.591), LOWER, 0.016)
		box(Vector3(0, 0.011, -0.709), Vector3(0.104, 0.108, 0.558), SILVER, 0.019)
		cyl(Vector3(0, -0.095, -0.324), Vector3.BACK, 0.061, 0.557, ENAMEL, 12)
		cyl(Vector3(0, -0.095, -0.779), Vector3.BACK, 0.033, 0.368, CHROME, 10)
		box(Vector3(0, -0.006, -0.59), Vector3(0.195, 0.174, 0.077), GUN, 0.013)
		box(Vector3(0, -0.031, -0.967), Vector3(0.169, 0.237, 0.074), ENAMEL, 0.017)
	for d: float in [0.0, -1.0]:
		cyl(Vector3(0, 0, d), Vector3.RIGHT, 0.137 if d == 0 else 0.095, 0.214, LOWER, 12)
		cyl(Vector3(0, 0, d), Vector3.RIGHT, 0.084 if d == 0 else 0.069, 0.241, STEEL, 12)
		cyl(Vector3(0, 0, d), Vector3.RIGHT, 0.046, 0.256, GOLD, 6)
	return mesh()

func blade() -> ArrayMesh:
	# Вогнутый отвал с гребёнкой, упругими рёбрами и сменными зубьями.
	var profile := [Vector2(-0.109, 0.319), Vector2(-0.044, 0.224),
		Vector2(0.008, 0.079), Vector2(0.026, -0.069), Vector2(-0.029, -0.209),
		Vector2(-0.121, -0.303)]
	for j in profile.size() - 1:
		var p := Vector3(profile[j].x, profile[j].y, 0)
		var q := Vector3(profile[j + 1].x, profile[j + 1].y, 0)
		box((p + q) * 0.5, Vector3(0.042, p.distance_to(q) + 0.013, 1.443),
			ENAMEL if j != 4 else STEEL, 0.007, Basis(Vector3.BACK, atan2(q.x - p.x, p.y - q.y)))
	box(Vector3(-0.099, 0.333, 0), Vector3(0.069, 0.077, 1.493), LOWER, 0.009)
	for side: float in [-1, 1]:
		var z := 0.734 * side
		box(Vector3(-0.015, -0.013, z), Vector3(0.189, 0.661, 0.034), GUN, 0.009)
		box(Vector3(-0.015, 0.219, z + side * 0.023), Vector3(0.137, 0.184, 0.024), YELLOW)
		for i in 4:
			cyl(Vector3(-0.041, 0.23 - 0.15 * i, z + side * 0.037), Vector3.BACK, 0.021, 0.029, SILVER, 6)
		beam(Vector3(0.076, 0.143, 0.542 * side), Vector3(0.111, 0.047, 0), 0.037, 0.064, BRONZE)
		box(Vector3(0.061, -0.011, 0.541 * side), Vector3(0.048, 0.433, 0.06), LOWER)
	for i in 14:
		box(Vector3(-0.117, -0.312, -0.648 + i * 0.099), Vector3(0.048, 0.081, 0.067), YELLOW, 0.006, Basis(Vector3.BACK, -0.476))
		cyl(Vector3(-0.102, -0.251, -0.648 + i * 0.099), Vector3.RIGHT, 0.017, 0.03, SILVER, 6)
	return mesh()

func crusher() -> ArrayMesh:
	cyl(Vector3.ZERO, Vector3.BACK, 0.216, 1.173, GUN, 20)
	for i in 9:
		var z := -0.531 + i * 0.133
		cyl(Vector3.BACK * z, Vector3.BACK, 0.246, 0.082, STEEL, 10)
		for j in 5:
			var theta := TAU * j / 5 + i * 0.394
			var radial := Vector3.UP.rotated(Vector3.BACK, theta)
			var p := radial * 0.278 + Vector3.BACK * z
			box(p, Vector3(0.109, 0.124, 0.073), BRONZE, 0.011, Basis(Vector3.BACK, theta + 0.295))
			box(p + radial * 0.046, Vector3(0.119, 0.044, 0.087), YELLOW, 0.009, Basis(Vector3.BACK, theta + 0.295))
	for a: float in [-1, 1]:
		cyl(Vector3.BACK * 0.602 * a, Vector3.BACK, 0.255, 0.066, LOWER, 14)
		cyl(Vector3.BACK * 0.626 * a, Vector3.BACK, 0.208, 0.058, STEEL, 12)
		cyl(Vector3.BACK * 0.664 * a, Vector3.BACK, 0.117, 0.087, SILVER, 6)
	return mesh()

func guard() -> ArrayMesh:
	for a: float in [-1, 1]:
		var z := 0.686 * a
		box(Vector3(0.218, 0.061, z), Vector3(0.467, 0.173, 0.039), LOWER, 0.012)
		cyl(Vector3(0, 0, z), Vector3.BACK, 0.179, 0.082, ENAMEL, 14)
		cyl(Vector3(0, 0, z + a * 0.041), Vector3.BACK, 0.091, 0.037, INK, 10)
		cyl(Vector3(0, 0, z + a * 0.061), Vector3.BACK, 0.043, 0.037, BRASS, 6)
	box(Vector3(0.403, 0.029, 0), Vector3(0.139, 0.334, 1.389), LOWER, 0.023)
	for j in 6:
		var theta := (j - 1) * 0.314
		var p := Vector3.RIGHT.rotated(Vector3.BACK, theta) * 0.396
		box(p, Vector3(0.041, 0.139, 1.278), ENAMEL if j < 5 else GUN, 0.005, Basis(Vector3.BACK, theta))
	for j in 9:
		box(Vector3(0.479, 0.054, -0.528 + j * 0.132), Vector3(0.022, 0.144, 0.061), YELLOW, 0.0, Basis(Vector3.RIGHT, -0.529))
	return mesh()

func gantry() -> ArrayMesh:
	# Универсальная секция рамного захвата.
	box(Vector3(0, 0, -0.5), Vector3(0.148, 0.162, 1.0), GUN, 0.022)
	for a: float in [-1, 1]:
		box(Vector3(a * 0.084, 0, -0.272), Vector3(0.047, 0.181, 0.493), ENAMEL, 0.009)
		cyl(Vector3(a * 0.078, 0, -0.751), Vector3.BACK, 0.031, 0.474, CHROME, 8)
	for z: float in [-0.021, -0.471, -0.971]:
		box(Vector3(0, 0, z), Vector3(0.247, 0.223, 0.064), LOWER, 0.017)
		box(Vector3(0, 0, z), Vector3(0.252, 0.226, 0.022), YELLOW)
	return mesh()

func file() -> ArrayMesh:
	cyl(Vector3(0, 0, -0.5), Vector3.BACK, 0.111, 0.962, GUN, 12)
	for i in 9:
		var z := -0.089 - i * 0.102
		cyl(Vector3.BACK * z, Vector3.BACK, 0.137, 0.063, SILVER, 12)
		for j in 4:
			var theta := j * PI * 0.5 + i * 0.26
			var tangent := Vector3.UP.rotated(Vector3.BACK, theta)
			box(tangent * 0.153 + Vector3.BACK * z, Vector3(0.086, 0.074, 0.048), YELLOW,
				0.011, Basis(Vector3.BACK, theta + 0.278))
	for z: float in [-0.046, -0.954]:
		cyl(Vector3.BACK * z, Vector3.BACK, 0.156, 0.037, ENAMEL, 12)
	return mesh()

func needle() -> ArrayMesh:
	tri(Vector3(-0.005, -0.008, 0), Vector3(0.002, 0.063, 0), Vector3(0.005, -0.008, 0), Vector3.BACK, SIGNAL)
	return mesh()

func level() -> ArrayMesh:
	box(Vector3(0.5, 0, 0), Vector3(1.0, 0.014, 0.009), JEWEL)
	return mesh()

func beacon() -> ArrayMesh:
	for side: float in [-1, 1]:
		box(Vector3(side * 0.061, 0, 0), Vector3(0.019, 0.081, 0.047), LIGHT, 0.004)
	return mesh()

func pile() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 702359
	var snow := [0x9fd4df, 0xafe4ec, 0xcdf3ff, 0x9bd5ed, 0xe7fbff]
	var count := 9
	var grid: Array = []
	for j in count:
		var row := []
		for i in count:
			var q := Vector3(0.972 * (float(i) / (count - 1) - 0.5), 0, 0.972 * (float(j) / (count - 1) - 0.5))
			q.y = 0.853 + random.randf_range(-0.078, 0.083) - q.length() * 0.284
			row.append(q)
		grid.append(row)
	for j in count - 1:
		for i in count - 1:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j + 1][i]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j][i + 1]
			tri(a, b, d, (b - a).cross(d - a).normalized(), snow[random.randi() % 5])
			tri(c, d, b, (d - c).cross(b - c).normalized(), snow[random.randi() % 5])
			if i == 0:
				_paint(snow[0]).quad(a, b, Vector3(b.x, 0, b.z), Vector3(a.x, 0, a.z), Vector3.LEFT)
			if i == count - 2:
				_paint(snow[1]).quad(c, d, Vector3(d.x, 0, d.z), Vector3(c.x, 0, c.z), Vector3.RIGHT)
			if j == 0:
				_paint(snow[0]).quad(a, d, Vector3(d.x, 0, d.z), Vector3(a.x, 0, a.z), Vector3.FORWARD)
			if j == count - 2:
				_paint(snow[3]).quad(c, b, Vector3(b.x, 0, b.z), Vector3(c.x, 0, c.z), Vector3.BACK)
	for i in 26:
		var c := Vector3(random.randf_range(-0.41, 0.41), 0, random.randf_range(-0.41, 0.41))
		c.y = 0.811 + random.randf_range(-0.057, 0.028) - c.length() * 0.284
		var u := Vector3(random.randf_range(-0.24, 0.24), 1.0, random.randf_range(-0.24, 0.24)).normalized()
		cyl(c, u, random.randf_range(0.036, 0.073), random.randf_range(0.139, 0.331), snow[random.randi() % 5], 5, 0.024)
	return mesh()
