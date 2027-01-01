extends Node3D
const Chapter=preload("res://core/chapter.gd")
const C=preload("res://core/catalog.gd")
const Ice=preload("res://ice/ice.gd")
const Exhibits=preload("res://world/exhibits.gd")
const Service=preload("res://world/service.gd")
const Car=preload("res://train/car.gd")
const Finish=preload("res://addons/veronika_atmosphere/carriages/route_finish.gd")
const Landscape=preload("res://world/landscape.gd")
const SkyLight=preload("res://world/atmosphere.gd")

const Course=preload("res://station/course.gd")
var local
const Rails=preload("res://core/rail_frame.gd")
const CombTrack=preload("res://world/comb_track.gd")
const Gantry=preload("res://world/gantry.gd")
var rails
var winch=Gantry.new()
var train:=Node3D.new()
var land=Landscape.new()
var air=SkyLight.new()
var run
var cars:Dictionary={}
var services:Dictionary={}
var finish:Finish
var fields:Dictionary={}
var detailed:Dictionary={}
var remote:Dictionary={}
var monolith
const QUARRY_POSITION=Vector3(0.,0.,20.)
var current:=-999
var radius:=9
var waiting:Array=[]
var promotion:Array=[]
var last_load_usec:=0
var current_limit:=-1

func setup(session) -> void:
	run=session
	rails=Rails.new(session)
	add_child(winch)
	local=Course.new(session)
	land.local=local
	land.powder.attach(session)
	add_child(air)
	add_child(land)
	add_child(train)
	if not (OS.get_cmdline_user_args().has("--no-veronika-atmosphere") or OS.get_cmdline_user_args().has("--no-veronika-carriages")):
		finish=Finish.new()
		finish.name="CarriageFinish"
		add_child(finish)

func settings(level:int,snow:bool,motion:bool=true) -> void:
	air.settings(level,snow)
	air.set_route_mood(motion)
	if finish:finish.apply_quality(level)
	radius=[6,9,12][level]
	land.radius=[2,3,4][level]
	land.powder.detail=level
	current=-999
	land.origin=-999

func sync(pos:Vector3,delta:float,force:bool=false,mood_active:bool=true) -> void:
	if current_limit!=Chapter.limit(run.d):release_head()
	if run.d.quarry.active and (pos.z> -138. or monolith): _load_monolith()
	elif monolith: _release_monolith()
	var index:=C.index_at(pos.z)
	var z:=pos.z+C.STEP*index
	var inside:=absf(pos.x)<1.55 and pos.y>.76 and absf(z)<9.3 and (C.car(index)!=5 or z>4.13)
	if land.station and land.station.is_inside(pos):inside=true
	if land.halt:
		land.halt.leaving(pos)
		if land.halt.is_inside(pos):inside=true
	air.follow(pos,delta,run.d.clock,run.d.weather,C.zone(index)==6 or inside,INF,float(run.d.elapsed) if mood_active else -1.0,force)
	land.decoration.weather(air.daylight,air.wind,air.draw_snow and not inside)
	land.tick(pos,air.daylight<.52,force,.0 if force else delta)
	land.powder.tick(pos,delta)
	winch.update(rails,pos,air.daylight)
	# Служебный прогрев освещения после загрузки не продвигает смену
	# жителей. Ладонь и подхваченная лента остаются на сохранённом кадре.
	if land.station:land.station.tick(.0 if force else delta,pos,air.daylight)
	if land.halt:land.halt.tick(.0 if force else delta,pos,air.daylight,force)
	for node in services.values():
		if node.package and node.index==index:node.package.update(fields[index])
		if node.side_post and absi(node.index-index)<=1:node.side_post.update(fields[node.index])
		node.tick()
	if index!=current or force:
		if finish:finish.set_focus_index(index)
		current=index
		var clock=Time.get_ticks_usec()
		for i in cars.keys():
			var dist:int=absi(i-current)
			if dist>radius:
				_store(i)
				if finish:finish.unbind_car(i)
				cars[i].queue_free()
				fields[i].queue_free()
				cars.erase(i)
				services.erase(i)
				fields.erase(i)
				detailed.erase(i)
			elif dist>3 and detailed.has(i):
				_store(i)
				fields[i].demote()
				_car(i,false)
				detailed.erase(i)
			elif dist>3: fields[i].discard_warm()
		waiting.clear()
		promotion.clear()
		for dist in range(radius+1):
			for i in ([index] if dist==0 else [index+dist,index-dist]):
				if i<0 or i>=C.COUNT: continue
				if not fields.has(i):
					if dist<=1 or force: _create(i,dist==0)
					else: waiting.append(i)
				if dist<=3 and not detailed.has(i):
					if fields.has(i): fields[i].prewarm()
					if dist<=1: promotion.append(i)
		last_load_usec=Time.get_ticks_usec()-clock
	if not waiting.is_empty():
		var i:int=waiting.pop_front()
		_create(i,false)
		if absi(i-index)<=3: fields[i].prewarm()
	for i in promotion:
		if fields.has(i) and (fields[i].is_warm() or absf(-20.*i-pos.z)<12.):
			_promote(i)
			promotion.erase(i)
			break

