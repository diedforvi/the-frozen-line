extends RefCounted
## Местный фасад обращён к −X. Каждая модель объединяет все детали
## одного материала в одну поверхность, в том числе светящиеся стёкла.

const G = preload("res://world/geometry.gd")
const SNOW := Color("edf7ff")
const SHADE := Color("c2d9ed")
const CERAMIC := Color("ffe6bb")
const BEAM := Color("5e3d33")
const PINE := Color("98603c")
const CEDAR := Color("bb8050")
const IRON := Color("233c4b")
const STEEL := Color("486273")
const EDGE := Color("94afb8")
const CORAL := Color("ca4128")
const RED := Color("913727")
const RUST := Color("985239")
const SEA := Color("116175")
const TEAL := Color("308387")
const JADE := Color("153e40")
const GOLD := Color("e6ad4a")
const GLOW := Color("ffce70")
const GLACIER := Color("64aebe")
const LENS := Color("a5eaff")

var g := G.new()
var lit := G.new()
var gloss := G.new()
static var _polish: StandardMaterial3D

func finish() -> ArrayMesh:
	var mesh := g.finish()
	if not lit.verts.is_empty():
		_join(mesh, lit.finish(G.material(true)))
	if not gloss.verts.is_empty():
		if _polish == null:
			_polish = G.material().duplicate()
			_polish.roughness = 0.26
			_polish.metallic_specular = 0.62
		_join(mesh, gloss.finish(_polish))
	return mesh

func _join(base: ArrayMesh, extra: ArrayMesh) -> void:
	var index := base.get_surface_count()
	base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, extra.surface_get_arrays(0))
	base.surface_set_material(index, extra.surface_get_material(0))

func wheel(p: Vector3, along_x: bool, radius: float, color: Color, spokes: int = 6) -> void:
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	var right := axis.cross(Vector3.UP)
	var lip := axis * radius * 0.122
	var inside := radius * 0.79
	var slices := spokes * 2
	var last := Vector3.UP
	for i in range(1, slices+1):
		var angle := TAU * float(i) / slices
		var point := right * sin(angle) + Vector3.UP * cos(angle)
		g.quad(p + last*radius - lip, p + point*radius - lip, p + point*radius + lip, p + last*radius + lip, color)
		g.quad(p + last*inside + lip, p + point*inside + lip, p + point*inside - lip, p + last*inside - lip, color.darkened(.13))
		g.quad(p + last*radius + lip, p + point*radius + lip, p + point*inside + lip, p + last*inside + lip, color.lightened(.09))
		g.quad(p + last*inside - lip, p + point*inside - lip, p + point*radius - lip, p + last*radius - lip, color)
		if i % 2 == 0:
			g.rod(p, p + point*inside, radius*.105, STEEL)
		last = point
	g.tube(p-lip*1.6, p+lip*1.6, radius*.21, radius*.21, color, 8)
	g.tube(p-lip*1.78, p+lip*1.78, radius*.11, radius*.11, GOLD, 6)

func crate(p: Vector3, size: Vector3, tint: Color, snow: bool = true) -> void:
	var half := size * .5
	g.box(p, size, tint)
	for side: int in [-1,1]:
		var row := p + Vector3.UP * side * (half.y - .047)
		g.box(row, Vector3(size.x+.054,.09,size.z+.054), tint.lightened(.14))
		var strap := p + Vector3.BACK * (side * .33 * size.z)
		g.box(strap, Vector3(size.x+.07, size.y+.018, .046), IRON)
		g.box(strap + Vector3(-half.x-.041, .16*size.y, 0),Vector3(.013,.083,.086), GOLD)
	var label := p + Vector3.LEFT * (half.x+.007)
	g.box(label, Vector3(.02, .188, .254), CERAMIC)
	for s: int in [-1,1]:
		g.rod(label+Vector3(-.013,-.012,0),label+Vector3(-.013,.071,.11*s),.016,RED)
	if snow:
		g.ellipsoid(p + Vector3(.055, half.y+.012, .012),Vector3(.56*size.x,.077,.52*size.z),SNOW,8,4)

func pitched_roof(center: Vector3, half_x: float, half_z: float, rise: float, paint: Color) -> void:
	var slope := atan2(rise, half_x)
	var width := Vector2(half_x, rise).length()
	for side: int in [-1,1]:
		var z := side * (half_z-.21)
		var a := center + Vector3(-half_x + .13,0,z)
		var b := center + Vector3(half_x - .13,0,z)
		var c := center + Vector3(0,rise,z)
		if side > 0:
			g.tri(a,b,c,BEAM)
		else:
			g.tri(b,a,c,BEAM)
		var tilt := Basis(Vector3.BACK,-side * slope)
		var middle := center + Vector3(side*half_x*.5, rise*.5, 0.)
		g.box(middle, Vector3(width+.11,.18,2.*half_z), paint, tilt)
		g.box(middle + Vector3.UP*.14, Vector3(width+.15,.20,2.*half_z+.085), SNOW, tilt)
		g.box(center + Vector3(side*half_x,-.035,0),Vector3(.16,.18,2.*half_z+.04),BEAM)
	g.box(center + Vector3.UP * (rise+.13),Vector3(.25,.15,2.*half_z+.12),SNOW)

func cabin_window(p: Vector3, width: float, height: float, frame: Color) -> void:
	g.box(p, Vector3(.09,height+.19,width+.19), frame)
	lit.box(p + Vector3.LEFT*.051, Vector3(.025,height,width), GLOW)
	g.box(p + Vector3.LEFT*.078, Vector3(.052,height,.071), BEAM)
	g.box(p + Vector3(-.078,.17*height,0), Vector3(.052,.071,width), BEAM)
	g.box(p + Vector3(0,-height*.5-.09,0),Vector3(.29,.094,width+.29), SNOW)

func sparkle(p: Vector3, diameter: float, along_x: bool = true) -> void:
	var side := Vector3.BACK if along_x else Vector3.RIGHT
	var forward := Vector3.LEFT if along_x else Vector3.BACK
	var offset := forward * .014
	g.tube(p-offset, p+offset, diameter*.51, diameter*.51, SEA, 16)
	for j: int in range(8):
		var angle := TAU * j / 8.0
		var radial := Vector3.UP*cos(angle) + side*sin(angle)
		var ortho := side*cos(angle) - Vector3.UP*sin(angle)
		var center := p + offset*1.5
		var point := center + radial * (diameter * (.42 if j%2==0 else .30))
		var width := ortho * (diameter * .084)
		g.tri(center-width, center+width, point, CERAMIC)
	g.tube(p+offset*1.55, p+offset*1.85, diameter*.063, diameter*.063,GOLD,8)

func ballast(p: Vector3, size: Vector3, color: Color = STEEL) -> void:
	g.ellipsoid(p, size, color, 7, 4)
	g.ellipsoid(p + Vector3(-size.x*.07, size.y*.45, size.z*.08),
		Vector3(size.x*.94,size.y*.67,size.z*.87), SNOW, 7, 4)

func porch_light(p: Vector3) -> void:
	g.box(p+Vector3(.171,.158,0), Vector3(.431,.093,.083), IRON)
	g.drum(p,.138,.246,STEEL,8)
	lit.drum(p,.141,.174,GLOW,8)
	g.drum(p+Vector3.UP*.143,.195,.112,IRON,8,.117)
	g.drum(p+Vector3.UP*.193,.166,.064,SNOW,8,.091)
