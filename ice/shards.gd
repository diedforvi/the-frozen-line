extends MultiMeshInstance3D
## Удар создаёт одну группу твёрдых осколков и короткую взвесь ледяной
## пыли. У расхода сырья и длительности визуального эффекта разные счётчики.

const SHARD = preload("res://ice/shard.gdshader")
const POWDER = preload("res://ice/powder.gdshader")
const RIME = preload("res://ice/rime.res")
const PRESSURE = preload("res://ice/pressure.res")
const LIFETIME := 1.49
const MIST_LIFE := .508
const SPIRAL := 2.39996323
const RIM := [
	Vector3(-.562,-.114,.027),Vector3(-.231,.388,-.031),
	Vector3(.142,.541,.067),Vector3(.497,.106,-.054),
	Vector3(.311,-.374,.107),Vector3(-.139,-.461,.024)
]

var positions := PackedVector3Array()
var speeds := PackedVector3Array()
var spins := PackedVector3Array()
var rotations := PackedVector3Array()
var sizes := PackedVector3Array()
var colors := PackedColorArray()
var lives := PackedFloat32Array()
var elapsed := 0.
var powder: MultiMeshInstance3D
var _cast := PhysicsRayQueryParameters3D.new()
static var _chip: ArrayMesh
static var _mist: QuadMesh

static func chip_mesh() -> ArrayMesh:
	if _chip==null:
		_chip = _make_chip()
	return _chip

func launch(normal: Vector3,amount: float,tint: Color) -> void:
	if normal.is_zero_approx():
		normal = Vector3.UP
	var tangent := normal.cross(Vector3.UP if absf(normal.y)<.98 else Vector3.RIGHT).normalized()
	var vertical := tangent.cross(normal)
	var phase := randf()*TAU
	var force := clampf(1.69+log(1.+amount)*.408,1.72,4.27)
	var width := clampf(.051+.026*sqrt(amount),.064,.249)
	var large := clampi(2+int(sqrt(amount)*.74),2,8)
	var count := clampi(14+int(sqrt(amount)*1.83),14,33)
	var bright := tint.srgb_to_linear()
	_cast.collision_mask = 3
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = chip_mesh()
	multimesh.instance_count = count
	for i in count:
		var angle := phase+SPIRAL*i+randf_range(-.198,.198)
		var spray := tangent*cos(angle)+vertical*sin(angle)
		var grade := 0 if i<large else (1 if i<count*2/3 else 2)
		var scale_factor := .79+.117*force
		var length := scale_factor*randf_range(.064,.112)
		if grade==1:
			length *= randf_range(.391,.778)
		elif grade==2:
			length *= randf_range(.149,.361)
		var size := Vector3(length*randf_range(.41,1.04),length,length*randf_range(.183,.674))
		var velocity := normal*randf_range(.36,.837)+spray*randf_range(.55,1.18)+Vector3.UP*.371
		var spin := Vector3(randfn(.0,1.),randfn(.0,1.),randfn(.0,1.)).normalized()
		positions.append(normal*(size.z*.42+.025)+spray*randf_range(.14,1.05)*width)
		speeds.append(velocity*force*(.784+.156*grade))
		spins.append(spin*randf_range(4.09,16.79))
		rotations.append(Vector3(randf()*TAU,randf()*TAU,randf()*TAU))
		sizes.append(size)
		colors.append(bright.lerp(Color.WHITE,randf_range(.126,.68)))
		lives.append(randf_range(1.038,LIFETIME)-.124*grade)
		multimesh.set_instance_custom_data(i,Color(randf(),randf(),randf(),1.))
		_render(i)
	_spray(normal,tangent,vertical,phase,force,width)

## Несколько мелких частиц уже созданной группы осыпаются с оторвавшейся
## кромки, которая может находиться в стороне от центра попадания.
func shed(offset: Vector3, group: int) -> void:
	for j in 3:
		var i := positions.size()-1-group*3-j
		positions[i] = offset+positions[i]*.125
		speeds[i] *= .14
		speeds[i].y = .07+.085*j
		spins[i] *= .55
		_render(i)

