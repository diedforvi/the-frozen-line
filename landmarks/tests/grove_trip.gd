extends SceneTree
## Сопоставимые кадры леса рядом с путём и отдельно стоящих деревьев.
const Air=preload("res://world/atmosphere.gd")
const Ridges=preload("res://landmarks/ridges.gd")
const Grove=preload("res://landmarks/grove.gd")
const G=preload("res://world/geometry.gd")
const OUT:="res://landmarks/tests/qa.tmp/terrain/"
var eye:=Camera3D.new()
var weather:=Air.new()
var selected:=PackedStringArray()
var folder:=""
var group:=Node3D.new()
var slope:=Node3D.new()
var show:=Node3D.new()
var errors:=0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _run() -> void:
	selected=OS.get_cmdline_user_args()
	folder="grove" if selected.is_empty() else selected[0].get_file()
	if selected.size():selected.remove_at(0)
	if "preview" in selected:
		selected.remove_at(selected.find("preview"))
		var models:Node3D=load(OUT+"crowns.scn").instantiate()
		for node in models.get_children():Grove._models.append(node.mesh)
		models.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+folder))
	var ignore:=FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if ignore:ignore.close()
	root.add_child(weather)
	weather.settings(1,false)
	weather.update_sky(9.2,0)
	weather.particles.visible=false
	root.add_child(eye)
	root.add_child(group)
	root.add_child(slope)
	root.add_child(show)
	eye.far=496.
	eye.near=.049
	eye.fov=76.
	eye.current=true
	for i in range(-4,5):
		var section:=Node3D.new()
		section.position.z=i*60.
		group.add_child(section)
		Grove.populate(section,i,1,true)
		var land:=Node3D.new()
		land.position.z=section.position.z
		slope.add_child(land)
		Ridges.slopes(land,1,true)
	var floor_mesh:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(144.,1.,560.)
	floor_mesh.mesh=box
	floor_mesh.position=Vector3.DOWN*.5
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("dfedf8")
	box.material=mat
	root.add_child(floor_mesh)
	group.visible=false
	Grove._prepare()
	for k in 7:
		var inst:=G.instance(show,Grove._models[k],Vector3(0.,0.,(k-3.)*5.4))
		inst.rotation.y=1.48*k
	weather.follow(Vector3(0.,1.62,0.),.079,9.2,0,false)
	await _pose("species",Vector3(-19.,2.05,0.),Vector3(0.,5.42,0.))
	await _pose("single",Vector3(-6.081,1.617,-14.26),Vector3(.0,3.126,-14.26))
	await _pose("branch",Vector3(-2.093,1.617,-10.85),Vector3(-.599,1.743,-10.76))
	await _pose("pine",Vector3(-6.818,1.617,5.278),Vector3(-.059,5.156,5.214))
	await _pose("birch",Vector3(-5.178,1.617,11.346),Vector3(0.,4.768,11.476))
	group.visible=true
	show.visible=false
	var rootpt:=Vector3(4.18,1.617,7.15)
	await _pose("start",rootpt,rootpt+Vector3(-.861,.096,-.499))
	await _pose("track",Vector3(6.83,1.617,4.12),Vector3(36.,5.859,-16.46))
	await _pose("side",Vector3(5.69,1.617,4.12),Vector3(29.,5.338,6.51))
	await _pose("left",Vector3(-6.13,1.617,-11.621),Vector3(-29.,6.38,-17.166))
	await _pose("sunset",Vector3(6.83,1.617,4.12),Vector3(36.,5.859,-16.46),17.623)
	await _pose("night",Vector3(6.83,1.617,4.12),Vector3(36.,5.859,-16.46),22.54)
	await _pose("inside",Vector3(20.24,1.617,-16.149),Vector3(25.711,3.197,-18.68))
	await _pose("movie",Vector3(7.6,2.117,-18.763),Vector3(-1.1,3.632,-3.077),16.146)
	weather.free()
	eye.free()
	slope.free()
	group.free()
	show.free()
	floor_mesh.free()
	await process_frame
	await process_frame
	quit(1 if errors else 0)

func _pose(key:String,p:Vector3,q:Vector3,hour:float=9.2) -> void:
	if selected.size() and key not in selected:return
	eye.position=p
	eye.look_at(q)
	weather.follow(p,.38,hour,0,false)
	for i in 6:
		weather.follow(p,.03,hour,0,false)
		await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(OUT+folder+"/"+key+".png")!=OK:errors+=1
	print(key," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," вызовов   ",
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," треугольников")
