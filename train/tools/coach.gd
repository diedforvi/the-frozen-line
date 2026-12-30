extends "res://train/tools/forge.gd"
const L = preload("res://train/layout.gd")

const W_BOTTOM := L.WINDOW_BOTTOM
const W_TOP := L.WINDOW_TOP
const START := -9.27
const END := 9.27
const WIDTH := 1.523
const YW := (W_TOP + W_BOTTOM) * 0.5
var detail := false
var kind := 0

func build(type: int, detailed: bool) -> ArrayMesh:
	kind = type
	detail = detailed
	opaque.grid_step = 0.49 if detailed else 0.0
	var start := 4.141 if kind == L.TANK else START
	underframe()
	roof(start, END)
	if kind == L.TANK:
		tanker()
	ends(start, END)
	for a: float in [-1, 1]:
		if a > 0.0:
			wall(a, start, 5.04)
			wall(a, 6.56, END)
			if not detail:
				box(L.DOOR, Vector3(0.05, 2.424, 1.55), TEAL)
				box(L.DOOR + Vector3(0.042, 0.56, 0), Vector3(0.02, 0.734, 0.89), WINDOW_LIGHT)
			else:
				collision(Vector3(1.475, 3.428, 5.8), Vector3(0.12, 0.185, 1.552))
				door_frame()
		else:
			wall(a, start, END)
		if detail:
			signs(a)
			livery(a)
	return mesh()

func underframe():
	box(Vector3(0, 0.654, 0), Vector3(2.396, 0.265, 18.704), GUN)
	box(Vector3(0, 0.828, 0), Vector3(3.045, 0.144, 18.668), INK)
	if detail:
		collision(Vector3(0, 0.664, 0), Vector3(3.045, 0.472, 18.68))
		for a: float in [-1, 1]:
			box(Vector3(a * 1.422, 0.737, 0), Vector3(0.101, 0.146, 18.624), STEEL)
			cyl(Vector3(a * 0.895, 0.398, 0.112), Vector3.BACK, 0.171, 3.483, GUN, 10)
			box(Vector3(a * 1.008, 0.438, 3.093), Vector3(0.605, 0.485, 1.85), STEEL, 0.034)
			box(Vector3(a * 1.008, 0.45, -2.825), Vector3(0.611, 0.483, 1.814), GUN, 0.028)
			for k: float in [-1.377, -0.291, 0.791, 1.598]:
				cyl(Vector3(a * 0.895, 0.398, k), Vector3.BACK, 0.181, 0.065, SILVER, 10)
			cyl(Vector3(a * 1.125, 0.554, 0.081), Vector3.BACK, 0.032, 3.558, OXIDE, 6)
			for j in 3:
				box(Vector3(a * 1.321, 0.452, 2.524 + j * 0.577), Vector3(0.024, 0.292, 0.455), GUN)
			# Шкворень, автосцепка, тормозные рукава.
			box(Vector3(0, 0.783, a * 9.636), Vector3(0.379, 0.241, 0.735), STEEL, 0.044)
			box(Vector3(a * 0.123, 0.802, a * 9.854), Vector3(0.297, 0.335, 0.279), GUN, 0.024)
			box(Vector3(0, 0.794, a * 9.367), Vector3(0.719, 0.368, 0.183), BLACK)
			collision(Vector3(0, 0.782, a * 9.644), Vector3(0.485, 0.296, 0.708))
			for b: float in [-1, 1]:
				cyl(Vector3(b * 0.959, 0.834, a * 9.477), Vector3.BACK, 0.117, 0.365, STEEL, 10)
				cyl(Vector3(b * 0.959, 0.834, a * 9.672), Vector3.BACK, 0.178, 0.064, BLACK, 12)
				pipe([Vector3(b * 0.513, 0.787, a * 9.298), Vector3(b * 0.54, 0.651, a * 9.579),
					Vector3(b * 0.423, 0.441, a * 9.706), Vector3(b * 0.441, 0.395, a * 9.981)], 0.046, RUBBER)
	for end: float in [-1, 1]:
		var pivot := end * L.BOGIE_AXIS
		var subframe:=opaque.verts.size()
		box(Vector3(0, 0.489, pivot), Vector3(2.171, 0.25, 2.872), BLACK)
		opaque.axle(subframe,3.85)
		for j: float in [-1, 1]:
			var z := pivot + j * 1.041
			if detail:
				var shaft := opaque.verts.size()
				cyl(Vector3(0, 0.483, z), Vector3.RIGHT, 0.114, 2.014, STEEL, 8)
				opaque.axle(shaft,z)
			for a: float in [-1, 1]:
				var start := opaque.verts.size()
				cyl(Vector3(a * 0.759, 0.483, z), Vector3.RIGHT, L.WHEEL_RADIUS, 0.188, GUN, 28 if detail else 12)
				if detail:
					cyl(Vector3(a * 0.679, 0.483, z), Vector3.RIGHT, 0.405, 0.052, RUBBER, 28)
					cyl(Vector3(a * 0.857, 0.483, z), Vector3.RIGHT, 0.369, 0.036, SILVER, 28)
					cyl(Vector3(a * 0.876, 0.483, z), Vector3.RIGHT, 0.347, 0.051, STEEL, 28)
					cyl(Vector3(a * 0.912, 0.483, z), Vector3.RIGHT, 0.299, 0.025, GUN, 28)
					var hub := Vector3(a*.927,.483,z)
					# Контрольная метка на бандаже, отверстия в диске и заклёпки.
					for i in 6:
						var n := Vector3.DOWN.rotated(Vector3.RIGHT, (i+.5)*TAU/6.)
						cyl(hub+n*.251,Vector3.RIGHT,.038,.007,INK,9)
						cyl(hub+n*.317,Vector3.RIGHT,.014,.059,SILVER,6)
					for i in 2:
						var radial := Vector3.DOWN.rotated(Vector3.RIGHT,[0.,2.094][i])
						for strip:Vector3 in [Vector3(.926,.246,.05),Vector3(.903,.321,.022),Vector3(.876,.357,.009)]:
							face(Vector3(strip.x*a,.483,z)+radial*strip.y,radial*strip.z,
								radial.cross(Vector3.RIGHT)*.018,Vector3.RIGHT*a,PAPER if i==0 else GOLD)
				else:
					face(Vector3(a*.856,.21,z),Vector3.UP*.088,Vector3.BACK*.03,Vector3.RIGHT*a,LINEN)
				opaque.axle(start,z)
				if detail:
					var bearing:=opaque.verts.size()
					box(Vector3(a * 1.096, 0.484, z), Vector3(0.21, 0.303, 0.382), STEEL, 0.042)
					cyl(Vector3(a * 1.204, 0.483, z), Vector3.RIGHT, 0.139, 0.083, GUN, 16)
					ring(Vector3(a*1.243,.483,z),Vector3.RIGHT,.133,.01,.024,BRONZE,16)
					cyl(Vector3(a * 1.257, 0.483, z), Vector3.RIGHT, 0.066, 0.022, SILVER, 6)
					for i in 6:
						var d := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/6.)
						cyl(Vector3(a*1.248,.483,z)+d*.102,Vector3.RIGHT,.0135,.023,BRASS,6)
					beam(Vector3(a * 1.113, 0.654, z), Vector3(a * 1.113, 0.29, z - j * 0.611), 0.108, 0.112, GUN)
					var seat:=Vector3(a*1.176,.331,z-j*.575)
					cyl(seat,Vector3.UP,.131,.044,STEEL,12)
					cyl(seat+Vector3.UP*.052,Vector3.UP,.076,.092,GUN,10)
					opaque.axle(bearing,3.85)
					var spring:=opaque.verts.size()
					cyl(seat+Vector3.UP*.193,Vector3.UP,.046,.263,SILVER,10)
					_coil(seat,.097,.299,.019)
					opaque.axle(spring,3.4)
					cyl(seat+Vector3.UP*.328,Vector3.UP,.132,.047,GUN,12)
					cyl(seat+Vector3.UP*.306,Vector3.UP,.129,.012,BRONZE,12)
		if detail:
			var mount:=opaque.verts.size()
			for a: float in [-1, 1]:
				box(Vector3(a * 1.118, 0.285, pivot), Vector3(0.171, 0.097, 1.284), GUN)
				cyl(Vector3(a * 1.206, 0.421, pivot), Vector3.RIGHT, 0.187, 0.165, STEEL, 12)
				ring(Vector3(a*1.287,.421,pivot),Vector3.RIGHT,.158,.018,.021,BRONZE,16)
				for i in 6:
					var axis:=Vector3.UP.rotated(Vector3.RIGHT,TAU*i/6.)
					cyl(Vector3(a*1.297,.421,pivot)+axis*.117,Vector3.RIGHT,.016,.029,SILVER,6)
				cyl(Vector3(a * 1.304, 0.421, pivot), Vector3.RIGHT, 0.071, 0.051, BRONZE, 8)
			opaque.axle(mount,3.85)

