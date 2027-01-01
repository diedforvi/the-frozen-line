extends SceneTree
## Парный проезд на копиях контрольных слотов. Никаких выдач или
## фиктивных сколов. Точки останова повторяют tests/end_to_end.gd.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const Combs=preload("res://core/comb.gd")
const Rail=preload("res://core/rail_frame.gd")
const KEYS=["north","south","west","east","jump","sprint","primary","secondary"]
var game
var run
var fleet
var v:Dictionary
var flags:PackedStringArray
var reel
var folder:=""
var view:SubViewport
var checks:=0
var faults:=0
var balance:=.0
var paid:={}
var prizes:=.0
var touched:={}
var raw:={}
var stamps:=[]
var loads:=0
var frames:=0
var at_start:Dictionary
var origin:=138
var first:=138
var last:=145
var method:="direct"
var outcome:={}
var calls:=0
var pulls:=0
var wheels:=0
var moves:=0
var launched:=0
var feed_ticks:=0
var idle_ticks:=0
var sweep_ticks:=0
var best_slack:=10000.
var peak:=.0

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	flags=OS.get_cmdline_user_args()
	call_deferred("_begin")

func _ok(yes:bool,note:String)->bool:
	checks+=1
	if not yes:
		faults+=1
		if faults<8:printerr("ОШИБКА · ",method," № ",first+1," · ",note," · такт ",frames)
	return yes

func _ticket(row:Dictionary)->void:
	if row.kind!="clear":return
	_ok(not paid.has(row.car),"повторная награда № %03d"%(row.car+1))
	paid[row.car]=row.amount
	prizes+=row.amount

func _profile()->bool:
	origin=int(flags[1]) if flags.size()>1 else 138
	first=int(flags[2]) if flags.size()>2 else origin
	last=int(flags[3]) if flags.size()>3 else first+7
	method=flags[0] if not flags.is_empty() else "direct"
	if not _ok(method.is_valid_identifier() and origin>=0 and first>=origin and last>=first and last<499,"аргументы"):return false
	var stem:="%s_%03d_%03d"%[method,first,last]
	if "tag" in flags and flags.find("tag")+1<flags.size():
		var label:=flags[flags.find("tag")+1]
		if label.is_valid_identifier():stem+="_"+label
	folder="user://tech_ride/"+stem+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var base:="user://mach_reference/crossing_%03d.sav"%origin
	var local:=folder+"ride.sav"
	if not _ok(FileAccess.file_exists(base),"нет копии "+base):return false
	if not _ok(DirAccess.copy_absolute(ProjectSettings.globalize_path(base),ProjectSettings.globalize_path(local))==OK,"копия сохранения"):return false
	if DisplayServer.get_name()!="headless":
		view=SubViewport.new()
		view.size=Vector2i(1280,720) if "wide" in flags else Vector2i(1280,800)
		if "full" in flags:view.size=Vector2i(1920,1080)
		view.world_3d=World3D.new()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
	game=load("res://main.tscn").instantiate()
	if not _ok(game!=null and "test_mode" in game,"запуск main.tscn"):return false
	game.test_mode=true
	if view:view.add_child(game)
	else:root.add_child(game)
	game.set_process_input(false)
	game.prefs.defaults()
	game.prefs.save_path=folder+"prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.vsync=false
	game.prefs.opts.quality=1 if view else 0
	game.prefs.opts.motion=not "fixed" in flags
	game.configure()
	run=game.run
	run.save_path=local
	if not _ok(game.begin(true),"загрузка "+base):return false
	# В измерениях техники используем лишь копии контрольных сохранений.
	# Сквозной рейс проходит сюжет отдельно без этой подготовки.
	if "locked" not in flags and run.d.chapter.has("line"):
		load("res://tests/line_fixture.gd").clearances(run.d)
		if game.route.has_method("release_head"):game.route.release_head()
	_relink()
	run.transaction.connect(_ticket)
	return _ok(run.d.cleared==origin and run.d.riding==5 and not v.is_empty(),"исходный «Вихрь»")

func _relink()->void:
	fleet=game.fleet
	v=run.vehicle(run.d.riding if run.d.riding>=0 else v.get("kind",5))

func _key(name:String,active:bool)->void:
	if Input.is_action_pressed(name)==active:return
	if active:
		if name=="primary":pulls+=1
		if name in ["west","east"]:wheels+=1
		if name in ["north","south"]:moves+=1
		if name=="secondary":calls+=1
		Input.action_press(name)
	else:Input.action_release(name)

func _release()->void:
	for k in KEYS:Input.action_release(k)