func _create(i:int,detail:bool) -> void:
	if remote.has(i):
		_store(i)
		remote[i].free()
		remote.erase(i)
	_car(i,detail)
	var ice=Ice.new()
	ice.position.z=-C.STEP*i
	add_child(ice)
	fields[i]=ice
	ice.setup(i,C.sort_id(i),C.thickness(i),run.d.ice.get(i,{}),detail)
	if Chapter.locked(run.d,i):ice.front_stop=Chapter.NOSE
	if detail:
		if run.d.ice.has(i):_check_guard(i,ice)
		Chapter.probe(run.d,i,ice,"brigade",true)
		detailed[i]=true
		check_ramp(i)

func _car(i:int,detail:bool) -> void:
	if cars.has(i):
		if finish:finish.unbind_car(i)
		cars[i].visible=false
		cars[i].queue_free()
	var car=Car.new()
	train.add_child(car)
	car.position.z=-C.STEP*i
	car.setup(i,C.car(i),run.car_data(i),detail)
	cars[i]=car
	Exhibits.decorate(car,i)
	if Rails.owner(i)>=0:winch.track(car,i,detail)
	elif CombTrack.Tooth.zone(i)>=0:
		car.set_meta("comb_clear",run.clear_fraction(i)>=1.)
		CombTrack.decorate(car,i,detail)
	_lamps(i)
	services.erase(i)
	if detail:
		var service=Service.new()
		car.add_child(service)
		service.install(run,i)
		services[i]=service
		if finish:finish.consider(i,car)

func _lamps(i:int)->void:
	var enabled:bool=run.d.get("permits",{}).get("lights",false) and run.d.cars.get(i,{}).get("powered",false)
	Service.Desk.garland(cars[i],enabled)

func sync_lamps()->void:
	for i in cars:_lamps(i)

func refresh_car(i:int) -> void:
	if cars.has(i):
		cars[i].refresh()
		_lamps(i)
	if services.has(i):services[i].refresh()

func _promote(i:int) -> void:
	if detailed.has(i): return
	fields[i].promote()
	if run.d.ice.has(i):_check_guard(i,fields[i])
	Chapter.probe(run.d,i,fields[i],"brigade",true)
	detailed[i]=true
	_car(i,true)
	check_ramp(i)

func check_ramp(i:int) -> void:
	if not detailed.has(i) or not cars.has(i): return
	cars[i].update_ramp(fields[i])

func ramp_blocked(i:int) -> bool:
	return detailed.has(i) and cars[i].ramp_blocked()

func _load_monolith() -> void:
	var q:Dictionary=run.d.quarry
	if monolith and monolith.get_meta("batch")==q.seed: return
	if monolith: _release_monolith()
	monolith=Ice.new()
	monolith.position=QUARRY_POSITION
	monolith.set_meta("batch",q.seed)
	add_child(monolith)
	monolith.setup_quarry(-1,q.kind,q.seed,q.state,true)

func _release_monolith() -> void:
	if not monolith: return
	monolith.hide()
	monolith.queue_free()
	monolith=null

func _store(i:int) -> void:
	if run.d.progress.get(i,0.)<=0.: return
	var ice=remote.get(i,fields.get(i))
	if ice: run.d.ice[i]=ice.get_state()

