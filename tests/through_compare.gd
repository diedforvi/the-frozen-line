extends SceneTree
## Независимая сверка двух уже пройденных маршрутов от одного сохранения
## с «Эхо» или ротором. Оба запуска end_to_end должны получить флаг forks.
## Аргумент classic проверяет одну отложенную ветвь из старого пакета.
## Исходные партии открываются только на чтение.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const STOPS=[1,32,100]
const ACTIONS=["breaker","handset","patch_jack"]
var errors:=[]
var checks:=0
var source:={}
var first_route:=[]
var first_mass:=[]
var classic:=false
const Dispatch=preload("res://tests/through_line.gd")

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	call_deferred("_run")

func _require(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors.append(msg)
		if errors.size()<16:printerr("Ошибка сверки   ",msg)

func _load(slot:String)->Dictionary:
	var run:=S.new()
	run.save_path="user://"+slot+".sav"
	var loaded:=run.load_save() and not run.from_backup
	_require(loaded,"нет основного файла "+slot)
	return run.d if loaded else {}

func _table(file:String)->Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://"+file+".json"))
	_require(data is Dictionary,"нет таблицы "+file)
	return data if data is Dictionary else {}

func _sorts(d:Dictionary)->float:
	var mass:Array=d.processed.duplicate()
	var liquid:float=d.sold
	for k in 6:mass[k]+=d.bag[k]
	for vessel in d.stations+d.vehicles+[d.swift]+d.swift.get("wing",[]):
		liquid+=vessel.get("water",.0)
		for k in 6:mass[k]+=vessel.stock[k]
	var largest:=absf(liquid-d.melted)
	for k in 6:
		var change:=absf(d.production[k]-mass[k])
		_require(change<.001,"сорт "+C.ICE[k])
		largest=maxf(largest,change)
	_require(absf(liquid-d.melted)<.001 and absf(S.weight(d.production)-d.mined)<.001,"объём воды и добыча")
	return largest

func _bills(d:Dictionary)->int:
	# Этот сценарий не перепродаёт оборудование. Сравниваем кассу
	# со стоимостью всего купленного по ценам текущего каталога.
	var total:=0
	for id in d.tools:total+=C.TOOLS[id][1]
	for vehicle in d.vehicles:total+=C.VEHICLES[vehicle.kind][1]
	for key in d.levels:
		for n in d.levels[key]:total+=C.UPGRADES[key][3][n]
	for key in d.mods:
		if key in S.Tech.RARE:total+=S.Tech.RARE[key][1]
	for key in d.research:
		for n in d.research[key]:total+=S.P.DB[key][2][n]
	_require(absf(d.earned-d.money-total)<.001,"сумма по каталогам при %d готовых вагонах"%d.cleared)
	return total

func _parked(order:int,kind:int)->void:
	var at:int=Dispatch.CAPS[order]
	var place:int=STOPS[order]
	var file:=_load("detour_return_%03d"%place)
	if file.is_empty():return
	var v:Dictionary=file.chapter
	_require(file.riding==-1 and C.index_at(file.player.z)==place-1 and file.cars[place-1].open,"сохранение в салоне № %03d"%place)
	_require(file.cleared==at and v.return_to==at and v.parked==kind,"точка у прежней машины")
	_require(v.line.visits.size()==order+1 and v.line.base.car==at and v.line.base.vehicle==kind,"положение в момент вызова")
	var located:=false
	for car in file.vehicles:
		if car.kind==kind:
			located=car.active and C.index_at(car.pos.z)==at and car.pos.distance_to(v.line.base.position)<.02
	_require(located,"машина осталась на рабочем участке")
	_require(file.progress[at]>0. and file.progress[at]<1.,"остался лёд для продолжения")
	_bills(file)
	_sorts(file)

func _line(final:Dictionary,summary:Dictionary,early:bool)->void:
	var actual:Array=final.chapter.line.visits
	var answer:Array=summary.line_events
	_require(summary.line_step==10 and actual.size()==10 and summary.history.size()==actual.size() and final.chapter.line.doors,"дело закрыто, ворота проверены")
	if not errors.is_empty():return
	_require(answer.size()==(7 if early else 10) and summary.chapter_jumps==0 and summary.journal_frames==0,"число ответов без журнала")
	_require(final.chapter.line.held.is_empty() and final.chapter.line.done==7,"не осталось защищённых участков")
	_require(final.chapter.line.credits and final.chapter.line.call_done,"прохождение ворот и эпилога")
	var api:Script=S.Chapter
	_require(final.chapter.line.posts.size()==api.RouteLine.POSTS.size() and final.chapter.line.posts.front()==0 and final.chapter.line.queued.is_empty(),"зажжены все опорные точки, первой была почта")
	_require(summary.line_entries==summary.line_inputs,"нет незапрошенного выхода на связь")
	for n in actual.size():
		var seen:Dictionary=actual[n]
		var expected:int=Dispatch.READY[n] if early else Dispatch.CAPS[n]
		_require(seen.stage==n and seen.clear==expected,"порядок и момент действия "+str(n))
		var report:Dictionary=summary.history[n]
		_require(seen.stage==report.stage and seen.clear==report.clear and seen.car==report.car and absf(seen.time-report.time)<.00001,"история после загрузки "+str(n))
	for row in answer:
		var step:=int(row.episode)
		_require(step>=0 and step<actual.size(),"номер этапа")
		if not errors.is_empty():return
		_require(row.guard!=early and row.after==row.start and row.start==actual[step].clear,"состояние при ответе "+str(step))
		_require(row.limit==Dispatch.CAPS[step] and row.mined==0.,"расчистка за ответ не засчитана")
		if not early:
			if step<3:_parked(step,int(row.machine))
			_require(row.attempted==row.limit+1 and row.at==row.attempted,"пробовали идти дальше "+str(step))
			_require(row.fraction>0. and row.fraction<1.,"доступна часть работы "+str(step))

func _path(early:bool)->Dictionary:
	var slot:="route_all_test" if early else "route_detour_test"
	var final:=_load(slot)
	var summary:=_table(slot+"/complete")
	var rotor:=_table(slot+"/route")
	if not errors.is_empty():return {}
	_require(summary.error=="" and rotor.error=="" and summary.en_route==early,"успешный прогон "+slot)
	var modern:bool=summary.get("line_step",-1)>=0
	_require(rotor.physics==60 and rotor.time_scale==1. and rotor.rows.size()==9-source.tool,"частота и шаг покупки")
	if modern:_line(final,summary,early)
	if classic:_require(not modern,"исходный заезд уже на новой версии")
	if not errors.is_empty():return {}
	for key in ["tool","money","mined","sold","earned","trips","hits","elapsed"]:
		_require(absf(summary.initial_state[key]-source[key])<.001,"общий старт "+key)
	var purchase:Dictionary={"frames":0,"earned":0,"trips":0,"extra":0,"price":0}
	if source.tool==8:
		purchase=rotor.rows[0]
		_require(purchase.id==9 and purchase.price==C.TOOLS[9][1] and rotor.expedition.tool==9,"покупка ротора")
		# Поле expedition обновляется и после покупки. Сверяем запись об оплате
		# с первым срезом прохождения, до накопления средств на «Борей».
		var delta:float=purchase.balance-source.money-purchase.earned+purchase.price+purchase.extra
		_require(absf(delta)<.001 and absf(purchase.carry-source.money)<.001,"оплата ротора и модулей")
		_require(absf(summary.steps[0][4]-purchase.balance)<.001 and absf(summary.steps[0][5]-source.sold-purchase.sold)<.001,"касса и продажа сразу после покупки")
	else:
		_require(rotor.expedition.tool==9 and 9 in source.tools,"исходный ротор не куплен повторно")
	_require(final.won and final.ride_played and final.riding==-1 and summary.final_trip.free,"свободная игра")
	_require(summary.motion_midpoint>1. and final.cleared==C.COUNT and final.lit==C.COUNT,"первое движение")
	_require(final.chapter.exchange and final.chapter.receiver==1 and final.chapter.return_to==-1 and not final.chapter.crew_hold,"состояние линии")
	_require(final.chapter.first_log==[0] and final.first_ramp,"первый личный пуск и выплата за трап")
	_require(summary.stops.size()==C.COUNT and summary.chapter_visits.size()==3,"число участков и личных визитов")
	_require(summary.chapter_jumps==(0 if early or modern else 4),"переходы по журналу")
	_require(summary.max_error<.001 and summary.water_error<.001,"масса во время прохождения")
	var rime:=S.empty()
	if early:first_route=summary.stops
	for k in C.COUNT:
		_require(final.progress.get(k,.0)==1. and summary.stops[k][0]==k+1,"очередь расчистки № %03d"%(k+1))
		if not early and not modern and not classic and k<C.COUNT-1:
			# До ограждения набор машин, движение и выемка одинаковы.
			# Продажа остатков во время выходов влияет лишь на кассу.
			var a:Array=first_route[k]
			var b:Array=summary.stops[k]
			_require(a.slice(1,4)==b.slice(1,4) and absf(a[4]-b[4])<.001,"сопоставимость № %03d"%(k+1))
		var residue:float=final.cars.get(k,{}).get("rime_kg",-1.)
		_require(residue>=.0,"учтена изморозь № %03d"%(k+1))
		rime[C.sort_id(k)]+=residue
		var amount:float=summary.stops[k][4]+residue
		if early:first_mass.append(amount)
		elif modern:_require(absf(first_mass[k]-amount)<.001,"сумма добычи и остатка № %03d"%(k+1))
	for k in STOPS.size():
		var seen:Dictionary=summary.chapter_visits[k]
		var barrier:int=Dispatch.CAPS[k] if modern else 499
		_require(seen.place==STOPS[k] and seen.done==(STOPS[k] if early else barrier),"время визита № %03d"%STOPS[k])
		_require(seen.action==ACTIONS[k] and seen["return"]==(-1 if early else barrier),"действие и точка возврата")
		_require(seen.hold==(not early and not modern and k<2),"снятие ограждения")
		_require(seen.receiver==(1 if k==2 else -1),"выбор гнезда")
	var largest:=_sorts(final)
	var milestones:=[]
	for cut in [3,76,108,138,175,205,256,320,380,412,470,499]:
		var prefix:="crossing_" if early else "detour_crossing_"
		var file:=_load(prefix+"%03d"%cut)
		if file.is_empty():return {}
		var v:Dictionary=file.chapter
		_require(file.cleared==cut and not file.won and not file.ride_played,"срез до отправления "+str(cut))
		if modern:
			var number:=0
			for turn in final.chapter.line.visits:
				if turn.clear<cut or early and turn.clear==cut:number+=1
			var api:Script=S.Chapter
			_require(api.step(file)==number and v.line.visits.size()==number,"этап после загрузки "+str(cut))
			for j in number:_require(v.line.visits[j]==final.chapter.line.visits[j],"событие сохранено "+str(j))
		else:_require(v.panel==early and v.answer==(early and cut>=32) and v.exchange==(early and cut>=100),"срез дела "+str(cut))
		for node in S.Chapter.Wire.BAYS:
			if node<cut:_require(v.trace.has(node),"муфта после расчистки № %03d"%(node+1))
		largest=maxf(largest,_sorts(file))
		_bills(file)
		milestones.append({"cleared":cut,"panel":v.panel,"answer":v.answer,"exchange":v.exchange,"trace":v.trace,"money":file.money,"elapsed":file.elapsed})
	_require(absf(final.mined-final.sold)<.001 and absf(final.money-summary.now.money)<.001,"окончательный расчёт")
	_require(absf(summary.now.elapsed-final.elapsed-24./rotor.physics)<.00001,"последние такты после загрузки")
	var state:={"seconds":summary.seconds,"active":summary.now.elapsed-source.elapsed,"elapsed":summary.now.elapsed,"saved_at":final.elapsed,
		"story":summary.chapter_time,"story_active":summary.chapter_active,"jumps":summary.chapter_jumps,
		"earned":final.earned,"cash":final.money,"spent":_bills(final),"sales":final.sold,
		"produced":final.production,"processed":final.processed,"rime":rime,"rime_engine":final.cars[499].rime_kg,
		"movement":summary.motion_midpoint,"engine_time":summary.stops[499][2]/rotor.physics,
		"events":summary.get("line_events",[]),"history":summary.get("history",[]),"inputs":summary.get("line_inputs",0),
		"visits":summary.chapter_visits,"milestones":milestones,"loads":summary.loads,"inventory":summary.checked_sorts,
		"rotor":{"seconds":purchase.frames/rotor.physics,"earned":purchase.earned,"trips":purchase.trips,"paid":purchase.extra+purchase.price},
		"max_error":maxf(largest,maxf(summary.max_error,summary.water_error))}
	print(slot,"    %.3f с всего    %.3f с на дело    %.2f ₽    %.3f кг"%[state.seconds,state.story,state.cash,state.sales])
	return state

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var profile:="mixedEight" if FileAccess.file_exists("user://expedition_mixedEight.sav") else "mixedChapter"
	if not args.is_empty() and args[0]!="classic":profile=args[0]
	classic="classic" in args
	if not profile.is_valid_identifier():quit(2);return
	source=_load("expedition_"+profile)
	_require(not source.is_empty() and source.tool in [8,9],"начальный профиль с «Эхо» или ротором")
	if not errors.is_empty():quit(1);return
	_bills(source)
	_sorts(source)
	if classic:
		var previous:=_path(false)
		if previous.is_empty():quit(1);return
		_save({"profile":profile,"classic":previous})
		return
	var regular:=_path(true)
	if regular.is_empty():quit(1);return
	var late:=_path(false)
	if regular.is_empty() or late.is_empty():quit(1);return
	_require(regular.rotor==late.rotor,"одинаковый путь до ротора")
	_require(absf(regular.spent-late.spent)<.001,"сопоставимые вложения")
	for k in 6:
		var whole:float=regular.produced[k]+regular.rime[k]
		_require(absf(whole-late.produced[k]-late.rime[k])<.001,"одинаковая исходная масса сорта "+C.ICE[k])
	var differences:={}
	for key in ["seconds","active","story","story_active","jumps","earned","cash","sales","loads","engine_time","rime_engine"]:
		differences[key]=late[key]-regular[key]
	print("Поздний маршрут минус обычный    ",differences)
	_save({"profile":profile,"route":regular,"late":late,"late_minus_route":differences})

func _save(record:Dictionary)->void:
	record.checks=checks
	record.errors=errors
	var path:="user://through_classic.json" if classic else "user://through_comparison.json"
	var output:=FileAccess.open(path,FileAccess.WRITE)
	output.store_string(JSON.stringify(record,"\t"))
	output.close()
	print("Сверок ",checks,"   ошибок ",errors.size())
	quit(0 if errors.is_empty() else 1)
