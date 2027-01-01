extends "res://tests/tech_ride.gd"
## Сравнение после разгрузки. В исходных партиях работает автопродажа.
## На каждом финише заново загружаем копию и дожидаемся последней выплаты.
const Compare=preload("res://tests/tech_compare.gd")

func _settle(kind:String,a:int,b:int)->Dictionary:
	first=a
	last=b
	method=kind
	folder="user://tech_ride/%s_%03d_%03d_check/"%[method,first,last]
	var path:=folder+"ride.sav"
	var entry:=folder+"results.json"
	var copy:=folder+"unloaded.sav"
	if not _ok(FileAccess.file_exists(path) and FileAccess.file_exists(entry),"нет финиша "+path):return {}
	var before:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(entry))
	if not _ok(before.faults==0 and before.reloads>=1 and before.paid.size()==last-first+1,"успешный финиш"):return {}
	if not _ok(DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(copy))==OK,"копия финиша"):return {}
	game.prefs.save_path=folder+"prefs.cfg"
	run.save_path=copy
	if not _ok(game.begin(true),"загрузка "+path):return {}
	_relink()
	if not _ok(run.d.cleared==last+1 and run.d.riding==5 and run.d.rail_frame.is_empty(),"«Вихрь» после финиша"):return {}
	_check_mass()
	var initial:Dictionary=run.d.duplicate(true)
	var price:=.0
	for k in 6:
		price+=(initial.production[k]-initial.processed[k])*run.price_per_litre(k)
	_ok(absf(price-before.left_to_sell)<.01,"стоимость остатка при загрузке")
	var left:=maxf(.0,initial.mined-initial.sold)
	for tick in 2400:
		if faults or run.d.mined-run.d.sold<.001:break
		await _step()
	var delay:float=run.d.elapsed-initial.elapsed
	var cash:float=run.d.money-initial.money
	var total:float=cash+before.money
	var time:float=delay+before.active_seconds
	_check_mass()
	_ok(absf(run.d.mined-run.d.sold)<.001,"распродан весь остаток")
	for key in ["cleared","production","mined","rail_kg","comb_kg","crystals"]:
		_ok(run.d[key]==initial[key],"при ожидании прежнее значение "+key)
	_ok(paid.is_empty(),"нет повторных наград")
	_ok(absf(price-cash)<.01,"фактически полученная выручка")
	_ok(absf(total-before.initial_unsold-before.stock_value-before.prize)<.01,"продажа, начальный груз и награды")
	await _reload("после продажи")
	print("№ %03d–%03d · %s · %.3f кг за %.3f с · доплата %.2f ₽ · всего %.3f с и %.2f ₽"%[a+1,b+1,kind,left,delay,cash,time,total])
	return {"first":first+1,"last":last+1,"method":kind,"kg":left,"seconds":delay,"income":cash,
		"total":total,"duration":time}

func _begin()->void:
	if DisplayServer.get_name()!="headless":
		printerr("Только для проверки без окна.")
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.quality=0
	game.configure()
	run=game.run
	run.transaction.connect(_ticket)
	var report:=[]
	var direct:=.0
	var quick:=.0
	var regular_income:=.0
	var special_income:=.0
	for p in Compare.route_pairs():
		var s1:=await _settle("direct",p[0],p[1])
		if faults:break
		var s2:=await _settle(p[2],p[0],p[1])
		if faults:break
		_ok(s2.duration<s1.duration,"срок с учётом выплат")
		direct+=s1.duration
		quick+=s2.duration
		regular_income+=s1.total
		special_income+=s2.total
		report.append([s1,s2])
	print("После продажи %.3f / %.3f с и %.2f / %.2f ₽ · %d перезагрузок · %d проверок · %d ошибок"%[direct,quick,regular_income,special_income,loads,checks,faults])
	if not faults:
		var f:=FileAccess.open("user://tech_ride/cash.json",FileAccess.WRITE)
		if _ok(f!=null,"запись результатов"):
			f.store_string(JSON.stringify(report,"\t"))
			f.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit(2 if faults else 0)
