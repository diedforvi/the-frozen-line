extends "res://ice/tests/entry_replay.gd"
## После entry_replay.gd -- cache открываем отдельные контрольные снимки
## через штатную загрузку и измеряем видимость реального места касания.
const Field = preload("res://ice/field.gd")
const CASES := {"первые":"01-start","32":"02-ramp","aim":"03-aim","34":"04-open","35":"05-right",
	"36":"06-left","40":"07-top","42":"08-center","44":"09-side","50":"10-close","51":"11-free",
	"снег3":"13-ledge","11":"14-ledge","21":"15-wheel","25":"16-wheel"}
var folder: String

func _run() -> void:
	_init_game()
	var prefix := "after"
	if flags.has("low"):
		game.prefs.opts.quality = 0
		game.prefs.opts.scale = .75
		game.configure()
		prefix = "low"
	if flags.has("night"):
		prefix = "night"
	folder = DATA+"evidence/"+prefix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await _wait(8)
	for label in CASES:
		if flags.has("corners") and label not in ["снег3","11","21","25"]:
			continue
		if flags.has("perf") and label not in ["32","36","40","50"]:
			continue
		if flags.has("short") and label not in ["32","aim","35","40"]:
			continue
		game.run.save_path = DATA+"case-"+label+".sav"
		if not game.begin(true):
			_check(false,"Сначала нужно выполнить entry_replay.gd -- cache")
			break
		if flags.has("night"):
			game.run.d.clock = 23.45
		await _wait(12)
		await _report(CASES[label])
	if not flags.has("short") and not flags.has("corners"):
		await _install_roof(true)
		await _report("12-roof")
	await _finish()

func _report(label: String) -> void:
	var p = game.player
	p.update_cursor()
	var shape = game.route.fields[p.ramp_index]
	var mark = p.doorway.guide
	var target: Vector3 = p.foot_of_ramp if p.foot_of_ramp!=Vector3.ZERO else p.doorway.point
	var eye: Vector3 = p.camera.global_position
	if label.begins_with("12"):
		target = shape.next_target()
	var hit := {}
	if target!=Vector3.ZERO:
		var q := PhysicsRayQueryParameters3D.create(eye,target+(target-eye).normalized()*.085,3,[p.get_rid()])
		hit = root.world_3d.direct_space_state.intersect_ray(q)
	var contact: Vector3 = hit.get("position",Vector3.INF)
	var layer: int = -1 if hit.is_empty() else hit.collider.collision_layer
	var uv: Vector2 = p.camera.unproject_position(target) if target!=Vector3.ZERO else Vector2.ZERO
	print("%s • ледяной упор %s • прицел %s • луч %d • мимо %.4f • экран %s • камера %s" %
		[label,target,p.target_ramp or p.doorway.locked,layer,contact.distance_to(target),uv,eye])
	print("   Зона ",mark.zone,", опорная точка ",mark.anchor,", блоков ",mark._marked.size(),
		", второй выступ ",mark.secondary,", иной приоритет ",p.package_focus or p.side_focus)
	var previous: float = shape.remaining_kg()
	var cash: float = game.run.d.money
	var mined: float = game.run.d.mined
	if graphical:
		for j in 3:
			await RenderingServer.frame_post_draw
		if flags.has("perf"):
			await _profile_view(label)
		else:
			var pic := root.get_texture().get_image()
			_check(pic.save_png(folder+label+".png")==OK,"Снимок "+label)
	else:
		await _wait(4)
	_check(shape.remaining_kg()==previous and game.run.d.mined==mined and game.run.d.money==cash,"Изменилась масса или награда "+label)

func _profile_view(label: String) -> void:
	# Камера и физика стоят на месте. Чередуем кадры одной сцены с
	# меткой и без неё. Время GPU относится ко всему окну, в миллисекундах.
	var p = game.player
	var mark = p.doorway.guide
	var rid := root.get_viewport_rid()
	game.set_physics_process(false)
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var samples := {false:[],true:[]}
	var draws := {}
	for active in [true,false,false,true]:
		if active:
			mark.refresh(p)
			_check(mark.anchor!=Vector3.ZERO,"Нет активной подсветки для замера")
		else:
			mark.hide()
		game.ui.queue_redraw()
		for i in 44:
			await RenderingServer.frame_post_draw
			if i>=12:
				samples[active].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		draws[active] = root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	RenderingServer.viewport_set_measure_render_time(rid,false)
	game.set_physics_process(true)
	for active in [false,true]:
		var values: Array = samples[active]
		values.sort()
		_check(values[32]>0.,"Таймер GPU не поддерживается")
		print("%s • сигнал %s • GPU мс • p50 %.3f • p95 %.3f • вызовов %d" %
			[label,active,values[32],values[60],draws[active]])

func _install_roof(small: bool) -> void:
	var field := Field.new()
	field.setup(0,.4,{})
	field.cut(Vector3(0.,-45.93,0.),Vector3(280.,50.,280.),22000.)
	field.cut(Vector3(0.,2.,-50.),Vector3(250.,250.,50.),22000.)
	if small:
		field.cut(Vector3(0.,2.,53.6),Vector3(250.,250.,50.),22000.)
	var state := field.snapshot()
	var run = game.run
	run.reset()
	run.save_path = slots+"case.sav"
	run.d.mods.survey = true
	if flags.has("night"):
		run.d.clock = 23.45
	run.d.ice[0] = state
	run.progress(0,state.progress)
	run.d.player = Vector3(-.84,4.21,-1.62)
	run.d.yaw = deg_to_rad(161.)
	run.d.pitch = deg_to_rad(-39.)
	print("Крыша • осталось ",state.remaining_kg," кг • готово ",state.progress)
	_check(run.write_save() and game.begin(true),"Возврат к крыше")
	await _wait(28)