func _coil(base:Vector3,radius:float,height:float,rim:float):
	# Непрерывная проволочная пружина между неподвижной буксой и надрессорной балкой.
	var prev:=PackedVector3Array()
	var wire:=_paint(STEEL)
	for j in 49:
		var t:=j/48.
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,t*TAU*4.)
		var c:=base+dir*radius+Vector3.UP*(.02+t*height)
		var row:=PackedVector3Array()
		for i in 6:
			var w:=TAU*i/6.
			row.append(c+rim*(cos(w)*dir+sin(w)*Vector3.UP))
		if j>0:
			for i in 6:
				var k:=(i+1)%6
				var n:=((row[i]+row[k])*.5-c).normalized()
				wire.quad(prev[i],prev[k],row[k],row[i],n)
		prev=row

func roof(start: float, end: float):
	var profile := PackedVector2Array([
		Vector2(-1.572, 3.494), Vector2(-1.572, 3.593), Vector2(-1.512, 3.756),
		Vector2(-1.364, 3.901), Vector2(-1.09, 3.984), Vector2(-0.67, 4.017),
		Vector2(0, 4.038), Vector2(0.67, 4.017), Vector2(1.09, 3.984),
		Vector2(1.364, 3.901), Vector2(1.512, 3.756), Vector2(1.572, 3.593), Vector2(1.572, 3.494)
	])
	var z0 := start - 0.118
	var z1 := end + 0.118
	var zc := (z0 + z1) * 0.5
	for i in profile.size() - 1:
		var a := Vector3(profile[i].x, profile[i].y, z0)
		var b := Vector3(profile[i + 1].x, profile[i + 1].y, z0)
		var dz := Vector3.BACK * (z1 - z0)
		var n := Vector3.BACK.cross(b - a).normalized()
		_paint(GUN if i < 2 or i > 9 else STEEL).quad(a, b, b + dz, a + dz, n)
		tri(a, b, Vector3(0, 3.494, z0), Vector3.FORWARD, STEEL)
		tri(a + dz, b + dz, Vector3(0, 3.494, z1), Vector3.BACK, STEEL)
		if detail:
			var segments := ceili((end - start) / 2.356)
			for j in segments + 1:
				var pos := Vector3.BACK * (0.057 + (end - start + 0.093) * float(j) / segments) + n * 0.016
				face((a + b) * 0.5 + pos, (b - a) * 0.5, Vector3.BACK * 0.024, n, GUN)
	indoor = true
	# Обшивка потолка заканчивается внутри торцевых стенок. При совпадении
	# с внешней кромкой крыши она мерцала над маршрутной табличкой.
	box(Vector3(0, 3.512, zc), Vector3(3.03, 0.073, z1 - z0 - .09), LINEN)
	indoor = false
	if detail:
		collision(Vector3(0, 3.749, zc), Vector3(2.998, 0.553, z1 - z0))
		for side: float in [-1, 1]:
			box(Vector3(side * 1.56, 3.56, zc), Vector3(0.066, 0.076, z1 - z0), RUBBER)
			box(Vector3(side * 1.583, 3.5, zc), Vector3(0.036, 0.036, z1 - z0), SILVER)
		var at := start + 1.248
		while at < end - 0.5:
			box(Vector3(0, 4.046, at), Vector3(0.853, 0.078, 0.693), GUN, 0.033)
			for j in 6:
				box(Vector3(0, 4.085, at - 0.2175 + j * 0.087), Vector3(0.706, 0.024, 0.048), BLACK)
			at += 4.528

