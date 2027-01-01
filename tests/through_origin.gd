extends "res://tests/through_compare.gd"
## Разбор копий штатных сохранений с поздним возвратом в 1.4.
## Запускается внешним тестом с --main-pack 1.4, без изменений самой партии.
var snapshots:={}
var max_error:=.0

func _label(d:Dictionary)->String:
	var v:Dictionary=d.chapter
	if d.cleared==499 and not d.won:
		if v.crew_hold and d.riding==5 and not v.panel:return "hold"
		if d.riding<0 and v.return_to==499:
			if v.exchange and not v.crew_hold:return "exchange"
			if v.answer and v.crew_hold:return "phone"
			if v.panel and v.crew_hold:return "switch"
	elif d.cleared==500 and v.exchange and v.return_to<0:
		if d.won and d.ride_played:return "won"
		if not d.won and d.riding==5:return "freed"
	return ""

func _remember(slot:String)->void:
	var d:=_load(slot)
	if d.is_empty():return
	var label:=_label(d)
	if label=="":return
	var v:Dictionary=d.chapter
	max_error=maxf(max_error,_sorts(d))
	_bills(d)
	_require(v.v==2 and S.Chapter.valid(v),"исходный формат")
	var origin:=ProjectSettings.globalize_path("user://"+slot+".sav")
	var target:=ProjectSettings.globalize_path("user://stages/"+label+".sav")
	_require(DirAccess.copy_absolute(origin,target)==OK,"копия "+label)
	var result:={"original":slot,"cleared":d.cleared,"hold":v.crew_hold,"panel":v.panel,
		"answer":v.answer,"exchange":v.exchange,"won":d.won,"return_to":v.return_to,
		"vehicle":d.riding,"near":C.index_at(d.player.z)+1,"cash":d.money,"mined":d.mined,
		"elapsed":d.elapsed,"sold":d.sold,"position":d.player}
	snapshots[label]=result
	print(label,"   ",slot,"  ",d.cleared,"/500     ",result.near,"   ",d.elapsed," с    ",d.money," ₽")

func _run()->void:
	var directory:=DirAccess.open("user://late")
	if not directory:printerr("Нет копий 1.4");quit(2);return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://stages"))
	for file in directory.get_files():
		if file.ends_with(".sav"):_remember("late/"+file.get_basename())
	var sequence:=["hold","switch","phone","exchange","freed","won"]
	_require(snapshots.has_all(sequence),"неполный набор записей 1.4")
	if errors.is_empty():
		var previous:=.0
		for label in sequence:
			var r:Dictionary=snapshots[label]
			_require(r.elapsed>=previous,"порядок "+label)
			if r.cleared==499:_require(absf(r.mined-snapshots.hold.mined)<.001,"при визите не было добычи")
			previous=r.elapsed
	var result:={"snapshots":snapshots,"checks":checks,"errors":errors,"max_error":max_error}
	var f:=FileAccess.open("user://stages.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"\t"))
	f.close()
	print("Проверок ",checks,"   ошибок ",errors.size(),"   погрешность ",max_error)
	quit(0 if errors.is_empty() else 1)
