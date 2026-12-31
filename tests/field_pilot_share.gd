extends "res://tests/field_pilot_shift.gd"
## Два механизма на одном поле. Нельзя дважды вынуть один и тот же лёд,
## повторно выдать награду или потерять остаток в момент сохранения.
const Field = preload("res://ice/field.gd")
const SHARE := "user://field_pilot_share.sav"

func _shared(portal:bool):
	await _new("Одна оболочка с двух сторон · "+("рама" if portal else "ротор"),F.BOREAL,0,-1.)
	var own := _place(F.VORTEX,0,1.)
	game.player.warp(own.pos+Vector3.RIGHT*2.,.0,-.17)
	game.fleet.mount(F.VORTEX)
	run.d.permits.shift = true
	if not portal: run.toggle_part("pilot_roof")
	_ok(run.enabled("pilot_roof")==portal,"режим захвата")
	_ok(run.invest("pilot_track") and run.invest("pilot_snow"),"попутная подрезка")
	var total := S.empty()
	for i in 3: total[C.sort_id(i)] += game.route.field_for_worker(i).total_kg()
	var crystals:int = run.d.crystals
	_ok(pilot.start(2,true) and pilot.shift_start(kind,2),"два одновременных задания")
	var n := 0
	var saved := false
	var cuts := 0
	var last_mass := .0
	while n<2900 and (pilot.active() or pilot.shift_active()):
		await physics_frame
		n+=1
		if run.d.mined<=last_mass: continue
		cuts+=1
		last_mass = run.d.mined
		for i in 6:
			_ok(absf(run.d.production[i]-v.stock[i]-own.stock[i]-run.d.processed[i])<.0001,"в кузовах сорт "+str(i))
			_ok(run.d.production[i]<=total[i]+.0001,"исходный запас сорта "+str(i))
		if not saved and minf(S.weight(v.stock),S.weight(own.stock))>.01:
			var other:Array = own.stock.duplicate()
			_cycle()
			own = run.vehicle(F.VORTEX)
			_ok(own.stock==other and pilot.active() and pilot.shift_active(),"возврат второго кузова")
			saved = true
	_ok(saved and n<2900 and run.d.cleared==3,"одна отметка на вагон")
	_ok(run.d.crystals==crystals+3,"по одному кристаллу")
	_ok(run.d.mined>=S.weight(total)*(1.-Field.RESIDUE) and run.d.mined<=S.weight(total)+.0001,"масса оболочек")
	_ok(absf(v.pos.z+40.)<.01 and absf(own.pos.z+40.)<.01,"обе финишировали")
	_cycle()
	await _frames(3)
	_ok(absf(run.d.mined-last_mass)<.0001 and run.d.cleared==3,"после загрузки нет повторной добычи")
	print("Общий участок   %.2f с   %.2f кг из %.2f   %d тактов со сколами"%[n/60.,last_mass,S.weight(total),cuts])

func _partial():
	await _new("Неполное задание в старом слоте",F.LYNX,3)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,4),"назначение")
	var snapshot:Dictionary = run.d.shift.duplicate(true)
	for key in ["portal","speed","working_at"]:
		run.d.shift = snapshot.duplicate(true)
		run.d.shift.erase(key)
		v.drive = .002
		_ok(game.save_game() and game.begin(true),"загрузка без "+key)
		loads+=1
		pilot = game.fleet.pilot
		v = run.vehicle(kind)
		_ok(run.d.shift.is_empty() and is_zero_approx(v.drive) and kind in pilot.shift_choices(),"свободная машина")
		await _frames(4)
		_ok(run.d.mined==.0,"не начислено")

func _test():
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	run = game.run
	run.save_path = SHARE
	run.notice.connect(func(label:String,_style:String):last=label)
	game.prefs.opts.autosave = false
	game.prefs.opts.quality = 0
	game.prefs.opts.motion = false
	game.prefs.opts.snow = false
	game.configure()
	await _shared(true)
	await _shared(false)
	await _partial()
	print("ОБЩИЙ УЧАСТОК   ",checks-failed,"/",checks,"   загрузок ",loads)
	quit(1 if failed>0 else 0)
