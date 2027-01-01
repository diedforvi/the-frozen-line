extends RefCounted
## Последние метры боковой ветки. При выборе на карте игрок уже
## едет в Ольховую, его собственная машина и груз остаются на линии.
## В файл попадает место высадки, а не промежуточный ракурс камеры.
const H=preload("res://core/halts.gd")
const Capsule=preload("res://core/doorway.gd")
const STOP:=2
const CAR:=148
const DURATION:=3.64
const COUNTER:=Vector3(20.54,1.52,-6.308)
const SEAT:=Vector3(-.175,1.923,-.41)
var elapsed:=.0
var paused:=false
var active:=false
var fade:=.0
var marks:=PackedFloat32Array()
var next_axle:=0
var braking:=false

func allowed(game)->bool:
	return (game.playing and game.run.d.riding<0 and game.placement<0 and not game.player.hooked
		and game.can_travel(CAR) and not game.run.d.quarry.active and not game.chapter.cinematic
		and not game.run.d.chapter.line.offline and not H.quiet(game.run.d) and not active)

func _clear(game,p:Vector3)->bool:
	var shape:=CapsuleShape3D.new()
	shape.height=Capsule.HEIGHT
	shape.radius=Capsule.RADIUS
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=game.player.collision_mask
	query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*Capsule.CENTER)
	query.exclude=[game.player.get_rid()]
	return game.player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func board(game)->void:
	if game.ui.page!="map" or game.ui.group!=4 or game.ui.stop_index!=STOP or not allowed(game):return
	game.travel(CAR)
	var stop=game.route.land.halt
	if not stop or stop.zone!=STOP:return
	var target:Vector3=stop.to_global(stop.yard.stand())
	if not _clear(game,target):
		game.run.notify("Перрон занят. Вы у вагона № 149.")
		return
	var face:Vector3=(stop.to_global(COUNTER)-target-Vector3.UP*1.619).normalized()
	game.player.warp(target,atan2(-face.x,-face.z),asin(face.y))
	game.run.d.player=target
	game.run.d.yaw=game.player.yaw
	game.run.d.pitch=game.player.pitch
	game.route.sync(target,.0,true)
	game.player.update_cursor()
	if not game.prefs.opts.motion:return
	elapsed=.0
	marks=stop.yard.axle_marks()
	next_axle=0
	braking=false
	active=true
	paused=false
	game.open_menu("draisine")
	game.view.fov=game.player.camera.fov
	game.view.near=.04
	game.view.current=true
	_frame(game,.0)

func stop_ride(game)->void:
	if not active:return
	active=false
	paused=false
	game.audio.set_train_motion(.0)
	if game.route and game.route.land.halt and game.route.land.halt.zone==STOP:
		game.route.land.halt.yard.park()

func leave(game)->void:
	if not active:return
	stop_ride(game)
	game.close_menu()
	game.player.update_cursor()

func pause(game,on:bool)->void:
	paused=on
	game.ui.buttons.clear()
	if on:game.audio.set_train_motion(.0)

func event(game,e:InputEvent)->void:
	if e.is_action_pressed("menu") or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and not KEY_ESCAPE in game.prefs.keys.values()):
		pause(game,not paused)
	elif e.is_action_pressed("save"):game.save_game()
	elif e.is_action_pressed("interact"):leave(game)
	elif e is InputEventMouseButton and not e.double_click and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for b in game.ui.buttons:
			if not b[0].has_point(e.position):continue
			if b[1]=="alight":leave(game)
			elif b[1]=="halt_trip":pause(game,not paused)
			return

func tick(game,dt:float)->void:
	if not active or paused:return
	elapsed=minf(DURATION,elapsed+dt)
	if elapsed>=DURATION:
		leave(game)
		return
	var land=game.route.land
	if not land.halt or land.halt.zone!=STOP:
		leave(game)
		return
	# Пока едет дрезина, на перроне продолжается смена. Время партии,
	# экономика и техника под управлением игрока остановлены.
	land.halt.tick(dt,game.player.position,game.route.air.daylight,false)
	_frame(game,elapsed/DURATION)
	game.audio.tick(dt,game.route.air.wind,false,-1.,.0,.0,game.route.air.daylight<.38)

func _frame(game,t:float)->void:
	var stop=game.route.land.halt
	var progress:=1.5*t-.5*t*t*t
	var pose:Transform3D=stop.global_transform*stop.yard.ride_at(progress)
	while next_axle<marks.size() and progress>=marks[next_axle]:
		game.audio.play("joint",1.-.048*(next_axle%2)-.024*(next_axle/2),-15.-1.4*next_axle)
		next_axle+=1
	if t>=.858 and not braking:
		braking=true
		game.audio.play("shoe",.946,-15.)
	var eye:Vector3=pose*SEAT
	var ahead:=pose.basis.z.slerp(Vector3(.961,-.098,.26).normalized(),.052+.728*smoothstep(.22,.97,t))
	ahead.y=-.117
	game.view.look_at_from_position(eye,eye+ahead,Vector3.UP)
	game.audio.set_train_motion(.72*(1.-t*t))
	fade=smoothstep(.913,1.,t)

func draw(u)->void:
	if fade>.0:u.draw_rect(Rect2(Vector2.ZERO,u.size),Color("#14201f",fade*.92))
	if paused:u.draw_rect(Rect2(Vector2.ZERO,u.size),Color("#09171593"))
	var x:float=u.center.x-338. if paused else 29.
	var y:float=u.center.y-43. if paused else 27.
	u.panel(x,y,676.,86.,u.DARK,14,u.LINE)
	u.txt(x+22.,y+33.,"ОЛЬХОВАЯ   /   № 149",16,u.BRASS,u.heavy)
	var text:="Поездка на паузе" if paused else "К кассам на дрезине"
	if u.save_flash>.0:text="Сохранено у касс"
	u.txt(x+22.,y+63.,text,19,u.PAPER,u.heavy,245.)
	var key:String=u.prefs.label("menu")
	u.btn(x+264.,y+16.,215.,54.,key+("   Продолжить" if paused else "   Пауза"),"halt_trip",null,"",17)
	u.btn(x+491.,y+16.,169.,54.,u.prefs.label("interact")+"   Сойти","alight",null,"amber",17)