func _press(name:String)->void:
	var e:=InputEventAction.new()
	e.action=name
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _check_mass()->void:
	var all:Array=[run.d.bag,run.d.swift.stock]
	var water:float=run.d.sold
	for s in run.d.stations+run.d.vehicles+run.d.swift.get("wing",[]):
		all.append(s.stock)
		water+=s.get("water",.0)
	for k in 6:
		var kg:float=run.d.processed[k]
		for a in all:
			_ok(a[k]>=-.00001,"масса без займов")
			kg+=a[k]
		var error:=absf(kg-run.d.production[k])
		balance=maxf(balance,error)
		_ok(error<.001,"сохранение сорта "+C.ICE[k]+" до 1 г")
	_ok(absf(S.weight(run.d.production)-run.d.mined)<.001,"добыча соответствует производству")
	_ok(absf(S.weight(run.d.processed)-run.d.melted)<.001,"переработка соответствует плавке")
	_ok(absf(water-run.d.melted)<.001,"баланс воды")
	for machine in run.d.vehicles:
		_ok(S.weight(machine.stock)<=C.VEHICLES[machine.kind][2]*run.value("cargo")+.001,"вместимость кузова "+str(machine.kind))

func _step(n:int=1)->void:
	for q in n:
		if faults:return
		var amount:float=run.d.mined
		if Input.is_action_pressed("primary"):feed_ticks+=1
		if Input.is_action_pressed("secondary"):sweep_ticks+=1
		if absf(fleet.speed)<.01:idle_ticks+=1
		await physics_frame
		frames+=1
		if frames>21000:_ok(false,"ограничение времени")
		var carried:=S.weight(v.stock)
		peak=maxf(carried,peak)
		if run.d.mined>amount:
			touched[frames]=run.d.mined-amount
			_ok(carried<=C.VEHICLES[v.kind][2]*run.value("cargo")+.001,"переполнение в такт выемки")
		if frames%41==0:_check_mass()
		var a:Dictionary=run.d.rail_frame
		if not a.is_empty():best_slack=minf(best_slack,game.route.rails.slack(a,v))

func _snap(name:String)->void:
	if not view:return
	for q in 2:RenderingServer.force_draw(false,1./60.)
	var image:=view.get_texture().get_image()
	_ok(not image.is_empty() and image.save_jpg(folder+name+".jpg",.94)==OK,"снимок "+name)

func _record(label:String,shot:=false)->void:
	var row:Dictionary={"stage":label,"time":run.d.elapsed-at_start.elapsed,"tick":frames,"pos":str(v.pos),
		"speed":fleet.speed,"cleared":run.d.cleared-origin,"mined":run.d.mined-at_start.mined,
		"comb":run.d.comb_kg-at_start.comb_kg,"line":run.d.rail_kg-at_start.rail_kg,
		"paid":paid.size(),"prize":prizes,"money":run.d.money-at_start.money}
	stamps.append(row)
	_check_mass()
	print("%s · %.3f с · № %d · X %.3f, Z %.3f · чисто %d · %.2f кг"%[label,row.time,C.index_at(v.pos.z)+1,v.pos.x,v.pos.z,row.cleared,row.mined])
	if shot:_snap(label)

func _reload(label:String,check_pause:=true)->void:
	if faults:return
	_release()
	_check_mass()
	if check_pause:
		_press("map")
		var before:Dictionary=run.d.duplicate(true)
		_ok(game.ui.page=="map","на паузе открыта карта")
		for q in 43:await physics_frame
		_ok(before==run.d,"карта не двигает партию")
		_press("map")
	if not _ok(game.save_game(),"запись "+label):return
	var saved:Dictionary=run.d.duplicate(true)
	if not _ok(game.begin(true),"загрузка "+label):return
	_relink()
	for key in ["money","mined","sold","processed","production","vehicles","rail_frame","comb_kg","rail_kg","progress","cleared","elapsed","riding","crystals"]:
		_ok(saved[key]==run.d[key],"восстановление "+key)
	loads+=1
	_check_mass()

func _move(z:float,until:float=6.,stop:=false)->void:
	var start:=frames
	while not faults:
		var offset:float=v.pos.z-z
		var speed:float=fleet.speed
		if absf(offset)<=until and (not stop or absf(speed)<.02):break
		if frames-start>3600:_ok(false,"дорога к %.1f, %s"%[z,v.pos]);break
		var off:float=offset-speed*absf(speed)/(2.*run.amount("pilot_brake"))
		var margin:=.49 if stop else 1.
		_key("north",off>margin)
		_key("south",off< -margin)
		await _step()
	_key("north",false)
	_key("south",false)

func _direct(i:int)->void:
	var at:=frames
	await _move(-i*C.STEP)
	var action:=frames
	_key("primary",true)
	while not faults and run.clear_fraction(i)<1.:
		if frames-action>760:_ok(false,"застревание у № %03d"%(i+1));break
		await _step()
	_key("primary",false)
	raw[i]=[frames-at,frames-action]
	_record("№%03d"%(i+1),i==first or i==last)