func wall(a: float, start: float, end: float):
	var mid := (end + start) * 0.5
	var ln := end - start
	var side := a * (WIDTH - 0.056)
	if detail:
		collision(Vector3(side, 2.196, mid), Vector3(0.112, 2.614, ln))
	var bottom := LOWER if kind != L.TANK else ENAMEL
	box(Vector3(side, 1.027, mid), Vector3(0.112, 0.264, ln), bottom)
	box(Vector3(side, (W_BOTTOM + 1.159) * 0.5, mid), Vector3(0.112, W_BOTTOM - 1.159, ln), ENAMEL)
	box(Vector3(side, (3.502 + W_TOP) * 0.5, mid), Vector3(0.112, 3.502 - W_TOP, ln), ENAMEL)
	for y: float in [1.207, 1.882, 3.393]:
		box(Vector3(1.526 * a, y, mid), Vector3(0.012, 0.107 if y == 1.882 else 0.032, ln), STRIPE)
	if detail:
		box(Vector3(1.531 * a, 1.785, mid), Vector3(0.015, 0.022, ln), STRIPE)
		box(Vector3(1.532 * a, 0.928, mid), Vector3(0.042, 0.065, ln), GUN)
		indoor = true
		box(Vector3(1.406 * a, 1.299, mid), Vector3(0.018, 0.8, ln), WALNUT)
		box(Vector3(1.405 * a, 1.856, mid), Vector3(0.019, 0.336, ln), LINEN)
		box(Vector3(1.386 * a, 1.704, mid), Vector3(0.06, 0.052, ln), MAPLE)
		box(Vector3(1.404 * a, 3.298, mid), Vector3(0.024, 0.398, ln), PAPER)
		box(Vector3(1.367 * a, 3.41, mid), Vector3(0.109, 0.132, ln), WALNUT)
		box(Vector3(1.354 * a, 3.336, mid), Vector3(0.113, 0.026, ln), GOLD)
		indoor = false
	var cursor := start
	for spec in L.windows(kind):
		var z: float = spec[0]
		var w: float = spec[1]
		if z < start or z > end:
			continue
		pillar(a, cursor, z - w * 0.5)
		window(a, z, w)
		cursor = z + w * 0.5
	pillar(a, cursor, end)
	if detail:
		for j in floori(ln / 0.363):
			var z := start + j * 0.363 + 0.173
			cyl(Vector3(a * 1.528, 0.991, z), Vector3.RIGHT, 0.013, 0.017, STEEL, 6)
		for j in floori(ln / 0.507):
			var z := start + j * 0.507 + 0.21
			box(Vector3(a * 1.386, 1.304, z), Vector3(0.029, 0.748, 0.027), CHESTNUT)

func pillar(a: float, z0: float, z1: float):
	var m := (z0 + z1) * 0.5
	var w := z1 - z0
	box(Vector3(1.467 * a, YW, m), Vector3(0.112, W_TOP - W_BOTTOM, w), ENAMEL)
	if detail:
		indoor = true
		box(Vector3(1.405 * a, YW, m), Vector3(0.019, 1.117, w), PAPER)
		indoor = false
		if w > 0.167:
			box(Vector3(1.526 * a, 2.184, m), Vector3(0.008, 2.387, 0.015), LOWER)

func window(a: float, z: float, w: float):
	var light := W_TOP - W_BOTTOM
	if not detail:
		var rim := Vector3(1.539*a,YW,z)
		face(rim,Vector3.BACK*(w+.08)*.5,Vector3.UP*(light+.08)*.5,Vector3.RIGHT*a,STEEL)
		face(rim+Vector3.RIGHT*.004*a,Vector3.BACK*(w-.094)*.5,Vector3.UP*(light-.094)*.5,Vector3.RIGHT*a,WINDOW_LIGHT)
		face(rim+Vector3(.007*a,.309,0),Vector3.BACK*w*.5,Vector3.UP*.028,Vector3.RIGHT*a,GUN)
		if kind == L.MAIL or kind == L.WORKSHOP or kind == L.FREIGHT:
			for i in 3:
				face(rim+Vector3(.009*a,0,(i-1)*w*.246),Vector3.UP*light*.5,Vector3.BACK*.019,Vector3.RIGHT*a,GUN)
		return
	pane(Vector3(L.GLASS_X * a, YW, z), Vector3.BACK * w * 0.51, Vector3.UP * light * 0.51, Vector3.RIGHT * a)
	for b: float in [-1, 1]:
		var y := YW + b * light * 0.5
		var edge := z + b * w * 0.5
		box(Vector3(1.471 * a, y, z), Vector3(0.17, 0.089, w + 0.095), RUBBER)
		box(Vector3(1.471 * a, YW, edge), Vector3(0.17, light, 0.089), RUBBER)
		box(Vector3(1.552 * a, y + b * 0.019, z), Vector3(0.024, 0.053, w + 0.089), SILVER)
		box(Vector3(1.552 * a, YW, edge + b * 0.019), Vector3(0.024, light, 0.053), SILVER)
		box(Vector3(1.373 * a, y, z), Vector3(0.078, 0.087, w + 0.137), MAPLE)
		box(Vector3(1.373 * a, YW, edge), Vector3(0.067, light, 0.083), OAK)
		for d: float in [-1, 1]:
			var corner := Vector3(1.55 * a, y - 0.037 * b, z + d * (w * 0.5 - 0.034))
			tri(corner, corner - Vector3.BACK * d * 0.076, corner - Vector3.UP * 0.076 * b, Vector3.RIGHT * a, RUBBER)
		if kind == L.PASSENGER or kind == L.DINER:
			indoor = true
			_curtain(a,edge,b)
			indoor = false
	box(Vector3(1.496 * a, 2.889, z), Vector3(0.095, 0.043, w), GUN)
	box(Vector3(1.553 * a, 3.184, z), Vector3(0.123, 0.034, w + 0.178), LOWER)
	if kind == L.MAIL or kind == L.WORKSHOP or kind == L.FREIGHT:
		for i in 3:
			cyl(Vector3(1.566 * a, YW, z + (i - 1) * w * 0.246), Vector3.UP, 0.017, light, GUN, 6)

