extends "res://tests/ui_game.gd"
## На одном и том же куске льда проверяем покупки. Сумма, время суток
## и точки осмотра заданы. Удар, дальность, обнаружение, сбор, переключения
## и запись используют рабочие объекты текущей сцены.
var metal:=false
var costs:=0
var reloads:=0
var report:=[]
var readings:=[]
const START=Vector3(4.31,.04,-162.48)

func _initialize():
	root.unfocusable=true
	metal=DisplayServer.get_name()!="headless"
	if metal:
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func control(act:String) -> void:
	var e:=InputEventAction.new()
	e.action=act
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func capture(name_text:String):
	if metal:await snap(name_text)
	var opt=scene.player.optics
	report.append({"step":name_text,"lamp":scene.player.lantern.spot_range,"degrees":scene.player.lantern.spot_angle,"lit":scene.player.lantern.visible,"nearest":opt.item.duplicate(),"sample":opt.sample.duplicate(),"seam":opt.seam.duplicate(),"outline":str(opt.outline()),"price":costs})
	print(name_text,"  ",opt.item,"  ",opt.seam,"  ",opt.sample)

func buy(key:String):
	var paid:int=run.quote(key)
	var ok:bool=run.improve(key) if key in C.UPGRADES else run.invest(key)
	check(paid>0 and ok,"касса "+key)
	if ok:costs+=paid
	check(run.d.money==300000.-costs,"стоимость после "+key)

func resume():
	var d:Dictionary=run.d.duplicate(true)
	check(scene.save_game() and scene.begin(true),"загрузка")
	reloads+=1
	await frames(9)
	for key in ["money","bag","lantern","research","inactive","tool","tools","production","hits","cars"]:
		check(d.get(key,null)==run.d.get(key,null),"восстановлено "+key)

