extends "res://tests/ui_game.gd"
## Стенд против повторной награды и пропажи последней крошки у рубежа.
## Положение, прежняя выемка и допуск задаются сценарием. Вычитание,
## учёт по сорту, смена детальности, чтение партии и лучи — игровые.
const Ch=S.Chapter
const Line=Ch.RouteLine
const Ice=preload("res://ice/ice.gd")
const Field=Ice.IceField
const Mining=preload("res://core/mining.gd")
const Fixture=preload("res://tests/line_fixture.gd")
const Rails=preload("res://core/rail_frame.gd")
const Hood=preload("res://core/steam_hood.gd")
const WIDE=Vector3(7.5,6.6,5.9)
const OFFSET=Vector3(0.,0.,-120.)
const EPS=.0001
var loads:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	go.call_deferred()

func _fresh(label:String)->void:
	run.save_path="user://frost_"+label+".sav"
	check(scene.begin(),"новая партия "+label)
	scene.open_menu("pause")
	run.d.tools=range(C.TOOLS.size())
	run.d.levels.cargo=3
	for kind in [3,4,5]:
		var cart:=S.device(kind,Vector3(7.+5.*kind,0.,0.),run.d.next_id)
		cart.vehicle=true
		run.d.next_id+=1
		run.d.vehicles.append(cart)

func _load(seed:bool=false)->void:
	check((run.write_save() if seed else scene.save_game()) and scene.begin(true) and not run.from_backup,"основной файл "+run.save_path)
	scene.open_menu("pause")
	loads+=1

func _balance()->void:
	var sum:=.0
	for k in C.ICE.size():
		var cargo:float=run.d.bag[k]
		for s in run.d.stations+run.d.vehicles:cargo+=s.stock[k]
		check(absf(cargo-run.d.production[k])<EPS,"груз сорта "+str(k))
		sum+=cargo
	check(absf(sum-run.d.mined)<EPS,"весь груз и учтённая добыча")

func _ground(f:Field)->float:
	var amount:=.0
	for value:float in f.values:amount+=value
	return amount*Field.SAMPLE_MASS

func _ray(point:Vector3,layer:int)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.13,point-Vector3.UP*.13,layer)
	return root.world_3d.direct_space_state.intersect_ray(query)

func _seed(cuts:Array)->void:
	# Форма партии до рубежей. Старая игра позволяла снять нос вагона.
	# Все плотности получаются эллипсоидами штатной головки «Вихря».
	var f:=Field.new()
	f.setup(6,C.thickness(6),{})
	for where:Vector3 in cuts:
		var kg:=f.cut((where+OFFSET)-OFFSET,WIDE,run.intake_space(run.vehicle(5)))
		run.charge(C.sort_id(6),kg,"machine")
		run.vehicle(5).stock[C.sort_id(6)]+=kg
	check(not f.cleared and f.progress()>.0,"старая выемка допускается прежним порогом")
	run.d.ice[6]=f.snapshot()
	run.progress(6,f.progress(),"machine")
	run.d.player=OFFSET+Vector3(6.,.01,-4.375)
	run.d.best=6
	for key in ["line","phone_hint","contact_hint","tape_mark"]:run.d.chapter.erase(key)
	_load(true)
	_balance()

