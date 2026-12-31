extends StaticBody3D
## Крупинки, которым не хватило места в рюкзаке, и старые сохранения.
## Форма на слое взаимодействий нужна только для прицела. Движение
## персонажа и механизма проверяется по общей сетке твёрдого льда.
const Field = preload("res://ice/field.gd")
const Shards = preload("res://ice/shards.gd")
const GLINT = preload("res://ice/loose.gdshader")
const PICK_RADIUS := .056

static var _shape: SphereShape3D
static var _shine: ShaderMaterial
var cells: Dictionary[int, Vector3i]

func setup(field: Field, index: int, tint: Color) -> void:
	if _shape==null:
		_shape = SphereShape3D.new()
		_shape.radius = PICK_RADIUS
		_shine = ShaderMaterial.new()
		_shine.shader = GLINT
	cells = field.loose.duplicate()
	collision_layer = 8
	collision_mask = 0
	set_meta("ice_id",index)
	set_meta("loose_ice",true)
	var view := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = Shards.chip_mesh()
	batch.instance_count = cells.size()
	var k := 0
	for id: int in cells:
		var p := field.origin+Vector3(cells[id])*Field.STEP
		p.y = maxf(.036,p.y)
		var orientation := Basis.from_euler(Vector3(.19, (id%41)*.153,-.27))
		var scale_xyz := Vector3(.105,.102,.092)
		batch.set_instance_transform(k,Transform3D(orientation.scaled_local(scale_xyz),p))
		batch.set_instance_color(k,tint.srgb_to_linear())
		var pick := create_shape_owner(self)
		shape_owner_set_transform(pick,Transform3D(Basis.IDENTITY,p))
		shape_owner_add_shape(pick,_shape)
		k += 1
	view.multimesh = batch
	view.material_override = _shine
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