func angles(blade:Dictionary,out:Array) -> void:
	var n:Vector3=blade.normal
	for k in range(32):
		var theta:=TAU*k/32.
		var p:Vector3=out[0]+out[1]*cos(theta)+out[2]*sin(theta)
		check(absf(n.dot(p-blade.point))<.001,"точка на касательной плоскости")
		var axis:Vector3=blade.axis
		var up:=Vector3.UP.slide(axis)
		if up.length_squared()<.00001:up=Vector3.RIGHT.slide(axis)
		up=up.normalized()
		var basis:=Basis(axis,up,axis.cross(up))
		var e:Vector3=(basis.transposed()*(p-blade.origin))/Vector3(blade.radius)
		check(absf(e.length_squared()-1.)<.002,"профиль ковша")

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	var suffix:=str(root.size.y) if metal else "logic"
	folder="res://.cache/optics_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	run.save_path="user://optics_"+suffix+".sav"
	scene.begin(false)
	scene.prefs.opts.autosave=false
	run.d.money=300000.
	run.d.clock=23.2
	scene.player.warp(START,PI*.5,.04)
	await frames(32)
	check(run.equip(1),"скребок")
	costs+=C.TOOLS[1][1]
	scene.player.switch()
	buy("tempo")
	run.d.objective=false
	control("light")
	await frames(100)
	var pl=scene.player
	var opt=pl.optics
	check(pl.lantern.visible and opt.item.is_empty() and opt.sample.is_empty() and opt.blade.is_empty(),"штатный фонарь без модулей")
	check(pl.lantern.spot_range==23. and pl.lantern.spot_angle==38.,"свет до покупки")
	await capture("01_plain")
	buy("field_lamp")
	buy("field_aim")
	buy("field_magnet")
	await frames(9)
	check(pl.lantern.spot_range==34. and pl.lantern.spot_angle==49.,"свет первой ступени")
	check(not opt.item.is_empty() and opt.item.dist<=7.,"первый искатель")
	check(opt.sample.is_empty() and opt.seam.is_empty(),"призма до покупки")
	check(not opt.outline().is_empty(),"контур скребка")
	if not opt.outline().is_empty():angles(opt.blade,opt.outline())
	await capture("02_blade")
	buy("field_magnet")
	buy("field_magnet")
	buy("field_lamp")
	buy("field_prism")
	buy("width")
	buy("field_sharp")
	buy("field_frost")
	buy("boots")
	buy("field_step")
	var reach:float=run.range_of(1)
	buy("field_gloves")
	check(is_equal_approx(run.range_of(1)-reach,.35),"прибавка дальности")
	buy("bag")
	var bag:float=run.value("bag")
	buy("field_bag")
	check(run.value("bag")==bag+16.,"карманы")
	await frames(132)
	check(pl.lantern.spot_range==52. and pl.lantern.spot_angle==58.,"широкий свет")
	check(not opt.sample.is_empty() and opt.seam.get("i",-1)==8,"призма нашла полярный лёд № 009")
	var has:float=scene.route.fields[8].remaining_kg()
	check(is_equal_approx(opt.sample.get("left",.0),has) and is_equal_approx(opt.sample.get("revenue",.0),has*run.price_per_litre(5)),"цена по настоящему остатку № 009")
	await capture("03_prism")
	control("secondary")
	await frames(2)
	if not opt.outline().is_empty():
		angles(opt.blade,opt.outline())
		check(is_equal_approx(opt.blade.radius.y,pl.miner.head(1,5,true).y),"вертикальный рез")
	await capture("04_vertical")
	await frames(65)
	check(run.d.hits==1 and run.d.bag[5]>.0,"одно нажатие по полярному льду")
	check(absf(has-run.d.bag[5]-scene.route.fields[8].remaining_kg())<.05,"остаток после скола")
	await resume()
	pl=scene.player
	opt=pl.optics
	check(pl.lantern.visible and pl.lantern.spot_range==52. and not opt.item.is_empty(),"прожектор после загрузки")
	await capture("05_return")
	control("light")
	await frames(7)
	check(opt.item.is_empty() and opt.seam.is_empty() and opt.sample.is_empty(),"без света нет прибора")
	control("light")
	for key in ["field_aim","field_magnet","field_prism"]:run.toggle_part(key)
	await resume()
	pl=scene.player
	opt=pl.optics
	check(pl.lantern.visible and opt.item.is_empty() and opt.seam.is_empty() and opt.blade.is_empty(),"индивидуальное отключение сохранено")
	for key in ["field_aim","field_magnet","field_prism"]:run.toggle_part(key)
	pl.warp(Vector3(19.2,.0,-155.),PI*.5,.0)
	await frames(15)
	check(not opt.item.is_empty() and opt.item.dist>14. and opt.item.dist<24.,"усиленный искатель")
	pl.warp(Vector3(27.5,.0,-155.),PI*.5,.0)
	await frames(12)
	check(opt.item.is_empty(),"прибор не выдаёт ложную дальность")
	pl.warp(Vector3(4.01,.04,5.75),1.51,-.08)
	await frames(45)
	await capture("06_first")
	var scan=pl.miner
	var old:int=run.d.tool
	var real_state:Dictionary=run.d.duplicate(true)
	for tool in range(10):
		run.d.tool=tool
		for mode in [false,true]:
			var hit:={"position":Vector3(1.,2.,3.),"normal":Vector3(.92,.095,.33).normalized(),"ramp_id":1}
			opt.blade=scan.blade(hit,Vector3(-1.,.04,-.2).normalized(),mode)
			var outline:Array=opt.outline()
			if not outline.is_empty():angles(opt.blade,outline)
			readings.append([tool,mode,str(opt.blade.radius),not outline.is_empty()])
	run.d.tool=old
	check(real_state==run.d,"примерка головок не меняет партию")
	var results=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	results.store_string(JSON.stringify({"checks":good+bad,"errors":bad,"loads":reloads,"steps":report,"geometry":readings},"\t"))
	results.close()
	print("OPTICS checks=",good+bad," failures=",bad," screenshots=",screenshot_count," loads=",reloads)
	scene.queue_free()
	await frames(4)
	quit(1 if bad>0 else 0)
