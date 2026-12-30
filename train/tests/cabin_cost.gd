extends "res://train/tests/recovery.gd"
## Один и тот же кадр с действующим освещением, одна и та же камера и драйвер.
## При наличии аргумента --compare в отдельной копии проекта используются
## начальные модели из res://baseline/ и текущие из res://train/.
const SAMPLES:=48
var _history:={}

func _test():
	_stage()
	var editions:=[Car]
	if args.has("--compare"):
		var baseline:="res://baseline/car.gd"
		if not ResourceLoader.exists(baseline):
			printerr("Нужна отдельная копия исходного состава в res://baseline/")
			quit(2)
			return
		editions.push_front(load(baseline))
	DirAccess.make_dir_recursive_absolute(FOLDER+"cost")
	for k in 8:
		camera.position=Vector3(.124,2.52,5.818)
		var focus:=Vector3(-.081,2.093,-1.85)
		if k==L.TANK:
			camera.position=Vector3(.19,2.52,6.476)
			focus=Vector3(-.326,2.084,4.521)
		camera.look_at(focus,Vector3.UP)
		camera.fov=72.
		_history.clear()
		var order:=[0,1,1,0] if editions.size()==2 else [0,0]
		for version:int in order:
			car=editions[version].new()
			var begin:=Time.get_ticks_usec()
			stage.add_child(car)
			car.setup(k if k!=7 else 499,k,{"open":true,"secret":false,"loot":false,"powered":true},true)
			car.update_ramp(null)
			var cost:=(Time.get_ticks_usec()-begin)*.001
			await _sample(k,version,cost)
			car.free()
		var summary:String=L.SIGNS[k]
		for version in editions.size():
			var entry:Dictionary=_history[version]
			for key:String in ["cpu","gpu","cost"]:
				entry[key].sort()
			summary+=" • %d  вызовы %d   треуг. %d   готовность %.3f мс   CPU %.3f   GPU %.3f / %.3f мс"%[
					version,entry.calls,entry.tris,entry.cost[0],entry.cpu[SAMPLES],entry.gpu[SAMPLES],entry.gpu[floori(SAMPLES*1.9)]]
		print(summary)
	quit(1 if bad else 0)

func _sample(kind:int,version:int,cost:float):
	if not _history.has(version):
		_history[version]={"cpu":[],"gpu":[],"cost":[]}
	var data:Dictionary=_history[version]
	var key:=view.get_viewport_rid()
	for i in SAMPLES+16:
		await RenderingServer.frame_post_draw
		if i<16:continue
		data.cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(key))
		data.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(key))
	data.cost.append(cost)
	data.calls=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	data.tris=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	if data.cost.size()==1:
		var frame:=view.get_texture().get_image()
		if frame==null or frame.save_png(FOLDER+"cost/%d_%d.png"%[kind,version])!=OK:bad+=1
