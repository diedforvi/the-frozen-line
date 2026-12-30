extends SceneTree
## Повторяемая подготовка текстуры хвои и исходных мешей.
const MARKS=preload("res://landmarks/tests/needle_tiles.gd")
const Crown=preload("res://landmarks/tests/crown.gd")
const LIGHT=preload("res://landmarks/grove.gdshader")
const QA:="res://landmarks/tests/qa.tmp/terrain/"
const OUT:="res://landmarks/"

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	var folder:=QA if args.has("preview") else OUT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(QA))
	var ignore:=FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if ignore:ignore.close()
	var path:=folder+"needles.res"
	if not args.has("meshes"):
		var t:=Time.get_ticks_msec()
		var img:Image=MARKS.new().make()
		if args.has("preview"):
			img.save_png(QA+"atlas.png")
			var specimen:=img.get_region(Rect2i(0,384,768,384))
			specimen.save_png(QA+"boughs.png")
		img.generate_mipmaps()
		var tex:=ImageTexture.create_from_image(img)
		if ResourceSaver.save(tex,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error(path)
			quit(1)
			return
		print("Атлас  ",Time.get_ticks_msec()-t," мс")
	if args.has("atlas"):
		quit(0)
		return
	var model:=Node3D.new()
	model.name="Питомник"
	var mat:=ShaderMaterial.new()
	mat.shader=LIGHT
	mat.set_shader_parameter("bough",load(path))
	for i in 8:
		var mesh=Crown.new().grow(i,mat)
		var node:=MeshInstance3D.new()
		node.mesh=mesh
		node.name="Образец%d"%i
		model.add_child(node)
		node.owner=model
	var scene:=PackedScene.new()
	var result:=scene.pack(model)
	if result==OK:result=ResourceSaver.save(scene,folder+"crowns.scn",ResourceSaver.FLAG_COMPRESS)
	model.free()
	quit(0 if result==OK else 1)
