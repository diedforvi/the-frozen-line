extends "res://fleet/tools/chassis.gd"

func build(id: int) -> ArrayMesh:
	opaque.grid_step = 0.293
	match id:
		F.SLED:
			sled()
		F.SKI, F.TOW:
			runner(id)
			snowmobile(id)
			if id == F.TOW:
				trailer()
		F.LYNX, F.BOREAL, F.VORTEX:
			if id != F.VORTEX:
				runner(id)
			tractor(id)
			cab(id)
			if id == F.BOREAL:
				melter()
	bed(id)
	controls(id)
	return mesh()

func sled():
	for a: float in [-1, 1]:
		var x := 0.446 * a
		skid(x, -1.176, 1.18, 0.107)
		for z: float in [-0.714, 0.015, 0.661, 0.901]:
			beam(Vector3(x, 0.089, z), Vector3(x, 0.246, z - 0.055), 0.068, 0.081, TEAL)
		for i in 3:
			var z := -0.718 + i * 0.646
			cyl(Vector3(x, 0.183, z), Vector3.RIGHT, 0.029, 0.095, GOLD, 6)
		var bar := F.grip(F.SLED, a)
		pipe([Vector3(x, 0.173, 0.133), Vector3(x, 1.049, 0.291),
			Vector3(x, bar.y, bar.z), bar + Vector3.RIGHT * a * .084], 0.027, STEEL, 10)
		# Стальная трубка проходит ВНУТРИ рифлёной накладки, которая принимает ладонь.
		rod(bar + Vector3.RIGHT * a * .089, Vector3(0, bar.y, bar.z), .017, STEEL, 10)
		cyl(Vector3(x, 0.682, 0.228), Vector3(0, 0.873, 0.159), 0.038, 0.481, PINE, 10)
		beam(Vector3(x, 0.24, 0.901), Vector3(x, 0.865, 0.25), 0.052, 0.064, CHESTNUT)
		box(Vector3(x, 0.188, 0.841), Vector3(0.188, 0.109, 0.676), CHESTNUT, 0.016)
		for j in 5:
			box(Vector3(x, 0.241, 0.656 + 0.073 * j), Vector3(0.134, 0.011, 0.026), RUBBER)
	for z: float in [-0.706, 0.164, 0.752]:
		box(Vector3(0, 0.223, z), Vector3(0.975, 0.062, 0.103), OAK)
	# Шнур буксировки в транспортном положении.
	pipe([Vector3(-0.385, 0.247, -0.834), Vector3(-0.206, 0.39, -1.08),
		Vector3(0, 0.606, -1.182), Vector3(0.206, 0.39, -1.08), Vector3(0.385, 0.247, -0.834)], 0.016, LINEN, 8)
	ring(Vector3(0, 0.638, -1.161), Vector3.BACK, 0.091, 0.019, 0.035, BIRCH, 12)

