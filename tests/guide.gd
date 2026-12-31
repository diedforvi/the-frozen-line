extends "res://tests/ui_game.gd"
## Создаём старую привязку J и отдельный срез со сданным нарядом.
## Тестируем реальные кнопки, резервирование цели, паузу и загрузку.
const J=preload("res://core/work_orders.gd")
const Config=preload("res://core/settings.gd")
var bells:=0

func go():
	root.unfocusable=true
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	var suffix:=str(root.size.y)
	folder="res://.cache/guide_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var user=scene.prefs
	user.save_path="user://guide_"+suffix+".cfg"
	user.defaults()
	user.assign("north",KEY_J)
	var earlier=ConfigFile.new()
	earlier.load(user.save_path)
	earlier.erase_section_key("keys","worklog")
	earlier.save(user.save_path)
	user.load_options()
	check(user.keys.north==KEY_J and user.keys.worklog!=KEY_J,"старый владелец J")
	var old=user.keys.worklog
	check(user.keys.values().count(old)==1,"нет пересечения при миграции")
	user.save_options()
	user.load_options()
	check(user.keys.worklog==old and user.keys.north==KEY_J,"повторная загрузка настроек")
	user.defaults()
	user.assign("worklog",KEY_U)
	user.load_options()
	run.save_path="user://dockets_logic.sav"
	if not scene.begin(true) or run.d.orders.size()!=8:
		printerr("Требуется предыдущее прохождение заказов")
		quit(2)
		return
	run.save_path="user://guide_"+suffix+".sav"
	var n:=3
	var cost:float=J.TASKS[n].price
	run.d.orders[n].owned=false
	run.d.permits.erase("shift")
	run.d.money=cost-103.
	await frames(9)
	_key(KEY_J)
	check(ui.page=="","старая клавиша отключена")
	_key(KEY_U)
	await frames(4)
	check(ui.page=="orders","новая клавиша привязана")
	await action("order_pick",n)
	check(_has("order_install",n).is_empty(),"пока нет денег, отсутствует действие")
	await snap("goal")
	await action("wish",["orders",n])
	var frozen:Dictionary=run.d.duplicate(true)
	await frames(15)
	check(run.d==frozen,"денежная цель на паузе")
	_key(KEY_U)
	await frames(5)
	check(ui.page=="" and S.Wish.amount(run).contains("103"),"сумма в HUD")
	await snap("short")
	check(scene.save_game() and scene.begin(true),"возврат к цели")
	await frames(8)
	run.sound.connect(func(key:String):
		if key=="switch":bells+=1)
	run.earn(103.)
	await frames(8)
	check(S.Wish.ready(run,run.d.wish) and run.d.wish.announced and bells==1,"цель доступна один раз")
	check(scene.save_game() and scene.begin(true),"возврат с нужной суммой")
	await frames(8)
	check(bells==1 and run.d.wish.announced,"после загрузки звонок не повторён")
	_key(KEY_U)
	await frames(4)
	check(ui.work_page==n and not _has("order_install",n).is_empty(),"возврат к нужному листу")
	await snap("ready")
	await action("order_install",n)
	_key(KEY_U)
	await frames(7)
	check(run.d.money==.0 and run.d.wish.is_empty() and J.active(run.d,"shift"),"списание и автоматическое снятие цели")
	check(scene.save_game() and scene.begin(true),"сохранение оборудования")
	check(run.d.money==.0 and run.d.wish.is_empty() and J.active(run.d,"shift"),"деньги и оборудование восстановлены")
	_key(KEY_U)
	await action("order_pick",0)
	await snap("complete")
	await action("order_map",0)
	await snap("map")
	scene.open_menu("stats")
	await snap("stats")
	scene.open_menu("help")
	for j in [0,1,2,3,4,5,6]:
		await action("help_page",j)
		await snap("help"+str(j))
	scene.open_menu("settings")
	await action("cfg_tab",1)
	await snap("keys")
	await action("reset")
	check(scene.prefs.keys.worklog==KEY_J,"возврат по умолчанию")
	print("Журнал ",good+bad,"  Ошибки ",bad,"  Нажатия ",clicks,"  Размер ",root.size)
	quit(0 if bad==0 else 1)
