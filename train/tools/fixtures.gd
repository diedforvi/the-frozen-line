extends "res://train/tools/forge.gd"

## Предметы интерьера. Ставятся на опору по её верхней отметке.
const L = preload("res://train/layout.gd")

func place(c: Vector3, size: Vector3, material: int, cut := 0.0):
	box(c, size, material, cut)
	collision(c, size)

func deck(kind: int):
	var z0 := 4.231 if kind == L.TANK else -9.186
	var length := 9.185 - z0
	var center := (9.185 + z0) * 0.5
	var saloon := kind in [L.PASSENGER, L.DINER, L.MAIL, L.LUGGAGE]
	var dark := [BERRY, PINE, STEEL, NAVY, 0x813144, STEEL, GUN, 0x283d45]
	var boards := [OAK, CHESTNUT, 0x976040, 0x8c503a, 0x885032]
	for i in 14:
		var x := -1.30 + 0.20 * i
		var cut := z0
		while cut < 9.156:
			var end := minf(9.185, cut + 2.92 + float((i * 13 + int((cut + 12.0) * 2.0)) % 6) * 0.54)
			var mat: int = boards[(i * 7 + abs(int(cut * 3))) % 5] if saloon else (GUN if i % 2 else STEEL)
			box(Vector3(x, 0.901, (cut + end) * 0.5), Vector3(0.195, 0.009, end - cut - 0.005), mat)
			cut = end
	# Полоса прохода ведёт к двери архива. Медные нити на ковре или трафарет на настиле.
	box(Vector3(0, 0.909, center), Vector3(0.862, 0.009, length), dark[kind])
	for a: float in [-1, 1]:
		for x: float in [0.351, 0.397]:
			box(Vector3(x * a, 0.914, center), Vector3(0.013, 0.004, length - 0.017), GOLD if saloon else YELLOW)
		box(Vector3(0.476 * a, 3.454, center), Vector3(0.078, 0.047, length), MAHOGANY if saloon else STEEL)
		box(Vector3(a * 1.137, 3.459, center), Vector3(0.069, 0.056, length), CHESTNUT if saloon else STEEL)
	for j in floori(length / 0.492):
		var z := z0 + 0.334 + 0.492 * j
		if saloon:
			box(Vector3(0, 0.915, z), Vector3(0.095, 0.003, 0.095), 0x9e7957, 0.0, Basis(Vector3.UP, PI / 4))
			box(Vector3(0, 0.918, z), Vector3(0.071, 0.002, 0.071), dark[kind], 0.0, Basis(Vector3.UP, PI / 4))
		else:
			box(Vector3(0, 0.914, z), Vector3(0.62, 0.003, 0.036), INK)
	for j in 7:
		var z := -8.332 + j * 2.784
		if z < z0 + 0.28:
			continue
		box(Vector3(0, 3.441, z), Vector3(2.777, 0.069, 0.101), WALNUT if saloon else GUN)
		if saloon:
			cyl(Vector3(0, 3.398, z), Vector3.UP, 0.192, 0.036, BRONZE, 12)
			cyl(Vector3(0, 3.307, z), Vector3.UP, 0.182, 0.148, LIGHT, 12, 0.217)
			cyl(Vector3(0, 3.235, z), Vector3.UP, 0.187, 0.033, GOLD, 12)
			cyl(Vector3(0, 3.207, z), Vector3.UP, 0.093, 0.047, BRONZE, 8, 0.158)
		else:
			box(Vector3(0, 3.369, z), Vector3(0.988, 0.123, 0.278), INK, 0.034)
			for k: float in [-1, 1]:
				cyl(Vector3(0, 3.297, z + k * 0.055), Vector3.RIGHT, 0.035, 0.786, LIGHT, 8)
			for k: float in [-0.26, 0.0, 0.26]:
				box(Vector3(k, 3.28, z), Vector3(0.014, 0.028, 0.251), BRONZE)
	# Заглублённая решётка у входа задерживает снег.
	box(Vector3(0.906, 0.912, 5.8), Vector3(0.912, 0.012, 1.442), RUBBER)
	for j in 7:
		box(Vector3(0.557 + j * 0.116, 0.919, 5.8), Vector3(0.041, 0.005, 1.37), STEEL)