func controls(id: int):
	var e: Vector3 = F.EYE[id]
	var instruments := F.meter(id)
	for side: float in [-1, 1]:
		var grip := F.grip(id, side)
		if id <= F.TOW:
			cyl(grip, Vector3.RIGHT, 0.019, 0.167, TIRE)
			for i in 8:
				cyl(grip + Vector3.RIGHT * (i - 3.5) * 0.017, Vector3.RIGHT, 0.02, 0.006, GRAPHITE)
			for d: float in [-1, 1]:
				cyl(grip + Vector3.RIGHT * d * 0.077, Vector3.RIGHT, 0.025, 0.011, GUN if d == side else AMBER)
			if id != F.SLED:
				var p := grip - Vector3.RIGHT * side * 0.101
				box(p, Vector3(0.081, 0.086, 0.071), BLACK, 0.014)
				box(p + Vector3(0, 0.026, 0.032), Vector3(0.049, 0.036, 0.023), SIGNAL if side < 0 else JEWEL, 0.009)
				pipe([grip + Vector3.RIGHT * side * 0.046, p,
					e + Vector3(0.136 * side, -0.426, -0.593), e + Vector3(0, -0.446, -0.593)], 0.017, SILVER)
				pipe([p, p + Vector3(0, 0.034, -0.071), p + Vector3(side * 0.137, 0.022, -0.067)], 0.007, STEEL)
				pipe([p + Vector3(0.034, -0.027, -0.008), p + Vector3(0.029, -0.136, -0.06),
					e + Vector3(0.036 * side, -0.509, -0.643)], 0.009, RUBBER, 6)
		else:
			var pivot := e + Vector3(0.315 * side, -0.709, -0.402)
			box(pivot - Vector3.UP * 0.089, Vector3(0.188, 0.231, 0.341), BLACK, 0.031)
			# Шток кончается в шейке, ниже мизинца. Выше идёт уже вертикальная рукоять.
			var neck := grip - Vector3.UP * .098
			var axis := (neck - pivot).normalized()
			rod(pivot, neck, 0.023, SILVER)
			cyl(neck, Vector3.UP, .026, .016, GUN)
			for i in 6:
				cyl(pivot + axis * (0.025 + i * 0.018), axis, 0.069 - 0.006 * i, 0.021, RUBBER, 10)
			cyl(grip - Vector3.UP * .015, Vector3.UP, .02, .167, TIRE, 20)
			cyl(grip + Vector3.UP * .082, Vector3.UP, 0.035, 0.053, GUN)
			cyl(grip + Vector3.UP * .114, Vector3.UP, 0.023, 0.016, RED if side > 0 else GOLD)
			pipe([pivot + Vector3(0, -0.074, -0.065), e + Vector3(side * 0.395, -0.891, -0.614),
				e + Vector3(side * 0.492, -0.692, -0.762)], 0.021, RUBBER, 7)
	if id == F.SLED:
		# Стрелочный компас на перекладине саней.
		var compass := e + Vector3(0, -0.358, -0.502)
		var axis := Vector3(0, 0.603, 0.797)
		cyl(compass, axis, 0.065, 0.047, BRONZE, 16)
		cyl(compass + axis * 0.026, axis, 0.055, 0.014, NAVY, 16)
		var c := compass + axis * 0.037
		var up := axis.cross(Vector3.RIGHT)
		tri(c - Vector3.RIGHT * 0.012, c + Vector3.RIGHT * 0.012, c + up * 0.05, axis, SIGNAL)
		tri(c - Vector3.RIGHT * 0.012, c + Vector3.RIGHT * 0.012, c - up * 0.05, axis, PAPER)
		return
	var meter_width := 0.381 if id <= F.TOW else 0.632
	var middle := instruments + Vector3(0, -0.029, -0.051)
	box(middle, Vector3(meter_width + 0.061, 0.252, 0.155), INK, 0.031)
	box(middle + Vector3(0, 0, 0.083), Vector3(meter_width, 0.185, 0.019), BLACK, 0.008)
	var gauge := instruments + Vector3(-0.079, -0.024, 0.037)
	cyl(gauge, Vector3.BACK, 0.084, 0.029, STEEL, 32)
	cyl(gauge + Vector3.BACK * 0.016, Vector3.BACK, 0.073, 0.017, 0x182531, 32)
	ring(gauge+Vector3.BACK*.024,Vector3.BACK,.08,.005,.009,BRONZE,32)
	for i in 19:
		var theta := (-0.73 + i * 1.46 / 18.0) * PI
		var v := Vector3.UP.rotated(Vector3.BACK, -theta)
		var col := RED if i > 14 else (LIGHT if not i % 3 else PAPER)
		var p := gauge + Vector3.BACK * 0.029
		rod(p + v * (0.053 if not i % 3 else 0.059), p + v * 0.067, 0.0021, col, 5)
		if i%3==0:
			letters(p+v*.039,str(i*10),.0118,WHITE,0.,.023)
	cyl(gauge + Vector3.BACK * 0.039, Vector3.BACK, 0.009, 0.022, SILVER, 8)
	box(instruments + Vector3(0.090, 0.002, 0.042), Vector3(0.141, 0.072, 0.018), 0x103036, 0.007)
	letters(instruments + Vector3(0.091, -0.054, 0.045), "КМ/Ч", 0.016, PAPER, 0, 0.108)
	box(instruments + Vector3(0.089, -0.09, 0.045), Vector3(0.14, 0.019, 0.012), STEEL, 0.004)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			var screw:=instruments+Vector3(s*(meter_width*.5-.011),-.029+.078*t,.048)
			cyl(screw,Vector3.BACK,.005,.011,BRONZE,8)
			box(screw+Vector3.BACK*.006,Vector3(.007,.0015,.002),GUN,.0,Basis(Vector3.BACK,-.423*s))
	if id >= F.LYNX:
		for a: float in [-1, 1]:
			letters(instruments+Vector3(a*.239,.05,.046),"ХОД" if a<0. else "СЕТЬ",.014,PAPER,0.,.095)
			for j in 3:
				var pos := instruments + Vector3(a * 0.239, 0.016 - j * 0.047, 0.047)
				box(pos, Vector3(0.082, 0.034, 0.027), GUN, 0.005)
				box(pos + Vector3.BACK * 0.017, Vector3(0.051, 0.015, 0.009), [JEWEL, LIGHT, SIGNAL][j] if a > 0 else [TEAL, AMBER, GUN][j])

