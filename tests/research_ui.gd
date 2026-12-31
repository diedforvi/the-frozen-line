extends "res://tests/ui_game.gd"
## Полная проверка путей к покупке через отрисованные кнопки. Средства
## стенда нужны только для обхода веток. Время накопления измеряет expedition.
const P=preload("res://core/projects.gd")
const T=preload("res://core/rail_tech.gd")
var touched:={}
var levels:=0
var late:=false
var spent:=0.
var jewels:=0

func go():
	root.unfocusable=true
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	path="user://research_ui_%d.sav"%root.size.y
	folder="res://.cache/research%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	run.save_path=path
	scene.prefs.defaults()
	scene.begin(false)
	scene.open_menu("tools")
	await frames(9)
	await action("wish",["tools",1])
	check(run.d.wish.key==1,"цель покупки")
	await action("tab","upgrades")
	await action("tech_node","swift")
	_key(KEY_SPACE)
	await frames(5)
	check(ui.group==5,"из проекта в звено")
	await action("tech_node","swift_extra")
	await snap("destination")
	check(_has("invest").is_empty(),"пока нет проекта")
	_key(KEY_ENTER)
	check(run.tier("swift_extra")==0,"закрыто с клавиатуры")
	await action("tech_node","swift_sort")
	await action("tech_node","swift_range")
	await action("tech_node","swift")
	await action("group_back","swift")
	check(ui.group==0,"возврат к условиям")
	_key(KEY_LEFT)
	await frames()
	check(ui.picked in ["boots","bag"],"прошли назад по ветке к одному из условий дрона")
	_key(KEY_HOME)
	await snap("all_locked")
	await action("overview_node",[5,"swift_dock"])
	check(ui._masked(ui.picked),"секретная ветка")
	await snap("secret")
	_transfer(C.TOOLS[1][1])
	await action("tab","tools")
	await action("equip",1)
	await frames()
	check(run.d.wish.is_empty() and run.d.money==0.,"достигнутая цель убрана")
	scene.open_menu("upgrades")
	await action("tech_node","bag")
	check(_has("level").is_empty(),"не купить без средств")
	run.d.money=2900.
	await buy_all("bag",1)
	await buy_all("boots",1)
	await buy_all("swift",1)
	await action("branch",5)
	await action("tech_node","swift_extra")
	await action("wish",["upgrades","swift_extra"])
	check(run.d.wish.cost==73000 and not S.Wish.ready(run,run.d.wish),"цель на закрытый проект")
	await snap("start")
	run.d.money+=188000.
	for id in ["swift_range","swift_speed","swift_sort","swift_early"]:
		await buy_all(id,1)
	await action("tech_node","swift_extra")
	check(S.Wish.ready(run,run.d.wish),"условия для второго аппарата")
	await snap("pair_ready")
	await buy_all("swift_extra",1)
	await snap("pair")
	await action("drone_menu")
	await action("threshold",.5)
	check(run.d.swift.threshold==.5,"порог вылета")
	await snap("office")
	await action("branch",5)
	await action("tech_node","swift_extra")
	var before:Dictionary=run.d.duplicate(true)
	check(scene.save_game() and scene.begin(true),"повторный вход")
	await frames()
	check(run.d.swift.threshold==.5 and run.d.research==before.research and is_equal_approx(run.d.money,before.money),"после загрузки")
	check(run.d.wish.is_empty(),"цель выполнена")
	scene.open_menu("upgrades")
	run.d.money+=180000000.
	run.d.crystals=2000
	var elapsed:float=run.d.elapsed
	for id in C.UPGRADES: await buy_all(id)
	for id in T.RARE: await buy_all(id)
	for id in T.EXTRAS: await buy_all(id)
	for k in range(4,11):
		if k>=5: await action("branch",k)
		else:await action("group",k)
		if k>5:await snap("path"+str(k)+"_early")
		for once in range(5):
			for id in ui._members(k):
				if id in P.DB and not ui._full(id) and run.requirements_met(id):
					await buy_all(id)
		for id in ui._members(k):
			check(ui._full(id),"получен "+id)
			check(not ui._masked(id),"чертёж открыт "+id)
			if id in P.TOGGLES:
				await action("tech_node",id)
				await action("switch_part",id)
				check(not run.enabled(id),"выключено "+id)
				await action("switch_part",id)
				check(run.enabled(id),"повторно включено "+id)
		if k==5:
			await action("tech_node","swift_extra")
			await snap("complete")
			await action("drone_menu")
			await action("swift_setting","vehicle")
			await action("swift_setting","mobile")
			check(not run.d.swift.vehicle and not run.d.swift.mobile,"параметры звена")
			await snap("hangar")
			await action("branch",5)
		await snap("path"+str(k))
	check(is_equal_approx(run.d.elapsed,elapsed),"пауза при обходе")
	_key(KEY_HOME)
	await snap("all")
	await action("overview_node",[10,"dispatch"])
	await action("dispatch")
	await action("batch",[0,false])
	check(not run.d.stations[0].active,"для всей группы")
	await action("batch",[0,true])
	await snap("director")
	check(run.d.stations[0].active,"обратный пуск")
	check(touched.size()==P.DB.size()+C.UPGRADES.size()+T.RARE.size()+T.EXTRAS.size(),"полный охват")
	check(roundi(run.d.money+spent)==180190900,"сверка денег")
	check(run.d.crystals+jewels==2000,"сверка кристаллов")
	var bought:Dictionary=run.d.research.duplicate(true)
	check(scene.save_game() and scene.begin(true),"загрузка полной базы")
	check(run.d.research==bought and run.d.money+spent==180190900.,"покупки и баланс восстановлены")
	print("Проверено %d уникальных узлов и %d покупок, затраты %d ₽ и %d кристаллов"%( [touched.size(),levels,spent,jewels] ))
	print("Проверок ",good," ошибок ",bad," кликов ",clicks," кадров ",screenshot_count)
	quit(0 if bad==0 else 2)

func buy_all(id:String,limit:int=99):
	if ui._full(id):return
	var k:int=ui._category(id)
	if ui.group>=ui.HUBS.size() or not id in ui._members(ui.group):
		if k<5:await action("group",k)
		else:await action("branch",k)
	await action("tech_node",id)
	check(ui.picked==id,"нажатие "+id)
	touched[id]=true
	var action_name:="invest" if id in P.DB else ("level" if id in C.UPGRADES else "buy_kit")
	for _j in range(mini(ui._limit(id)-ui._level(id),limit)):
		var n:int=ui._level(id)
		var before:float=run.d.crystals if id in T.EXTRAS else run.d.money
		var cost:int=run.quote(id)
		await action(action_name,id)
		var after:float=run.d.crystals if id in T.EXTRAS else run.d.money
		check(ui._level(id)==n+1,"уровень "+id)
		check(is_equal_approx(before-after,cost),"цена "+id)
		if id in T.EXTRAS:jewels+=cost
		else: spent+=cost
		levels+=1
	if ui._full(id):check(_has(action_name,id).is_empty(),"нет повторной покупки "+id)

