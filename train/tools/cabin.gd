extends "res://train/tools/fixtures.gd"

func build(kind: int) -> ArrayMesh:
	indoor = true
	opaque.grid_step = 0.266
	deck(kind)
	poster(kind)
	archive(kind)
	match kind:
		L.MAIL: mail()
		L.PASSENGER: passenger()
		L.FREIGHT: freight()
		L.LUGGAGE: luggage()
		L.DINER: diner()
		L.TANK: tank()
		L.WORKSHOP: workshop()
		L.ENGINE: engine()
	if L.direction(kind) < 0:
		vestibule(kind)
	return mesh()

func archive(kind: int):
	var d := L.direction(kind)
	for side: float in [-1, 1]:
		var x := 1.063 * side
		box(Vector3(x, 2.179, L.PANEL * d), Vector3(0.719, 2.592, 0.145), CHESTNUT)
		box(Vector3(x, 2.179, (L.PANEL - 0.078) * d), Vector3(0.535, 2.36, 0.041), WALNUT)
		box(Vector3(x, 2.179, (L.PANEL - 0.101) * d), Vector3(0.465, 2.27, 0.022), OAK)
		box(Vector3(0.737 * side, 2.115, (L.PANEL - 0.101) * d), Vector3(0.062, 2.44, 0.037), BRONZE)
		collision(Vector3(x, 2.185, L.PANEL * d), Vector3(0.719, 2.607, 0.176))
		for y: float in [1.32, 2.911]:
			box(Vector3(x, y, (L.PANEL - 0.112) * d), Vector3(0.185, 0.185, 0.017), WALNUT, 0.0, Basis(Vector3.BACK, PI / 4))
			box(Vector3(x, y, (L.PANEL - 0.122) * d), Vector3(0.106, 0.106, 0.017), GOLD, 0.0, Basis(Vector3.BACK, PI / 4))
	box(Vector3(0, 3.411, L.PANEL * d), Vector3(2.85, 0.171, 0.187), MAHOGANY)
	var p := L.bonus(kind)
	var inner := -d
	place(Vector3(p.x, 1.227, p.z), Vector3(1.35, 0.663, 0.644), TEAL, 0.03)
	box(Vector3(p.x, 1.549, p.z), Vector3(1.42, 0.054, 0.657), MAPLE, 0.008)
	for x: float in [-0.633, -0.216, 0.201]:
		for y: float in [1.083, 1.361]:
			box(Vector3(x, y, p.z + inner * 0.332), Vector3(0.383, 0.248, 0.032), PINE, 0.008)
			box(Vector3(x, y, p.z + inner * 0.359), Vector3(0.128, 0.043, 0.034), BRONZE, 0.006)
	# Схема созвездия из восьми точек. В трюме каждого типа своя запись.
	var index := ["ПОЧТАМТ", "БИЛЕТНАЯ КНИГА", "ПУТЕВЫЕ ЛИСТЫ", "БАГАЖНЫЕ МЕТКИ",
		"КЛАДОВАЯ", "ГЛУБИНЫ ОЗЕРА", "ЧЕРТЕЖИ", "ЖУРНАЛ СМЕН"]
	var c := Vector3(-0.19, 2.565, d * 9.086)
	box(c, Vector3(1.421, 0.97, 0.077), OAK, 0.022)
	box(c + Vector3.BACK * 0.046 * inner, Vector3(1.349, 0.892, 0.026), BRASS)
	box(c + Vector3.BACK * 0.063 * inner, Vector3(1.311, 0.852, 0.02), NAVY)
	letters(c + Vector3(0, -0.271, inner * 0.082), index[kind], 0.08, PAPER, 0 if d < 0 else PI, 1.146)
	var previous := Vector3.ZERO
	for j in 8:
		var v := c + Vector3(inner * (-0.559 + j * 0.159), 0.104 + sin((kind + j) * 1.541) * 0.158, inner * 0.089)
		cyl(v, Vector3.BACK, 0.035 if j == kind else 0.02, 0.016, LIGHT if j == kind else BRASS, 8)
		if j > 0:
			rod(previous, v, 0.008, GOLD, 5)
		previous = v
	lamp(Vector3(-0.705, 1.58, p.z))
	papers(Vector3(0.222, 1.58, p.z), 5)
	var shelf := Vector3(1.026, 1.982, 8.752 * d)
	place(shelf, Vector3(0.654, 2.147, 0.476), WALNUT, 0.025)
	for j in 4:
		var y := 1.254 + j * 0.476
		var z := (8.424 * d)
		box(Vector3(1.026, y, z), Vector3(0.686, 0.051, 0.236), MAPLE)
		if j == 1 or j == 3:
			for i in 5:
				var x := 0.785 + i * 0.119
				box(Vector3(x, y + 0.178, z), Vector3(0.105, 0.313, 0.171), [TEAL, BERRY, OXIDE, PAPER, PINE][(i + kind + j) % 5])
				box(Vector3(x, y + 0.218, z + inner * 0.088), Vector3(0.065, 0.061, 0.013), PAPER)
		else:
			box(Vector3(1.026, y + 0.178, z), Vector3(0.565, 0.309, 0.21), OAK)
			box(Vector3(1.026, y + 0.168, z + inner * 0.117), Vector3(0.165, 0.047, 0.032), BRONZE)
	collision(Vector3(1.026, 1.928, d * 8.438), Vector3(0.656, 2.046, 0.224))

