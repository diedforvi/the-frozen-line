extends SceneTree
## Независимая сверка двух конечных сохранений на одном отрезке после № 108.
## Положить прежнюю точку в user://mach_reference/crossing_108.sav,
## два итога «приводы» и «приводы + кожух» в user://tech_ride/{standard,long}.sav,
## а таблицы рядом под именами {standard,long}_{complete,drives}.json.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const H=preload("res://core/steam_hood.gd")
const Pair=preload("res://core/twin_head.gd")
const OUT="user://tech_ride/"
const N=108
var checks:=0
var faults:=0
var initial
var largest:=0.
var cash_error:=0.

func _test(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		faults+=1
		if faults<12:printerr("Ошибка сверки · ",msg)
	return ok

func _open(path:String):
	var run:=S.new()
	run.save_path=path
	if not _test(run.load_save() and not run.from_backup,"основной файл "+path):return null
	return run

func _json(file:String)->Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string(OUT+file+".json"))
	return data if _test(data is Dictionary,"сводные данные "+file) else {}

func _sum(d:Dictionary,part:String)->float:
	var amount:=0.
	for plant in d.stations+d.vehicles:amount+=plant.get(part,0.)
	return amount

func _tour(tag:String,want:bool)->Dictionary:
	var game=_open(OUT+tag+".sav")
	var a:=_json(tag+"_complete")
	var b:=_json(tag+"_drives")
	if game==null or a.is_empty() or b.is_empty():return {}
	var d:Dictionary=game.d
	var start:Dictionary=initial.d
	_test(a.won and a.ride and a.final_trip.free and a.line_step==10 and a.line_events.size()==7 and a.loads>=1,"все выходы на связь до запуска")
	_test(d.won and d.ride_played and d.cleared==C.COUNT and d.riding==-1 and S.Chapter.may_start(d),"свободная игра после загрузки")
	_test(a.error.is_empty() and b.fault.is_empty() and a.max_error<.001 and a.water_error<.001,"баланс во время игры")
	_test(absf(a.initial_state.money-start.money)<.001 and absf(a.initial_state.mined-start.mined)<.001 and absf(a.initial_state.elapsed-start.elapsed)<.001,"начало партии")
	_test(absf(a.final_trip.cash-d.money)<.001 and absf(a.final_trip.sold-d.sold)<.001,"сохранение и сводка")
	var both:bool=want and "duet" in OS.get_cmdline_user_args()
	var expected:int=(20 if want else 14)+(Pair.SECTORS.size() if both else 0)
	_test(b.first==N and b.premiums==C.COUNT-N and b.sections.size()==expected,"число механизмов и премий")
	if both:
		_test(b.pairs==24 and b.coupled_kg>0. and d.tandem.is_empty(),"парные пуски и состояние приводов")
	var rime:=S.empty()
	var prize:=0
	var rows:={}
	var typed:={}
	for e in b.sections:
		_test(e.manual.is_empty() and e.premiums==e.last-e.first+1,"полный проход механизма № %03d"%e.first)
		for no in range(int(e.first),int(e.last)+1):
			_test(not rows.has(no),"повторный механизм")
			rows[no]=e.type
		typed[e.type]=typed.get(e.type,0)+1
	var quick:=0
	var longest:=0
	var seq:=0
	var prev:=-1
	var series:=[]
	for row in a.stops:
		var no:=int(row[0])
		_test(no>prev and not rows.has(no),"повторная обычная остановка")
		rows[no]="обычная"
		var short:bool=row[3]<=120
		if not short or no!=prev+1:
			if seq>=10:series.append([prev+1-seq,prev,seq])
			seq=0
		if short:
			seq+=1
			quick+=1
			longest=maxi(longest,seq)
		prev=no
	if seq>=10:series.append([prev+1-seq,prev,seq])
	for i in range(N,C.COUNT):
		var state:Dictionary=d.cars.get(i,{})
		_test(rows.has(i+1) and d.progress.get(i,.0)>=1.,"готов № %03d"%(i+1))
		if Pair.zone(i)>=0:
			_test(rows.get(i+1,"")==("Скоба" if both else "обычная"),"выбранный режим у муфты № %03d"%(i+1))
		for pair in H.HALLS:
			if i>=pair[0] and i<=pair[1]:
				_test(rows.get(i+1,"")==("Кожух" if want else "обычная") and state.get("finished_by","")=="machine","оператор № %03d"%(i+1))
		prize+=150+C.zone(i)*155+60*22
		rime[C.sort_id(i)]+=state.get("rime_kg",0.)
	var mass:=S.empty()
	var water:=0.
	for k in 6:
		_test(absf(game.price_per_litre(k)-initial.price_per_litre(k))<.00001,"постоянная цена "+C.ICE[k])
		water+=(d.processed[k]-start.processed[k])*game.price_per_litre(k)
		_test(absf(d.production[k]-d.processed[k])<.001 and absf(a.produced[k]-d.production[k])<.001,"сдан весь объём "+C.ICE[k])
		mass[k]=d.production[k]-start.production[k]+rime[k]
	var received:float=d.money-start.money
	var delivered:float=water+_sum(start,"bill")-_sum(d,"bill")
	var gap:=absf(received-delivered-prize)
	_test(gap<.01 and absf(received-d.earned+start.earned)<.01,"выплаты за воду, премии и касса "+str(gap))
	cash_error=maxf(cash_error,gap)
	_test(absf(d.mined-S.weight(d.production))<.001 and absf(d.mined-d.sold)<.001,"суммарный физический выход")
	print(tag," · ",a.stops.size()," обычных, ",quick," до двух секунд · ",a.seconds," с · ",d.money," ₽ · ",d.sold," л")
	return {"frames":a.now.frames,"seconds":a.seconds,"stops":a.stops.size(),"short":quick,"max":longest,"series10":series,"mechanisms":typed,"volume":d.sold,"cash":d.money,"premiums":prize,"income":delivered,"production":d.production,"rime":rime,"ice":mass,"loaded":a.loads}

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	initial=_open("user://mach_reference/crossing_108.sav")
	if initial==null:
		quit(2)
		return
	_test(initial.d.cleared==N,"номер исходной точки")
	var a:=_tour("standard",false)
	var b:=_tour("long",true)
	if a.is_empty() or b.is_empty():
		quit(2)
		return
	var diff:=[]
	for k in 6:
		var error:=absf(a.ice[k]-b.ice[k])
		largest=maxf(largest,error)
		diff.append(b.production[k]-a.production[k])
		_test(error<.001,"снятый лёд и наледь "+C.ICE[k]+" · "+str(error))
	var changed:=0
	for span in H.HALLS:changed+=span[1]+1-span[0]
	if "duet" in OS.get_cmdline_user_args():
		for span in Pair.SECTORS:changed+=span[1]+1-span[0]
	_test(a.seconds>b.seconds and a.short>b.short and a.stops-b.stops==changed,"сокращение обычных остановок")
	if not faults:
		var f:=FileAccess.open(OUT+"hood_finish.json",FileAccess.WRITE)
		if _test(f!=null,"запись сводки"):
			f.store_string(JSON.stringify({"from":N+1,"to":C.COUNT,"checks":checks,"standard":a,"long":b,"mass_error":largest,"money_error":cash_error,"saved":a.seconds-b.seconds,"ice":C.ICE,"production_change":diff},"\t"))
			f.close()
	print("Проверок %d · ошибок %d · отклонения %.9f кг и %.9f ₽"%[checks,faults,largest,cash_error])
	quit(2 if faults else 0)
