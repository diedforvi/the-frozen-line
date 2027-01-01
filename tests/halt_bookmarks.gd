extends "res://tests/halts_run.gd"
## Живые окна двух предметов, ранний уход и скол частями. Сначала write,
## затем resume в новом процессе на том же отдельном профиле. Аргумент
## pins дополнительно проверяет указатель до завершения физической работы.
const PAGES:=[
	["bench","reverse","back"], ["bench","reverse","leave"],
	["foot_a","solid","back"], ["foot_a","solid","leave"],
	["bench","tip","solution"], ["foot_a","help2","back"],
	["bench","","reverse"]]

func _go()->void:
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/"):
		printerr("Требуется отдельный тестовый профиль в .cache")
		quit(2)
		return
	var mode:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://audit_station/"+mode+"/"
	folder=profile
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(profile))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.sound=.0
	game.configure()
	run.save_path=profile+"start.sav"
	expect(game.begin(),"Начало")
	var total_fail:=0
	var again:=args.has("resume")
	for i in PAGES.size():
		if again:await _load_page(i)
		else:await _save_page(i)
		total_fail+=failures
		failures=0
	if args.has("pins"):
		await _pins(again)
		total_fail+=failures
	print("STATION_BOOKMARKS mode=",mode," resume=",again," checks=",checks," errors=",total_fail)
	game.queue_free()
	await step(2)
	quit(1 if total_fail else 0)

func _start_at(n:int)->void:
	game.close_menu()
	game.travel(H.SPOTS[n],-1,true)
	await step(5)
	_bind()

func _page_state()->Array:
	var c:Dictionary=game.route.local.card
	if game.ui.page!="dialogue":return [game.ui.page]
	return [c.name,c.body,c.rows.duplicate(true),game.ui.choice]

func _accounts()->Array:
	return [run.d.bag,run.d.ledger,run.d.mined,run.d.money,halt.state].duplicate(true)

func _save_page(i:int)->void:
	var row:Array=PAGES[i]
	await _start_at(1)
	await open(row[0])
	if row[1]=="help2":
		await answer("tip")
		await answer("solution")
	elif row[1]!="":await answer(row[1])
	var c:Dictionary=game.route.local.card
	var selected:=-1
	for j in c.rows.size():
		if c.rows[j][1]==row[2]:selected=j
	if not expect(selected>=0,"Команда до перерыва"):return
	game.ui.choice=selected
	run.save_path=profile+"page%d.sav"%i
	_key(KEY_F5)
	await process_frame
	expect(FileAccess.file_exists(run.save_path),"Сохранение на странице")
	var frozen:=_accounts()
	var before:=_page_state()
	_key(KEY_ENTER)
	await process_frame
	var file:=FileAccess.open(profile+"page%d.dat"%i,FileAccess.WRITE)
	file.store_var([before,frozen,_page_state()])

func _load_page(i:int)->void:
	run.save_path=profile+"page%d.sav"%i
	var file:=FileAccess.open(profile+"page%d.dat"%i,FileAccess.READ)
	if file==null:
		expect(false,"Для сравнения нужен контрольный файл page%d.dat"%i)
		return
	if not expect(game.begin(true),"Возврат к странице %d"%i):return
	_bind()
	var old:Array=file.get_var()
	expect(_page_state()==old[0],"Вид, команды и выбор до ввода · "+str(PAGES[i]))
	expect(_accounts()==old[1],"Возобновление без действий · "+str(i))
	if render and i in [0,2]:await shot("page%d"%i)
	_key(KEY_ENTER)
	await process_frame
	expect(_page_state()==old[2],"Ввод выполняет выбранную команду · "+str(PAGES[i]))

func _pin(id:String)->void:
	game.open_menu("map")
	game.ui._action("station_tab",8)
	game.ui._action("stop_index",halt.zone)
	game.ui._action("stop_pin",id)

func _pins(again:bool)->void:
	for n in 2:
		var id:="chute" if n==0 else "foot_b"
		run.save_path=profile+"pin%d.sav"%n
		if again:
			if not expect(game.begin(true),"Возврат к отмеченному месту"):return
			_bind()
			await _start_at(n)
			expect(run.d.halt_pin==[n,id] and halt.state.chips==1,"Загружена цель со снятым первым сколом")
			if failures:return
			if n==1:
				await open("plank")
				await answer("lay")
				await answer("leave")
			# Настоящие удары требуют нескольких тактов на перезарядку.
			while not failures and halt.next_mass()>0.:await _chip(id)
			if n==1:
				expect(run.d.halt_pin==[n,id],"Опора ещё требует правки")
				await open(id)
				await answer("wedge")
				await answer("leave")
			expect(halt.state.done and run.d.halt_pin.is_empty(),"Готовая работа снимает указатель")
		else:
			await _start_at(n)
			_pin(id)
			expect(run.d.halt_pin==[n,id],"Поставлена метка")
			await open(id)
			var observed:bool=run.d.halt_pin==[n,id]
			await answer("leave")
			await _chip(id)
			var chipped:bool=run.d.halt_pin==[n,id]
			await _start_at(2)
			expect(game.save_game(),"Записан уход в другой двор")
			expect(observed and chipped and run.d.halt_pin==[n,id],"Метка после осмотра, первого скола и ухода · "+id)
			if failures:return
