extends SceneTree
## Регрессия прохода от тележки. Единственная постановка — наблюдатель
## у печи. Вера сама открывает закрытую дверь и возвращается за стойку.
var scene
var npc
var hall
var failures:=0
var checks:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func insist(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("ОШИБКА ",what)

func bind() -> void:
	var district=scene.route.land.station
	npc=district.residents.vera
	hall=district.hall

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://iney_shift.sav"
	for sample in (1 if "before" in OS.get_cmdline_user_args() else 3):
		scene.begin(false)
		scene.player.warp(Vector3(6.6,.0,8.26),-1.6,.0)
		bind()
		var used:=false
		var loaded:=false
		var start:float=scene.run.d.elapsed
		var opened:=false
		var wrote:=false
		var blocked:=false
		var closed:=false
		var last:=-1
		var elapsed:=0.
		while elapsed<60.:
			await physics_frame
			elapsed=scene.run.d.elapsed-start
			if sample>0 and not used and elapsed>2.:
				var pos:Vector3=scene.player.position
				scene.player.warp(Vector3(10.24,0.,7.549),-1.568,-.086)
				await physics_frame
				await physics_frame
				scene.player.update_cursor()
				scene.interact()
				insist(scene.ui.page=="dialogue","поговорить у тележки")
				if scene.ui.page=="dialogue":
					scene.ui._answer("air")
					scene.ui._answer("again")
					scene.ui._answer("leave")
				used=true
				scene.player.warp(pos,-1.6,.0)
			if sample==2 and elapsed>15.21 and not loaded:
				var pos:Vector3=npc.person.position
				insist(scene.save_game() and scene.begin(true),"загрузка в пути")
				bind()
				insist(npc.person.position.distance_to(pos)<.24,"после загрузки фигура осталась на тропе")
				loaded=true
			if not opened and hall.slide>.96:opened=true
			if absf(npc.who.pos.x-hall.door_x)<.291 and absf(npc.who.pos.z-hall.door_z)<.88 and hall.slide<.93:blocked=true
			if opened and hall.slide<.03:closed=true
			if npc.who.job=="log" and hall.inside(npc.who.pos):wrote=true
			if int(elapsed/5.)!=last:
				last=int(elapsed/5.)
				print(sample," ",snappedf(elapsed,.1)," c ",npc.who.pos,"   ",npc.who.job," → ",npc.who.next,"  дверь ",hall.slide)
		insist(not blocked,"столкновение сотрудника со створкой")
		insist(opened and closed,"вход и закрытие без игрока")
		insist(wrote,"смена за стойкой")
		insist(not scene.route.local.state.door.get("clock",false),"ручное состояние двери не затронуто")
	print("Смена ",checks," проверок, ошибок ",failures)
	quit(2 if failures else 0)