func snowmobile(id: int):
	var offset := F.OFFSET_TOW if id == F.TOW else 0.0
	var pivot := Vector3.BACK * offset
	box(pivot + Vector3(0, 0.425, 0.201), Vector3(0.694, 0.139, 1.873), GUN, 0.039)
	box(pivot + Vector3(0, 0.537, 0.331), Vector3(0.667, 0.168, 1.841), LOWER, 0.061)
	box(pivot + Vector3(0, 0.676, 0.278), Vector3(0.436, 0.184, 0.819), GRAPHITE, 0.082)
	box(pivot + Vector3(0, 0.741, 0.277), Vector3(0.438, 0.099, 0.711), TIRE, 0.048)
	for j in 6:
		box(pivot + Vector3(0, 0.789, 0.106 + j * 0.091), Vector3(0.357, 0.009, 0.021), GUN)
	# Обтекатель вытянут вдоль Z с меняющимся профилем.
	var sections := [
		[-1.173, 0.643, 0.203, 0.098], [-1.052, 0.683, 0.342, 0.184],
		[-0.771, 0.737, 0.459, 0.262], [-0.535, 0.762, 0.477, 0.289],
		[-0.267, 0.686, 0.431, 0.228], [-0.111, 0.603, 0.291, 0.122]
	]
	for i in sections.size() - 1:
		for j in 14:
			var a := _cross(sections[i], j) + pivot
			var b := _cross(sections[i], j + 1) + pivot
			var c := _cross(sections[i + 1], j + 1) + pivot
			var d := _cross(sections[i + 1], j) + pivot
			var n := (b - a).cross(d - a).normalized()
			var hue := LOWER if j >= 8 and j < 13 else ENAMEL
			if j == 1 or j == 5:
				hue = STRIPE
			_paint(hue).quad(a, b, c, d, n)
			if i == 0:
				tri(pivot + Vector3(0, sections[i][1], sections[i][0]), a, b, Vector3.FORWARD, LOWER)
			if i == sections.size() - 2:
				tri(pivot + Vector3(0, sections[i + 1][1], sections[i + 1][0]), c, d, Vector3.BACK, ENAMEL)
	var nose := pivot + Vector3(0, 0.652, -1.163)
	box(nose, Vector3(0.412, 0.183, 0.117), GUN, 0.029)
	for j in 3:
		box(nose + Vector3(0, 0.039 - j * 0.041, -0.061), Vector3(0.357, 0.017, 0.016), BLACK)
	pipe([pivot + Vector3(-0.387, 0.518, -0.865), pivot + Vector3(-0.287, 0.528, -1.206),
		pivot + Vector3(-0.186, 0.543, -1.244), pivot + Vector3(0.186, 0.543, -1.244),
		pivot + Vector3(0.287, 0.528, -1.206), pivot + Vector3(0.387, 0.518, -0.865)], 0.029, SILVER, 10)
	for side: float in [-1, 1]:
		var x := 0.447 * side
		skid(x, -1.377 + offset, -0.102 + offset, 0.158, true)
		var spring_base := pivot + Vector3(x, 0.173, -0.743)
		var spring_top := pivot + Vector3(0.267 * side, 0.557, -0.663)
		var spring_axis := (spring_top - spring_base).normalized()
		box(spring_base, Vector3(0.123, 0.116, 0.304), GUN, 0.021)
		cyl(spring_base + Vector3.UP * 0.012, Vector3.RIGHT, 0.053, 0.157, SILVER, 8)
		rod(spring_base, spring_top, 0.029, CHROME)
		for j in 7:
			cyl(spring_base + spring_axis * (0.111 + j * 0.033), spring_axis, 0.059, 0.018, YELLOW, 10)
		for k in [-1, 1]:
			rod(pivot + Vector3(x * 0.38, 0.402, -0.784 + 0.279 * k), spring_base, 0.028, GUN)
		var fairing := pivot + Vector3(0.448 * side, 0.638, -0.598)
		box(fairing, Vector3(0.033, 0.149, 0.498), LOWER, 0.014)
		for j in 4:
			box(fairing + Vector3(0.019 * side, 0.002, j * 0.096 - 0.142),
				Vector3(0.023, 0.119, 0.052), GUN, 0.0, Basis(Vector3.RIGHT, 0.408))
		var led := pivot + Vector3(0.174 * side, 0.819, -1.061)
		box(led, Vector3(0.273, 0.111, 0.109), INK, 0.021, Basis(Vector3.UP, -side * 0.312))
		box(led + Vector3(0.014 * side, 0.003, -0.048), Vector3(0.227, 0.068, 0.032), LIGHT, 0.011, Basis(Vector3.UP, -side * 0.312))
		var board := pivot + Vector3(0.371 * side, 0.418, 0.241)
		box(board, Vector3(0.237, 0.058, 0.911), STEEL, 0.016)
		for j in 7:
			box(board + Vector3(side * 0.033, 0.034, -0.358 + j * 0.111), Vector3(0.128, 0.009, 0.048), RUBBER)
		pipe([pivot + Vector3(0.281 * side, 0.469, 0.754), pivot + Vector3(0.314 * side, 0.688, 0.848),
			pivot + Vector3(0.316 * side, 0.703, 1.202), pivot + Vector3(0, 0.703, 1.281)], 0.021, SILVER, 8)
		box(pivot + Vector3(0.289 * side, 0.582, 1.247), Vector3(0.117, 0.061, 0.042), SIGNAL, 0.009)
		box(pivot + Vector3(0.341 * side, 0.535, 0.28), Vector3(0.022, 0.145, 0.695), BLACK)
		letters(pivot + Vector3(0.36 * side, 0.54, 0.282), F.NAMES[id], 0.089, STRIPE, side * PI * 0.5, 0.555)
		var v := pivot + Vector3(0.361 * side, 0.906, -0.749)
		var w := pivot + Vector3(0.293 * side, 1.338, -0.544)
		rod(v, w, 0.016, GUN)
		rod(w, pivot + Vector3(0, 1.356, -0.579), 0.01, RUBBER)
		_paint(PANE).quad(v, w, pivot + Vector3(0, 1.356, -0.579),
			pivot + Vector3(0, 0.904, -0.813), Vector3(0.171 * side, 0.424, -0.887).normalized())
	cyl(pivot + Vector3(0, 0.891, -0.306), Vector3.UP, 0.051, 0.276, BLACK, 10)
	if id == F.TOW:
		box(pivot + Vector3(0, 0.702, 0.984), Vector3(0.421, 0.27, 0.423), GRAPHITE, 0.029)
		box(pivot + Vector3(0, 0.847, 0.984), Vector3(0.422, 0.043, 0.433), GUN, 0.011)
		box(pivot + Vector3(0, 0.681, 0.571), Vector3(0.446, 0.364, 0.133), TIRE, 0.043)