func _old_tip()->void:
	_fresh("old_tip")
	_seed([Vector3(2.38,1.98,-8.175991)])
	var ice:Ice=scene.route.fields[6]
	var f:=ice._field
	var row:=f.guard_plane(Ch.NOSE)
	var cell:=Vector3i(9,32,37)
	var key:=cell.x+cell.y*f.stride_y+cell.z*f.stride_z
	var target:=OFFSET+f.origin+Vector3(cell)*Field.STEP
	var initial:=f.initial_kg
	var kept:=f.values.slice(0,row*f.stride_z)
	check(row==cell.z+1 and f.values[key]>=.5 and f.values[key]<.5001,"стык на старом срезе")
	check(not f.loose.has(key),"кристалл в начале связан с пластом")
	for z in [-.5,5.8]:
		check(scene.fleet.extract(run.vehicle(5),6,OFFSET+Vector3(0.,2.4,z),WIDE,1.)>0.,"доступное сечение у старого среза")
	check(f.values.slice(0,row*f.stride_z)==kept,"защищённые узлы старой выемки")
	check(ice.guard_only() and Ch.waiting(run.d,6),"режим ожидания на старом срезе")
	check(not ice.is_clear() and run.clear_fraction(6)<1. and f.left_kg<initial*Field.RESIDUE,"меньше порога изморози")
	check(run.d.cleared==0 and run.d.money==.0 and run.d.ledger.is_empty(),"преждевременная премия")
	check(ice.next_target()==target and absf(_ground(f)-f.left_kg)<EPS,"цель и интеграл")
	ice.flush_mesh()
	await physics_frame
	await physics_frame
	print("№ 007 • старая кромка ",target,"   узел ",cell,"   плотность ",f.values[key],"   осталось ",f.left_kg," кг   ожидание ",Ch.waiting(run.d,6),"   кристалл ",f.loose.has(key),"   луч 8 ",not _ray(target,8).is_empty())
	check(f.loose.has(key) and ice._grains!=null,"крошка различима сразу после отделения")
	check(not _ray(target,8).is_empty() and _ray(target,2).is_empty(),"кристалл доступен прицелу и не блокирует движение")
	var old:=f.loose.duplicate()
	var remaining:=f.left_kg
	for name in ["bot","player","line","wave","machine","shift"]:
		check(scene.route.mine(6,target,Vector3.ONE*.15,10.,name)==.0,"запрет на добычу узла для "+name)
	_load()
	ice=scene.route.fields[6]
	check(ice._field.loose==old and ice.remaining_kg()==remaining,"повторное чтение не меняет тип кромки")
	check(Ch.waiting(run.d,6) and ice.guard_only(),"ожидание до допуска после чтения")
	run.d.chapter.ribbon=true
	Ch.finish(run.d,"switch",false)
	scene.route.release_head()
	check(not Ch.locked(run.d,6) and ice.remaining_kg()==remaining,"разрешение не списывает лёд")
	await physics_frame
	await physics_frame
	var hit:=_ray(target,8)
	check(not hit.is_empty() and hit.collider.get_meta("loose_ice",false),"прицел на кристалле")
	var cut:=.0
	if not hit.is_empty():cut=Mining.new(run).strike(scene.route,hit,Vector3.DOWN,false)
	var rime:float=run.car_data(6).get("rime_kg",0.)
	check(cut>.0 and absf(cut+rime-remaining)<EPS and absf(run.d.mined+rime-initial)<EPS,"отдельный учёт изморози")
	check(run.d.cleared==1 and run.d.money>0. and run.d.ledger.size()==1,"единственная премия после допуска")
	_balance()
	print("№ 007 • взято ",cut," кг, изморозь ",rime," кг, премия ",run.d.money)

func _old_nose()->void:
	_fresh("old_nose")
	_seed([Vector3(0.,2.4,-3.97),Vector3(0.,2.4,3.55),Vector3(0.,2.4,8.5)])
	var ice:Ice=scene.route.fields[6]
	print("№ 007 • старая выемка до провода   осталось ",ice.remaining_kg()," кг   только рубеж ",ice.guard_only(),"   ожидание ",Ch.waiting(run.d,6))
	check(ice.guard_only() and Ch.waiting(run.d,6),"старый вагон у рубежа не требует пустого удара")
	check(run.d.cleared==0 and run.d.ledger.is_empty(),"нет оплаты за чтение")
	var remaining:=ice.remaining_kg()
	for start in [4,0,20]:
		# Та же партия. Приближение, дальняя модель и бригадный
		# расчёт вне загруженных секций независимо читают один срез.
		run.d.player=Vector3(6.,.01,-20.*start)
		run.d.chapter.line.held.clear()
		_load(true)
		ice=scene.route.field_for_worker(6)
		check(ice.guard_only() and Ch.waiting(run.d,6),"восстановление зоны "+str(start))
		check(ice.remaining_kg()==remaining,"остаток не меняется с расстоянием")
		_balance()

