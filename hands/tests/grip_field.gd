extends "res://tests/field_hook_gear.gd"
## Живая партия только в тестовом профиле. Движение персонажа проходит через
## Player, нажатия — через Main._input. Взаимодействия с мышью ОС нет.
const Model=preload("res://hands/viewmodel.gd")
const Duration=preload("res://core/mining.gd")
const TEST_SAVE="user://grip_130.sav"
const OUTPUT_ROOT="res://.cache/grasp130/"
var reel_path:=""
var reel_on:=false
var reel_start:=0
var reel_number:=0
var contacts:=0
var amount:=.0
var events:=PackedFloat64Array()
var frames_seen:=0
var contacts_in_motion:=0
var miss:=.0

func _start() -> void:
	group="Хват от первого лица"
	if flags.is_empty():flags=PackedStringArray(["grip"])
	flags[0]=flags[0].get_file().validate_filename()
	if flags[0] in ["",".",".."]:flags[0]="grip"
	if not _create():return
	run.save_path=TEST_SAVE
	game.prefs.save_path="user://grip_130.cfg"
	game.prefs.opts.motion=true
	game.prefs.opts.quality=1 if view else 0
	game.prefs.opts.scale=.95
	game.prefs.opts.fov=76.
	if view:
		view.size=Vector2i(1056,660) if "video" in flags else Vector2i(1280,800)
		folder=OUTPUT_ROOT+flags[0]+"/"
		reel_path=folder+"reel/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(reel_path))
	game.configure()
	if "line" in flags or not "hoist" in flags:await _line()
	if "hoist" in flags or not "line" in flags:await _hoist()
	if "video" in flags and view:
		var times:=FileAccess.open(folder+"timing.txt",FileAccess.WRITE)
		if _ok(times!=null,"время кадров"):
			for t in events:times.store_line("%.6f"%t)
			times.close()
		print("Запись · кадров ",reel_number,", время %.4f с"%events[-1] if not events.is_empty() else "")
	print("Максимальное отклонение от метки %.5f пкс при высоте 1080"%miss)
	print("Партия · проверок ",checks,", контактов ",contacts,", сколов ",contacts_in_motion,", ошибок ",failures)
	if view:view.queue_free()
	else:game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)

func _capture() -> void:
	if not reel_on or not view:return
	frames_seen+=1
	var t:=float(Time.get_ticks_usec()-reel_start)*.000001
	if not events.is_empty() and t<events[-1]+.026:return
	RenderingServer.force_draw(false,1./60.)
	var pic:=view.get_texture().get_image()
	var file:=reel_path+"%04d.jpg"%reel_number
	if pic.save_jpg(file,.932)!=OK:push_error("Не удалось записать "+file)
	events.append(t)
	reel_number+=1

func _record(value:bool) -> void:
	if "video" not in flags or not view:return
	if value==reel_on:return
	reel_on=value
	if value:
		reel_start=Time.get_ticks_usec()-(roundi(events[-1]*1000000.)+33333 if not events.is_empty() else 0)
		process_frame.connect(_capture)
	else:process_frame.disconnect(_capture)

func _photo(label:String) -> void:
	if not view or reel_on:return
	if not "stills" in flags:return
	for i in 2:RenderingServer.force_draw(false,1./60.)
	var pic:=view.get_texture().get_image()
	_ok(not pic.is_empty() and pic.save_jpg(folder+label+".jpg",.947)==OK,"кадр "+label)

func _link() -> void:
	game.ui.visible="ui" in flags
	game.layer.visible="ui" in flags
	game.player.miner.contact.connect(_contact)

func _contact(alt:bool) -> void:
	var p=game.player
	var m=p.hands
	var id:int=run.d.tool
	contacts+=1
	_ok(m._current==id and m._switch>=.999,"комплект на контакте")
	_ok(m._gloves[0].visible and m._gloves[1].visible==(id==2 or id>=4),"обе опоры")
	for side in 2:
		if not m._gloves[side].visible:continue
		var point:Transform3D=m._held.transform*Model.grip_frame(id,side)
		var glove:Transform3D=m._gloves[side].global_transform
		_ok(glove.origin.distance_to(point.origin)<.00001 and point.basis.y.dot(glove.basis.y)>.9999,"ось опоры")
		var wrist:Vector3=glove*Model.Outfit.WRIST
		_ok(wrist.distance_to(m._sleeves[side].position)<.00001,"контакт у запястья")
	var local:Vector3=Model.CONTACT[id][0]
	if alt and id==0:local.x=-.043
	if id==5 or id==6:local=m._rotor.transform*(local-Model.PIVOT[id])
	if id==7:local=m._rotor.transform*Vector3.UP
	if id==8:local=m._rotor.position
	var tip:Vector3=m._held.transform*local
	var px:=Vector2(tip.x,tip.y).length()*540./(-tip.z*tan(deg_to_rad(29.)))
	miss=maxf(miss,px)
	_ok(px<.25,"положение в момент добычи "+str(id))
	var obtained:float=run.d.mined-amount
	amount=run.d.mined
	if obtained>.0001:contacts_in_motion+=1
	if not "series" in flags:_ok(obtained>.0001,"снят лёд "+str(id))
	print("%d %s · высота %.3f, z %.2f, масса +%.4f кг, до метки %.5f пкс"%[id,"ПКМ" if alt else "ЛКМ",p.position.y,p.position.z,obtained,px])
	_photo("hit%d_%d"%[int(alt),id])