func store() -> void:
	if run.d.quarry.active and monolith: run.d.quarry.state=monolith.get_state()
	for id in fields.keys()+remote.keys(): _store(id)

func field_for_worker(i:int):
	if i==-1:
		if run.d.quarry.active: _load_monolith()
		return monolith
	if fields.has(i):
		if not detailed.has(i):
			if absi(i-current)>3:
				var loading:bool=fields[i]._field==null
				fields[i].start_distant_worker()
				if loading and run.d.ice.has(i):_check_guard(i,fields[i])
			else: _promote(i)
		return fields[i]
	if not remote.has(i):
		var worker=Ice.new()
		worker.position.z=-C.STEP*i
		worker.setup_robot(i,C.sort_id(i),C.thickness(i),run.d.ice.get(i,{}))
		if Chapter.locked(run.d,i):worker.front_stop=Chapter.NOSE
		if run.d.ice.has(i):_check_guard(i,worker)
		remote[i]=worker
	return remote[i]

func _check_guard(i:int,ice:Ice)->void:
	# В старой партии мог остаться только участок под напряжением.
	# Распознаём его при восстановлении поля, до первого удара.
	if not ice.guard_only():return
	Chapter.RouteLine.set_wait(run.d,i)
	if i==Chapter.ENGINE:Chapter.set_hold(run.d)

func release_head()->void:
	# Смена допуска никогда не срезает лёд и не перемещает груз.
	current_limit=Chapter.limit(run.d)
	for active in [fields,remote]:
		for i in active:
			active[i].front_stop=Chapter.NOSE if Chapter.locked(run.d,i) else -INF
	for i in services:refresh_car(i)

func retire_worker(i:int) -> void:
	if remote.has(i):
		_store(i)
		remote[i].free()
		remote.erase(i)

func mine(i:int,pos:Vector3,radius3:Vector3,cap:float,source:String,normal:Vector3=Vector3.UP,direction:Vector3=Vector3.RIGHT) -> float:
	if i < -1 or i>=C.COUNT:return 0.
	if cap<=0.0001 or run.clear_fraction(i)>=1.: return 0.
	var ice=field_for_worker(i)
	var protected_end:=Chapter.locked(run.d,i)
	ice.front_stop=Chapter.NOSE if protected_end else -INF
	# Поперечная фреза работает и без попадания луча в лёд. Когда
	# видимые цели исчерпаны, не подбираем ею тонкую изморозь из
	# пустого на вид пролёта. Флаг из старой партии сверяем с полем.
	if protected_end and Chapter.waiting(run.d,i) and ice.guard_only():return 0.
	var before:float=ice.remaining_kg()
	var amount:float=ice.dig(pos,radius3,cap,direction)
	if protected_end:_check_guard(i,ice)
	if amount>0.:
		run.charge(run.ice_kind(i),amount,source)
		if i==0 and not run.d.chapter.ribbon and not ice.has_ice(Vector3(1.62,1.88,5.8)):
			Chapter.note_edge(run.d,source not in ["player","wave"])
		Chapter.probe(run.d,i,ice,source)
		if i==-1: run.d.quarry.kg+=amount
		land.powder.uncover(i,pos,radius3,ice.is_clear())
		# Остаточная изморозь вне фактической выемки остаётся на вагоне
		# и не попадает ни в груз, ни в оплату. Сорт задаётся номером.
		if i>=0 and ice.is_clear():run.car_data(i).rime_kg=maxf(.0,before-amount)
		run.progress(i,ice.progress(),source)
		if run.d.cars.get(i,{}).get("open",false):
			var was_blocked:=ramp_blocked(i)
			check_ramp(i)
			if was_blocked and not ramp_blocked(i) and absi(i-current)<=1:
				if not run.Waybill.first_ramp(run,i):run.notify("Трап свободен","good")
				run.sound.emit("switch")
		if source not in ["bot","line"]: ice.shards(pos,normal,amount)
		if ice.is_clear():
			refresh_car(i)
			retire_worker(i)
	return amount

func _exit_tree() -> void:
	for ice in remote.values(): ice.free()
	remote.clear()

