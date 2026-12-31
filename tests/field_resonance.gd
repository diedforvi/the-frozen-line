extends "res://tests/field_hook.gd"
## Парные испытания в работающем составе из одного снимка партии.
const ROOT123="res://.cache/hands123/"
const TEMP="user://manual123/"
const Miner=preload("res://core/mining.gd")
var idx:=108

func _boot() -> bool:
	if not _create():return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP))
	game.prefs.save_path=TEMP+"settings.cfg"
	if view:
		folder=ROOT123+("review/" if flags.is_empty() else flags[0]+"/")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	return true

func _load(base:int=108) -> bool:
	run.save_path="user://reference/crossing_%03d.sav"%base
	if not _ok(game.begin(true),"загрузка контрольной партии"):return false
	run.save_path=TEMP+"working.sav"
	game.ui.visible="ui" in flags
	if run.d.riding>=0:game.fleet.dismount()
	await _frames(35)
	return true

func _tool(tool_id:int) -> void:
	if not _ok(tool_id in run.d.tools,"в инвентаре"):return
	game.player.select(tool_id)
	await _frames(27)

func _place(where:Vector3,target:Vector3) -> void:
	await _at(where,target)
	await _frames(53)
	await _face(target)
	await _frames(10)

func _view(label:String) -> void:
	var p=game.player
	var h:Dictionary=p.probe
	var result:Dictionary=p.miner.preview()
	var obj=h.get("collider")
	var entry:String="мимо"
	if is_instance_valid(obj):
		entry="%s | лёд %d | магнит %d | %s"%[obj.name,obj.get_meta("ice_id",-77),p.anchor._metal_index(h),obj.get_meta("action","")]
	print(label," · ",p.position," → ",h.get("position",Vector3.ZERO)," ",entry," · ",p.miner.special_hint())
	if not result.is_empty():print("  ",result.sites,"  ",result.get("bin",Vector3.ZERO))

func _swing(alt:=true,key:="") -> Dictionary:
	var p=game.player
	var t:float=run.d.elapsed
	var mass:float=run.d.mined
	var hits:int=run.d.hits
	var was:float=run.d.manual
	var bags:float=S.weight(run.d.bag)
	var account_before:float=run.d.money
	var timer:=Time.get_ticks_usec()
	if not key.is_empty():_snap(key+"_a")
	_press("secondary" if alt else "primary")
	var step:=0
	var act:Dictionary={}
	var delay:=-1.
	var slowest:=0
	var touch:=-1
	for j in 145:
		var frame:=Time.get_ticks_usec()
		await physics_frame
		slowest=maxi(slowest,Time.get_ticks_usec()-frame)
		step+=1
		if run.d.mined>mass and delay<.0:
			delay=run.d.elapsed-t
			touch=step
			act=p.miner.special.duplicate(true)
		if view and not key.is_empty() and touch>=0 and step-touch in [2,13,26]:_snap(key+"_%02d"%(step-touch))
		if view and key in ["rotor","roof_108","roof_112","filled","mirror"] and touch>=0 and step-touch==12:
			print("Крошка: ",p.miner._technique.trace._flight.size()," · цель ",act.get("bin"))
			await _aim(-.834,-.335)
		if p.miner.rest<=.0 and step>1:break
	var gain:float=run.d.mined-mass
	if gain>.0:
		_ok(run.d.hits==hits+1,"один взмах")
		_ok(absf(run.d.manual-was-gain)<.0001,"вся добыча ручная")
	print("  Взмах · %.3f кг, %+.3f в сумку, %+.3f ₽, %.3f с контакт и %.3f с цикл · %s · точек %d · пиковый такт %.3f мс"%[gain,S.weight(run.d.bag)-bags,run.d.money-account_before,delay,run.d.elapsed-t,act.get("mode","обычный"),act.get("sites",[]).size(),slowest*.001])
	return {"act":act,"mass":gain,"delay":delay,"time":run.d.elapsed-t,"price":run.d.money-account_before,"ms":(Time.get_ticks_usec()-timer)*.001}

func _watch_bin(key:String) -> void:
	if not view:return
	await _aim(-1.105,-.614)
	_snap(key+"_bin")
	await _frames(15 if key=="roof_112" else 21)
	_snap(key+"_entry")
	await _frames(18)
	_snap(key+"_after")

func _trial() -> void:
	group="Первый вагоно-километр"
	if not await _load():return
	idx=108
	var z:float=-20.*idx
	print("Партия · сдано ",run.d.sold," · позиция ",game.player.position," · место ",run.value("bag")," · вагон ",C.car(idx)," · поле ",run.clear_fraction(idx))
	for v in run.d.vehicles:print("  Кузов ",v.kind," ",v.pos," ",v.get("drive",.0)," ",S.weight(v.stock))
	_mass()
	await _tool(8)
	await _place(Vector3(.0,1.21,z-.5),Vector3(-1.415,1.67,z+.4))
	_view("Сталь из салона")
	await _swing(true,"echo")
	await _frames(10)
	_view("Салон после удара")
	_mass()
	await _tool(9)
	await _place(Vector3(1.295,8.35,z+6.6),Vector3(.52,4.35,z+1.4))
	_view("С крыши")
	game.fleet.call_vehicle(4)
	await _frames(23)
	await _aim(.045,-.234)
	await _frames(9)
	_view("После вызова")
	await _swing(true,"rotor")
	await _watch_bin("rotor")
	var trace=game.player.miner._technique.trace
	if trace:print("Крошка: ",trace._flight.size()," · камера ",game.player.camera.global_position," → ",-game.player.camera.global_basis.z)

	_mass()

func _start() -> void:
	if not _boot():return
	await _trial()
	print("Механика · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