func _curtain(side:float,edge:float,d:float):
	var top:=3.17 if kind==L.DINER else 2.894
	var heights:=[top,2.731,2.517,2.432,2.327,2.114,2.003]
	var spreads:=[.288,.237,.186,.143,.175,.273,.31]
	var lining:=BERRY if kind==L.DINER else JADE
	var prev:=PackedVector3Array()
	for i in heights.size():
		var row:=PackedVector3Array()
		var extent:float=spreads[i]
		for j in 10:
			var pleat:=cos(j*PI)*.021
			var x:=side*(1.243+pleat+.024*absf(heights[i]-2.432))
			var z:=edge+d*(.045-extent*j/9.)
			var y:float=heights[i]+(.019*sin(j*2.824+edge) if i==6 else .0)
			row.append(Vector3(x,y,z))
		if i>0:
			for j in 9:
				var a:=prev[j]
				var b:=prev[j+1]
				var c:=row[j+1]
				var e:=row[j]
				var n:=(b-a).cross(e-a).normalized()
				var cloth:=_paint(lining)
				cloth.quad(a,b,c,e,n)
				cloth.quad(a,b,c,e,-n)
				if j==8:
					rod(a-Vector3.RIGHT*side*.003,e-Vector3.RIGHT*side*.003,.004,BRASS,5)
		prev=row
	var mid:=Vector3(side*1.248,2.432,edge-d*.034)
	box(mid,Vector3(.108,.057,.185),GOLD,.009)
	box(mid-Vector3.RIGHT*side*.052,Vector3(.017,.037,.179),BRONZE)
	cyl(mid-Vector3.RIGHT*side*.067,Vector3.RIGHT,.025,.026,BRASS,8)
	var cord:=mid+Vector3(-.066*side,-.112,-.057*d)
	rod(mid-Vector3.RIGHT*.062*side,cord,.007,GOLD,6)
	cyl(cord-Vector3.UP*.027,Vector3.UP,.022,.061,BRASS,8,.01)

func ends(start: float, end: float):
	for a: float in [-1, 1]:
		var z := (start if a < 0.0 else end) + a * 0.039
		if kind == L.ENGINE and a < 0.0:
			engine_front(z)
		else:
			box(Vector3(0, 2.19, z), Vector3(3.043, 2.611, 0.143), ENAMEL, 0.05)
			if detail:
				indoor = true
				box(Vector3(0, 2.19, z - a * 0.088), Vector3(2.824, 2.595, 0.053), WALNUT)
				indoor = false
				for b: float in [-1, 1]:
					box(Vector3(1.405 * b, 2.155, z + a * 0.094), Vector3(0.083, 2.473, 0.059), LOWER)
					box(Vector3(1.229 * b, 2.853, z + a * 0.112), Vector3(0.267, 0.297, 0.134), GUN, 0.029)
					cyl(Vector3(1.229 * b, 2.853, z + a * 0.181), Vector3.BACK, 0.099, 0.059, SIGNAL, 12)
					box(Vector3(0.854 * b, 2.048, z + a * 0.167), Vector3(0.147, 2.359, 0.182), RUBBER, 0.024)
				box(Vector3(0, 2.071, z + a * 0.129), Vector3(1.453, 2.381, 0.121), GUN)
				box(Vector3(0, 2.062, z + a * 0.202), Vector3(1.241, 2.215, 0.053), LOWER)
				box(Vector3(0, 2.536, z + a * 0.237), Vector3(0.841, 0.741, 0.041), INK)
				box(Vector3(0, 2.536, z + a * 0.261), Vector3(0.771, 0.675, 0.021), NAVY)
				box(Vector3(0, 1.429, z + a * 0.229), Vector3(0.682, 0.339, 0.021), GUN)
				letters(Vector3(0, 1.433, z + a * 0.245), "СМ • 07", 0.094, PAPER, 0.0 if a > 0 else PI)
		if detail:
			collision(Vector3(0, 2.193, z), Vector3(3.051, 2.603, 0.179))
			for b: float in [-1, 1]:
				box(Vector3(1.533 * b, 2.187, z - a * 0.105), Vector3(0.126, 2.62, 0.154), LOWER, 0.022)
				for k in 6:
					cyl(Vector3(1.602 * b, 1.081 + k * 0.425, z - a * 0.105), Vector3.RIGHT, 0.021, 0.032, SILVER, 6)

