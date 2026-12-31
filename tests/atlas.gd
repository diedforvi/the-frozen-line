extends "res://tests/ui_game.gd"
## Живые координаты текущего UI. Начало без денег, затем два
## подготовленных состояния. Проверка полного дерева в research_ui.
const Tech=preload("res://core/rail_tech.gd")

func go():
	root.unfocusable=true
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	path="user://atlas_%d.sav"%root.size.y
	folder="res://.cache/atlas%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	run.save_path=path
	scene.prefs.defaults()
	scene.begin(false)
	await frames(9)
	_key(KEY_B)
	await action("tab","upgrades")
	check(ui.group==ui.START_PAGE and ui.picked==ui.FIRST and ui.nav_nodes.size()==5,"вместо стены замков видна первая покупка")
	await snap("first")
	check(_has("equip",1).is_empty(),"без денег нет покупки")
	_key(KEY_ENTER)
	check(run.d.tools==[0],"Ввод не даёт скребок без оплаты")
	await action("wish",["tools",1])
	check(run.d.wish.key==1 and run.d.wish.page=="tools","цель на инструмент со схемы")
	await action("tech_node","swift")
	check(ui.route_guide.has_all(["bag","boots","swift",ui.FIRST]),"подсветка требуемых узлов")
	await action("tech_node",ui.FIRST)
	await action("directory")
	await snap("list")
	await action("branch",ui.INDEX_PAGE)
	await frames(5)
	var before:Dictionary=run.d.duplicate(true)
	check(ui.atlas.loc.size()==87 and ui.nav_nodes.size()==87,"86 узлов и скребок")
	var want:=[]
	for keys in [C.UPGRADES,Tech.RARE,Tech.EXTRAS,ui.Parts.DB]:want.append_array(keys.keys())
	for id in want:
		check(ui.atlas.loc.has(id) and not _has("overview_node",[ui.atlas.pages[id],id]).is_empty(),"узел виден "+id)
	var rects:=[]
	for pair in ui.buttons:
		if pair[1]=="overview_node":rects.append(pair[0])
	for a in rects:
		for b in rects:
			if a==b:continue
			check(not a.has_point(b.get_center()),"без накладок "+str(a)+str(b))
	await snap("all")
	var focus:Vector2=ui.nav_nodes.swift_sort
	for j in 4:
		_mouse(focus,MOUSE_BUTTON_WHEEL_UP)
		await frames(3)
	check(ui.atlas.zoom>2.6,"приближение схемы у курсора")
	check(ui.nav_nodes.swift_sort.distance_to(focus)<8.,"фокус по курсору")
	await snap("zoom")
	var from_pt:Vector2=ui.nav_nodes.swift_sort
	var previous:Vector2=ui.atlas.shift
	_mouse(from_pt)
	var drag:=InputEventMouseMotion.new()
	drag.relative=Vector2(-201.,-104.)
	drag.position=from_pt+drag.relative
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	scene._input(drag)
	await frames(4)
	_mouse(drag.position,1,false)
	check(ui.group==ui.INDEX_PAGE and ui.atlas.shift.distance_to(previous)>100.,"движение от узла не открывает его и не покупает")
	await snap("drag")
	_key(KEY_HOME)
	await frames()
	check(ui.atlas.zoom==1. and ui.atlas.shift.is_zero_approx(),"общий вид по Home")
	await action("overview_node",[5,"swift_sort"])
	check(ui.picked=="swift_sort" and ui.group==5,"из обзора в подробности")
	_key(KEY_HOME)
	await frames()
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	await frames()
	check(ui.group!=ui.INDEX_PAGE and run.d==before,"без оплаты с обзорной карты, пауза")
	_key(KEY_B)
	check(ui.page=="","возврат в игру")
	await frames()
	_transfer(C.TOOLS[1][1])
	_key(KEY_B)
	await action("tab","upgrades")
	await snap("pay")
	await action("equip",1)
	check(ui.page=="" and run.d.tool==1 and run.d.money==0.,"скребок со схемы за точную сумму")
	await frames(4)
	check(run.d.wish.is_empty(),"цель снята после покупки")
	_key(KEY_B)
	await action("tab","upgrades")
	check(ui.group==0 and ui.nav_nodes.size()==9,"показаны обычные улучшения")
	_transfer(1000.)
	await frames(5)
	await action("affordable")
	check(ui.purchases,"раскрыты варианты по средствам")
	for button in ui.buttons:
		if button[1]=="tech_node":check(ui._can_pay(button[2]),"средств точно хватает")
	await snap("affordable")
	await action("tech_node","bag")
	check(not ui.purchases and ui.picked=="bag","возврат к выбранному улучшению")
	await action("level","bag")
	await action("tech_node","swift")
	await snap("one")
	await action("tech_node","boots")
	await action("level","boots")
	await action("tech_node","swift")
	check(not ui._gate("swift") and _has("buy_kit","swift").is_empty(),"оба требования выполнены, денег ещё нет")
	await action("wish",["upgrades","swift"])
	check(scene.save_game() and scene.begin(true),"загрузка с отмеченным дроном")
	_key(KEY_B)
	await action("tab","upgrades")
	check(ui.picked=="swift" and ui.group==0,"закреплённая цель вместо стартовой ветки")
	await snap("restored")
	for part in ["swift","geyser","dispatch","pilot"]:
		for item in Tech.RARE[part][2]:run.d.levels[item]=maxi(run.d.levels[item],Tech.RARE[part][2][item])
		run.d.mods[part]=true
	run.d.money=1000000.
	run.d.crystals=70
	S.Wish.check(run)
	await frames(10)
	await action("branch",5)
	await action("tech_node","swift_extra")
	await snap("multiple")
	await action("affordable")
	var ids:={}
	for j in range(10):
		for b in ui.buttons:
			if b[1]=="tech_node":
				ids[b[2]]=true
				check(ui._can_pay(b[2]),"вариант соответствует цене")
		var fwd=_has("more_cash",mini(ui.list_offset+6,maxi(ui._cash_candidates.size()-6,0)))
		if fwd.is_empty():break
		_click(fwd[0].get_center())
		await frames(3)
	check(ids.size()==ui._cash_candidates.size(),"пролистаны все предложения")
	await action("affordable")
	await action("branch",ui.INDEX_PAGE)
	await snap("middle")
	await action("overview_node",[10,"line_hub"])
	await snap("switch")
	check(scene.save_game() and scene.begin(true),"загрузка с мастерской")
	await frames(8)
	print("Схема ",root.size,"  ",good," проверок, ",bad," ошибок, ",clicks," кликов, ",screenshot_count," кадров")
	scene.queue_free()
	await frames()
	quit(0 if bad==0 else 2)