func _cross(section: Array, j: int) -> Vector3:
	var t := j * PI / 7.0
	var x := cos(t)
	var y := sin(t)
	return Vector3(signf(x) * pow(absf(x), 0.66) * section[2], section[1] + signf(y) * pow(absf(y), 0.66) * section[3], section[0])

func trailer():
	for a: float in [-1, 1]:
		skid(a * 0.452, 0.466, 2.532, 0.182)
		for z: float in [0.886, 1.817, 2.077]:
			box(Vector3(0.452 * a, 0.187, z), Vector3(0.136, 0.225, 0.139), GUN, 0.017)
			cyl(Vector3(0.452 * a, 0.186, z), Vector3.RIGHT, 0.046, 0.155, SILVER, 8)
		beam(Vector3(0.485 * a, 0.306, 0.78), Vector3(0, 0.417, 0.189), 0.066, 0.087, STEEL)
		box(Vector3(0.548 * a, 0.344, 2.404), Vector3(0.195, 0.132, 0.092), BLACK, 0.014)
		box(Vector3(0.548 * a, 0.344, 2.454), Vector3(0.141, 0.079, 0.033), SIGNAL, 0.011)
	cyl(Vector3(0, 0.414, 0.161), Vector3.UP, 0.068, 0.194, SILVER, 10)
	box(Vector3(0, 0.443, 0.071), Vector3(0.164, 0.132, 0.318), GUN, 0.017)
	box(Vector3(0, 0.329, 2.381), Vector3(1.334, 0.151, 0.168), GUN, 0.024)

