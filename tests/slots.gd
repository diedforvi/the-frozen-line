extends SceneTree
# Все файлы находятся в заново созданной папке с уникальным номером сеанса.
const Slots=preload("res://core/slots.gd")
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
var checks:=0
var bad:=0
var scenes:=[]
var game
var gfx:=false
var path:=""
func _initialize():
	gfx=DisplayServer.get_name()!="headless"
	if gfx:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")
func expect(v:bool,note:String):
	checks+=1
	if v:return
	bad+=1
	printerr("Ошибка маршрутов · ",note)

func wait_frames(n:int):
	for j in n: await process_frame

func snap(name_text:String):
	if not gfx: return
	await wait_frames(16)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	expect(pic.save_png("res://.cache/routes_"+name_text+".png")==OK,"снимок "+name_text)

func go():
	path="user://slots_test_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var original:=path.path_join("railway.sav")
	var a:=Slots.new(original)
	var b:=Slots.new(original)
	var run:=S.new()
	var other:=S.new()
	run.save_path=original
	other.save_path=original
	a.watch(original)
	expect(a.latest().is_empty(),"пустой каталог")
	expect(a.next_free()==1 and a.number_for("user://railway.sav")==-1,"пути")
	expect(a.file_for(1)==original and b.file_for(2)==path+"/railway_002.sav","соглашение имён")
	run.earn(5140.)
	run.equip(1)
	run.equip(2)
	expect(a.save(run) and not a.forked,"первая запись")
	expect(other.load_save() and run.d==other.d,"оба окна открыли одну партию")
	b.watch(original)
	other.earn(59.)
	run.earn(61.)
	expect(a.save(run) and not a.forked,"старшее окно")
	expect(b.save(other) and b.forked and b.chosen==2,"новая ветка")
	var copy:=S.new()
	copy.save_path=original
	expect(copy.load_save() and copy.d==run.d,"первый сеанс защищён")
	copy.save_path=b.file_for(2)
	expect(copy.load_save() and copy.d==other.d,"данные второго сеанса")
	expect(b.save(other) and not b.forked and b.chosen==2,"нет лишней ветки")
	expect(a.next_free()==3 and a.latest().size()==2,"список")
	# Резервное восстановление с испорченным основным файлом.
	var backup_before:=FileAccess.get_sha256(original+".bak")
	var f:=FileAccess.open(original,FileAccess.WRITE)
	f.store_buffer("FRZN".to_ascii_buffer())
	f.store_var({"version":2,"ice":{},"player":Vector3.ZERO,"stations":[],"levels":{}})
	f.close()
	copy.save_path=original
	expect(copy.load_save() and copy.from_backup,"частичное состояние не загружено")
	a.watch(original)
	expect(a.save(copy) and not a.forked,"восстановление")
	expect(FileAccess.get_sha256(original+".bak")==backup_before,"резерв не замещён ошибочным снимком")
	expect(copy.load_save() and not copy.from_backup,"восстановление доступно")
	for j in range(3,8):
		var third:=S.new()
		third.save_path=a.file_for(j)
		third.earn(j*j*58000.)
		third.equip(1)
		third.equip(j+1)
		var k:int=j*48
		third.d.player=Vector3(4.,.1,-20.*k)
		third.d.elapsed=j*718.
		for i in k: third.progress(i,1.)
		expect(third.write_save(),"образец карточки")
	expect(a.latest().size()==7,"скрыты резервные и служебные файлы")
	for row in a.latest():
		var card:=a.detail(row)
		expect(card.ok and card.player is Vector3 and card.money>=0.,"карточка")
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path=a.file_for(7)
	game.slots=a
	game._show_title()
	expect(game.ui.file_found and game.ui.resume.money>5000.,"карточка текущего маршрута")
	await snap("title")
	game.menu_command("routes")
	expect(game.ui.routes.size()==7,"экран списка")
	await snap("list")
	game.ui._action("routes_scroll",55)
	expect(game.ui.offset==3 and game.ui.route_info.has(6),"следующие карточки")
	await snap("more")
	game.ui._action("load_route",2)
	expect(game.playing and game.run.d.money==other.d.money,"открытие нужного слота")
	await wait_frames(15)
	# Проверяем быстрый вызов, не выдавая новых покупок.
	var boiler:Dictionary=game.run.d.stations[0]
	game.run.d.sold=2600.
	game.run.d.bag[0]=game.run.value("bag")
	game.player.warp(Vector3(4.,.24,-39.),1.57,0.)
	game.route.sync(game.player.position,.1,true)
	await wait_frames(18)
	expect(game.can_call_furnace(),"пустая станция")
	boiler.stock[0]=1.
	expect(not game.can_call_furnace(),"при загруженном котле")
	boiler.stock[0]=0.
	boiler.bill=2.
	expect(not game.can_call_furnace(),"при невыданной выручке")
	boiler.bill=0.
	expect("Подтянуть" in game.prompt(),"видимая подсказка")
	await snap("summon")
	var before:float=game.run.d.money
	var e:=InputEventAction.new()
	e.action="transfer"
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)
	await wait_frames(25)
	expect(boiler.pos.distance_to(game.player.position)<10. and not game.can_call_furnace(),"вызов платформы")
	expect(game.run.d.money==before and S.weight(game.run.d.bag)==game.run.value("bag"),"вызов без автоматической разгрузки")
	await snap("moved")
	print("Маршруты · ",checks," проверок, ",bad," ошибок")
	for name_text in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name_text))
	DirAccess.remove_absolute(path)
	quit(0 if bad==0 else 2)
