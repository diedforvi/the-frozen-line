extends SceneTree
## Повторяемое сравнение двух проездов по каждой копии состояния.
## Команды запуска и имена контрольных файлов — в fleet/README.md.
const Gauge=preload("res://ui/gauge.gd")
const PAIRS=[
	[138,145,"frame"],[175,184,"comb"],[256,266,"frame"],[320,331,"comb"],[412,421,"frame"]
]
# Сокращённая серия воспроизводит пять прежних пар. Полная берёт
# фактические границы из игры для выбранного в контрольной точке ротора.
static func route_pairs()->Array:
	if "all" not in OS.get_cmdline_user_args():return PAIRS
	var pairs:=[]
	var arms=preload("res://core/rail_frame.gd")
	var racks=preload("res://core/comb.gd")
	for i in arms.POSTS:
		if i>=100:pairs.append([i,i+arms.reach(i,9),"frame"])
	for lane in racks.LANES:pairs.append([lane[0],lane[1],"comb"])
	pairs.sort_custom(func(a,b):return a[0]<b[0])
	return pairs

var failures:=0
var checks:=0
var count:=0
var max_kg:=.0
var max_price:=.0
var full:=.0
var run_time:=.0
var output:=[]

func _test(yes:bool,note:String)->bool:
	checks+=1
	if not yes:
		failures+=1
		printerr("Ошибка · ",note)
	return yes

func _read(mode:String,first:int,last:int,tag:String)->Dictionary:
	var path:="user://tech_ride/%s_%03d_%03d_%s/results.json"%[mode,first,last,tag]
	if not _test(FileAccess.file_exists(path),"нет записи "+path):return {}
	var item=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not _test(item is Dictionary and item.get("faults",-1)==0 and item.get("reloads",0)>=1,path):return {}
	_test(item.balance_error<.001,"погрешность массы в "+path)
	_test(item.paid.size()==last-first+1,"одна премия на вагон в "+path)
	_test(item.method==mode and item.origin==first and item.first==first and item.last==last,"исходная точка "+path)
	return item

func _pair(first:int,last:int,kind:String,baseline:bool)->void:
	var manual:=_read("direct",first,last,"check")
	var special:=_read(kind,first,last,"check")
	if manual.is_empty() or special.is_empty():return
	if baseline:
		var old:=_read("direct",first,last,"before")
		if old.is_empty():return
		_test(old.stops==manual.stops,"нет замедления и сдвига прямых ударов")
		for value in ["mined","sold","prize","money","active_seconds"]:
			_test(absf(old[value]-manual[value])<.001,"не изменился прямой маршрут · "+value)
	for k in 6:
		var a:float=manual.production[k]+manual.rime[k]
		var b:float=special.production[k]+special.rime[k]
		var diff:=absf(a-b)
		max_kg=maxf(max_kg,diff)
		_test(diff<.001,"сорт %d и физическая изморозь у № %03d, разница %.6f кг"%[k,first+1,diff])
	for sample in [manual,special]:
		var expected:float=sample.stock_value+sample.initial_unsold-sample.left_to_sell+sample.prize
		var money:=absf(sample.money-expected)
		max_price=maxf(max_price,money)
		_test(money<.01,"касса, остатки в кузове и одноразовые премии")
	_test(manual.paid==special.paid,"совпали премии по номерам")
	_test(manual.line==0. and manual.comb==0. and manual.secondary==0.,"штатная расчистка")
	_test(special.active_seconds<manual.active_seconds,"польза с учётом дороги")
	_test(special.secondary>=1 and special.pressed+special.secondary<manual.pressed,"меньше повторных включений")
	var channel:String="line" if kind=="frame" else "comb"
	_test(special[channel]>0. and special[channel]<=special.mined+.001,"собственный объём механизма")
	for i in range(first,last+1):
		_test(manual.finishers.get(str(i),"")=="machine","исходный исполнитель")
		_test(special.finishers.get(str(i),"")==("line" if kind=="frame" else "machine"),"исполнитель после пуска")
	if kind=="comb":_test(special.custom.pulses==(last+1-first)*5,"контакты зубьев")
	count+=last-first+1
	full+=manual.active_seconds
	run_time+=special.active_seconds
	output.append({"start":first+1,"end":last+1,"method":kind,"regular":manual,"alternative":special})
	print("№ %03d–%03d · %.2f с → %.2f с, нажатий мыши %d → %d, премия %.0f ₽"%[first+1,last+1,
		manual.active_seconds,special.active_seconds,manual.pressed,special.pressed+special.secondary,manual.prize])

func _cab_notice()->void:
	# Никаких изменений партии. Проверяем развилку самой подсказки.
	var d:={"won":false,"chapter":{"panel":true,"answer":false,"exchange":false,"line":{"done":0}}}
	var chapter:Script=load("res://core/chapter.gd")
	if not chapter.has_method("step"):
		_test(Gauge.cab_finish_text(d,"J")=="J   Дело Ильи","первая подсказка")
		d.chapter.answer=true
		_test(Gauge.cab_finish_text(d,"J")=="J   Дело Ильи","ответ без завершения дела")
		d.chapter.exchange=true
		_test(Gauge.cab_finish_text(d,"J")=="Ключ в кабине № 500","допуск к пуску")
		d.won=true
		_test(Gauge.cab_finish_text(d,"J")=="Состав свободен","завершённый рейс")
		return
	_test(Gauge.cab_finish_text(d,"C")=="C   Связь с бригадой","первая подсказка")
	d.chapter.answer=true
	_test(Gauge.cab_finish_text(d,"C")=="C   Связь с бригадой","ответ без завершения дела")
	d.chapter.exchange=true
	_test(Gauge.cab_finish_text(d,"C")!="Ключ в кабине № 500","связь у локомотива ещё не проверена")
	d.chapter.line.done=7
	_test(Gauge.cab_finish_text(d,"C")=="Ключ в кабине № 500","допуск к пуску")
	d.won=true
	_test(Gauge.cab_finish_text(d,"C")=="Состав свободен","завершённый рейс")

func _initialize()->void:
	_cab_notice()
	if "cab" in OS.get_cmdline_user_args():
		print("Прибор, проверок %d, ошибок %d"%[checks,failures])
		quit(2 if failures else 0)
		return
	var baseline:="baseline" in OS.get_cmdline_user_args()
	for item in route_pairs():_pair(item[0],item[1],item[2],baseline)
	print("Сравнение · вагонов ",count," · прямой путь ",full," с, специальные участки ",run_time," с")
	print("До %.9f кг с учётом изморози, %.9f ₽ по кассе, проверок %d, ошибок %d"%[max_kg,max_price,checks,failures])
	if failures==0:
		var checked:=checks
		var f:=FileAccess.open("user://tech_ride/comparison.json",FileAccess.WRITE)
		if _test(f!=null,"запись сводной таблицы"):
			f.store_string(JSON.stringify({"seconds":[full,run_time],"count":count,"checks":checked,"mass":max_kg,"money":max_price,"pairs":output},"\t"))
			f.close()
	quit(0 if failures==0 else 2)