func vestibule(kind: int):
	# Задняя площадка отличается по назначению вагона.
	# Область у левого борта от 7.38 до 8.21 зарезервирована для стенда заданий.
	if kind == L.FREIGHT:
		crate(Vector3(-0.922, 0.91, 8.747), Vector3(0.821, 1.261, 0.764), CHESTNUT)
		crate(Vector3(0.924, 0.91, 8.351), Vector3(0.824, 0.913, 1.267), OAK)
		crate(Vector3(0.924, 1.833, 8.351), Vector3(0.676, 0.674, 0.788), BIRCH)
		return
	var tint := TEAL if kind != L.DINER else BERRY
	for j in 3:
		var x := -0.973 + j * 0.636
		place(Vector3(x, 2.047, 8.804), Vector3(0.62, 2.246, 0.574), PINE, 0.019)
		box(Vector3(x, 2.047, 8.517), Vector3(0.549, 2.151, 0.049), tint)
		for y: float in [1.25, 2.857]:
			for i in 4:
				box(Vector3(x, y - 0.036 * i, 8.482), Vector3(0.336, 0.021, 0.017), GUN)
		box(Vector3(x, 2.522, 8.486), Vector3(0.172, 0.082, 0.016), BRASS)
		box(Vector3(x, 2.522, 8.473), Vector3(0.139, 0.052, 0.012), PAPER)
		box(Vector3(x + 0.185, 2.017, 8.451), Vector3(0.041, 0.203, 0.063), BRONZE, 0.012)
	if kind == L.DINER:
		cabinet(0.973, 7.85, 1.928, 1.697, MAHOGANY, 3, 0.672)
		samovar(Vector3(1.0, 1.703, 7.93))
	else:
		bench(1.021, 8.183, -1.0, HIDE, 0.656)
		trunk(Vector3(1.02, 1.391, 8.143), Vector3(0.373, 0.315, 0.428), OXIDE)
	# Настенные механические часы остановлены в 09:07.
	var c := Vector3(-1.296, 2.592, 7.009)
	cyl(c, Vector3.RIGHT, 0.36, 0.063, MAHOGANY, 24)
	cyl(c + Vector3.RIGHT * 0.041, Vector3.RIGHT, 0.319, 0.031, PAPER, 24)
	for i in 12:
		var mark := c + Vector3.UP.rotated(Vector3.RIGHT, i * PI / 6) * 0.273
		cyl(mark + Vector3.RIGHT * 0.063, Vector3.RIGHT, 0.018 if not i % 3 else 0.012, 0.016, WALNUT, 6)
	var pin := c + Vector3.RIGHT * 0.074
	rod(pin, pin + Vector3(0, 0.017, 0.157), 0.017, GUN, 6)
	rod(pin, pin + Vector3(0, 0.158, -0.178), 0.011, RED, 6)