func _loose()->void:
	# Два искусственных узла. Обе крупинки частично собраны вручную
	# до появления рубежей. Их плотность ниже изоповерхности.
	_fresh("grains")
	var i:=107
	var f:=Field.new()
	f._layout(C.thickness(i))
	f.values.resize(f.stride_z*f.dimensions.z)
	var cells:=[Vector3i(f.stride_y/2+12,12,15),Vector3i(f.stride_y/2+12,12,19)]
	for c:Vector3i in cells:
		f.values[c.x+c.y*f.stride_y+c.z*f.stride_z]=.73
	f.initial_kg=_ground(f)
	f.left_kg=f.initial_kg
	f.modified=true
	f.index_signs()
	var g:=Field.new()
	g.setup(i,C.thickness(i),f.snapshot())
	for c:Vector3i in cells:
		var kg:=g.cut(g.origin+Vector3(c)*Field.STEP,Vector3.ONE*.2,.192)
		run.charge(C.sort_id(i),kg,"player")
		run.d.bag[C.sort_id(i)]+=kg
	run.d.ice[i]=g.snapshot()
	run.progress(i,g.progress(),"player")
	var ice:Ice=scene.route.field_for_worker(i)
	check(ice._field.loose.size()==2 and ice._field.open_cell(0)==ice._field.signs.size(),"только две крупинки без твёрдой поверхности")
	var front:=Vector3(0.,0.,-20.*i)+f.origin+Vector3(cells[0])*Field.STEP
	var back:=Vector3(0.,0.,-20.*i)+f.origin+Vector3(cells[1])*Field.STEP
	check(ice.next_target()==back and not ice.guard_only(),"первой выбрана открытая крошка")
	var part:=ice.remaining_kg()*.5
	var room:=part-.000004
	var slice:float=scene.route.mine(i,back,WIDE,room,"bot")
	run.vehicle(5).stock[C.sort_id(i)]+=slice
	check(slice==room and not Ch.waiting(run.d,i),"остаются доступные четыре миллиграмма")
	_load()
	ice=scene.route.field_for_worker(i)
	check(ice.next_target()==back and not ice.guard_only(),"цель после записи четырёх миллиграммов")
	var hand:=Mining.new(run)
	var before:float=S.weight(run.d.bag)
	var last:=hand.strike(scene.route,{"ramp_id":i,"position":back,"normal":Vector3.RIGHT},Vector3.LEFT,true)
	print("№ 108 • последние ",last," кг, в рюкзаке прибавилось ",S.weight(run.d.bag)-before," кг, за рубежом осталось ",ice.remaining_kg()," кг")
	check(absf(last-.000004)<1.e-7 and absf(S.weight(run.d.bag)-before-last)<1.e-8,"последние миллиграммы в рюкзаке")
	check(Ch.waiting(run.d,i) and ice.guard_only() and ice.next_target()==front,"крупинка за рубежом")
	check(scene.route.mine(i,back,WIDE,500.,"wave")==.0 and run.d.cleared==0 and run.d.money==.0,"волна не преодолела рубеж")
	_load()
	ice=scene.route.field_for_worker(i)
	check(ice.next_target()==front and ice.remaining_kg()>.0 and ice.guard_only(),"защищённая крупинка после загрузки")
	Fixture.clearances(run.d)
	scene.route.release_head()
	slice=scene.route.mine(i,front,WIDE,500.,"bot")
	run.vehicle(5).stock[C.sort_id(i)]+=slice
	check(absf(slice-part)<1.e-7 and run.d.cleared==1 and run.d.ledger.size()==1,"после доступа одна полная оплата")
	_balance()

func _echo()->void:
	# Обе половины импульса проходят через плоскость ограждения.
	# За ней у каждого борта остаётся сосед крайнего открытого узла.
	_fresh("echo")
	var i:=43
	var f:=Field.new()
	f._layout(C.thickness(i))
	f.values.resize(f.stride_z*f.dimensions.z)
	var row:=ceili((Ch.NOSE-f.origin.z)/Field.STEP)
	var side:=Vector3i(f.stride_y/2+13,12,row)
	for x in [side.x,side.x-26]:
		for z in [row-1,row]:f.values[x+side.y*f.stride_y+z*f.stride_z]=.8
	f.initial_kg=_ground(f)
	f.left_kg=f.initial_kg
	f.modified=true
	f.index_signs()
	run.d.ice[i]=f.snapshot()
	var ice:Ice=scene.route.field_for_worker(i)
	var point:=ice.position+f.origin+Vector3(side)*Field.STEP
	run.d.permits.echo=true
	run.d.tool=8
	var hand:=Mining.new(run)
	var kg:=hand.strike(scene.route,{"ramp_id":i,"position":point,"normal":Vector3.RIGHT},Vector3.UP,true)
	check(hand.reflected>.0 and absf(kg-2.*hand.reflected)<EPS,"добыча отражённой волной")
	check(absf(kg*2.-f.initial_kg)<EPS and absf(run.d.manual-kg)<EPS,"учтены только открытые узлы")
	check(ice._field.loose.size()==2 and ice.guard_only() and Ch.waiting(run.d,i),"две крошки за ограждением")
	check(ice._field.values.slice(0,row*f.stride_z)==f.values.slice(0,row*f.stride_z),"отражение не затронуло охраняемый ряд")
	check(run.d.cleared==0 and run.d.ledger.is_empty(),"волна без досрочной оплаты")
	_balance()
	print("№ 044 • импульс ",kg-hand.reflected," кг, отражение ",hand.reflected," кг, две защищённые крупинки ",ice.remaining_kg()," кг")