func door_frame():
	for a: float in [-1, 1]:
		var z := 5.8 + a * 0.804
		box(Vector3(1.497, 2.129, z), Vector3(0.156, 2.427, 0.088), RUBBER)
		box(Vector3(1.557, 2.134, z + 0.065 * a), Vector3(0.082, 2.466, 0.061), SILVER)
		# Трубчатые поручни с утопленными опорами.
		var at := z + a * 0.141
		for h: float in [1.341, 2.787]:
			cyl(Vector3(1.552, h, at), Vector3.RIGHT, 0.061, 0.086, GUN, 8)
			cyl(Vector3(1.596, h, at), Vector3.RIGHT, 0.034, 0.049, SILVER, 8)
		pipe([Vector3(1.578, 1.338, at), Vector3(1.621, 1.401, at), Vector3(1.621, 2.735, at), Vector3(1.578, 2.783, at)], 0.021, BRASS)
		cyl(Vector3(1.621, 1.824, at), Vector3.UP, 0.027, 0.458, TEAL)
		box(Vector3(1.379, 2.124, z), Vector3(0.064, 2.424, 0.112), MAHOGANY)
	box(Vector3(1.456, 3.413, 5.8), Vector3(0.134, 0.179, 1.621), LOWER)
	box(Vector3(1.565, 3.416, 6.516), Vector3(0.106, 0.115, 3.348), GUN, 0.016)
	box(Vector3(1.565, 3.357, 6.516), Vector3(0.068, 0.024, 3.349), CHROME)
	box(Vector3(1.602, 3.42, 5.8), Vector3(0.082, 0.125, 0.961), INK, 0.017)
	box(Vector3(1.632, 3.407, 5.8), Vector3(0.036, 0.059, 0.814), LIGHT, 0.014)
	box(Vector3(1.447, 0.878, 5.8), Vector3(0.321, 0.053, 1.608), SILVER)
	for j in 10:
		box(Vector3(1.524, 0.911, 5.144 + 0.148 * j), Vector3(0.104, 0.011, 0.071), YELLOW)
	box(Vector3(1.564, 2.568, 4.472), Vector3(0.046, 0.454, 0.454), BRASS, 0.017)
	box(Vector3(1.588, 2.568, 4.472), Vector3(0.012, 0.42, 0.42), INK, 0.005)
	letters(Vector3(1.598, 2.693, 4.472), "ВАГОН", 0.056, PAPER, PI / 2.0, 0.304)
	for h: float in [2.414, 2.722]:
		for z: float in [4.304, 4.64]:
			cyl(Vector3(1.599, h, z), Vector3.RIGHT, 0.009, 0.012, CHROME, 6)

func signs(a: float):
	var ang := PI * a * 0.5
	if kind != L.TANK:
		var x := 1.54 * a
		if kind == L.FREIGHT or kind == L.LUGGAGE:
			x = 1.623 * a
			box(Vector3(1.601 * a, 1.526, -0.5), Vector3(0.032, 0.467, 3.607), LOWER)
		letters(Vector3(x, 1.507, -0.5), L.SIGNS[kind], 0.306, STRIPE, ang, 3.371)
		# Указатель маршрута. Тонкие полосы латуни и табличка прибиты к кузову.
		box(Vector3(a * 1.563, 3.303, 3.189), Vector3(0.063, 0.191, 2.774), BRASS, 0.009)
		box(Vector3(a * 1.596, 3.303, 3.189), Vector3(0.014, 0.162, 2.727), PINE)
		letters(Vector3(a * 1.609, 3.302, 3.189), "ИНЕЙ   —   ЗАРЕЧЬЕ", 0.109, PAPER, ang, 2.46)
		box(Vector3(a * 1.554, 1.482, -7.816), Vector3(0.071, 0.404, 1.862), INK, 0.011)
		letters(Vector3(a * 1.598, 1.542, -7.816), "СМ   /   07", 0.127, PAPER, ang)
		for j in 15:
			box(Vector3(a * 1.596, 1.379, -8.386 + j * 0.081), Vector3(0.008, 0.045, 0.019 if j % 3 else 0.047), PAPER)
	# Плоская декаль остаётся за сдвинутой дверью и не проходит сквозь створку.
	if a > 0.0:
		var paper_star := Vector3(1.534, 2.548, 7.511)
		cyl(paper_star, Vector3.RIGHT, 0.387, 0.004, STRIPE, 24)
		cyl(paper_star + Vector3.RIGHT * 0.004, Vector3.RIGHT, 0.353, 0.004, PINE, 24)
		var center := paper_star + Vector3.RIGHT * 0.008
		for i in 8:
			var ray := Vector3.UP.rotated(Vector3.RIGHT, PI * i / 4)
			var tangent := Vector3.RIGHT.cross(ray) * 0.072
			tri(center + tangent, center - tangent, center + ray * (0.186 if i % 2 else 0.307), Vector3.RIGHT, PAPER)
		for side: float in [-1, 1]:
			for i in 3:
				face(center + Vector3(0, 0.107 - 0.106 * i, side * (0.593 - 0.034 * i)),
					Vector3.UP * 0.027, Vector3.BACK * (0.173 - 0.031 * i), Vector3.RIGHT, STRIPE)
	# Эмблема «Полярной стрелы» видна наклонно с перрона.
	var winged := a < 0.0 or kind != L.TANK
	var medallion_z := 7.955 if a < 0.0 else -7.904
	if not winged:
		medallion_z = L.EMBLEM.z
	var anchor := Vector3(a * 1.56, 2.552, medallion_z)
	if kind == L.ENGINE and a > 0.0:
		anchor.z = L.EMBLEM.z
		winged = false
	if kind==L.TANK and a>0.:
		anchor=L.EMBLEM
	var radius := 1.0 if winged else L.EMBLEM_RADIUS/.514
	cyl(anchor, Vector3.RIGHT, 0.514 * radius, 0.073, LOWER, 32)
	cyl(anchor + Vector3.RIGHT * a * 0.044, Vector3.RIGHT, 0.474 * radius, 0.031, STRIPE, 32)
	cyl(anchor + Vector3.RIGHT * a * 0.066, Vector3.RIGHT, 0.431 * radius, 0.021, PINE, 32)
	for d: float in [-1, 1]:
		if not winged:
			break
		for i in 3:
			box(anchor + Vector3(0, 0.118 - i * 0.12, d * (0.778 - i * 0.084)), Vector3(0.034, 0.065, 0.587 - i * 0.139), STRIPE)
	var c := anchor + Vector3.RIGHT * a * 0.082
	for j in 8:
		var radial := Vector3.UP.rotated(Vector3.RIGHT, j * PI * 0.25)
		var tangent := radial.cross(Vector3.RIGHT)
		tri(c + radial * radius * (0.396 if j % 2 == 0 else 0.238),
			c + tangent * 0.103 * radius, c - tangent * 0.103 * radius, Vector3.RIGHT * a, PAPER)
	cyl(c, Vector3.RIGHT, 0.093, 0.009, GOLD, 12)
	letters(Vector3(a * 1.539, 1.523, 8.655 if a > 0.0 else 7.897), "07", 0.311, STRIPE, ang)
	if kind == L.MAIL:
		var q := Vector3(a * 1.56, 2.58, -0.461)
		box(q, Vector3(0.037, 0.588, 1.044), STRIPE, 0.012)
		for b: float in [-1, 1]:
			for i in 3:
				box(q + Vector3(0, 0.163 - i * 0.167, b * (1.01 - 0.081 * i)),
					Vector3(0.033, 0.078, 0.788 - 0.157 * i), STRIPE)
			rod(q + Vector3(a * 0.021, 0.269, b * 0.496), q + Vector3(a * 0.021, -0.08, 0), 0.024, LOWER)
			rod(q + Vector3(a * 0.021, -0.257, b * 0.494), q + Vector3(a * 0.021, 0.043, b * 0.144), 0.019, LOWER)