func mail():
	var p: Vector3 = L.PICKS[L.MAIL]
	var h := p.y - 0.162
	cabinet(-0.943, 1.128, 6.753, h, CHESTNUT, 8)
	cabinet(0.987, -0.449, 3.58, h - 0.015, PINE, 5, 0.712)
	for a: float in [-1, 1]:
		var back := Vector3(1.346 * a, 2.515, -0.451)
		box(back, Vector3(0.066, 1.49, 3.549), WALNUT)
		for i in 5:
			var y := h + 0.096 + i * 0.312
			box(Vector3(1.199 * a, y, -0.451), Vector3(0.334, 0.041, 3.586), MAPLE)
		for i in 10:
			var z := -2.213 + i * 0.391
			box(Vector3(1.204 * a, 2.476, z), Vector3(0.334, 1.249, 0.031), CHESTNUT)
			if i != 9:
				for j in 4:
					if (i + j * 2 + int(a)) % 5 == 0:
						continue
					var y := h + 0.116 + j * 0.312
					var thick := 0.056 + 0.028 * ((j + i * 7) % 5)
					var tint: int = [0xecd8bb, 0xe9c392, 0xc69162, 0xfbedd7][(i + j) % 4]
					box(Vector3(1.19 * a, y + thick / 2.0, z + 0.186), Vector3(0.227, thick, 0.294), tint)
					box(Vector3(1.19 * a, y + thick / 2.0, z + 0.186), Vector3(0.232, thick + 0.009, 0.017), RED)
		box(Vector3(1.174 * a, 3.227, -0.451), Vector3(0.353, 0.242, 3.593), PINE)
		letters(Vector3(0.986 * a, 3.224, -0.451), "СОРТИРОВКА", 0.126, PAPER, -a * PI / 2)
	# Пишущая машинка с вставленным листом.
	var q := Vector3(-0.963, h, 2.089)
	box(q + Vector3.UP * 0.079, Vector3(0.446, 0.158, 0.479), GUN, 0.024)
	cyl(q + Vector3(-0.149, 0.187, 0), Vector3.BACK, 0.069, 0.548, RUBBER, 12)
	box(q + Vector3(-0.177, 0.295, 0), Vector3(0.012, 0.263, 0.344), PAPER, 0.0, Basis(Vector3.BACK, 0.168))
	for i in 3:
		for j in 8:
			cyl(q + Vector3(0.041 + i * 0.046, 0.166, 0.052 * j - 0.182), Vector3.UP, 0.016, 0.021, LINEN, 6)
	papers(Vector3(-0.825, h, 1.514), 3)
	lamp(Vector3(-1.167, h, 2.628))
	cabinet(0.939, 3.027, 2.487, 1.526, OAK, 3)
	for j in 2:
		parcel(Vector3(0.921, 1.533, 2.327 + j * 0.688), Vector3(0.496, 0.29 if j == 0 else 0.217, 0.561), PAPER if j == 2 else MAPLE)
		parcel(Vector3(0.974, 1.829 if j == 0 else 1.755, 2.327 + j * 0.688), Vector3(0.379, 0.129, 0.337))
	for a: float in [-1, 1]:
		for j in 2:
			var at := Vector3(0.91 * a, 0.91, -3.32 - j * 1.885)
			crate(at, Vector3(0.835, 0.594 + j * 0.16, 1.741), MAPLE if j else CHESTNUT)
			for k in 2:
				var base := at + Vector3(0, 0.599 + j * 0.16, -0.422 + k * 0.835)
				if (k + j + int(a)) % 2:
					parcel(base, Vector3(0.627, 0.437, 0.678), LINEN)
					parcel(base + Vector3.UP * 0.44, Vector3(0.462, 0.238, 0.46), OAK)
				else:
					_sack(base,a,j)

func passenger():
	for a: float in [-1, 1]:
		var row := [-5.289, -3.474, -1.32, 0.469, 2.1, 3.912]
		for j in 6:
			bench(0.928 * a, row[j], 1.0 if j % 2 == 0 else -1.0, MOQUETTE)
		for z: float in [-4.38, -0.435, 3.011]:
			var p := Vector3(a * 1.087, 1.624, z)
			place(p, Vector3(0.575, 0.076, 0.536), MAPLE, 0.015)
			beam(p + Vector3(-0.218 * a, -0.031, 0), p + Vector3(0.236 * a, -0.579, 0), 0.047, 0.069, BRONZE)
			if z > 1.0 and a < 0:
				chess(p + Vector3.UP * 0.043)
			else:
				cup(p + Vector3(0.056 * a, 0.043, 0.099))
				papers(p + Vector3(-0.07 * a, 0.041, -0.095), 2)
		box(Vector3(1.173 * a, 2.93, -0.618), Vector3(0.432, 0.087, 10.826), CHESTNUT)
		cyl(Vector3(0.961 * a, 3.009, -0.618), Vector3.BACK, 0.021, 10.851, BRASS)
		for j in 7:
			var z := -5.658 + j * 1.678
			cyl(Vector3(0.961 * a, 3.196, z), Vector3.UP, 0.024, 0.508, BRONZE)
			box(Vector3(0.932 * a, 2.926, z + 0.251), Vector3(0.038, 0.113, 0.168), GOLD)
			letters(Vector3(0.904 * a, 2.922, z + 0.251), "%02d" % (j + (8 if a < 0 else 1)), 0.073, PINE, -a * PI / 2)
			if not j % 2:
				trunk(Vector3(1.135 * a, 2.981, z - 0.073), Vector3(0.331, 0.279, 0.556), HIDE if a > 0 else 0x586673)

func chess(c: Vector3):
	box(c, Vector3(0.394, 0.016, 0.394), BIRCH)
	for i in 8:
		for j in 8:
			var p := c + Vector3(-0.161 + i * 0.046, 0.009, -0.161 + j * 0.046)
			if (i + j) % 2:
				face(p, Vector3.RIGHT * 0.023, Vector3.BACK * 0.023, Vector3.UP, WALNUT)
			if (i * 3 + j * 9 + 1) % 7 == 0:
				var paint := WHITE if j < 4 else INK
				cyl(p + Vector3.UP * 0.022, Vector3.UP, 0.017, 0.043, paint, 6, 0.009)
				cyl(p + Vector3.UP * 0.051, Vector3.UP, 0.014, 0.017, paint, 6)

