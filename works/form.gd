extends "res://hands/forge.gd"
## Детали депо. Лицевая сторона оборудования смотрит вдоль −Z.
const GRAPHITE := Color("#172e3e")
const GASKET := Color("#091c27")
const COVER := Color("#284656")
const ENAMEL := Color("#ff6725")
const BURNT := Color("#c43c1d")
const LEMON := Color("#ffd15a")
const CREAM := Color("#ffeac4")
const SEAGREEN := Color("#138486")
const PETROL := Color("#0c515c")
const CYAN := Color("#52e3e8")
const ALLOY := Color("#b7cbd0")
const ZINC := Color("#6a8993")
const COPPER := Color("#c67038")
const BRASS := Color("#efa343")
const STOP := Color("#dd372b")
const SNOW := Color("#eff8ff")
const FRONT := Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD)
const RIGHT := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const LEFT := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const CEILING := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const FRONT_AXIS := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)

func mark(start: int, code: int) -> void:
	for i in range(start,_d.size()):
		_d[i] = Vector2(code,_d[i].y)

func block(p: Vector3, extent: Vector3, color: Color, radius := 0.016, orient := Basis.IDENTITY, metal := 0.24, rough := 0.49) -> void:
	paint(color,rough,metal,4)
	box(p,extent,radius,orient,2)

func pipe(a: Vector3, b: Vector3, r: float, color: Color, bevel := 0.002, metal := 0.64, sides := 12) -> void:
	paint(color,0.42,metal,4)
	rod(a,b,r,-1,bevel,sides)

func screw(pos: Vector3, normal := Vector3.FORWARD, r := 0.017) -> void:
	pipe(pos-normal*0.004,pos+normal*r*0.24,r*1.36,GRAPHITE,0,0.68,10)
	pipe(pos,pos+normal*r*0.75,r,ALLOY,0.0017,0.77,6)

func stud_ring(center: Vector3, frame: Basis, r: float, amount: int, size := 0.013) -> void:
	for i in amount:
		var t := TAU*i/amount
		screw(center+frame*Vector3(cos(t)*r,sin(t)*r,0),frame.z,size)

func words(text: String, center: Vector3, width: float, color := CREAM, frame := FRONT, glow := 0.19) -> void:
	var type := TextMesh.new()
	type.font_size = 64
	type.pixel_size = 0.01
	type.curve_step = 1.8
	type.depth = 0.007
	type.text = text
	var arrays := type.surface_get_arrays(0)
	if arrays.is_empty():
		return
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var origin := type.get_aabb().get_center()
	var ratio := width/maxf(type.get_aabb().size.x,0.001)
	paint(color,0.49,0.02,0,glow)
	var start := _v.size()
	for i in positions.size():
		var p := positions[i]-origin
		_vertex(center+frame*Vector3(p.x*ratio,p.y*ratio,p.z*minf(1.0,ratio)),frame*normals[i])
	if indices.is_empty():
		for j in range(0,positions.size(),3):
			_face(start+j,start+j+1,start+j+2)
	else:
		for j in range(0,indices.size(),3):
			_face(start+indices[j],start+indices[j+1],start+indices[j+2])

func frame_box(p: Vector3, extent: Vector3, hue: Color, border := 0.034, frame := FRONT, stripe := ALLOY) -> void:
	block(p,extent,stripe,border*0.82,frame)
	block(p+frame.z*extent.z*0.49,Vector3(extent.x-2*border,extent.y-2*border,border*0.56),hue,border*0.51,frame)

func hazard(center: Vector3, size: Vector2, frame := FRONT, bevel := 0.014, count := 9, hue := LEMON) -> void:
	var spacing := size.x/count
	block(center,Vector3(size.x,size.y,bevel),GRAPHITE,bevel*0.32,frame)
	paint(hue,0.61,0.13)
	var half := spacing*0.236
	var h := size.y*0.46
	var shear := minf(0.19*spacing,h*0.53)
	var outline := PackedVector2Array([Vector2(-half-shear,h),Vector2(half-shear,h),
		Vector2(half+shear,-h),Vector2(-half+shear,-h)])
	for j in count:
		var x := spacing*(j-(count-1)*0.5)
		plate(center+frame.x*x+frame.z*bevel*0.58,outline,bevel*0.27,0.0,frame)

func vent(center: Vector3, extent: Vector2, frame := FRONT, slots := 6, metal := ZINC) -> void:
	block(center,Vector3(extent.x,extent.y,0.031),GASKET,0.014,frame)
	var pitch := (extent.y-0.032)/slots
	for j in slots:
		var p := center+frame.y*pitch*(j-(slots-1)*0.5)+frame.z*0.020
		block(p,Vector3(extent.x-0.026,pitch*0.54,0.018),metal,0.003,frame*Basis(Vector3.RIGHT,-0.4),0.49)

func lamp(center: Vector3, frame := FRONT, r := 0.040, tint := LEMON, tag := 0, glow := 1.65) -> void:
	pipe(center-frame.z*0.012,center+frame.z*r*0.19,r*1.28,GRAPHITE,0.004,0.45,14)
	paint(tint,0.27,0.13,tag,glow)
	rod(center+frame.z*r*0.18,center+frame.z*r*0.53,r,r*0.94,0.006,16)