func livery(a: float):
	match kind:
		L.FREIGHT, L.LUGGAGE:
			var half := 3.493 if kind == L.FREIGHT else 1.719
			var center := -0.607
			box(Vector3(a * 1.543, 2.176, center), Vector3(0.056, 2.29, half * 2.0), LOWER)
			for i in int(half * 6):
				box(Vector3(a * 1.567, 2.175, center - half + 0.193 + i * 0.332),
					Vector3(0.053, 2.157, 0.227), ENAMEL)
			for d: float in [-1, 1]:
				box(Vector3(a * 1.585, 2.171, center + d * half), Vector3(0.057, 2.296, 0.097), GUN)
				beam(Vector3(a * 1.602, 1.901, center), Vector3(a * 1.602, 3.222, center + half * d), 0.042, 0.087, STEEL)
			box(Vector3(a * 1.588, 1.886, center), Vector3(0.05, 0.099, half * 2), GUN)
			box(Vector3(a * 1.588, 3.312, center), Vector3(0.061, 0.099, half * 2.06), STEEL)
		L.ENGINE, L.WORKSHOP:
			var grilles := [-4.54, -2.626, -0.711, 1.207] if kind == L.ENGINE else [-1.451]
			for z: float in grilles:
				box(Vector3(a * 1.547, 2.589, z), Vector3(0.067, 1.101, 1.76), BLACK)
				for i in 9:
					box(Vector3(a * 1.587, 2.11 + 0.112 * i, z), Vector3(0.066, 0.07, 1.681), STEEL, 0.0, Basis(Vector3.BACK, 0.193 * a))
			if kind == L.ENGINE:
				for i in 3:
					box(Vector3(a * 1.562, 1.491, -6.447 + i * 0.391), Vector3(0.052, 0.547, 0.188), STRIPE, 0.0, Basis(Vector3.RIGHT, 0.497))
		L.PASSENGER, L.DINER:
			for z0: float in [-5.21, -3.437, 2.74]:
				for i in 4:
					box(Vector3(a * 1.536, 1.386 + i * 0.07, z0), Vector3(0.015, 0.023, 1.641 - i * 0.185), STRIPE)
			if kind == L.DINER:
				for z0: float in [-5.108, -3.544, -1.973, -0.391, 1.178, 2.741]:
					box(Vector3(a * 1.549, 2.58, z0), Vector3(0.032, 1.018, 0.053), GOLD)
					box(Vector3(a * 1.557, 2.58, z0), Vector3(0.047, 0.131, 0.131), BRASS, 0.0, Basis(Vector3.RIGHT, PI / 4))