func freight():
	# Неподвижная зона тельфера. Крюк и корпус не перекрывают подход к двери.
	collision(Vector3(.802,2.437,4.466),Vector3(.51,1.368,.672))
	for a: float in [-1, 1]:
		for j in 6:
			var at := Vector3(0.935 * a, 0.912, -5.61 + j * 1.767)
			if j == 1 and a < 0.0:
				var p: Vector3 = L.PICKS[L.FREIGHT]
				crate(Vector3(-0.888, 0.91, p.z - 0.18), Vector3(0.817, p.y - 0.91 - 0.189, 1.254), OAK)
				continue
			if (j + int(a)) % 3 == 0:
				for i in 2:
					var v := at + Vector3.BACK * (-0.402 + 0.817 * i)
					collision(v + Vector3.UP * 0.521, Vector3(0.761, 1.042, 0.761))
					cyl(v + Vector3.UP * 0.519, Vector3.UP, 0.374, 1.039, TEAL if i else 0xa6572b, 14)
					for y: float in [0.019, 0.307, 0.741, 1.026]:
						cyl(v + Vector3.UP * y, Vector3.UP, 0.38, 0.047, GUN, 14)
					cyl(v + Vector3(0.136, 1.063, 0), Vector3.UP, 0.059, 0.031, BRASS, 8)
				continue
			var h := 0.796 + j % 2 * 0.234
			crate(at, Vector3(0.811, h, 1.542), OAK if j % 2 else BIRCH)
			for i in 2:
				var origin := at + Vector3(0, h + 0.004, -0.389 + i * 0.779)
				crate(origin, Vector3(0.731, 0.716, 0.721), CHESTNUT if i else OAK)
			if (j == 0 or j == 3) and a < 0:
				crate(at + Vector3.UP * (h + 0.732), Vector3(0.637, 0.455, 0.939), BIRCH)
			elif j == 5:
				parcel(at + Vector3.UP * (h + 0.733), Vector3(0.484, 0.231, 0.535), LINEN)
	for x: float in [-0.789, 0.789]:
		cyl(Vector3(x, 3.289, -0.589), Vector3.BACK, 0.055, 12.479, STEEL, 8)
		for j in 5:
			box(Vector3(x, 3.321, -5.71 + j * 2.428), Vector3(0.143, 0.231, 0.11), BRONZE)
			ring(Vector3(x, 3.129, -5.71 + j * 2.428), Vector3.RIGHT, 0.098, 0.018, 0.025, GOLD, 10)

func luggage():
	for a: float in [-1, 1]:
		var x := a * 0.999
		for j in 5:
			var z := -5.323 + j * 2.115
			var base := Vector3(x, 1.123, z)
			place(base, Vector3(0.688, 0.426, 2.009), TEAL, 0.017)
			for k in 3:
				var y := 1.336 + k * 0.672
				var scales := j == 4 and a < 0
				if scales and k == 1: continue
				box(Vector3(x, y, z), Vector3(0.721, 0.044, 2.057), OAK)
				box(Vector3(x - a * 0.336, y + 0.043, z), Vector3(0.034, 0.087, 2.069), GOLD)
				if j == 4 and k < 2 and a > 0:
					if k == 0:
						trunk(Vector3(x, 1.363, z + 0.348), Vector3(0.46, 0.35, 0.744), WALNUT)
					continue
				for l in 3:
					if scales and k == 0 and l == 1: continue
					var p := Vector3(x, y + 0.029, z - 0.644 + l * 0.642)
					if (j + k + l) % 3 == 1:
						cyl(p + Vector3.UP * 0.146, Vector3.UP, 0.242, 0.292, LINEN, 10)
						cyl(p + Vector3.UP * 0.279, Vector3.UP, 0.249, 0.068, BERRY, 10)
						cyl(p + Vector3.UP * 0.131, Vector3.UP, 0.246, 0.046, BRONZE, 10)
					elif (j * 7 + k + l) % 4 == 2:
						parcel(p, Vector3(0.424, 0.231, 0.477), BIRCH)
					else:
						trunk(p, Vector3(0.458, 0.333, 0.551), [OXIDE, NAVY, RED, CHESTNUT][(k + l + j) % 4])
			for b: float in [-1, 1]:
				box(Vector3(x - a * 0.319, 2.202, z + b * 1.011), Vector3(0.069, 2.164, 0.061), GUN)
			if j == 4 and a > 0:
				collision(Vector3(x, 2.472, z), Vector3(0.731, 0.964, 2.052))
			else:
				collision(Vector3(x, 2.087, z), Vector3(0.731, 1.773, 2.052))
	# Две пары старых деревянных лыж у скамьи. Под плакатом люк передачи льда.
	for j in 4:
		var z := 7.166 + j * 0.183
		var x := 1.265 - 0.081 * (j % 2)
		beam(Vector3(x - 0.215, 0.91, z), Vector3(x, 2.688, z), 0.143, 0.033, OAK if j < 2 else 0x97433b)
		beam(Vector3(x, 2.688, z), Vector3(x - 0.077, 2.821, z), 0.142, 0.033, OAK if j < 2 else 0x97433b)
		box(Vector3(x - 0.152, 1.739, z), Vector3(0.092, 0.21, 0.103), GUN)
	collision(Vector3(1.132, 1.861, 7.438), Vector3(0.472, 1.901, 0.731))

