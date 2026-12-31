extends SceneTree
# Все движения и удары происходят в main.tscn. Для парных замеров выбираем
# одну позицию наблюдения и выдаём бюджет только на покупки.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const SAVE="user://field_hook.sav"
const OUTPUT="user://hands_review/"
const HOME=Vector3(5.26,.02,2.2)
const POINT=Vector3(2.,4.11,2.2)
var game
var run
var flags:PackedStringArray
var view:SubViewport
var folder:=""
var group:=""
var checks:=0
var failures:=0
var snaps:=0

func _initialize() -> void:
	flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_start")

func _ok(yes:bool,note:String) -> bool:
	checks+=1
	if not yes:
		failures+=1
		if failures<=28:printerr("ОШИБКА · ",group," · ",note)
	return yes

func _frames(n:=4) -> void:
	for i in n:await physics_frame
	await process_frame

func _snap(name:String) -> void:
	if not view:return
	for i in 3:RenderingServer.force_draw(false,1./60.)
	var pic:=view.get_texture().get_image()
	var path:=folder+name+".png"
	_ok(not pic.is_empty() and pic.save_png(path)==OK,"снимок "+name)
	snaps+=1

func _press(action:String) -> void:
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _aim(yaw:float,pitch:float) -> void:
	var look:=InputEventMouseMotion.new()
	look.relative=Vector2(-wrapf(yaw-game.player.yaw,-PI,PI),(pitch-game.player.pitch)*(1. if game.prefs.opts.inverse else -1.))/(game.prefs.opts.sensitivity*.011)
	game._input(look)
	await _frames(3)

func _face(point:Vector3) -> void:
	var dir:Vector3=(point-game.player.camera.global_position).normalized()
	await _aim(atan2(-dir.x,-dir.z),asin(dir.y))

func _mass() -> void:
	var all:Array=[run.d.bag,run.d.swift.stock]
	for item in run.d.stations+run.d.vehicles+run.d.swift.get("wing",[]):all.append(item.stock)
	for k in 6:
		var sum:float=run.d.processed[k]
		for a in all:
			_ok(a[k]>=-.00001,"масса без займов")
			sum+=a[k]
		_ok(absf(sum-run.d.production[k])<.0001,"баланс сорта "+str(k))
	var liquid:float=run.d.sold
	for s in run.d.stations+run.d.vehicles:liquid+=s.water
	_ok(absf(liquid-run.d.melted)<.0001,"баланс воды")

func _create() -> bool:
	game=load("res://main.tscn").instantiate()
	if not game or not "test_mode" in game:
		printerr("Тестовая сцена не загрузилась")
		if game:game.free()
		quit(2)
		return false
	game.test_mode=true
	if DisplayServer.get_name()!="headless":
		view=SubViewport.new()
		view.size=Vector2i(1280,800)
		view.world_3d=World3D.new()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		view.add_child(game)
		folder=OUTPUT+("hook" if flags.is_empty() else flags[0])+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	else:root.add_child(game)
	game.set_process_input(false)
	run=game.run
	run.save_path=SAVE
	game.prefs.save_path="user://field_hook_prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.prefs.opts.quality=2 if view else 0
	game.prefs.opts.vsync=false
	game.configure()
	return true

func _at(where:Vector3=HOME,point:Vector3=POINT) -> void:
	game.player.warp(where,PI*.5,.73)
	game.route.sync(where,.1,true)
	await _frames(9)
	await _face(point)
	await _frames(5)

func _fresh(title:String,keys:Array=[],own:=true) -> void:
	group=title
	print("Проверка · ",title)
	_ok(game.begin(false),"новая игра")
	game.ui.visible="ui" in flags
	run.d.money=4000000.
	_ok(run.equip(1),"скребок")
	game.player.switch()
	_ok(not run.prototype("winch") and not run.invest("hook_brake"),"закрытая ветка")
	_ok(run.improve("power") and run.improve("jump"),"условия")
	if own:_ok(run.prototype("winch"),"лебёдка")
	_buy(keys)
	await _at()

func _buy(keys:Array) -> void:
	for key in keys:
		var price:int=run.quote(key)
		var before:float=run.d.money
		var level:int=run.tier(key)
		_ok(run.invest(key),key)
		_ok(run.d.money==before-price and run.tier(key)==level+1,"оплата "+key)

func _trace(j:int) -> void:
	if not "trace" in flags:return
	var p=game.player
	print("Кадр %3d · позиция %s · v %s · зацеп %s · точка %s · подвес %s · магнит %s · опора %s"%[j,p.position,p.velocity,p.hooked,p.hook,p.anchor.hanging,p.anchor.metal,p.is_on_floor()])