func engine_front(z: float):
	box(Vector3(0, 1.509, z), Vector3(3.041, 1.287, 0.158), ENAMEL, 0.058)
	box(Vector3(0, 3.34, z), Vector3(3.046, 0.316, 0.166), ENAMEL, 0.037)
	for x: float in [-1.435, 0.0, 1.435]:
		box(Vector3(x, 2.674, z), Vector3(0.161, 1.116, 0.133), ENAMEL)
	for a: float in [-1, 1]:
		if detail:
			pane(Vector3(a * 0.703, 2.676, z), Vector3.RIGHT * 0.691, Vector3.UP * 0.537, Vector3.FORWARD)
		else:
			face(Vector3(a * 0.703, 2.676, z), Vector3.RIGHT * 0.691, Vector3.UP * 0.537, Vector3.FORWARD, WINDOW_LIGHT)
		box(Vector3(a * 0.751, 1.312, z - 0.104), Vector3(1.497, 0.179, 0.089), STRIPE, 0.0, Basis(Vector3.BACK, 0.197 * a))
		cyl(Vector3(a * 1.132, 1.758, z - 0.117), Vector3.BACK, 0.164, 0.163, BLACK)
		cyl(Vector3(a * 1.132, 1.758, z - 0.206), Vector3.BACK, 0.121, 0.049, LIGHT)
		if detail:
			var spindle:=Vector3(a*1.217,2.175,z-.158)
			cyl(spindle,Vector3.BACK,.05,.101,STEEL,12)
			cyl(spindle-Vector3.BACK*.056,Vector3.BACK,.028,.029,GOLD,6)
			var first:=opaque.verts.size()
			var joint:=Vector3(a*.537,2.499,z-.206)
			rod(spindle-Vector3.BACK*.043,joint,.016,GUN,8)
			rod(spindle-Vector3.BACK*.045+Vector3.UP*.021,joint+Vector3.UP*.021,.008,SILVER,6)
			rod(joint-Vector3.UP*.246,joint+Vector3.UP*.351,.022,INK,8)
			cyl(joint-Vector3.BACK*.017,Vector3.BACK,.031,.042,STEEL,10)
			opaque.axle(first,2.914*a)
	box(Vector3(0, 1.776, z - 0.104), Vector3(1.377, 0.359, 0.112), RED, 0.024)
	cyl(Vector3(0, 3.557, z - 0.106), Vector3.BACK, 0.249, 0.278, GUN, 16)
	cyl(Vector3(0, 3.557, z - 0.251), Vector3.BACK, 0.204, 0.041, SILVER, 16)
	cyl(Vector3(0, 3.557, z - 0.282), Vector3.BACK, 0.173, 0.041, LIGHT, 16)
	if detail:
		letters(Vector3(0, 1.782, z - 0.166), "ПС • 07", 0.201, WHITE, PI, 1.208)
		box(Vector3(0, 0.634, z - 0.051), Vector3(3.101, 0.627, 0.229), ENAMEL, 0.087)
		for i in 11:
			box(Vector3(-1.32 + i * 0.264, 0.588, z - 0.167), Vector3(0.101, 0.457, 0.037), LOWER, 0.0, Basis(Vector3.BACK, -0.373))
		_winter_nose(z)

func _winter_nose(z:float):
	var x:=Vector3.RIGHT
	var y:=Vector3.UP
	var f:=Vector3.FORWARD
	var c:=Vector3(0,1.774,z-.164)
	# Накладные борта нитёной таблички, стяжной пояс носа и знак магистрали.
	for s:float in [-1,1]:
		box(c+y*s*.162,Vector3(1.34,.021,.022),BRASS,.007)
		box(c+x*s*.666,Vector3(.022,.338,.024),BRASS,.006)
		for t:float in [-1,1]:
			cyl(c+Vector3(.609*s,.098*t,-.012),f,.015,.013,GOLD,6)
		box(Vector3(.752*s,1.145,z-.102),Vector3(1.503,.043,.073),STRIPE,.011,Basis(Vector3.BACK,.197*s))
	var emblem:=Vector3(.0,1.224,z-.196)
	cyl(emblem,f,.232,.066,GUN,28)
	cyl(emblem+f*.039,f,.209,.029,STRIPE,28)
	cyl(emblem+f*.056,f,.18,.018,PINE,28)
	for i in 8:
		var ray:=y.rotated(f,i*PI*.25)
		var p:=emblem+f*.068
		var across:=ray.cross(f)*.048
		tri(p+across,p-across,p+ray*(.102 if i%2 else .165),f,BRASS if i%2 else WHITE)
	cyl(emblem+f*.071,f,.037,.021,GOLD,12)
	# Винты и отражатели двух буферных фонарей и верхнего прожектора.
	for i in 3:
		var p:Vector3=L.HEADLIGHTS[i]
		var r:=.173 if i==0 else .121
		var outer:=r*1.374
		cyl(p-f*.073,f,outer*1.066,.093,LOWER,24,outer)
		ring(p-f*.021,f,outer,.039,.037,STEEL,32)
		ring(p+f*.001,f,r+.021,.026,.037,BRASS,32)
		ring(p+f*.013,f,r-.002,.008,.017,CHROME,24)
		for j in 8:
			var d:=y.rotated(f,j*PI*.25)
			cyl(p+d*(outer-.014),f,.008,.014,CHROME,6)
		if i>0:
			var aux:=p+Vector3(-.292*signf(p.x),0,.074)
			cyl(aux,f,.079,.153,INK,16)
			ring(aux+f*.081,f,.08,.014,.028,BRONZE,16)
			cyl(aux+f*.084,f,.061,.027,RED,16,.049)
	# Двухсекционный скребок с износостойкой режущей кромкой.
	collision(Vector3(.0,.547,z-.231),Vector3(3.075,.719,.458))
	for side:float in [-1,1]:
		var b:=Basis(y,-side*.193)
		var out:=-b.z
		var at:=Vector3(.79*side,.433,z-.416)
		box(at,Vector3(1.614,.411,.108),LOWER,.024,b)
		box(at+out*.047,Vector3(1.582,.341,.032),0x973432,.012,b)
		box(at+out*.057+y*.169,Vector3(1.593,.051,.035),STEEL,.008,b)
		box(at+out*.072-y*.181,Vector3(1.619,.105,.041),SILVER,.011,b)
		for i in 7:
			var d:=b.x*(i-3)*.214
			box(at+out*.066+d,Vector3(.089,.243,.012),0xefad49,.0,b*Basis(Vector3.BACK,side*.463))
			cyl(at+out*.097+d-y*.176,out,.017,.013,GUN,6)
		# Упоры буферов и объёмный рукав тормозной магистрали.
		var buffer:=Vector3(.959*side,.834,-9.7)
		ring(buffer,f,.172,.022,.021,STEEL,24)
		cyl(buffer+f*.017,f,.108,.023,GUN,16)
		for i in 6:
			var d:=y.rotated(f,i*PI/3.)
			cyl(buffer+d*.131+f*.013,f,.012,.017,BRONZE,6)
		var hose:=Vector3(.48*side,.903,z-.199)
		cyl(hose,f,.086,.173,RED,12)
		pipe([hose+f*.044,hose+f*.188-y*.024,hose+f*.361-y*.27,hose+f*.386-y*.416],.039,RUBBER,10)
		cyl(hose+f*.386-y*.359,y,.05,.055,BRASS,10)
		# Оплётка лобовых стёкол, водосток, навес над кабиной.
		var glass_center:=Vector3(.721*side,2.675,z-.074)
		for d:float in [-1,1]:
			var edge:=glass_center+x*d*.642
			box(edge,Vector3(.068,1.094,.069),RUBBER,.014)
			box(edge+f*.034,Vector3(.023,1.051,.019),SILVER,.006)
			var upper:=glass_center+y*d*.528
			box(upper,Vector3(1.344,.068,.071),RUBBER,.013)
			box(upper+f*.034,Vector3(1.319,.021,.019),SILVER,.006)
			for j:float in [-1,1]:
				var corner:=edge+y*j*.526+f*.014
				tri(corner,corner-x*d*.151,corner-y*j*.151,f,INK)
				cyl(corner+f*.033,f,.011,.017,BRASS,6)
		box(glass_center+Vector3(0,.554,-.101),Vector3(1.413,.059,.257),LOWER,.011,Basis(x,-.102))
		box(glass_center+Vector3(0,.542,-.224),Vector3(1.406,.027,.039),STEEL,.008)
		var route:=Vector3(.852*side,3.368,z-.107)
		box(route,Vector3(1.031,.208,.072),BRONZE,.021)
		box(route+f*.036,Vector3(1.001,.177,.024),INK,.009)
		letters(route+f*.051,"ИНЕЙ" if side>0. else "ЗАРЕЧЬЕ",.094,LIGHT,PI,.797)
		for j:float in [-1,1]:
			cyl(route+f*.049+x*.459*j,f,.014,.018,BRASS,6)
		# Загнутый поручень и защита углов обтекателя.
		var grab:=Vector3(side*1.418,1.336,z-.184)
		pipe([grab-f*.108,grab,grab+y*.631,grab+y*.698-x*.061*side,
			grab+y*.698-x*1.073*side,grab+y*.698-x*1.073*side-f*.106],.026,BRASS,8)
		for h:float in [.083,.409,.661]:
			cyl(grab+y*h-f*.059,f,.018,.126,STEEL,8)
		var side_grip:=Vector3(side*1.616,1.24,z+.343)
		pipe([side_grip-.09*x*side,side_grip,side_grip+y*1.869,side_grip+y*1.869-.09*x*side],.024,SILVER,8)
		cyl(side_grip+y*.489,y,.028,.726,GUN,10)
		var cab:=Vector3(1.612*side,1.608,-8.836)
		for j in 5:
			box(cab+Vector3(0,.297*j,-.131),Vector3(.065,.038,.193),STEEL,.008)
		# Пневматические сигналы разной длины на площадке над кабиной.
		var trumpet:=Vector3(.59*side,4.089,-8.692)
		box(trumpet-y*.059,Vector3(.246,.108,.648),GUN,.021)
		var length:=.571 if side<0. else .421
		cyl(trumpet,y,.054,.133,BRONZE,10)
		cyl(trumpet+f*(length*.5-.056),f,.037,length,BRONZE,12,.074)
		cyl(trumpet+f*length,f,.068,.138,BRASS,16,.115)
		cyl(trumpet+f*(length+.072),f,.102,.008,INK,16)
		cyl(trumpet+f*(length+.079),f,.039,.014,STEEL,12)