func diner():
	for a: float in [-1, 1]:
		for z: float in [-4.431, 0.54, 3.543]:
			var x := 0.936 * a
			bench(x, z - 0.901, 1, VELVET)
			bench(x, z + 0.901, -1, VELVET)
			var c := Vector3(x, 1.683, z)
			collision(c - Vector3.UP * 0.392, Vector3(0.841, 0.781, 0.909))
			cyl(c - Vector3.UP * 0.411, Vector3.UP, 0.063, 0.743, BRONZE, 10)
			cyl(c - Vector3.UP * 0.731, Vector3.UP, 0.214, 0.092, MAHOGANY, 10, 0.082)
			box(c - Vector3.UP * 0.046, Vector3(0.836, 0.087, 0.917), MAHOGANY, 0.022)
			box(c, Vector3(0.833, 0.015, 0.902), WHITE, 0.006)
			box(c + Vector3.UP * 0.009, Vector3(0.845, 0.008, 0.301), BERRY)
			box(c - Vector3(0.422 * a, 0.126, 0), Vector3(0.008, 0.271, 0.301), BERRY)
			lamp(c + Vector3(0.256 * a, 0.011, 0.0))
			var clock := a < 0 and is_equal_approx(z, 0.54)
			for choice: float in [-1, 1]:
				cup(c + Vector3(a * 0.19, 0.011, 0.257 * choice))
				if clock:
					continue
				var plate := c + Vector3(-a * 0.131, 0.017, choice * 0.244)
				cyl(plate, Vector3.UP, 0.143, 0.026, PAPER, 12, 0.168)
				cyl(plate + Vector3.UP * 0.016, Vector3.UP, 0.151, 0.009, PEARL, 12)
				cyl(plate + Vector3.UP * 0.024, Vector3.UP, 0.109, 0.016, WHITE, 12)
		cabinet(a * 0.944, -1.914, 1.864, 1.713, MAHOGANY, 3)
		if a < 0:
			samovar(Vector3(-0.997, 1.719, -1.918))
			cup(Vector3(-0.784, 1.715, -1.356), PAPER)
		else:
			for i in 3:
				cyl(Vector3(0.99, 1.778, -2.556 + i * 0.573), Vector3.UP, 0.213, 0.129, PEARL, 10)
				cyl(Vector3(0.99, 1.932, -2.556 + i * 0.573), Vector3.UP, 0.224, 0.179, SILVER, 10, 0.109)
				cyl(Vector3(0.99, 2.043, -2.556 + i * 0.573), Vector3.UP, 0.033, 0.061, GOLD, 8)

func samovar(p: Vector3):
	cyl(p + Vector3.UP * 0.052, Vector3.UP, 0.169, 0.095, BRONZE, 10, 0.13)
	cyl(p + Vector3.UP * 0.157, Vector3.UP, 0.095, 0.123, BRASS, 12, 0.206)
	cyl(p + Vector3.UP * 0.317, Vector3.UP, 0.206, 0.212, GOLD, 12, 0.241)
	cyl(p + Vector3.UP * 0.463, Vector3.UP, 0.241, 0.084, BRASS, 12, 0.156)
	cyl(p + Vector3.UP * 0.535, Vector3.UP, 0.201, 0.07, BRONZE, 12)
	cyl(p + Vector3.UP * 0.661, Vector3.UP, 0.066, 0.207, BRASS, 10)
	for side: float in [-1, 1]:
		pipe([p + Vector3(0, 0.398, 0.187 * side), p + Vector3(0, 0.434, 0.292 * side),
			p + Vector3(0, 0.314, 0.306 * side), p + Vector3(0, 0.304, 0.181 * side)], 0.018, WALNUT)
	var faucet := p + Vector3(-0.309 * signf(p.x), 0.221, 0)
	pipe([p + Vector3.UP * 0.221, faucet, faucet - Vector3.UP * 0.063], 0.023, BRASS)
	cyl(faucet + Vector3.UP * 0.047, Vector3.UP, 0.014, 0.092, BRONZE, 6)
	cyl(faucet + Vector3.UP * 0.094, Vector3.BACK, 0.014, 0.114, MAHOGANY, 6)

