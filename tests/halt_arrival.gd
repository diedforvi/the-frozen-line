extends "res://tests/halts_run.gd"
## Адрес в подсказке и действие карты у поезда. Места появления и
## деньги заданы сценарием. Вызов техники, посадка, ход и карта штатные.
const C=preload("res://core/catalog.gd")
var ui

func _go()->void:
	var name:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_arrival/"+name+"/"
	folder="res://.cache/halt_arrival/"+name+"/"
	for k in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(k))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	ui=game.ui
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.scale=1.
	game.configure()
	run.save_path=profile+"car.sav"
	expect(game.begin(false),"Начало")
	run.d.money=C.VEHICLES[5][1]+C.TOOLS[1][1]+100.
	run.equip(1)
	run.d.levels.speed=2
	game.prefs.assign("map",KEY_U)
	for n in range(1,8):
		var spot:int=H.SPOTS[n]
		game.travel(spot,-1,true)
		await step(4)
		_bind()
		player.warp(Vector3(6.,.06,-C.STEP*spot+5.),.0,.0)
		await step(6)
		await _check(n,"foot")
		await _check(-1,"off")
		if failures:break
		await _drive(spot-4,n)
		if failures:break
	if failures==0:
		await _drive(405,7,true)
		game.close_menu()
		await step(3)
		expect(game.save_game() and game.begin(true),"Возврат к машине")
		await step(8)
		_bind()
		expect(run.d.riding==5 and ui.stop_access(player)==7,"Метка после загрузки")
		await _check(7,"again")
		H.state(run.d,7).done=true
		expect(ui.stop_caption(player)=="","При уже сделанной работе не зовём")
		H.state(run.d,7).done=false
		run.d.progress[462]=1.
		expect(ui.stop_caption(player)=="","После участка подсказки больше нет")
	if failures>0:await shot("failure")
	print("ARRIVAL mode=",name," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _drive(spot:int,n:int,late:=false)->void:
	game.travel(spot,-1,true)
	await step(5)
	_bind()
	player.warp(Vector3(7.7,.06,-C.STEP*spot),.0,.0)
	game.fleet.call_vehicle(5)
	game.fleet.mount(5)
	await step(6)
	if not expect(run.d.riding==5,"Кабина у № %03d"%(spot+1)):return
	Input.action_press("north")
	var seen:=false
	for j in 290:
		await physics_frame
		if ui.stop_access(player)==n:
			seen=true
			break
	Input.action_release("north")
	await step(2)
	print(n,"   ",player.position,"   ",ui.stop_caption(player))
	if not expect(seen,"На подходе есть приглашение: "+str(spot)):return
	await _check(n,"lake" if late else "cab")
	if late:return
	game.fleet.dismount()
	await step(4)

func _check(n:int,prefix:String)->void:
	var show:=n>=0
	game.prefs.opts.hints=show
	var message:String=ui.stop_caption(player)
	expect(show==not message.is_empty(),"Сообщение при подходе "+str(n))
	if show:
		expect(message.contains("№ %03d"%(H.SPOTS[n]+1)),prefix+" адрес")
		if n in [1,6,7]:await shot(prefix+str(n))
	var here:Vector3=player.position
	_key(KEY_U)
	await step(3)
	expect(ui.page=="map" and (ui.group==4 if show else ui.group==0),"Карта по назначенной клавише "+prefix)
	if show:expect(ui.stop_index==n,"Нужная остановка")
	if prefix=="lake":await shot("destination")
	expect(player.position==here,"На карте движение остановлено")
	_key(KEY_U)
	expect(ui.page=="","Закрытие карты")
	game.prefs.opts.hints=true