func tractor(id: int):
	var e: Vector3 = F.EYE[id]
	var height: float = F.ORIGIN_BIN[id].y
	var end: float = F.BODY_SIZE[id].z * 0.5 - 0.096
	var c := Vector3(0, height - 0.154, 0)
	box(c, Vector3(2.128, 0.286, 2 * end - 0.037), GUN, 0.086)
	box(c + Vector3.UP * 0.071, Vector3(2.179, 0.153, 2 * end - 0.079), LOWER, 0.041)
	box(c + Vector3(0, -0.162, -end + 0.071), Vector3(2.147, 0.227, 0.229), STEEL, 0.031)
	reflectors(c + Vector3(0, -0.166, -end - 0.049), 11, 1.037)
	box(c + Vector3(0, -0.114, end - 0.024), Vector3(2.163, 0.246, 0.162), INK, 0.024)
	for a: float in [-1, 1]:
		var x := 0.821 * a
		box(c + Vector3(x, -0.129, end + 0.069), Vector3(0.328, 0.123, 0.027), SIGNAL, 0.011)
		box(c + Vector3(x, -0.133, -end - 0.051), Vector3(0.354, 0.128, 0.046), INK, 0.012)
		for j in 3:
			cyl(c + Vector3(x - 0.101 + j * 0.101, -0.13, -end - 0.077), Vector3.BACK, 0.044, 0.03, LIGHT, 10)
		cyl(c + Vector3(a * 0.604, -0.203, end - 0.025), Vector3.RIGHT, 0.044, 0.164, BRASS, 8)
		# Рифлёная площадка и опорная ступень.
		box(Vector3(0.926 * a, height - 0.026, e.z), Vector3(0.381, 0.055, 1.787), STEEL)
		for j in 12:
			box(Vector3(0.924 * a, height + 0.008, e.z - 0.765 + j * 0.139), Vector3(0.367, 0.023, 0.059), SILVER)
		pipe([Vector3(a * 1.009, height - 0.141, e.z + 0.307), Vector3(a * 1.129, height - 0.247, e.z + 0.308),
			Vector3(a * 1.129, height - 0.247, e.z - 0.33), Vector3(a * 1.009, height - 0.141, e.z - 0.331)], 0.027, YELLOW, 10)
	var root: Vector3 = F.MOUNT[id]
	box(root - Vector3.UP * 0.161, Vector3(0.322, 0.412, 0.348), GRAPHITE, 0.033)
	cyl(root - Vector3.UP * 0.08, Vector3.UP, 0.188, 0.184, STEEL, 16)
	cyl(root, Vector3.UP, 0.167, 0.082, GOLD, 16)
	if id == F.VORTEX:
		for a: float in [-1, 1]:
			box(Vector3(0.776 * a, 0.883, 0), Vector3(0.778, 0.132, 4.494), STEEL, 0.038)
			for d: float in [-1, 1]:
				box(Vector3(0.778 * a, 0.719, 2.236 * d), Vector3(0.218, 0.435, 0.097), GUN, 0.029)
				box(Vector3(0.811 * a, 0.986, d * 1.827), Vector3(0.687, 0.075, 0.674), STRIPE, 0.021)
			box(Vector3(1.158 * a, 0.956, 0.041), Vector3(0.053, 0.119, 3.819), ENAMEL, 0.013)
			for j in 8:
				box(Vector3(1.186 * a, 0.956, -1.636 + j * 0.477), Vector3(0.019, 0.064, 0.157), STRIPE)
	if id != F.BOREAL:
		var stack := Vector3(0.885, height + 0.451, 0.125 if id == F.VORTEX else 0.198)
		cyl(stack, Vector3.UP, 0.094, 1.013, GUN, 12)
		cyl(stack + Vector3.UP * 0.241, Vector3.UP, 0.058, 0.997, INK, 12)
		for j in 5:
			cyl(stack + Vector3.UP * (0.111 * j - 0.177), Vector3.UP, 0.107, 0.048, SILVER, 12)
		cyl(stack + Vector3.UP * 0.769, Vector3.UP, 0.101, 0.053, INK, 10, 0.064)
	# Радиатор перед капотом.
	var hood := Vector3(e.x, height + 0.141, -end + 0.263)
	box(hood, Vector3(1.768, 0.323, 0.467), ENAMEL, 0.061)
	box(hood - Vector3.BACK * 0.226, Vector3(1.337, 0.231, 0.039), GRAPHITE, 0.018)
	for j in 11:
		box(hood + Vector3(-0.592 + j * 0.118, 0, -0.248), Vector3(0.064, 0.184, 0.018), BLACK)
	box(hood + Vector3(0, 0, -0.271), Vector3(0.583, 0.163, 0.04), LOWER, 0.011)
	letters(hood + Vector3(0, 0, -0.294), "СМ • %02d" % (id + 1), 0.087, WHITE, PI, 0.549)