func tank():
	cabinet(-0.926, 5.85, 2.187, 1.695, TEAL, 3)
	var c := Vector3(-0.918, 0.91, 4.532)
	collision(c + Vector3.UP * 0.822, Vector3(0.721, 1.649, 0.589))
	cyl(c + Vector3.UP * 0.861, Vector3.UP, 0.276, 1.701, STEEL, 14)
	for y: float in [0.119, 0.227, 0.977, 1.632]:
		cyl(c + Vector3.UP * y, Vector3.UP, 0.292, 0.068, BRASS, 14)
	cyl(c + Vector3.UP * 1.846, Vector3.UP, 0.279, 0.302, SILVER, 14, 0.096)
	dial(c + Vector3(0.17, 1.495, 0.2), Vector3(1, 0, 1).normalized(), 0.172, -0.73)
	valve(c + Vector3(0.207, 1.134, 0.2), Vector3(1, 0, 1).normalized(), 0.126)
	pipe([c + Vector3.UP * 1.986, c + Vector3.UP * 2.31,
		Vector3(0.929, 3.22, 4.532), Vector3(0.929, 1.391, 4.532)], 0.071, BRONZE)
	for i in 3:
		var x := -0.256 + 0.397 * i
		var gauge := Vector3(x, 2.58, 4.291)
		if i != 1:
			dial(gauge, Vector3.BACK, 0.174, 0.57 * (i - 1))
		cyl(Vector3(x, 1.719, 4.289), Vector3.UP, 0.055, 1.668, BRONZE, 8)
		valve(Vector3(x, 1.939, 4.377), Vector3.BACK, 0.119)
	box(Vector3(0.165, 2.576, 4.235), Vector3(1.206, 0.486, 0.081), PINE)
	box(Vector3(0.154, 2.955, 4.223), Vector3(1.231, 0.187, 0.076), NAVY)
	letters(Vector3(0.157, 2.956, 4.27), "ДАВЛЕНИЕ", 0.091, BRASS)
	papers(Vector3(-0.782, 1.699, 5.379), 4)
	for j in 3:
		var sample:=Vector3(-0.682-j*.174,1.888,6.511)
		cyl(sample, Vector3.UP, .069, .331, [0x6ab5b7,0x446574,0x287a82][j],14)
		cyl(sample+Vector3.UP*.176,Vector3.UP,.069,.037,SILVER,14,.053)
		cyl(sample+Vector3.UP*.209,Vector3.UP,.051,.041,BRONZE,14)

func workshop():
	cabinet(0.952, -1.669, 5.438, 1.796, NAVY, 8)
	var panel := Vector3(1.326, 2.596, -1.455)
	box(panel, Vector3(0.081, 1.257, 2.657), GUN, 0.015)
	box(panel - Vector3.RIGHT * 0.049, Vector3(0.021, 1.176, 2.578), 0x426071)
	for i in 13:
		for j in 5:
			var p := panel + Vector3(-0.062, 0.441 - j * 0.218, -1.188 + i * 0.198)
			box(p, Vector3(0.007, 0.036, 0.036), BLACK)
	for i in 7:
		var p := panel + Vector3(-0.102, 0.063, -1.094 + i * 0.348)
		var v := Vector3.BACK * 0.086
		var top := p + Vector3.UP * 0.251
		if i < 3:
			cyl(p, Vector3.UP, 0.038, 0.606, MAPLE, 8)
			box(top, Vector3(0.113, 0.11, 0.247), STEEL, 0.013)
			cyl(p - Vector3.UP * 0.186, Vector3.UP, 0.044, 0.216, YELLOW, 8)
		elif i < 5:
			box(p, Vector3(0.046, 0.655, 0.084), SILVER, 0.017)
			ring(top + Vector3.UP * 0.115, Vector3.RIGHT, 0.109, 0.044, 0.052, SILVER, 10)
		else:
			rod(p - v * 0.33, top, 0.021, SILVER, 6)
			cyl(p - Vector3.UP * 0.1, Vector3.UP, 0.047, 0.236, RED, 8)
			box(top, Vector3(0.027, 0.056, 0.047), SILVER)
	lamp(Vector3(1.106, 1.797, -3.72))
	var lathe := Vector3(-0.963, 1.576, -2.856)
	place(lathe - Vector3.UP * 0.33, Vector3(0.786, 0.674, 2.456), TEAL, 0.039)
	box(lathe + Vector3.UP * 0.084, Vector3(0.805, 0.15, 2.431), GUN, 0.024)
	for a: float in [-1, 1]:
		var head := lathe + Vector3(0.033, 0.322, 0.93 * a)
		box(head, Vector3(0.451, 0.446, 0.381), PINE, 0.034)
		cyl(head + Vector3.BACK * -a * 0.238, Vector3.BACK, 0.192, 0.154, SILVER)
		valve(head + Vector3(0.299, -0.092, 0), Vector3.RIGHT, 0.144)
	for j in 3:
		box(lathe + Vector3(0.178, 0.215, j * 0.188), Vector3(0.238, 0.247, 0.157), STEEL, 0.011)
	collision(lathe + Vector3.UP * 0.279, Vector3(0.798, 0.551, 2.38))
	# Запасные пары рессор и узел воздушного компрессора.
	for j in 2:
		var c := Vector3(-0.975, 0.911, 1.936 + j * 1.362)
		crate(c, Vector3(0.827, 0.606, 1.261), CHESTNUT)
		for k in 2:
			for i in 6:
				ring(c + Vector3(0, 0.64 + i * 0.069, -0.316 + k * 0.633), Vector3.UP, 0.219, 0.039, 0.057, STEEL, 10)
	for a: float in [-1, 1]:
		var p := Vector3(a * 0.94, 0.912, -5.581)
		collision(p + Vector3.UP * 0.782, Vector3(0.724, 1.548, 1.394))
		for j in 2:
			var c := p + Vector3.BACK * (-0.347 + j * 0.694)
			cyl(c + Vector3.UP * 0.691, Vector3.UP, 0.283, 1.373, TEAL if j else OXIDE, 14)
			cyl(c + Vector3.UP * 1.462, Vector3.UP, 0.283, 0.176, STEEL, 14, 0.082)
			cyl(c + Vector3.UP * 1.583, Vector3.UP, 0.062, 0.128, GOLD)
			dial(c + Vector3(-a * 0.087, 1.653, 0), Vector3.RIGHT * -a, 0.117, -0.719 if j else 0.522)
	for j in 2:
		crate(Vector3(0.932, 0.91, 2.081 + j * 1.259), Vector3(0.794, 0.966, 1.177), OAK)
		trunk(Vector3(0.932, 1.885, 2.081 + j * 1.259), Vector3(0.471, 0.403, 0.844), NAVY)

