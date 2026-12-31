extends "res://tests/ui_game.gd"
## Делаем по одному удару. Во время пробы магазин и все реальные
## объекты сохраняют свои состояния, клавиша покупки не тратит средства.
var rows:=[]
var before:={}
var all_cases:=false
var waits:=[]

func wait_for(mode:String)->bool:
	# Интервал ПКМ «Эха» 1,344 с, до него идут подготовка образца,
	# физический луч и замах 0,21 с. Засекаем ожидание отдельно.
	var start:=Time.get_ticks_usec()
	var ticks:={}
	for k in 240:
		if ui.sample_stand:
			var phase:String=ui.sample_stand.mode
			if phase==mode:
				waits.append([ui.sample_stand.id,ui.sample_stand.kind,mode,k,ticks,Time.get_ticks_usec()-start])
				return true
			ticks[phase]=ticks.get(phase,0)+1
		await frames(1)
	check(false,"Состояние стенда "+mode+" не появилось "+str(ui.sample_stand.mode if ui.sample_stand else null))
	return false

func measure(alt:bool)->void:
	var desk=ui.sample_stand
	if not await wait_for("complete"):return
	var gap:float=desk.initial-desk.block.remaining_kg()
	check(desk.kg>.0 and absf(gap-desk.kg)<.00001,"масса фактического скола")
	check(desk.id==ui.selected and desk.kind==ui.ice_sample and alt==desk.alt,"взяты нужные инструмент и проба")
	check(desk.loaded==minf(desk.kg,run.value("bag")),"пустой рюкзак")
	check(run.d==before,"изменены ресурсы или время")
	rows.append([desk.id,desk.kind,desk.alt,desk.kg,desk.loaded,desk.prep_usecs,desk.hit_usecs])
	print("Инструмент ",desk.id," сорт ",desk.kind," второй ",alt," кг ",desk.kg," взял бы ",desk.loaded)

func go()->void:
	root.unfocusable=true
	all_cases="all" in OS.get_cmdline_user_args()
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	run=scene.run
	ui=scene.ui
	path="user://trial_tool_%d.sav"%root.size.y
	run.save_path=path
	scene.prefs.save_path="user://trial_tool_%d.cfg"%root.size.y
	scene.prefs.defaults()
	folder="res://.cache/stand/"+str(root.size.x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene.begin(false)
	await frames(20)
	_key(KEY_B)
	before=run.d.duplicate(true)
	await snap("01_витрина")
	await action("try_tool")
	if not ui.sample_stand:bad+=1;exit_test();return
	await snap("02_образец",6)
	await measure(false)
	if bad>0:exit_test();return
	var first:float=ui.sample_stand.kg
	await snap("03_скребок",27)
	await action("sample_hand",0)
	await measure(false)
	check(ui.sample_stand.kg<first,"скребок шире лопатки")
	await snap("04_лопатка",24)
	await action("select",1)
	if not await wait_for("ready"):exit_test();return
	_mouse(ui.sample_box.get_center(),1,true)
	_mouse(ui.sample_box.get_center(),1,false)
	await measure(false)
	check(absf(ui.sample_stand.kg-first)<.00001,"та же проба")
	_mouse(ui.sample_box.get_center(),2,true)
	_mouse(ui.sample_box.get_center(),2,false)
	await measure(true)
	await snap("05_боком",22)
	for k in range(2,10):
		if bad:break
		await action("select",k)
		if not await wait_for("ready"):break
		_key(KEY_ENTER)
		await measure(false)
		if k in [6,8,9]:await snap("06_проба_"+str(k),30)
		if all_cases:await action("test_strike",1);await measure(true)
	if all_cases and not bad:
		for j in 6:
			await action("sample")
			for k in 10:
				if bad:break
				await action("select",k)
				if not await wait_for("ready"):break
				for alt in [false,true]:
					await action("test_strike",int(alt))
					await measure(alt)
		await action("stand_back")
		check(ui.sample_stand==null and _has("try_tool",9).size()>0,"возврат к модели")
		await action("try_tool")
		await frames(7)
		await action("tab","upgrades")
		check(ui.page=="upgrades" and not ui.sample_stand,"после замаха открылась вкладка")
		await action("tab","tools")
		scene.prefs.bind("primary",KEY_K)
		await action("try_tool")
		await measure(false)
		_key(KEY_K)
		await measure(false)
	_key(KEY_B)
	check(ui.sample_stand==null and ui.page=="","депо закрыто, стенд выгружен")
	check(before==run.d,"сохранение и мир не изменены")
	check(scene.save_game(),"запись")
	var cash:float=run.d.money
	var mined:float=run.d.mined
	check(scene.begin(true),"загрузка")
	await frames()
	check(run.d.money==cash and run.d.mined==mined and run.d.tools==before.tools and run.d.bag==before.bag,"после загрузки")
	exit_test()

func exit_test():
	FileAccess.open(folder+"results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":good,"errors":bad,"shots":rows,"waits":waits},"	"))
	print("Результат ",good," / ",bad," ошибок, образцов ",rows.size())
	quit(2 if bad>0 else 0)