func _run()->void:
	for i in range(origin,last+1):
		if faults:return
		if run.clear_fraction(i)<1.:await _direct(i)

func _finish()->void:
	if not game or at_start.is_empty():return
	_release()
	var crossed:=0
	var rime:=S.empty()
	var produced:=S.empty()
	var tags:={}
	var water_income:=.0
	var cargo_value:=.0
	var initial_hold:=.0
	var final_hold:=.0
	for j in 6:
		produced[j]=run.d.production[j]-at_start.production[j]
		var price:float=run.price_per_litre(j)
		cargo_value+=produced[j]*price
		water_income+=(run.d.processed[j]-at_start.processed[j])*price
		initial_hold+=(at_start.production[j]-at_start.processed[j])*price
		final_hold+=(run.d.production[j]-run.d.processed[j])*price
	# В контрольных слотах уже куплена автопродажа и нет иных выплат.
	# Несданный остаток оценивается отдельно, в кошельке его пока нет.
	var liquid:float=run.d.money-at_start.money-prizes
	_ok(absf(liquid-water_income)<.01,"деньги равны продажам плюс премии")
	_ok(absf(cargo_value+initial_hold-final_hold-liquid)<.01,"остаток в пути и продажа по сортам")
	for i in range(origin,last+1):
		var state:Dictionary=run.d.cars.get(i,{})
		if run.clear_fraction(i)>=1.:
			crossed+=1
			var k:int=run.ice_kind(i)
			rime[k]+=state.get("rime_kg",.0)
			tags[i]=state.get("finished_by","?")
	if "partial" not in flags:
		_ok(crossed==last+1-origin,"освобождён весь участок %d из %d"%[crossed,last+1-origin])
	_ok(paid.size()==crossed,"ровно одна выплата за вагон")
	_ok(run.d.cleared==origin+crossed,"без посторонних вагонов")
	if method=="direct":_ok(run.d.comb_kg==at_start.comb_kg and run.d.rail_kg==at_start.rail_kg,"прямой путь без автоматики")
	_record("finish",true)
	var seconds:float=run.d.elapsed-at_start.elapsed
	var status:={"method":method,"origin":origin,"first":first,"last":last,"active_seconds":seconds,
		"physics_ticks":frames,"peak":peak,"pressed":pulls,"secondary":calls,"turns":wheels,"drives":moves,
		"primary_s":feed_ticks/60.,"secondary_s":sweep_ticks/60.,"still_s":idle_ticks/60.,"reloads":loads,
		"cuts":touched.size(),"check_count":checks,"balance_error":balance,"money":run.d.money-at_start.money,
		"paid":paid,"prize":prizes,"receipts":liquid,"stock_value":cargo_value,"left_to_sell":final_hold,"initial_unsold":initial_hold,
		"sold":run.d.sold-at_start.sold,"rime":rime,"production":produced,"mined":run.d.mined-at_start.mined,
		"comb":run.d.comb_kg-at_start.comb_kg,"line":run.d.rail_kg-at_start.rail_kg,"slack":best_slack,
		"finishers":tags,"checkpoints":stamps,"stops":raw,"custom":outcome,"faults":faults}
	print("ИТОГ · %s %d–%d · %.3f с · %.3f кг · рельс %.3f · рама %.3f · %d премий, %.0f ₽ · до %.9f кг · %d проверок · %d ошибок"%[method,origin+1,last+1,seconds,status.mined,status.comb,status.line,paid.size(),prizes,balance,checks,faults])
	await _reload("finish")
	status.reloads=loads
	status.faults=faults
	status.check_count=checks
	var log:=FileAccess.open(folder+"results.json",FileAccess.WRITE)
	if _ok(log!=null,"результаты"):
		log.store_string(JSON.stringify(status,"\t"))
		log.close()
	print("Загрузок ",loads,", проверок ",checks,", ошибок ",faults)

func _begin()->void:
	seed(78192)
	if _profile():
		await _step(24)
		at_start=run.d.duplicate(true)
		frames=0
		idle_ticks=0
		_record("start",true)
		if view and "reel" in flags:
			reel=preload("res://tests/drive_record.gd").new()
			reel.begin(method+"_%03d"%(origin+1),600)
			process_frame.connect(reel.sample.bind(view))
		if not faults:await _run()
		if reel:
			reel.stop()
			process_frame.disconnect(reel.sample.bind(view))
			_ok(not reel.bad and reel.written>15,"запись вида из кабины")
		await _finish()
	_release()
	if view:view.queue_free()
	elif game:game.queue_free()
	await process_frame
	await process_frame
	quit(0 if faults==0 else 2)