func engine():
	# Стойка машиниста, два независимых приборных блока и утопленная кнопка пуска.
	place(Vector3(0, 1.355, -8.416), Vector3(2.716, 0.91, 1.017), NAVY, 0.047)
	box(Vector3(0, 1.756, -8.321), Vector3(2.719, 0.103, 1.077), GUN, 0.024)
	box(Vector3(0, 1.938, -8.206), Vector3(2.721, 0.387, 0.269), TEAL, 0.053)
	box(Vector3(0.04, 1.953, -8.038), Vector3(0.506, 0.452, 0.28), INK, 0.035)
	box(Vector3(0.04, 2.236, -8.037), Vector3(0.494, 0.174, 0.089), BRASS, 0.016)
	letters(Vector3(0.04, 2.239, -7.982), "ПУСК", 0.089, INK)
	cyl(L.IGNITION - Vector3.BACK * 0.068, Vector3.BACK, 0.153, 0.119, GOLD, 16)
	cyl(L.IGNITION, Vector3.BACK, 0.131, 0.087, RED, 16)
	cyl(L.IGNITION + Vector3.BACK * 0.045, Vector3.BACK, 0.107, 0.009, SIGNAL, 16)
	for a: float in [-1, 1]:
		for j in 3:
			var x := a * (0.487 + 0.316 * j)
			dial(Vector3(x, 1.957, -8.062), Vector3.BACK, 0.139, a * (-0.794 + 0.63 * j), j == 0)
			box(Vector3(x, 1.312, -7.903), Vector3(0.289, 0.555, 0.024), GUN)
			for k in 6:
				box(Vector3(x, 1.456 - k * 0.049, -7.879), Vector3(0.204, 0.029, 0.041), INK)
			var foot := Vector3(x, 1.799, -7.913)
			cyl(foot, Vector3.UP, 0.059, 0.029, SILVER, 8)
			if j == 1:
				rod(foot, foot + Vector3(0, 0.286, 0.139), 0.023, CHROME)
				cyl(foot + Vector3(0, 0.286, 0.139), Vector3.RIGHT, 0.038, 0.178, RED if a > 0 else INK)
			else:
				cyl(foot + Vector3.UP * 0.031, Vector3.UP, 0.039, 0.041, JEWEL if j == 0 else LIGHT, 8)
		bench(1.028 * a, -6.914, -1, PINE, 0.624)
	cabinet(-0.952, -4.932, 2.637, 1.768, CHESTNUT, 3)
	papers(Vector3(-1.033, 1.773, -5.196), 4)
	lamp(Vector3(-1.128, 1.773, -4.139))
	books(Vector3(-1.181, 1.776, -6.039), 9)
	for a: float in [-1, 1]:
		for j in 3:
			var p := Vector3(0.981 * a, 1.697, -2.289 + j * 2.212)
			place(p, Vector3(0.791, 1.571, 2.022), GUN, 0.044)
			box(p + Vector3(-0.389 * a, 0.029, 0), Vector3(0.059, 1.293, 1.881), INK)
			box(p + Vector3.UP * 0.803, Vector3(0.823, 0.083, 2.039), BRONZE, 0.011)
			for b: float in [-1, 1]:
				var c := p + Vector3(-0.416 * a, -0.021, b * 0.458)
				cyl(c, Vector3.RIGHT, 0.401, 0.054, STEEL, 16)
				cyl(c - Vector3.RIGHT * a * 0.029, Vector3.RIGHT, 0.344, 0.029, BLACK, 16)
				for k in 6:
					box(c + Vector3(-0.093 * a, 0.291 - k * 0.117, 0), Vector3(0.019, 0.018, 0.812), STEEL)
			for z: float in [-0.763, -0.381, 0, 0.381, 0.763]:
				pipe([p + Vector3(0, 0.789, z), p + Vector3(0, 1.197, z), p + Vector3(0.211 * a, 1.359, z),
					p + Vector3(0.428 * a, 1.359, z)], 0.079, BRONZE if j == 1 else STEEL, 8)
			box(p + Vector3(-0.423 * a, 0.529, 0), Vector3(0.047, 0.094, 1.571), YELLOW)
	cabinet(0.961, -4.608, 1.969, 1.568, TEAL, 4)
	box(Vector3(0.994, 1.936, -4.672), Vector3(0.514, 0.741, 1.531), INK, 0.033)
	for j in 5:
		dial(Vector3(0.728, 2.014, -5.231 + j * 0.279), Vector3.LEFT, 0.113, 0.389 * (j - 2))
		cyl(Vector3(0.723, 1.789, -5.231 + j * 0.279), Vector3.RIGHT, 0.035, 0.084, SIGNAL if not j % 3 else JEWEL)

