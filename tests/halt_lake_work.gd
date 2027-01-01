extends "res://tests/hood_lane.gd"
## Отдельная партия на один отрезок. Примеры аргументов после --
## direct 423 legacy, local 463 mid, local 456 backward, local 482 boreal.
## Начальные номера 423, 456, 463, 482. Допуск и вместимость проверяются
## через locked и limit, непрерывное удержание кнопок через hold 463.
## Режим guide открывает путевой лист и ставит метку на выбранный вагон.
## В direct используется обычная головка. В local работаем с приборами
## в движении. В обоих случаях запускается основная сцена и один тип машин.
const T=preload("res://core/twin_head.gd")
const Gallery=preload("res://world/steam_gallery.gd")
const Bridge=preload("res://world/twin_rail.gd")
const Paths=preload("res://ui/line_paths.gd")
const Stops=preload("res://core/halts.gd")
const SPANS:={423:431,456:460,463:468,482:485}
const START_LITRES:=1110000.

func _release()->void:
	if game:super()

func _profile()->bool:
	method=flags[0] if not flags.is_empty() else "local"
	first=int(flags[1])-1 if flags.size()>1 else 462
	if not _ok(method in ["direct","local","locked","limit","hold","guide"] and SPANS.has(first+1),"параметры"):return false
	origin=first
	last=SPANS[first+1]-1
	dir=-1 if "backward" in flags else 1
	var tag:="%s_%d"%[method,first+1]
	for option in flags.slice(2):
		if not _ok(option.is_valid_identifier(),"имя режима"):return false
		tag+="_"+option
	folder="res://.cache/halt_lake_work/"+tag+"/"
	var slot:="user://halt_lake_work/"+tag+"/"
	for path in [folder,slot]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if DisplayServer.get_name()!="headless":
		view=SubViewport.new()
		view.size=Vector2i(1280,800)
		view.world_3d=World3D.new()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	if view:view.add_child(game)
	else:root.add_child(game)
	game.set_process_input(false)
	game.prefs.defaults()
	game.prefs.save_path=slot+"prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.vsync=false
	game.prefs.opts.quality=1 if view else 0
	game.configure()
	run=game.run
	run.save_path=slot+"work.sav"
	if not _ok(game.begin(),"начало контрольной партии"):return false
	var start_z:=-C.STEP*first+38. if dir==1 else -C.STEP*last-38.
	var kind:=4 if "boreal" in flags else 5
	prepare(game,origin,start_z,method!="direct" or "unlocked" in flags,kind)
	run.d.research={"pilot_brake":2,"pilot_track":2}
	if "legacy" in flags:
		var legacy:=S.new()
		legacy.d=run.d.duplicate(true)
		legacy.d.erase("halts")
		legacy.d.player=game.player.position
		legacy.d.yaw=game.player.yaw
		legacy.d.pitch=game.player.pitch
		legacy.save_path=run.save_path
		if not _ok(legacy.write_save() and game.begin(true) and not run.from_backup,"открытие партии без halts"):return false
		_ok(run.d.halts.is_empty(),"по умолчанию новые участки отключены")
	_relink()
	if method in ["locked","limit","hold","guide"]:
		flags.append("partial")
		flags.append("nosale")
	if method=="locked":
		run.d.chapter.line.done=0
		game.route.release_head()
	if method=="limit":
		v.active=false
		var ballast:float=run.room(v)-9.5
		v.stock[3]=ballast
		run.d.production[3]+=ballast
		run.d.mined+=ballast
	run.transaction.connect(_ticket)
	return _ok(run.d.riding==kind and not v.is_empty(),"машина на заданной позиции")

static func prepare(scene,from:int,z:float,local:bool,kind:=5)->void:
	var d:Dictionary=scene.run.d
	d.clock=10.4
	d.tools=[0,1,2,3,4,5,6,7,8,9] if kind==5 else [0]
	d.tool=9 if kind==5 else 0
	d.mods={"cutter":true,"geyser":true}
	d.levels.merge({"melt":6,"tank":6,"auto":1,"cargo":3,"speed":2,"yield":4},true)
	d.production[2]=START_LITRES
	d.processed[2]=START_LITRES
	d.mined=START_LITRES
	d.melted=START_LITRES
	d.sold=START_LITRES
	d.best=from
	d.cleared=from
	d.train=float(from)
	for i in from:
		d.progress[i]=1.
		d.zone_clear[C.zone(i)]+=1
	for n in [6,7]:
		var s:=Stops.state(d,n)
		s.done=local
		s.visited=true
	preload("res://tests/line_fixture.gd").clearances(d)
	d.chapter.radio.clear()
	var rig:=S.device(kind,Vector3(8.15,.0,z),1)
	rig.vehicle=true
	d.vehicles.append(rig)
	d.next_id+=1
	scene.logistics.layout_changed.emit()
	scene.player.warp(rig.pos+Vector3.RIGHT*2.7,.0,-.08)
	scene.route.sync(rig.pos,.15,true)
	scene.fleet.mount(rig.kind)
	scene.player.yaw=.0
	scene.player.pitch=.078