func _hand(i:int,ice:Ice,tool:int,alternate:bool)->float:
	# Попадание на доступной кромке. Ось уходит под углом за рубеж.
	var p:=ice.next_target()
	var normal:=Vector3.LEFT if p.x<.0 else Vector3.RIGHT
	var hit:={"ramp_id":i,"position":p,"normal":normal}
	run.d.tool=tool
	var hand:=Mining.new(run)
	var kg:=hand.strike(scene.route,hit,(-normal+Vector3(.0,-.13,-.37)).normalized(),alternate)
	var got:=S.move_stock(run.d.bag,run.vehicle(5).stock,run.intake_space(run.vehicle(5)))
	check(kg<=run.value("bag") and absf(kg-got)<1.e-8,"масса ручного удара "+str(tool))
	return kg

func _frame_cut(i:int,point:Vector3,shape:Vector3,source:String,cap:=INF)->float:
	# Проверяем также вычитание на уровне общей головки. На самом
	# пути автоматика не должна включать раму без допуска.
	var vessel:Dictionary=run.vehicle(5)
	var room:=minf(cap,run.intake_space(vessel))
	var kg:float=scene.route.mine(i,point,shape,room,source)
	vessel.stock[run.ice_kind(i)]+=kg
	check(kg>=.0 and kg<=room,"вместимость головки "+source)
	return kg

func _guarded(i:int)->float:
	var ice:Ice=scene.route.field_for_worker(i)
	var f:=ice._field
	var size:=f.guard_plane(Ch.NOSE)*f.stride_z
	var region:=f.values.slice(0,size)
	var tag:="№ %03d"%(i+1)
	var start:float=run.d.mined
	check(Ch.locked(run.d,i) and not Ch.waiting(run.d,i),tag+" в начале доступен борт")
	var center:=Vector3(.0,2.4,-20.*i)
	var stop:=center+Vector3.FORWARD*9.1
	check(_frame_cut(i,stop,Vector3.ONE*.41,"line")==.0,tag+" полностью за рубежом")
	var positive:=0
	for tool in C.TOOLS.size():
		for alt in [false,true]:
			if _hand(i,ice,tool,alt)>.0:positive+=1
			check(f.values.slice(0,size)==region,tag+" защита от "+C.TOOLS[tool][0])
	check(positive==2*C.TOOLS.size(),tag+" оба режима каждого инструмента")
	for k in [3,4,5]:
		var before:=S.weight(run.vehicle(k).stock)
		var n:float=scene.fleet.work(run.vehicle(k),i,false,true)
		check(n>.0 and absf(S.weight(run.vehicle(k).stock)-before-n)<EPS,tag+" техника "+str(k))
		check(f.values.slice(0,size)==region,tag+" закрытая часть при работе техники")
	# Малый лимит, очень большая головка, затем несколько полных сечений.
	# Так проверяется и ускоренный поиск радиуса под заданную массу.
	var amount:=_frame_cut(i,ice.next_target(),Rails.CUT,"line",.003)
	check(amount>.0 and amount<=.003,tag+" трёхграммовый предел")
	for step in 18:
		if Ch.waiting(run.d,i):break
		var aim:=ice.next_target()
		if step%3==0:
			amount=scene.fleet.extract(run.vehicle(5),i,aim,Hood.NARROW,1.,true,false)
		elif step%3==1:
			amount=_frame_cut(i,aim,Rails.CUT,"line")
		else:
			amount=_frame_cut(i,aim,WIDE,"bot")
		check(amount>.0,tag+" есть следующая выемка без пустых ударов")
		if amount<=.0:break
	check(Ch.waiting(run.d,i) and ice.guard_only(),tag+" готов к переключению")
	var residue:float=run.d.mined
	if i==487:
		var v:Dictionary=run.vehicle(5)
		var old:Vector3=v.pos
		for offset in [8.,.0,-7.]:
			v.pos=Vector3(7.,0.,center.z+offset)
			var real:float=scene.fleet.work(v,i,true)
			check(real==.0,"поперечная фреза над пустым пролётом")
			print(tag," • поперечная фреза после ожидания z=",offset," м • ",real," кг")
		v.pos=old
	_frame_cut(i,center,Vector3.ONE*24.,"shift")
	var dust:float=run.d.mined-residue
	check(dust==.0,tag+" невидимая изморозь после перехода в ожидание")
	check(_frame_cut(i,center,Vector3.ONE*24.,"wave")==.0,tag+" повтор после всех доступных узлов")
	check(not f.cleared and f.values.slice(0,size)==region,tag+" общий и локальный пороги не затронули защищённые ячейки")
	var left:=ice.remaining_kg()
	var error:=absf(_ground(f)-left)
	check(error<EPS and absf(ice.total_kg()-left-(run.d.mined-start))<EPS,tag+" интеграл плотности")
	check(left>.0 and run.clear_fraction(i)<1. and run.d.cleared==0 and run.d.money==.0 and run.d.ledger.is_empty(),tag+" досрочная премия")
	print(tag," • сорт ",C.sort_id(i),"   толщина ",C.thickness(i)," м   ручные ",positive,"/20   добыто %.6f кг, вне поверхности %.6f кг, за рубежом %.6f кг, погрешность %.9f кг"%[run.d.mined-start,dust,left,error])
	_balance()
	return left