func poster(kind: int):
	# Эмаль на стене, видна снаружи через открытую дверь.
	var c := Vector3(-1.351, 2.587, 5.787)
	var names := ["ПОЧТА СЕВЕРА", "ПОЛЯРНАЯ СТРЕЛА", "СЕВЕРНЫЙ ГРУЗ", "БАГАЖНОЕ ОТДЕЛЕНИЕ",
		"СЕВЕРНОЕ КАФЕ", "ПРОБЫ ВОДЫ", "СЛУЖБА ПУТИ", "К ПУЛЬТУ МАШИНИСТА"]
	var paint: int = [0x96372b, PINE, GUN, NAVY, BERRY, TEAL, NAVY, RED][kind]
	box(c, Vector3(0.067, 1.036, 1.747), WALNUT, 0.021)
	box(c + Vector3.RIGHT * 0.036, Vector3(0.016, 0.978, 1.689), BRASS)
	box(c + Vector3.RIGHT * 0.047, Vector3(0.016, 0.951, 1.656), PAPER)
	box(c + Vector3.RIGHT * 0.057, Vector3(0.012, 0.43, 1.562), 0x7db2bc)
	cyl(c + Vector3(0.064, 0.051, -0.472), Vector3.RIGHT, 0.124, 0.009, 0xe15d35, 18)
	for i in 6:
		var h := [0.195,0.154,0.082,0.145,0.011,0.101]
		var z := -0.61 + i * 0.248
		var p := c + Vector3.RIGHT * (0.072 + i * 0.002)
		var left := p + Vector3(0, -0.209, maxf(-0.781, z - 0.32))
		var right := p + Vector3(0, -0.209, minf(0.781, z + 0.306))
		var peak := p + Vector3(0, h[i], z)
		tri(left, peak, right, Vector3.RIGHT, NAVY if i % 2 else 0x31616d)
		tri(peak.lerp(left, 0.344), peak + Vector3.RIGHT * 0.0007,
			peak.lerp(right, 0.43) + Vector3.RIGHT * 0.0007, Vector3.RIGHT, WHITE)
	var band := c + Vector3(0.087, -0.174, 0)
	box(band, Vector3(0.008, 0.084, 1.561), paint)
	for j in 4:
		var q := c + Vector3(0.089, -0.105, 0.381 - j * 0.256)
		box(q, Vector3(0.008, 0.091, 0.235), paint)
		for k in 4:
			box(q + Vector3(0.007, 0.015, -0.081 + k * 0.051), Vector3(0.008, 0.026, 0.03), PAPER)
	letters(c + Vector3(0.061, 0.335, 0), names[kind], 0.098, paint, PI * 0.5, 1.49)
	letters(c + Vector3(0.061, -0.332, 0), "ИНЕЙ   •   07   •   ЗАРЕЧЬЕ", 0.078, NAVY, PI * 0.5, 1.467)

func cabinet(x: float, z: float, length: float, top: float, material: int, drawers: int, depth := 0.816):
	var h := top - 0.905
	var facing := -signf(x)
	var front := x + facing * depth * 0.5
	place(Vector3(x, 0.905 + h * 0.5, z), Vector3(depth, h - 0.015, length), material, 0.013)
	box(Vector3(x, top - 0.02, z), Vector3(depth + 0.027, 0.04, length + 0.024), MAPLE, 0.008)
	for i in drawers:
		var w := length / drawers
		var q := z - length * 0.5 + w * (0.5 + i)
		for j in 2:
			var y := 0.925 + (h - 0.058) * (0.252 + 0.495 * j)
			box(Vector3(front + 0.005 * facing, y, q), Vector3(0.019, h * 0.419, w - 0.052), WALNUT)
			box(Vector3(front + 0.013 * facing, y, q), Vector3(0.019, h * 0.415 - 0.051, w - 0.103), material)
			box(Vector3(front + 0.026 * facing, y + 0.046, q), Vector3(0.039, 0.039, w * 0.361), BRASS, 0.007)
			box(Vector3(front + 0.027 * facing, y - 0.044, q), Vector3(0.014, 0.04, w * 0.237), PAPER)
	box(Vector3(x, 0.935, z), Vector3(depth + 0.027, 0.061, length), WALNUT)

