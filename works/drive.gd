extends Node3D
## Воздушный ход и короткий рабочий импульс. Логика выдаёт мировую позицию
## выемки. Визуальный привод не создаёт ледяных ресурсов и не трогает коллизии.

const Robots = preload("res://works/robots.gd")
const Jet = preload("res://works/jet.gdshader")
const Form = preload("res://works/form.gd")

static var _models := {}
var _id := 3
var _hull: MeshInstance3D
var _jets: MeshInstance3D
var _tips: Array[MeshInstance3D] = []
var _jet_material := ShaderMaterial.new()
var _goal := Vector3.ZERO
var _age := 10.0
var _lift := -1.0

func setup(id: int, hull: MeshInstance3D) -> void:
	_id = id
	_hull = hull
	if not _models.has(_id):
		_models[_id] = [_exhaust(_id),_tip_mesh(_id)]
	_jet_material.shader = Jet
	_jets = _part(_models[_id][0],_jet_material)
	for i in (1 if id==3 else 2):
		_tips.append(_part(_models[_id][1],hull.material_override))

func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	add_child(part)
	part.mesh = mesh
	part.material_override = material
	part.visibility_range_end = 42.0
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visible = false
	return part

func aim_at(world_target: Vector3) -> void:
	if _age<0.13 and _goal.distance_squared_to(world_target)<0.001:
		return
	_goal = world_target
	_age = 0.0

func tick(delta: float, elapsed: float) -> void:
	if not is_inside_tree():
		return
	var air := smoothstep(0.08,0.44,global_position.y)
	if _lift!=air:
		_lift = air
		_jets.visible = air>0.001
		_jet_material.set_shader_parameter("lift",air)
		_hull.material_override.set_shader_parameter("lift",air)
	if _jets.visible:
		_jet_material.set_shader_parameter("time_s",elapsed)
	if _age>0.68:
		return
	_age += delta
	var t := minf(0.68,_age)
	var target := to_local(_goal)
	var origin := Vector3.UP*0.478
	var v := target-origin
	var yaw := atan2(-v.x,-v.z)
	var pitch := atan2(v.y,maxf(0.0001,Vector2(v.x,v.z).length()))
	var blend := smoothstep(0.0,0.098,t)*(1.0-smoothstep(0.391,0.677,t))
	var r := Basis(Vector3.UP,yaw*blend)*Basis(Vector3.RIGHT,clampf(pitch,-0.87,0.35)*air*blend)
	_hull.transform = Transform3D(r,origin-r*origin)
	_jets.transform = _hull.transform
	for i in _tips.size():
		var tip := _tips[i]
		var point := Vector3(0,0.478,-0.681) if _id==3 else Vector3(-0.109 if i==0 else 0.109,0.254,-0.700)
		var a := _hull.transform*point
		var axis := target-a
		var d := axis.length()
		tip.visible = t>0.063 and t<0.391 and d>0.08 and d<8.5
		if not tip.visible:
			continue
		var length := smoothstep(0.063,0.128,t)*(1.0-smoothstep(0.261,0.391,t))
		var y := axis/d
		var z := (Vector3.RIGHT if absf(y.x)<0.97 else Vector3.UP).cross(y).normalized()
		var b := Basis(y.cross(z),y,z)*Basis(Vector3.UP,elapsed*18.0)
		var scale_x := 1.0 if _id==3 else length
		tip.transform = Transform3D(b.scaled_local(Vector3(scale_x,maxf(0.0001,d*length),scale_x)),a)

static func _exhaust(id: int) -> ArrayMesh:
	var g := Form.new()
	for x in [-1,1]:
		for z in [-1,1]:
			var p := Robots.nozzle(id,x,z)
			var start := g._v.size()
			g.loft(p,[[-0.317,0.008,0.008],[-0.235,0.033,0.033],[-0.099,0.027,0.027],
				[-0.065,0.041,0.041],[-0.023,0.038,0.038],[0.001,0.049,0.049]],10,1.0,Basis.IDENTITY,false)
			for i in range(start,g._v.size()):
				g._c[i] = Color(clampf((p.y-g._v[i].y)/0.317,0,1),0,0,1)
	return g.mesh()

static func _tip_mesh(id: int) -> ArrayMesh:
	var g := Form.new()
	if id==3:
		g.paint(Form.ZINC,0.36,0.71,4)
		g.rod(Vector3.ZERO,Vector3.UP*0.962,0.039,0.033,0.0,12)
		var turns := []
		for i in 82:
			var u := i/81.0
			var a := u*TAU*3.1
			turns.append(Vector3(0.053*cos(a),0.94*u,0.053*sin(a)))
		g.paint(Form.BRASS,0.36,0.65)
		g.path(turns,0.017,7,Vector3.UP)
		g.paint(Form.ALLOY,0.32,0.70,0,0.24)
		g.rod(Vector3.UP*0.91,Vector3.UP,0.057,0.003,0.002,10)
	else:
		g.paint(Form.CYAN,0.33,0.07,0,1.82)
		g.rod(Vector3.ZERO,Vector3.UP,0.014,0.005,0,7)
		for j in 4:
			var p := Vector3.UP*(0.095+0.227*j)
			g.paint(Form.CREAM,0.30,0.03,0,1.05)
			g.torus(p,Vector3.UP,0.024,0.003,12,5)
	return g.mesh()