func tanker():
	var sides := 24 if detail else 14
	var center := Vector3(0, 2.308, -2.556)
	cyl(center, Vector3.BACK, 1.375, 11.432, ENAMEL, sides, -1.0, false)
	for a: float in [-1, 1]:
		cyl(center + Vector3.BACK * a * 5.957, Vector3.BACK * a, 1.375, 0.49, ENAMEL, sides, 1.204, false)
		cyl(center + Vector3.BACK * a * 6.431, Vector3.BACK * a, 1.204, 0.458, ENAMEL, sides, 0.511)
		if detail:
			var x := 1.516 * a
			box(Vector3(x, 1.012, -2.559), Vector3(0.213, 0.192, 13.371), GUN)
			for j in 7:
				cyl(Vector3(x, 1.432, -8.67 + 2.089 * j), Vector3.UP, 0.031, 0.841, STEEL, 6)
			cyl(Vector3(x, 1.844, -2.455), Vector3.BACK, 0.039, 12.556, GOLD, 8)
			box(Vector3(a * 1.387, 2.42, -2.559), Vector3(0.063, 0.65, 3.173), LOWER)
			letters(Vector3(a * 1.427, 2.425, -2.559), "ТАЛАЯ ВОДА", 0.262, PAPER, a * PI / 2, 2.973)
			for j in 11:
				cyl(Vector3(x, 1.04 + j * 0.247, 2.128), Vector3.BACK, 0.021, 0.623, SILVER, 8)
			for z: float in [1.805, 2.449]:
				pipe([Vector3(x, 0.851, z), Vector3(x, 3.591, z), Vector3(1.302 * a, 3.844, z), Vector3(0.83 * a, 3.844, z)], 0.035, GUN)
	for j in 4:
		var dz: float = [-7.513, -5.057, -0.09, 2.56][j]
		cyl(Vector3(0, 2.308, dz), Vector3.BACK, 1.409, 0.23, LOWER, sides)
		box(Vector3(0, 1.078, dz), Vector3(2.241, 0.367, 0.501), STEEL)
	cyl(Vector3(0, 3.744, -2.552), Vector3.UP, 0.443, 0.501, GUN)
	cyl(Vector3(0, 3.994, -2.552), Vector3.UP, 0.522, 0.104, YELLOW)
	if detail:
		collision(Vector3(0, 2.269, -2.548), Vector3(2.66, 2.863, 12.974))