func _permit(step:int)->void:
	var d:Dictionary=run.d
	var v:Dictionary=d.chapter
	match step:
		0:
			v.ribbon=true
			Ch.finish(d,"switch",false)
		1:
			for i in [6,20]:Ch.expose(d,i,"bot",true)
			Ch.finish(d,"phone",false)
		2:
			Ch.expose(d,65,"bot",true)
			v.receiver=1
			v.tape_mark=Ch.Wire.CALL_MARK
			Ch.finish(d,"exchange",false)
		_:
			v.line.done=step-2
			Line.record(d,step)
	scene.route.release_head()
	check(Ch.limit(d)==Line.END[step+1],"следующий рубеж "+str(step+1))

func _series()->void:
	_fresh("series")
	run.d.permits.echo=true
	var remains:={}
	var strains:={}
	var initial:=.0
	var frost:=.0
	# Дополнительно к первой машине за каждым рубежом проверяем
	# тонкие и толстые поля, полярный лёд и сам локомотив.
	for i in [6,7,8,38,43,44,107,151,209,255,320,369,433,487,499]:
		remains[i]=_guarded(i)
		initial+=scene.route.field_for_worker(i).total_kg()
		strains[C.sort_id(i)]=true
	check(strains.size()==6,"шесть сортов")
	_load()
	_balance()
	for i in remains:
		var ice:Ice=scene.route.field_for_worker(i)
		check(ice.remaining_kg()==remains[i] and ice.guard_only() and Ch.waiting(run.d,i),"ограждение после загрузки "+str(i+1))
	for step in Line.LAST:
		var mined:float=run.d.mined
		var paid:float=run.d.money
		_permit(step)
		check(run.d.mined==mined and run.d.money==paid,"расход и оплата только по факту "+str(step))
		for i in remains:
			if run.clear_fraction(i)>=1.:continue
			var ice:Ice=scene.route.field_for_worker(i)
			check(ice.remaining_kg()==remains[i],"открытие не снимает массу "+str(i+1))
			if i>=Ch.limit(run.d):
				check(Ch.waiting(run.d,i) and ice.guard_only(),"за следующим рубежом "+str(i+1))
				continue
			check(not Ch.waiting(run.d,i) and not ice.guard_only(),"доступ к остатку "+str(i+1))
			var count:int=run.d.cleared
			var sum:float=run.d.mined
			for try_cut in 8:
				if run.clear_fraction(i)>=1.:break
				check(scene.fleet.work(run.vehicle(5),i,false,true)>.0,"штатная головка после допуска "+str(i+1))
			var rime:float=run.car_data(i).get("rime_kg",.0)
			frost+=rime
			check(absf(run.d.mined-sum+rime-remains[i])<EPS,"изморозь вне груза "+str(i+1))
			check(run.d.cleared==count+1 and run.d.ledger.size()==count+1,"одна отметка "+str(i+1))
			var earnings:float=run.d.money
			check(scene.route.mine(i,Vector3(0.,2.,-20.*i),Vector3.ONE*30.,1.e5,"bot")==.0 and run.d.money==earnings,"повтор после расчистки "+str(i+1))
		_balance()
	_load()
	check(run.d.cleared==remains.size() and run.d.ledger.size()==remains.size(),"выплаты после повторного чтения")
	check(absf(run.d.mined+frost-initial)<EPS,"интеграл по всем вагонам")
	_balance()
	print("После допуска • ",run.d.cleared," отметок, ",run.d.ledger.size()," выплат, ",run.d.money," ₽, добыто ",run.d.mined," кг, изморозь ",frost," кг, всего ",initial," кг")

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	scene.prefs.save_path="user://frost.cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	print("Изолированный профиль ",OS.get_user_data_dir())
	await _old_tip()
	_old_nose()
	_loose()
	_echo()
	_series()
	scene.queue_free()
	await frames(7)
	print("Рубежи • проверок ",good," загрузок ",loads," ошибок ",bad)
	quit(1 if bad else 0)