func trunk(c: Vector3, size: Vector3, code: int):
	var q := c + Vector3.UP * size.y * 0.5
	box(q, size, code, 0.037)
	box(q + Vector3.UP * size.y * 0.216, Vector3(size.x + 0.006, 0.021, size.z + 0.006), WALNUT)
	for a: float in [-1, 1]:
		var z := q.z + a * size.z * 0.282
		box(Vector3(q.x, q.y, z), Vector3(size.x + 0.01, size.y + 0.009, 0.049), HIDE, 0.003)
		box(Vector3(q.x - signf(q.x) * (size.x * 0.5 + 0.021), q.y + 0.03, z), Vector3(0.025, 0.068, 0.064), BRONZE)
	box(Vector3(q.x - signf(q.x) * (size.x * 0.5 + 0.022), q.y + 0.033, q.z), Vector3(0.044, 0.036, 0.116), INK, 0.006)

func crate(c: Vector3, size: Vector3, code: int, blocked := true):
	var q := c + Vector3.UP * size.y * 0.5
	var h := size * 0.5
	box(q, size, code, 0.014)
	if blocked:
		collision(q, size + Vector3(0.025, 0.0, 0.025))
	for b: float in [-1, 1]:
		box(q + Vector3.UP * (h.y - 0.041) * b, Vector3(size.x + 0.028, 0.081, size.z + 0.028), BIRCH)
		box(q + Vector3.BACK * (h.z - 0.051) * b, Vector3(size.x + 0.036, size.y - 0.027, 0.082), CHESTNUT)
		box(q + Vector3.RIGHT * (h.x - 0.041) * b, Vector3(0.062, size.y - 0.085, size.z + 0.036), OAK)
	var front := q - Vector3.RIGHT * (h.x + 0.014) * signf(c.x)
	beam(front + Vector3(0, -h.y + 0.082, -h.z + 0.079), front + Vector3(0, h.y - 0.082, h.z - 0.079), 0.026, 0.069, MAPLE)
	box(front - Vector3(signf(c.x) * 0.015, h.y * 0.38, -h.z * 0.42), Vector3(0.009, h.y * 0.443, h.z * 0.508), LINEN)
	for i in 3:
		box(front - Vector3(signf(c.x) * 0.022, h.y * (0.28 + i * 0.095), -h.z * 0.416), Vector3(0.007, 0.008, h.z * 0.338), WALNUT)

func parcel(c: Vector3, size: Vector3, code := PAPER):
	var q := c + Vector3.UP * size.y * 0.5
	box(q, size, code, 0.009)
	box(q, Vector3(0.018, size.y + 0.005, size.z + 0.006), OXIDE)
	box(q, Vector3(size.x + 0.005, size.y + 0.006, 0.018), OXIDE)
	box(c + Vector3(size.x * 0.216, size.y + 0.003, size.z * 0.247),
		Vector3(size.x * 0.307, 0.008, size.z * 0.262), WHITE)

func papers(c: Vector3, count: int):
	for j in count:
		var p := c + Vector3(0.012 * sin(j), j * 0.017 + 0.011, 0.017 * cos(j))
		var r := Basis(Vector3.UP, 0.067 * (j % 4) - 0.116)
		box(p, Vector3(0.26, 0.022, 0.188), PAPER if j % 3 else LINEN, 0.0, r)
	var high := c + Vector3.UP * (count * 0.017 + 0.011)
	for j in 5:
		box(high + Vector3(0.062 - j * 0.022, 0.0, 0), Vector3(0.005, 0.003, 0.092), OXIDE)
	box(high + Vector3(-0.067, 0.003, -0.039), Vector3(0.031, 0.004, 0.037), BERRY)

func books(c: Vector3, count: int):
	for j in count:
		var color: int = [BERRY, NAVY, OXIDE, TEAL, INK, BIRCH, PINE][(j + int(absf(c.z) * 3)) % 7]
		var h := 0.227 + 0.021 * ((j * 17) % 4)
		var z := c.z + j * 0.067
		box(Vector3(c.x, c.y + h * 0.5, z), Vector3(0.193, h, 0.064), color, 0.006)
		box(Vector3(c.x, c.y + h * 0.716, z), Vector3(0.198, 0.017, 0.062), GOLD)
		box(Vector3(c.x, c.y + h + 0.001, z), Vector3(0.176, 0.005, 0.046), PAPER)