func cab(id: int):
	var e: Vector3 = F.EYE[id]
	var height: float = F.ORIGIN_BIN[id].y
	var width := 0.712 if id == F.LYNX else 0.763
	var rear := e.z + (0.742 if id == F.LYNX else 0.821)
	var fore := e.z - 1.048
	var length := rear - fore
	var center := (rear + fore) * 0.5
	var low := e.y - 0.503
	var top := e.y + 0.417
	var head := fore + 0.186
	var glass_h := top - low
	var floor := Vector3(e.x, height + 0.036, center)
	box(floor, Vector3(width * 2.095, 0.116, length), GUN, 0.025)
	var wall_h := low - height
	for a: float in [-1, 1]:
		var x := e.x + width * a
		box(Vector3(x, height + wall_h * 0.5, center), Vector3(0.095, wall_h, length), ENAMEL, 0.027)
		box(Vector3(x + a * 0.052, height + wall_h * 0.458, center + 0.073),
			Vector3(0.027, wall_h * 0.632, 1.031), LOWER, 0.012)
		letters(Vector3(x + a * 0.074, height + wall_h * 0.47, center + 0.075), F.NAMES[id], 0.143, STRIPE, a * PI / 2.0, 0.877)
		var lower := Vector3(x, low, fore)
		var upper := Vector3(x, top, head)
		var back := Vector3(x, low, rear)
		beam(lower, upper, 0.087, 0.103, ENAMEL, 0.017)
		beam(lower - Vector3.RIGHT * a * 0.041, upper - Vector3.RIGHT * a * 0.041, 0.036, 0.071, GUN)
		box(back + Vector3.UP * glass_h * 0.5, Vector3(0.103, glass_h, 0.111), ENAMEL, 0.017)
		box(Vector3(x, low, center), Vector3(0.117, 0.076, length), INK, 0.018)
		var jamb := Vector3(x, low + glass_h * 0.5, e.z + 0.511)
		box(jamb, Vector3(0.052, glass_h, 0.048), GUN)
		var join := Vector3(x, e.y, e.z + 0.569)
		pipe([join - Vector3.UP * 0.224, join + Vector3(a * 0.099, -0.154, 0),
			join + Vector3(a * 0.099, 0.167, 0), join + Vector3.UP * 0.225], 0.019, SILVER, 8)
		_paint(PANE).quad(lower, upper, back + Vector3.UP * glass_h, back, Vector3.RIGHT * a)
		box(Vector3(x + a * 0.049, low - 0.113, e.z + 0.281), Vector3(0.069, 0.054, 0.193), BLACK, 0.012)
		# Широкое окно сбоку сохраняет обзор при наведении стрелы.
		# Зеркало подвешено у верхнего края. Направление 50° в сторону и
		# горизонтальная линия фрезы остаются свободны для прицела.
		var mirror := Vector3(x + a * 0.202, e.y + 0.269, e.z - 0.765)
		var hinge := lower.lerp(upper, 0.941)
		rod(mirror + Vector3.UP * 0.088, hinge, 0.016, GUN)
		cyl(hinge + Vector3.RIGHT * a * 0.039, Vector3.RIGHT, 0.046, 0.069, INK, 8)
		box(mirror, Vector3(0.173, 0.191, 0.056), RUBBER, 0.024, Basis(Vector3.UP, -a * 0.46))
		var mount := Basis(Vector3.UP, -a * 0.46)
		var silver := mirror + Vector3(-0.014 * a, 0, 0.033)
		box(silver, Vector3(0.142, 0.164, 0.019), 0x84b9cd, 0.009, mount)
		var sheen := mount * Basis(Vector3.BACK, 0.725)
		box(silver + mount * Vector3(0, 0.029, 0.01), Vector3(0.151, 0.017, 0.002), 0xafdbdf, 0.0, sheen)
		box(silver + mount * Vector3(0, 0.008, 0.01), Vector3(0.157, 0.006, 0.002), 0xc3e6ee, 0.0, sheen)
		_sill(e,x,a,low,top,head,rear)
	var front := Vector3(e.x, low, fore)
	var wind := Vector3(e.x, top, head)
	_paint(PANE).quad(front - Vector3.RIGHT * width, wind - Vector3.RIGHT * width,
		wind + Vector3.RIGHT * width, front + Vector3.RIGHT * width, Vector3(0, 0.198, -0.981).normalized())
	box(front - Vector3.UP * (wall_h * 0.5), Vector3(width * 2, wall_h, 0.133), ENAMEL)
	box(front, Vector3(width * 2.06, 0.043, 0.127), GUN)
	var glass_base := front + Vector3(0.053, 0.058, 0.071)
	rod(glass_base + Vector3.RIGHT * 0.415, glass_base - Vector3.RIGHT * 0.501, 0.011, BLACK, 8)
	rod(glass_base, front + Vector3(0.573, 0.033, 0.058), 0.013, GUN, 8)
	box(Vector3(e.x, (height + low) * 0.5, rear), Vector3(width * 2.067, wall_h, 0.103), LOWER)
	box(Vector3(e.x, low, rear), Vector3(width * 2.067, 0.076, 0.109), ENAMEL)
	face(Vector3(e.x, low + glass_h * 0.5, rear), Vector3.RIGHT * width, Vector3.UP * glass_h * 0.5, Vector3.BACK, PANE)
	for j in 3:
		box(Vector3(e.x, low + 0.147 + j * 0.319, rear + 0.047), Vector3(width * 2, 0.03, 0.042), GUN)
	var roof := Vector3(e.x, top + 0.061, center + 0.081)
	box(roof, Vector3(width * 2.311, 0.135, length + 0.049), LOWER, 0.049)
	box(roof + Vector3.UP * 0.056, Vector3(width * 2.342, 0.081, length + 0.088), ENAMEL, 0.029)
	for j in 5:
		box(roof + Vector3(-0.54 + 0.27 * j, 0.094, 0), Vector3(0.063, 0.026, length * 0.85), LOWER, 0.009)
	for a: float in [-1, 1]:
		var spot := Vector3(e.x + width * a * 0.773, roof.y + 0.086, head - 0.079)
		box(spot, Vector3(0.299, 0.161, 0.133), BLACK, 0.029)
		for j in [-1, 1]:
			cyl(spot + Vector3(0.067 * j, 0.003, -0.072), Vector3.BACK, 0.056, 0.024, LIGHT, 12)
	var headlamp := e + Vector3(-0.364, 0.59, 0.519)
	cyl(headlamp, Vector3.UP, 0.083, 0.086, BLACK, 10)
	cyl(headlamp + Vector3.UP * 0.064, Vector3.UP, 0.066, 0.103, HONEY, 12, 0.061)
	cyl(headlamp + Vector3.UP * 0.126, Vector3.UP, 0.063, 0.018, GUN, 12)
	# Кресло и приборная консоль.
	box(e - Vector3(0, 0.798, 0), Vector3(0.556, 0.182, 0.538), TIRE, 0.065)
	box(e + Vector3(0, -0.478, 0.291), Vector3(0.544, 0.764, 0.137), GRAPHITE, 0.054)
	box(e + Vector3(0, -0.089, 0.335), Vector3(0.345, 0.231, 0.123), BLACK, 0.048)
	box(e + Vector3(0, -0.527, -0.852), Vector3(width * 1.877, 0.263, 0.311), GRAPHITE, 0.049)
	box(e + Vector3(0, -0.399, -0.889), Vector3(width * 1.836, 0.056, 0.278), INK, 0.018)
	box(e + Vector3(0, -0.442, -0.696), Vector3(width * 1.704, 0.014, 0.018), ENAMEL, 0.003)
	var badge := e + Vector3(0, -0.489, -0.693)
	box(badge, Vector3(0.31, 0.057, 0.018), BLACK, 0.006)
	letters(badge + Vector3.BACK * 0.012, F.NAMES[id], 0.029, PAPER, 0, 0.217)
	for a: float in [-1, 1]:
		cyl(badge + Vector3(a * 0.134, 0, 0.011), Vector3.BACK, 0.006, 0.004, SILVER, 6)
		for i in 3:
			box(e + Vector3(a * 0.204, -0.486 - 0.02 * i, -0.696), Vector3(0.067, 0.01, 0.005), BLACK)
	for a: float in [-1, 1]:
		for i in 3:
			var p := e + Vector3((0.362 + i * 0.077) * a, -0.488, -0.696)
			box(p, Vector3(0.063, 0.089, 0.039), BLACK, 0.011)
			box(p + Vector3(0, 0.017, 0.019), Vector3(0.047, 0.03, 0.026), AMBER if (i == id - 3) else GUN)
	if id == F.BOREAL:
		box(e + Vector3(0.498, -0.293, -0.846), Vector3(0.216, 0.183, 0.134), BLACK, 0.023)
		var meter := e + Vector3(0.498, -0.293, -0.771)
		cyl(meter, Vector3.BACK, 0.081, 0.024, GOLD, 20)
		cyl(meter + Vector3.BACK * 0.012, Vector3.BACK, 0.073, 0.008, INK, 20)
		cyl(meter + Vector3.BACK * 0.022, Vector3.BACK, 0.009, 0.018, SILVER, 8)
		for i in 13:
			var v := Vector3.UP.rotated(Vector3.BACK, (0.667 - i * 0.111) * PI)
			var p := meter + Vector3.BACK * 0.018
			rod(p + v * 0.051, p + v * 0.064, 0.003, [JEWEL, LIGHT, SIGNAL][mini(2, floori(i / 5.0))], 6)
		letters(meter + Vector3(0, -0.038, 0.019), "ПАР", 0.016, PAPER, 0, 0.061)