func _sack(base:Vector3,side:float,index:int):
	# Мягкое брезентовое полотно. Вверху крупные складки расходятся от бечёвки.
	var heights:=[.0,.029,.121,.279,.478,.682,.745,.811,.851,.889,.933,.992]
	var widths:=[.197,.257,.293,.329,.338,.316,.291,.213,.129,.081,.099,.156]
	var twist:=base.z*3.47
	var forward:=Vector3.RIGHT*-side
	var prev:=PackedVector3Array()
	var cloth:=_paint(CANVAS if index>0 else CLOTH)
	for i in heights.size():
		var h:float=heights[i]
		var width:float=widths[i]
		var points:=PackedVector3Array()
		for j in 24:
			var angle:=j*TAU/24.
			var dir:=forward.rotated(Vector3.UP,angle)
			var variation:=sin(angle*3.+twist+h)*.029 + cos(angle*5.+twist)*.022
			if i>5: variation+=sin(j*2.7+twist)*(.019*(i-4))
			var rise:=sin(j*2.7)*.023 if i==heights.size()-1 else 0.
			var p:=base+Vector3.UP*(h+rise)+dir*(width*(1.+variation))
			p.z+=sin(twist+h)*.037*h
			points.append(p)
		if i>0:
			for j in 24:
				var k:=(j+1)%24
				var n:=(prev[k]-prev[j]).cross(points[j]-prev[j]).normalized()
				cloth.quad(prev[j],prev[k],points[k],points[j],n)
		prev=points
	var neck:=base+Vector3(0,.889,sin(twist+.889)*.033)
	for j in 24:
		tri(prev[j],prev[(j+1)%24],neck+Vector3.UP*.021,Vector3.UP,BIRCH)
	for i in 3:
		ring(neck+Vector3.UP*(i-1)*.017,Vector3.UP,.115,.036,.018,OXIDE if i==1 else BRONZE,16)
	var knot:=neck+forward*.12
	cyl(knot,Vector3.BACK,.032,.069,HIDE,10)
	for s:float in [-1,1]:
		var end:=knot+forward*.117+Vector3(0,-.077,.074*s)
		rod(knot,end,.009,BRONZE,6)
		rod(end,end+forward*.036-Vector3.UP*.038,.009,OXIDE,6)
		cyl(end+forward*.036-Vector3.UP*.038,forward,.026,.024,STEEL,8)
	var tag:=base+forward*.341+Vector3.UP*.442
	box(tag,Vector3(.034,.256,.269),BERRY,.013)
	letters(tag+forward*.019+Vector3.UP*.052,"ПОЧТА",.044,CLOTH,-side*PI/2.,.224)
	letters(tag+forward*.019-Vector3.UP*.045,"07",.083,WHITE,-side*PI/2.)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			cyl(tag+forward*.018+Vector3(0,.107*s,.112*t),forward,.009,.009,BRASS,6)