func bench(x: float, z: float, facing: float, fabric: int, wide := 0.932):
	var base := Vector3(x, 1.135, z)
	place(base, Vector3(wide - 0.048, 0.468, 0.768), WALNUT, 0.021)
	box(base + Vector3(0, 0.152, facing * 0.051), Vector3(wide, 0.196, 0.689), fabric, 0.042)
	box(base + Vector3(0, 0.093, facing * 0.071), Vector3(wide + 0.008, 0.022, 0.666), BRONZE)
	var back := Vector3(x, 1.696, z - facing * 0.331)
	place(back, Vector3(wide, 0.939, 0.174), WALNUT, 0.035)
	box(back + Vector3.BACK * facing * 0.067, Vector3(wide - 0.05, 0.888, 0.151), fabric, 0.043)
	box(back + Vector3(0, 0.367, 0.11 * facing), Vector3(wide * 0.512, 0.18, 0.101), LINEN, 0.013)
	for j in 4:
		for i in 2:
			cyl(back + Vector3(-wide * 0.33 + j * wide * 0.223, 0.122 - i * 0.219, facing * 0.148), Vector3.BACK, 0.016, 0.008, BRONZE, 6)
	var arm := Vector3(x - signf(x) * (wide * 0.5 - 0.057), 1.46, z)
	box(arm, Vector3(0.089, 0.361, 0.599), HIDE, 0.02)
	box(arm + Vector3.UP * 0.169, Vector3(0.112, 0.069, 0.664), OAK, 0.021)

func cup(c: Vector3, color := WHITE):
	cyl(c + Vector3.UP * 0.007, Vector3.UP, 0.097, 0.012, PEARL, 10)
	cyl(c + Vector3.UP * 0.066, Vector3.UP, 0.041, 0.103, color, 12, 0.059)
	cyl(c + Vector3.UP * 0.108, Vector3.UP, 0.059, 0.007, BRASS, 12)
	cyl(c + Vector3.UP * 0.119, Vector3.UP, 0.051, 0.004, WALNUT, 12)
	ring(c + Vector3(0, 0.064, 0.059), Vector3.RIGHT, 0.036, 0.011, 0.016, color, 8)

func lamp(c: Vector3):
	cyl(c + Vector3.UP * 0.021, Vector3.UP, 0.093, 0.042, BRONZE, 10, 0.054)
	cyl(c + Vector3.UP * 0.188, Vector3.UP, 0.018, 0.31, BRASS, 8)
	cyl(c + Vector3.UP * 0.276, Vector3.UP, 0.044, 0.084, BRONZE, 8)
	cyl(c + Vector3.UP * 0.426, Vector3.UP, 0.143, 0.207, LIGHT, 10, 0.082)
	cyl(c + Vector3.UP * 0.322, Vector3.UP, 0.148, 0.027, BRASS, 10)
	cyl(c + Vector3.UP * 0.529, Vector3.UP, 0.087, 0.018, GOLD, 10)
	for j in 6:
		var v := Vector3.RIGHT.rotated(Vector3.UP, j * PI / 3)
		rod(c + Vector3.UP * 0.322 + v * 0.143, c + Vector3.UP * 0.531 + v * 0.083, 0.005, BRONZE, 5)

func dial(c: Vector3, normal: Vector3, radius: float, angle: float, lit := false):
	# Стрелка и шкала лежат на стекле перпендикулярно лицевой панели.
	cyl(c, normal, radius, 0.069, BLACK, 16)
	cyl(c + 0.036 * normal, normal, radius * 0.906, 0.034, BRASS, 16)
	cyl(c + 0.053 * normal, normal, radius * 0.798, 0.015, LIGHT if lit else PAPER, 16)
	for j in 9:
		var mark := Vector3.UP.rotated(normal, -PI * 0.723 + j * 0.553) * radius * 0.654
		cyl(c + mark + normal * 0.066, normal, radius * 0.046, 0.011, BLACK, 5)
	var p := c + normal * 0.073
	rod(p, p + Vector3.UP.rotated(normal, angle) * radius * 0.583, 0.008, RED, 6)
	cyl(p, normal, radius * 0.099, 0.023, BLACK, 6)

func valve(c: Vector3, normal: Vector3, radius: float):
	ring(c, normal, radius, 0.023, 0.035, RED, 16)
	for j in 3:
		var v := Vector3.UP.rotated(normal, (PI / 3.0) * j)
		rod(c - v * (radius - 0.011), c + v * (radius - 0.011), 0.012, RED, 6)
	cyl(c, normal, 0.039, 0.072, BRONZE, 8)