func _sill(eye:Vector3,x:float,sign_x:float,low:float,top:float,front:float,back:float):
	var len:=back-front
	var z:=(back+front)*.5
	var accent:=Vector3(-sign_x,0.,.0)
	var base:=Vector3(x,low,z)+accent*.037
	box(base+accent*.024-Vector3.UP*.105,Vector3(.038,.169,len-.094),GRAPHITE,.015)
	box(base+accent*.04-Vector3.UP*.058,Vector3(.011,.013,len-.108),BRONZE)
	box(base+accent*.036+Vector3.UP*.014,Vector3(.039,.036,len-.116),STEEL,.008)
	for i in 6:
		var q:=base+accent*.046-Vector3.UP*.084+Vector3.BACK*(-len*.419+len*.165*i)
		cyl(q,accent,.009,.013,SILVER,6)
	var bar:=Vector3(x,top-.041,z)+accent*.021
	box(bar,Vector3(.088,.063,len+.036),INK,.01)
	for j in 3:
		var h:=bar+Vector3.BACK*(-.513+j*.513)+accent*.037
		cyl(h,accent,.017,.031,STEEL,6)
		cyl(h+accent*.016,accent,.009,.013,BRASS,8)
	var window:=Vector3(x,low+.046,eye.z-.179)+accent*.076
	box(window,Vector3(.049,.041,.087),STEEL,.007)
	cyl(window+accent*.022,accent,.018,.036,BRONZE,8)
	box(window+accent*.044+Vector3.BACK*.039,Vector3(.014,.019,.106),GUN,.006)
	var ledge:=Vector3(eye.x+sign_x*.569,eye.y-.369,eye.z-.91)
	for j in 8:
		box(ledge+Vector3(0.,0.,-.069+.02*j),Vector3(.119,.007,.012),BLACK,.001)