func wheel(center: Vector3, frame := FRONT, r := 0.109, hue := STOP) -> void:
	paint(hue,0.38,0.38,4)
	torus(center,frame.z,r,r*0.14,24,7)
	for i in 3:
		var a := TAU*i/3
		rod(center,center+frame*Vector3(cos(a)*r,sin(a)*r,0.0),r*0.108,-1,0,8)
	screw(center+frame.z*r*0.12,frame.z,r*0.19)

func dial(center: Vector3, frame: Basis, r: float, needle: float) -> void:
	pipe(center-frame.z*0.08,center,r,GRAPHITE,0.008,0.45,24)
	paint(ALLOY,0.33,0.76)
	torus(center,frame.z,r*0.92,r*0.082,28,8)
	paint(CREAM,0.51,0.09,0,0.21)
	rod(center,center+frame.z*0.006,r*0.844,-1,0.001,26)
	for i in 13:
		var a := (i/12.0-0.5)*4.57
		var axis := frame.x*sin(a)+frame.y*cos(a)
		var p := center+frame.z*0.008
		paint(STOP if i>9 else GRAPHITE,0.51)
		rod(p+axis*r*(0.50 if i%2==0 else 0.64),p+axis*r*0.754,r*0.028,-1,0,6)
	paint(STOP,0.47,0.15)
	rod(center+frame.z*0.013,center+frame.z*0.013+(frame.x*sin(needle)+frame.y*cos(needle))*r*0.71,r*0.063,r*0.024,0,7)
	pipe(center+frame.z*0.010,center+frame.z*0.020,r*0.113,GRAPHITE,0.0018,0.5,12)

func snowflake(center: Vector3, r: float, frame := FRONT, tint := CREAM) -> void:
	paint(tint,0.59,0.05,0,0.17)
	for i in 6:
		var a := TAU*i/6.0
		var axis := frame.x*sin(a)+frame.y*cos(a)
		var cross := frame.z.cross(axis)
		rod(center,center+axis*r,r*0.068,-1,0,7)
		for side in [-1,1]:
			rod(center+axis*r*0.51,center+axis*r*0.815+cross*side*r*0.27,r*0.062,-1,0,6)

func drop(center: Vector3, r: float, frame := FRONT, hue := CYAN) -> void:
	paint(hue,0.28,0.21,0,0.57)
	var pts := PackedVector2Array([Vector2(0,1.08)*r,Vector2(-0.49,0.31)*r])
	for j in 17:
		var a := PI+PI*j/16.0
		pts.append(Vector2(0.61*cos(a),0.65*sin(a)-0.25)*r)
	pts.append(Vector2(0.49,0.31)*r)
	plate(center,pts,0.012,0.0035,frame)
	paint(SNOW,0.30,0.11,0,0.5)
	path([center+frame*Vector3(-r*0.36,-r*0.19,0.007),center+frame*Vector3(-r*0.33,-r*0.39,0.007),
		center+frame*Vector3(-r*0.17,-r*0.59,0.007)],[0.002,r*0.063,0.002],7,frame.z,1.0,3)

func sleeve_connector(center: Vector3, axis: Vector3, r: float, finish := BRASS) -> void:
	pipe(center-axis*r*0.48,center+axis*r*0.48,r*1.29,finish,0.003,0.68,10)
	pipe(center-axis*r*0.16,center+axis*r*0.16,r*1.31,GRAPHITE,0.001,0.58,14)

func loop(center: Vector3, half_x: float, half_z: float, slope := 0.0, sides := 40, curve := 0.32) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in sides:
		var a := TAU*i/sides
		var dx := half_x*_exp(cos(a),curve)
		var dz := half_z*_exp(sin(a),curve)
		pts.append(center+Vector3(dx,dz*slope,dz))
	return pts

func packed_ice(lower: Vector3, extent: Vector3, seed_id: int) -> void:
	# Фасеточные обломки. Верхняя отметка меняется по наполнению ёмкости.
	var random := RandomNumberGenerator.new()
	random.seed = seed_id
	var start := _v.size()
	var top := lower+Vector3.UP*extent.y
	block(lower+Vector3.UP*extent.y*0.5,extent,Color("#74b5cb"),0.035,Basis.IDENTITY,0.13,0.24)
	for i in 5:
		for j in 4:
			var p := top+Vector3((i-2+random.randf_range(-0.23,0.23))*extent.x*0.183,
				random.randf_range(-0.044,0.043),(j-1.5+random.randf_range(-0.19,0.19))*extent.z*0.204)
			var r := minf(extent.x,extent.z)*random.randf_range(0.086,0.161)
			var rot := Basis.from_euler(Vector3(random.randf_range(-0.77,0.77),random.randf_range(-PI,PI),random.randf_range(-0.6,0.6)))
			var hue := Color("#71cada").lerp(Color("#d4f8ff"),random.randf_range(0,1.0))
			paint(hue,0.18,0.11)
			var dims := Vector3(r*1.58,r,r*1.8)
			box(p,dims,r*0.16,rot,1)
	mark(start,28)