func _kit() -> void:
	run.d.money=8000000.
	for id in 10:_ok(run.equip(id),"покупка "+str(id))
	for j in 6:_ok(run.improve("bag"),"вместимость рюкзака")
	_buy(["field_bag","field_bag","field_bag"])
	_ok(run.improve("boots") and run.prototype("swift"),"курьер")
	for j in 6:_ok(run.improve("tank"),"бункер")
	_buy(["swift_speed","swift_speed","swift_speed","swift_range","swift_early","swift_sort","swift_extra","swift_extra"])
	_ok(run.equip(0),"лопатка")
	game.player.switch()
	await _frames(26)

func _pan(start:float,finish:float,turn:float) -> void:
	var p=game.player
	p.gamepad_walk=Vector2(.715,.0)
	for frame in 24:
		var step:=smoothstep(.0,1.,float(frame+1)/24.)
		var target:=lerpf(start,finish,step)
		var yaw:=PI*.5+.106*sin(PI*step)*turn
		var look:=InputEventMouseMotion.new()
		look.relative=Vector2(-wrapf(yaw-p.yaw,-PI,PI),p.pitch-target)/(game.prefs.opts.sensitivity*.011)
		game._input(look)
		await physics_frame
	p.gamepad_walk=Vector2.ZERO
	await _frames(5)

func _line() -> void:
	seed(73063)
	_ok(game.begin(false),"новая партия")
	_link()
	amount=.0
	await _kit()
	await _at(Vector3(4.14,.075,7.36),Vector3(1.,1.68,7.36))
	await _frames(18)
	if view:
		for i in 6:RenderingServer.force_draw(false,1./60.)
	_record(true)
	for id in 10:
		var p=game.player
		if id>0:
			p.select(id)
			var pitch:float=[.01,.11,-.16,.33,.15,.062,.27,-.093,.14,.42][id]
			await _pan(p.pitch,pitch,1. if id%2==1 else -1.)
		_ok(p.hands._current==id,"смена "+str(id))
		_photo("rest_%d"%id)
		await _frames(22 if id>0 else 38)
		var before:=contacts
		_press("primary")
		await _frames(ceili(Duration.duration(id,false)*60.)+9)
		_ok(contacts==before+1,"один удар "+str(id))
		if id in [0,5] and "series" in flags:
			await _frames(22)
			_press("primary")
			await _frames(ceili(Duration.duration(id,false)*60.)+9)
		await _frames(4)
	await _frames(19)
	_record(false)
	_mass()
	if not "quick" in flags:
		var p=game.player
		await _at(Vector3(4.14,.075,-12.64),Vector3(1.,1.68,-12.64))
		for id in 10:
			if id>0:await _pan(p.pitch,.23*sin(.86*id),1.)
			p.select(id)
			await _frames(3+id%4)
			var before:=contacts
			_press("secondary")
			await _frames(ceili(Duration.duration(id,true)*60.)+17)
			_ok(contacts==before+1,"первый удар сразу после смены "+str(id))
		for id in [3,0,9,8,7,4,0,4,5,7,9,0]:
			p.select(id)
			await _frames(2)
		await _frames(30)
		_ok(p.hands._current==0 and p.hands._switch==1.,"возврат после быстрой прокрутки")
		var before:float=run.d.mined
		var calls:=contacts
		p.select(7)
		await _frames(23)
		_press("primary")
		await _frames(3)
		_ok(p.hands._phase<.4 and p.miner.windup>.0,"есть замах до паузы")
		game.open_menu("pause")
		var held:Transform3D=p.hands._held.transform
		await _frames(18)
		_ok(not p.hands._panel.visible and p.hands._held.transform==held,"замах остановлен")
		game.close_menu()
		await _frames(22)
		_ok(p.hands._phase>=.999 and not p.hands._rotor.visible and contacts==calls and run.d.mined==before,"нет удара после отмены")
		game.open_menu("tools")
		p.select(0)
		game.close_menu()
		_ok(p.hands._current==0 and not p.hands._gloves[1].visible,"выбор при закрытых руках")
		_ok(game.save_game() and game.begin(true),"запись партии у вагона")
		_link()
		await _frames(9)
		_ok(game.player.hands._current==0 and absf(run.d.mined-before)<.0001,"восстановленная лопатка")
		_mass()

func _hoist() -> void:
	group="Трос и направляющие"
	if not await _hang(["hook_reach","hook_reach","hook_sling"]):return
	_link()
	amount=.0
	await _kit()
	var p=game.player
	await _face(p.hook+Vector3(.0,-.52,-.65))
	await _frames(22)
	if view:
		for i in 5:RenderingServer.force_draw(false,1./60.)
	_record(true)
	var list:=[0,5,9] if "video" in flags else range(10)
	for id in list:
		p.select(id)
		await _frames(30)
		_ok(p.hooked and p.anchor.hanging and p.cable.visible,"подвес с инструментом "+str(id))
		_photo("winch_%d"%id)
		await _frames(35 if "video" in flags else 2)
	_record(false)
	game.open_menu("pause")
	await _frames(6)
	_ok(not p.hands._panel.visible and not p.cable._frame.visible,"пауза")
	game.close_menu()
	await _frames(6)
	_ok(p.hands._panel.visible and p.cable._frame.visible,"возврат")
	var tool:int=run.d.tool
	_ok(game.save_game() and game.begin(true),"запись на высоте")
	_link()
	p=game.player
	await _frames(14)
	_ok(p.hooked and p.cable.visible and p.hands._current==tool,"лебёдка после загрузки")
	_press("winch")
	await _frames(12)
	_ok(not p.hooked and not p.cable._frame.visible,"уборка лебёдки")
	_mass()
