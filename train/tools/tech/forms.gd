extends "res://train/tools/forge.gd"
## Детали миниатюр. Оси +Z и +Y соответствуют фасаду предмета и верху.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const I := Basis.IDENTITY
const O := Vector3.ZERO
# Старшие разряды описывают отражение краски и свечение.
const M := 0x1000000
const E := 0x2000000
const DARK := 0x102034
const SLATE := 0x284056
const SLATE2 := 0x435f73
const IRON := M | 0x536e87
const STEEL2 := M | 0x8eabbc
const NICKEL := M | 0xcfebf5
const BRIGHT := M | 0xfffcf4
const SUN := M | 0xffbb29
const HONEY := M | 0xffde69
const CU := M | 0xe87533
const ORANGE := 0xff8521
const RUST := 0xc34620
const VERMILION := 0xf64930
const CHERRY := 0xbc2334
const LAGOON := 0x0fbfc1
const MARINE := 0x067588
const OCEAN := 0x2269ae
const SKY := 0x2d9fe4
const FROST := 0x82e4f6
const ALMOND := 0xffeed1
const INDIGO := 0x7043c7
const HYACINTH := 0xaa77f7
const LIME := 0xacde42
const GLOW_A := E | 0x40f9e9
const GLOW_B := E | 0xffde51
const GLOW_C := E | 0xc48bff
const GLOW_I := E | 0xefffff
const GLOW_T := E | 0xff612f
const GLOW_D := E | 0x71ddff
var view := Basis.IDENTITY

func pose(yaw: float, tilt: float, roll := 0.0):
	view = Basis(Z,deg_to_rad(roll)) * Basis(X,deg_to_rad(tilt)) * Basis(Y,deg_to_rad(yaw))

func _paint(code: int) -> Sheet:
	opaque.tint = Color.hex(((code & 0xffffff) << 8) | 0xff)
	opaque.finish = Vector2(1.0 if code & M else 0.0, 1.0 if code & E else 0.0)
	return opaque

func _patch(a: Vector3,b: Vector3,c: Vector3,d: Vector3,na: Vector3,nb: Vector3,nc: Vector3,nd: Vector3,col: int):
	var sheet := _paint(col)
	var at := sheet.verts.size()
	sheet.push(a,na)
	sheet.push(b,nb)
	sheet.push(c,nc)
	sheet.push(d,nd)
	if (b-a).cross(c-a).dot(na + nc) > 0.0:
		sheet.indices.append_array(PackedInt32Array([at,at+2,at+1,at,at+3,at+2]))
	else:
		sheet.indices.append_array(PackedInt32Array([at,at+1,at+2,at,at+2,at+3]))

func soft(c: Vector3, size: Vector3, col: int, fillet := 0.09, orientation := I):
	# Сферические сопряжения рёбер, непрерывные нормали во всех углах.
	var half := size * 0.5
	var radius := minf(fillet,half[half.min_axis_index()] * 0.99)
	if radius < 0.0001:
		box(c,size,col,0.0,orientation)
		return
	var core := half - Vector3.ONE*radius
	for i in 3:
		var j := (i+1)%3
		var k := (i+2)%3
		var v := Vector3.ZERO
		for side: float in [-1,1]:
			var pts := PackedVector3Array()
			var ns := PackedVector3Array()
			v[i] = half[i] * side
			for r: float in [-1,-0.421,0.0,0.0,0.421,1]:
				v[j] = (-core[j] if pts.size()<18 else core[j]) + radius*r
				for s: float in [-1,-0.421,0.0,0.0,0.421,1]:
					v[k] = (-core[k] if pts.size()%6<3 else core[k]) + radius*s
					var anchor := v.clamp(-core,core)
					var n := (v-anchor).normalized()
					ns.append(orientation * n)
					pts.append(c + orientation * (anchor+n*radius))
			for r in 5:
				for s in 5:
					var f := r * 6 + s
					_patch(pts[f],pts[f+1],pts[f+7],pts[f+6],ns[f],ns[f+1],ns[f+7],ns[f+6],col)

func orb(c: Vector3, scales: Vector3, col: int, b := I, count := 18):
	var n := maxi(5, count >> 1)
	for i in n:
		var lat := PI * (float(i)/n - 0.5)
		var nxt := lat + PI/n
		for j in count:
			var a := j * TAU/count
			var a2 := a+TAU/count
			var p := Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat))
			var q := Vector3(cos(a2)*cos(lat),sin(lat),sin(a2)*cos(lat))
			var r := Vector3(cos(a2)*cos(nxt),sin(nxt),sin(a2)*cos(nxt))
			var t := Vector3(cos(a)*cos(nxt),sin(nxt),sin(a)*cos(nxt))
			_patch(c+b*(p*scales),c+b*(q*scales),c+b*(r*scales),c+b*(t*scales),
				b*(p/scales).normalized(),b*(q/scales).normalized(),b*(r/scales).normalized(),b*(t/scales).normalized(),col)

