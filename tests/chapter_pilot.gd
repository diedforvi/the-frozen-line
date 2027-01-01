extends "res://tests/field_pilot_shift.gd"
## Два вида автозахвата. Выданы машина, допуск к бригаде и переход к
## проверке связи. Лёд, рейсы, сдача задания и сохранения штатные.
const Ch=preload("res://core/chapter.gd")
var feed:=[]
var folder:="user://snaps/pilot/"
func _snap(name_tag:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+name_tag+".png")

func _authorize()->void:
	Ch.note_edge(run.d,true)
	Ch.finish(run.d,"switch",false)
	for i in [6,20,52]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"phone",false)
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	_ok(not Ch.may_start(run.d),"узловая почта не снимает последнее ограничение")
	preload("res://tests/line_fixture.gd").clearances(run.d)
	game.route.release_head()

func _crew(mounted:bool,back:bool=false):
	feed.clear()
	await _new("Ограждение · "+("в кабине" if mounted else "без водителя"),F.VORTEX,499)
	run.d.permits.shift=true
	run.d.best=499
	if mounted:
		game.player.warp(v.pos+Vector3.RIGHT*2.7,.0,-.08)
		game.route.sync(v.pos,.15,true)
		game.fleet.mount(kind)
		await _frames(10)
		_ok(run.d.riding==kind,"в кабине")
		_ok(pilot.start(499,true),"автозахват № 500")
	else:
		_ok(pilot.shift_start(kind,499),"заказ № 500")
	var count:=0
	var restored:=false
	var first:float=game.route.field_for_worker(499).total_kg()
	while count<4800 and not run.d.chapter.crew_hold:
		await physics_frame
		count+=1
		if run.d.mined>.0 and not restored and not run.d.chapter.crew_hold:
			_cycle()
			restored=true
		if not pilot.active() and not pilot.shift_active():break
	await _frames(190)
	_ok(run.d.chapter.crew_hold and run.d.cleared==0,"у таблички")
	var guarded:float=game.route.field_for_worker(499).remaining_kg()
	_ok(guarded>0. and absf(guarded+run.d.mined-first)<.001,"остаток")
	_balance()
	var prev:float=run.d.mined
	print(count," тактов   ",guarded," кг у знака   ",feed.slice(-2))
	if mounted:
		_ok(pilot.active() and pilot.status().phase=="Проверка линии","водитель ждёт с сохранённой целью")
		_ok(not feed.any(func(line):return "нет захвата" in line.to_lower()),"причина остановки")
		await _snap("cab")
		run.d.chapter.pinned=false
		var button:=InputEventAction.new()
		button.action="worklog"
		button.pressed=true
		game._input(button)
		await _frames(3)
		_ok(game.ui.page=="casebook","дело доступно из кабины даже без метки")
		await _snap("case")
		game._input(button)
		_ok(game.ui.page=="","возврат к управлению")
	else:
		_ok(pilot.shift_active() and pilot.shift.phase=="Проверка линии","заказ ждёт ответа")
	_cycle()
	await _frames(80)
	_ok(run.d.mined==prev and run.d.chapter.crew_hold,"защита после загрузки")
	if back:
		if mounted:_ok(pilot.start(498,true),"обратный путь")
		else:
			pilot.shift_stop()
			_ok(pilot.shift_start(kind,498),"обратный заказ")
	else:
		_authorize()
		_cycle()
		if mounted:_ok(pilot.active(),"заказ в кабине сохранился после допуска")
	var elapsed:=0
	while (pilot.active() or pilot.shift_active()) and elapsed<3800:
		if back and Ch.waiting(run.d,498):break
		await physics_frame
		elapsed+=1
	if back:
		_ok(run.clear_fraction(498)>.5 and run.clear_fraction(498)<1. and Ch.waiting(run.d,498) and run.clear_fraction(499)<1.,"можно сменить заказ и освободить борт следующего вагона до границы")
	else:
		_ok(run.clear_fraction(499)==1. and run.d.cleared==1,"завершение расчистки после допуска")
		_ok(absf(run.d.mined+run.car_data(499).get("rime_kg",.0)-first)<.001,"добыча всего остатка")
	_balance()
	print("После допуска / назад ",back,"  ",elapsed," тактов   ",run.d.mined," кг   ",last)

func _test():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	run.save_path="user://chapter_pilot.sav"
	run.notice.connect(func(label:String,_style:String):last=label;feed.append(label))
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.configure()
	for mounted in [true,false]:
		await _crew(mounted)
		if not "first" in OS.get_cmdline_user_args():await _crew(mounted,true)
	print("Проверок ",checks,"   ошибок ",failed,"   загрузок ",loads)
	game.queue_free()
	await _frames(6)
	quit(1 if failed>0 else 0)