func melter():
	var c := Vector3(0.682, 1.179, 1.264)
	cyl(c + Vector3.UP * 0.537, Vector3.UP, 0.391, 1.143, LOWER, 20)
	cyl(c + Vector3.UP * 1.183, Vector3.UP, 0.391, 0.193, BRONZE, 20, 0.269)
	for j in 4:
		cyl(c + Vector3.UP * (0.112 + 0.291 * j), Vector3.UP, 0.41, 0.079, STEEL, 20)
	for i in 14:
		var r := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 14)
		cyl(c + r * 0.392 + Vector3.UP * 0.589, Vector3.UP, 0.017, 1.027, GOLD, 6)
	cyl(c + Vector3.UP * 1.419, Vector3.UP, 0.116, 0.392, GUN, 12)
	cyl(c + Vector3.UP * 1.614, Vector3.UP, 0.144, 0.046, BLACK, 12)
	cyl(c + Vector3.UP * 1.679, Vector3.UP, 0.162, 0.067, STEEL, 12, 0.091)
	box(c + Vector3(0, 0.517, 0.383), Vector3(0.496, 0.423, 0.131), GUN, 0.028)
	box(c + Vector3(0, 0.517, 0.452), Vector3(0.371, 0.307, 0.021), AMBER, 0.008)
	for j in 5:
		box(c + Vector3(-0.148 + j * 0.074, 0.517, 0.476), Vector3(0.037, 0.317, 0.021), BLACK)
	for i in 2:
		var p := c + Vector3(0.147 * i, 1.262, -0.167)
		pipe([p, p + Vector3(0, 0.106, -0.267), p + Vector3(0, 0.106, -0.606), p + Vector3(0, -0.272, -0.833),
			p + Vector3(0, -1.153, -0.833)], 0.056, BRONZE, 10)
		pipe([c + Vector3(-0.214, 0.461 + i * 0.331, 0),
			c + Vector3(-0.436, 0.431 + i * 0.307, -0.073),
			c + Vector3(-0.606, 0.431 + i * 0.307, -0.257)], 0.053, GOLD, 8)