func drum(c: Vector3, axis: Vector3, r: float, length: float, col: int, bevel := 0.021, count := 32):
	var a := axis.normalized()
	var u := a.cross(X if absf(a.x)<0.92 else Y).normalized()
	var v := a.cross(u)
	var h := length*0.5
	var k := minf(0.95 * minf(h,r),bevel)
	var height := [-h,-h+k*0.293,-h+k,h-k,h-k*0.293,h]
	var radius := [r-k,r-k*0.293,r,r,r-k*0.293,r-k]
	var rt := [-PI*0.5,-PI*0.25,0.,0.,PI*0.25,PI*0.5]
	for i in count:
		var t := i*TAU/count
		var w := t+TAU/count
		var p := u*cos(t)+v*sin(t)
		var q := u*cos(w)+v*sin(w)
		for j in 5:
			var f: Vector3 = c+a*height[j]
			var g: Vector3 = c+a*height[j+1]
			var delta0: float = sin(rt[j])
			var delta1: float = sin(rt[j+1])
			_patch(f+p*radius[j],f+q*radius[j],g+q*radius[j+1],g+p*radius[j+1],
				p*cos(rt[j])+a*delta0,q*cos(rt[j])+a*delta0,
				q*cos(rt[j+1])+a*delta1,p*cos(rt[j+1])+a*delta1,col)
		for sign_a: float in [-1,1]:
			var f := c + a * h * sign_a
			tri(f,f+p*(r-k),f+q*(r-k),a*sign_a,col)

func hose(path: Array, r: float, col: int, count := 10):
	var prev: PackedVector3Array
	var u := Vector3.ZERO
	var pts := PackedVector3Array(path)
	for i in pts.size():
		var p := pts[i]
		var tangent := (pts[mini(i+1,pts.size()-1)] - pts[maxi(0,i-1)]).normalized()
		if i == 0:
			u = tangent.cross(X if absf(tangent.x) < 0.96 else Y)
		u = u.slide(tangent).normalized()
		var v := tangent.cross(u)
		var curr := PackedVector3Array()
		for j in count:
			var angle := TAU*j/count
			curr.append(u*cos(angle)+v*sin(angle))
		if i:
			var q := pts[i-1]
			for j in count:
				var k := (j+1)%count
				_patch(q+prev[j]*r,q+prev[k]*r,p+curr[k]*r,p+curr[j]*r,
					prev[j],prev[k],curr[k],curr[j],col)
		if i == 0 or i == pts.size()-1:
			for j in count:
				tri(p,p+curr[j]*r,p+curr[(j+1)%count]*r,tangent if i else -tangent,col)
		prev = curr

func arc(c: Vector3, axis: Vector3, radius: float, tube: float, col: int, start := 0.0, stop := TAU, segments := 32):
	var a := axis.normalized()
	var u := (X if absf(a.x)<0.94 else Y).slide(a).normalized()
	var pts: Array = []
	for j in segments+1:
		pts.append(c + u.rotated(a,lerpf(start,stop,float(j)/segments))*radius)
	hose(pts,tube,col)

func bolt(c: Vector3, axis: Vector3, r: float, col := NICKEL):
	var n := axis.normalized()
	cyl(c,n,r*1.17,r*0.29,DARK,12)
	cyl(c+n*r*0.26,n,r,r*0.49,col,6)
	cyl(c+n*r*0.52,n,r*0.41,r*0.05,IRON,6)

func contour(c: Vector3, coords: Array, thick: float, col: int, basis := I):
	var polygon := PackedVector2Array()
	for i in range(0,coords.size(),2):
		polygon.append(Vector2(coords[i],coords[i+1]))
	var faces := Geometry2D.triangulate_polygon(polygon)
	assert(not faces.is_empty())
	var corners := PackedVector3Array()
	for q in polygon:
		corners.append(c+basis*Vector3(q.x,q.y,0))
	for a: float in [-1,1]:
		var move := basis.z * thick * 0.5 * a
		for j in range(0,faces.size(),3):
			tri(corners[faces[j]]+move,corners[faces[j+1]]+move,corners[faces[j+2]]+move,basis.z*a,col)
	var invert := -1.0 if Geometry2D.is_polygon_clockwise(polygon) else 1.0
	for i in corners.size():
		var p := corners[i]
		var q := corners[(i+1)%corners.size()]
		var v := basis.z*0.5*thick
		var n := (q-p).cross(basis.z).normalized()*invert
		_paint(col).quad(p-v,p+v,q+v,q-v,n)

func mark(c: Vector3, key: String, size: float, col: int, basis := I):
	# Значки выдавлены на корпусе. У всех свой силуэт и небольшая высота.
	var b := basis*Basis.from_scale(Vector3(size,size,1))
	if key == "spark":
		contour(c,[0,1.22,0.23,0.27,0.9,0,0.23,-0.21,0,-1.16,-0.22,-0.23,-0.9,0,-0.22,0.26],0.014,col,b)
	elif key == "arrow":
		contour(c,[-1,0.26,0.001,0.26,0.001,0.72,1,0,0.001,-0.72,0.001,-0.26,-1,-0.26],0.022,col,b)
	elif key == "drop":
		contour(c,[0,1.08,-0.43,0.48,-0.65,0.08,-0.67,-0.31,-0.53,-0.62,-0.27,-0.8,0,-0.86,0.31,-0.8,
			0.53,-0.62,0.68,-0.32,0.65,0.08,0.45,0.48],0.021,col,b)
	elif key == "zap":
		contour(c,[0.05,1,-0.59,-0.091,-0.12,-0.091,-0.34,-1.07,0.68,0.19,0.19,0.19,0.63,1],0.024,col,b)
	elif key == "ice":
		for j in 6:
			var a := b*Basis(Z,j*TAU/6)
			var q := c+a.y*0.47
			rod(c,c+a.y*0.92,size*0.097,col,8)
			for k: float in [-1,1]:
				rod(q,q+a*Vector3(k*0.261,0.244,0),size*0.079,col,8)
	elif key == "tick":
		contour(c,[-1,0.19,-0.71,0.46,-0.27,0.006,0.73,0.89,1,0.53,-0.28,-0.65],0.017,col,b)