func _lift() -> void:
	await _fresh("Базовый крюк",[],false)
	var p=game.player
	_ok(not p.probe.is_empty() and p.probe.collider.has_meta("ice_id"),"лёд у крыши")
	_press("winch")
	_ok(not p.hooked and not p.cable.visible,"до покупки")
	_ok(run.prototype("winch"),"покупка")
	_ok(p.anchor.reach()==14.,"начальная длина")
	_snap("00_before")
	_press("winch")
	if not _ok(p.hooked,"выпуск"):return
	_ok(not p.anchor.metal,"крепление ко льду")
	var y:=0.
	var released:=-1
	var max_speed:=0.
	for j in 135:
		await physics_frame
		y=maxf(y,p.position.y)
		max_speed=maxf(max_speed,p.get_real_velocity().length())
		if j in [2,10,19,29,43,69]:_snap("01_cast%02d"%j)
		if j%8==0:_trace(j)
		if not p.hooked and released<0:released=j
	print("Обычный привод · высота %.3f м · сброс %d · скорость %.3f м/с · итог "%[y,released,max_speed],p.position)
	_ok(y>3.6 and not p.hooked and not p.cable.visible,"подъём и отпускание")
	_ok(run.d.mined==0. and run.d.hits==0,"без пробойника")
	_mass()

func _hang(keys:Array,point:Vector3=POINT) -> bool:
	await _fresh(group,["hook_speed","hook_step","hook_brake","hook_suspend"]+keys)
	if point!=POINT:await _face(point)
	var p=game.player
	_press("winch")
	if not _ok(p.hooked,"пуск у верхней кромки"):return false
	for j in 146:
		await physics_frame
		if j%12==1:_trace(j)
		if p.anchor.hanging:break
	await _frames(14)
	print("Подвес · положение ",p.position," · точка ",p.hook," · металл ",p.anchor.metal)
	return _ok(p.hooked and p.anchor.hanging and p.position.y>1.3,"подвес")

func _suspension() -> void:
	group="Монтажная люлька"
	if not await _hang([]):return
	var p=game.player
	var start:Vector3=p.position
	await _frames(85)
	_ok(start.distance_to(p.position)<.035,"устойчивая точка")
	await _face(POINT-Vector3.UP*.15-Vector3.BACK*.25)
	_snap("02_hanging")
	var z:float=p.position.z
	p.gamepad_walk=Vector2.RIGHT
	await _frames(20)
	p.gamepad_walk=Vector2.ZERO
	await _frames(18)
	_ok(absf(z-p.position.z)>.17,"перемещение вдоль борта")
	var t:float=p.tension
	var y:float=p.position.y
	var old:Vector3=p.position
	var phase:float=p.cable.clock_s
	game.open_menu("pause")
	await _frames(36)
	_ok(p.hooked and t==p.tension and old==p.position and phase==p.cable.clock_s,"пауза в люльке")
	game.close_menu()
	await _frames(4)
	_ok(p.hooked and p.cable.visible,"возврат троса")
	await _face(p.hook+Vector3(.0,-.69,-.87))
	_press("primary")
	await _frames(17)
	_snap("02_scraper")
	var kg:float=S.weight(run.d.bag)
	print("Скребок на весу · %.3f кг, высота %.3f м"%[kg,p.position.y])
	_ok(kg>.001 and run.d.manual==kg and p.hooked,"добыча инструментом")
	_mass()
	if not _ok(game.save_game() and game.begin(true),"запись в подвесе"):return
	game.ui.visible="ui" in flags
	p=game.player
	await _frames(9)
	_ok(p.hooked and p.anchor.hanging and absf(p.position.y-y)<.12,"возврат на высоту")
	_ok(S.weight(run.d.bag)==kg and run.d.manual==kg,"однократный скол")
	_mass()
	_press("winch")
	var speed:=0.
	for j in 157:
		await physics_frame
		speed=maxf(speed,-p.get_real_velocity().y)
		if p.is_on_floor():break
	print("Мягкая посадка · %.3f м/с"%speed)
	_ok(p.is_on_floor() and not p.hooked and not p.anchor.braking and speed<=3.06,"тормоз и приземление")

func _step() -> void:
	for k in 2:
		group="Отталкивание %d"%(k+1)
		if not await _hang(["hook_step"] if k else []):continue
		var p=game.player
		var h:float=p.position.y
		var apex:=h
		_press("jump")
		for i in 140:
			await physics_frame
			apex=maxf(apex,p.position.y)
			if i==28:_snap("03_step%d"%k)
			if p.is_on_floor() and i>6:break
		print("Скобы %d · набор %.3f м · итог "%[k+1,apex-h],p.position)
		_ok(not p.hooked and absf(apex-h-run.amount("hook_step"))<.035,"высота скоб")
		if k==1:_ok(p.position.y>3.8 and absf(p.position.x)<1.9,"посадка на крыше")

func _sling() -> void:
	group="Маятниковый бросок"
	if not await _hang(["hook_reach","hook_reach","hook_sling"]):return
	var p=game.player
	await _aim(.19,.27)
	_snap("04_aim")
	var pos:Vector3=p.position
	Input.action_press("sprint")
	_press("winch")
	Input.action_release("sprint")
	for i in 152:
		await physics_frame
		if i in [31,57]:_snap("04_throw%02d"%i)
		if p.is_on_floor() and i>6:break
	print("Бросок · путь %.3f м · итог "%pos.distance_to(p.position),p.position)
	_ok(not p.hooked and p.is_on_floor() and C.index_at(p.position.z)==1 and p.position.y>3.9,"соседняя крыша")
	_mass()

func _start() -> void:
	if not _create():return
	if "suspend" in flags:
		await _suspension()
	elif "quick" in flags:
		await _lift()
		await _step()
		await _sling()
	else:
		await _lift()
		await _suspension()
		await _step()
		await _sling()
	await _finish()

func _finish() -> void:
	print("Якорь · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