func _gates()->void:
	for k in 4:
		var card:={}
		if k>0:card.halts={6:{"done":k&1!=0},7:{"done":k&2!=0}}
		for i in range(408,500):
			var steam:=k&1!=0 and (i>=422 and i<=430 or i>=455 and i<=459)
			var pair:=k&2!=0 and (i>=462 and i<=467 or i>=481 and i<=484)
			_ok((H.zone(i,card)>=0)==steam,"границы пара № %d"%(i+1))
			_ok((T.zone(i,card)>=0)==pair,"границы скоб № %d"%(i+1))
			_ok((Paths.rig(i,card)=="Скоба с оптикой")==pair,"скоба на карте № %d"%(i+1))
			_ok((Paths.rig(i,card)=="Паровой кожух")==steam,"кожух на карте № %d"%(i+1))
		_ok(Gallery.nearby(-422.*C.STEP,card)==bool(k&1),"видимость кожуха")
		_ok(Bridge.nearby(T.seam(462),card)==bool(k&2),"видимость отражателей")
		_ok(H.zone(378,card)==5 and T.link(407,card)==406,"старые механизмы без условий")
	var closed:Dictionary=run.d.duplicate(true)
	closed.progress.clear()
	closed.chapter.line.done=0
	_ok(H.locked(closed,422) and not T.ready(closed,462),"местные дела не открывают путь")

func _pairs()->void:
	var key:="north" if dir>0 else "south"
	var target:=-C.STEP*last-6.4 if dir>0 else -C.STEP*first+6.4
	var previous:=-1
	var pulse:=0
	var parked:=false
	var gas:=true
	var starts:=[]
	var paused:=false
	var before:float=run.d.mined
	for tick in 2400:
		if faults:return
		var meter:Dictionary=fleet.tandem.info
		var speed:float=absf(fleet.speed)
		if tick%7==0 and meter.get("inside",false) and not meter.working and meter.base!=previous:
			previous=meter.base
			pulse=6
			starts.append([previous+1,meter.distance,speed])
			_ok(meter.lead==T.LEAD and meter.distance>T.width(run.d),"пуск до обычной метки")
			if starts.size()==1:_record("пуск",true)
		if speed>=35.:gas=false
		elif speed<30.:gas=true
		if (v.pos.z-target)*dir-speed*speed/(2.*run.amount("pilot_brake"))<.31:parked=true
		_key(key,not parked and gas)
		_key("primary",pulse>0)
		_key("secondary",pulse>0)
		pulse-=1
		if parked and speed<.001 and run.d.tandem.is_empty():break
		if not paused and run.d.tandem.get("step",0)==2:
			paused=true
			_record("пара",true)
			if "mid" in flags:
				var cursor:Dictionary=run.d.tandem.duplicate(true)
				await _reload("два сопла")
				_ok(run.d.tandem==cursor and run.d.halts[7].done,"сохранён такт хода")
		await _step()
	_release()
	_ok(absf(v.pos.z-target)<1.9,"остановка после последней скобы")
	_ok(paused and starts.size()*2==last+1-first,"пуск на каждую пару")
	_ok(absf(run.d.rail_kg-at_start.rail_kg-run.d.mined+before)<.001,"только парные выемки")
	outcome={"starts":starts}
	print("Пуски · ",starts)

func _guard()->void:
	var steam:=H.zone(first,run.d)>=0
	var trigger:="jump" if steam else "primary"
	var target:=-C.STEP*first+24. if steam else T.seam(first)+11.
	await _move(target,.96,true)
	await _step(3)
	var full:=method=="limit"
	if steam:
		_ok(fleet.comb.hood.info.get("locked")==(not full),"прибор проверил допуск")
	else:
		_ok(fleet.tandem.info.get("live")==(not full),"допуск у скобы")
	_key("north",steam)
	_key(trigger,true)
	_key("secondary",true)
	await _step(58 if steam else 5)
	_release()
	var kg:float=run.d.mined-at_start.mined
	if full:
		_ok(kg>9.44 and kg<=9.5001,"ледяной груз помещается в остаток кузова")
	else:
		_ok(kg==.0 and fleet.tandem.runs==0 and fleet.comb.hood.shots==0,"заблокировано до допуска")
	await _reload("ограничение")
	await _step(5)
	_key("north",steam)
	_key(trigger,true)
	_key("secondary",true)
	await _step(30)
	_release()
	_ok(run.d.mined==at_start.mined+kg and paid.is_empty() and run.d.money==.0,"нет повторных выемок и выплат")

func _hold()->void:
	await _move(T.seam(first)+11.,.96,true)
	_key("primary",true)
	_key("secondary",true)
	await _step(70)
	await _move(T.seam(first+2)+11.,.96,true)
	await _step(70)
	_release()
	_ok(fleet.tandem.runs==1 and paid.size()==2 and T.work(run.d,first+2),"одно замыкание — одна скоба")

func _guide()->void:
	_press("dispatch")
	await _step(3)
	game.menu_command("line_route")
	await _step(3)
	if not _ok(game.dispatch.mode=="route" and first in game.dispatch.path,"лист пропусков"):return
	game.menu_command("line_select",first)
	await _step(3)
	_snap("оборудование")
	game.menu_command("line_mark")
	await _step(2)
	_ok(run.d.marker==first and game.ui.page=="","метка оборудования")

func _run()->void:
	_gates()
	if faults:return
	if method=="guide":
		await _guide()
	elif method in ["locked","limit"]:
		await _guard()
	elif method=="hold":
		await _hold()
	elif method=="direct":
		if "unlocked" not in flags:
			_ok(fleet.comb.hood.info.is_empty() and fleet.tandem.info.is_empty(),"никаких ложных подсказок")
		await super()
	elif H.zone(first,run.d)>=0:
		_look()
		await _drive_hall()
	else:
		await _pairs()