func _spray(normal: Vector3,tangent: Vector3,vertical: Vector3,phase: float,force: float,width: float) -> void:
	if _mist==null:
		_mist = QuadMesh.new()
		_mist.size = Vector2.ONE
		var material := ShaderMaterial.new()
		material.shader = POWDER
		material.render_priority = 3
		material.set_shader_parameter("rime",RIME)
		_mist.material = material
	powder = MultiMeshInstance3D.new()
	powder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mist := MultiMesh.new()
	mist.transform_format = MultiMesh.TRANSFORM_3D
	mist.use_custom_data = true
	mist.mesh = _mist
	mist.instance_count = 8
	for i in mist.instance_count:
		var a := phase+SPIRAL*i
		var d := tangent*cos(a)+vertical*sin(a)
		var velocity := (d*randf_range(.25,.55)+normal*.31+Vector3.UP*.18)*force
		var size := randf_range(.174,.333)+width*.77
		var p := normal*.021+d*width*randf_range(.063,.93)
		mist.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*size),p))
		mist.set_instance_custom_data(i,Color(velocity.x,velocity.y,velocity.z,randf_range(.23,MIST_LIFE)))
	powder.multimesh = mist
	powder.custom_aabb = AABB(-Vector3.ONE*2.15,Vector3.ONE*4.3)
	add_child(powder)

func _physics_process(delta: float) -> void:
	elapsed += delta
	if elapsed>=LIFETIME:
		queue_free()
		return
	if powder!=null:
		if elapsed>=MIST_LIFE:
			powder.queue_free()
			powder = null
		else:
			powder.set_instance_shader_parameter("age",elapsed)
	var space := get_world_3d().direct_space_state
	var base := global_position
	for i in positions.size():
		if elapsed>=lives[i]+delta:
			continue
		var v := speeds[i]
		var p := positions[i]
		if not v.is_zero_approx():
			rotations[i] += spins[i]*delta
			v.y -= 9.81*delta
			_cast.from = base+p
			_cast.to = _cast.from+v*delta
			var contact := space.intersect_ray(_cast)
			if not contact.is_empty():
				var n: Vector3 = contact.normal
				var offset := sizes[i].y*.217
				p = contact.position-base+n*offset
				var normal_speed := v.dot(n)
				v = v.slide(n)*.612-n*normal_speed*.341
				spins[i] *= .58
				if n.y>.51 and v.length_squared()<.37:
					v = Vector3.ZERO
			else:
				p += v*delta
			speeds[i] = v
			positions[i] = p
		_render(i)

func _render(i: int) -> void:
	var fade := smoothstep(.0,.39,lives[i]-elapsed)
	# Масштаб применяется в системе координат пластины. Вращение сохраняет
	# пропорции, после отскока меняется скорость без скачка угла.
	var basis := Basis.from_euler(rotations[i]).scaled_local(sizes[i]*(.72+.28*fade))
	multimesh.set_instance_transform(i,Transform3D(basis,positions[i]))
	var tint := colors[i]
	tint.a = fade
	multimesh.set_instance_color(i,tint)

static func _make_chip() -> ArrayMesh:
	# Две плоскости спайности сходятся по неровному ребру. У наружной
	# кромки отражение белее, в середине остаётся цвет сорта.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var peak := Vector3(.039,.098,.44)
	var base := Vector3(-.11,-.126,-.431)
	for i in RIM.size():
		var a: Vector3 = RIM[i]
		var b: Vector3 = RIM[(i+1)%RIM.size()]
		var aa := a*Vector3(.813,.912,1.)+Vector3(.045,.018,-.217)
		var bb := b*Vector3(.813,.912,1.)+Vector3(.045,.018,-.217)
		_face(tool,peak,a,b,Vector3(.0,1.,1.),.14+.68*(i%3)*.5)
		_face(tool,base,bb,aa,Vector3(.0,1.,1.),.79-.19*(i%4))
		_face(tool,b,a,aa,Vector3(.921,.45,.693),.2+.63*(i%2))
		_face(tool,bb,b,aa,Vector3(.968,.781,.713),.721-.43*(i%2))
	var material := ShaderMaterial.new()
	material.shader = SHARD
	material.set_shader_parameter("rime",RIME)
	material.set_shader_parameter("pressure",PRESSURE)
	material.render_priority = 2
	tool.set_material(material)
	return tool.commit()

static func _face(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,rim: Vector3,light: float) -> void:
	tool.set_normal((c-a).cross(b-a).normalized())
	tool.set_uv(Vector2(rim.x,light))
	tool.add_vertex(a)
	tool.set_uv(Vector2(rim.y,light))
	tool.add_vertex(b)
	tool.set_uv(Vector2(rim.z,light))
	tool.add_vertex(c)
