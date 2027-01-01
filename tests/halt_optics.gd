extends SceneTree
## Графическая проверка вкладок видоискателя, светового стола и створов.
## Режим all перебирает все 172 комбинации, не учитывая текст за стеклом.
## В режиме game переходы между приборами сценарные. Осмотр через прицел,
## ответы мышью, повторный осмотр после загрузки без перемещения.
## Для проверки снимка на другой станции после перезапуска запустите
## режим restore отдельным процессом после game.
## Дополнительный аргумент loupe у game и restore проверяет передачу
## снимка, ранний визит и крупный шрифт на отдельном профиле.
const Art=preload("res://ui/halt_optics.gd")
const TESTS:=[
	["winch",{"level":2},"winch_upper"],
	["winch",{"level":0},"winch_lower"],
	["cradle",{"level":2,"focus":0},"start"],
	["cradle",{"level":1,"focus":2},"river"],
	["cradle",{"level":0,"focus":0},"near"],
	["cradle",{"level":0,"focus":1},"sharp"],
	["photo",{},"print"],
	["photos",{"turn":0,"slide":0},"pair"],
	["photos",{"turn":3,"slide":-2},"limits"],
	["photos",{"turn":-2,"slide":1},"aligned"],
	["panorama",{},"portal"],
	["lens",{"beams":[0,0,0]},"signals"],
	["lens",{"beams":[3,1,4]},"match"],
	["buoys",{},"cord"]
]
const OUT:="res://.cache/halt_optics/"
var output:=""
var failures:=0
var count:=0
var game
var screen:Instrument
var previous:={}
var args:=OS.get_cmdline_user_args()

class Instrument:
	extends "res://ui/ink.gd"
	var subject:=""
	var state:Dictionary
	var edge:=.0
	var cost:=0
	func _draw()->void:
		if subject.is_empty():return
		begin()
		edge=size.x-558.-clampf(size.x*.046,42.,96.)
		draw_rect(Rect2(Vector2.ZERO,size),Color("#73857e"))
		var stamp:=Time.get_ticks_usec()
		Art.draw(self,edge,subject,state)
		cost=Time.get_ticks_usec()-stamp
		# Эта метка обнаружит оставшийся от прибора поворот или сдвиг.
		draw_rect(Rect2(edge,11.,10.,10.),Color.RED)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		printerr("Нужен графический запуск")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func check(ok:bool,what:String)->void:
	if not ok:
		printerr("СБОЙ  ",what)
		failures+=1

func show(what:String,state:Dictionary,label:String="")->void:
	var initial:=state.duplicate(true)
	screen.subject=what
	screen.state=state
	screen.queue_redraw()
	await RenderingServer.frame_post_draw
	check(screen.state==initial,"изменились данные "+what)
	var image:=root.get_texture().get_image()
	var ratio:=image.get_width()/screen.size.x
	var center:=Vector2(screen.edge*.5,screen.size.y*.5)
	var start:=center-Vector2(332.,280.)
	var size:=Vector2(664.,560.)
	check(start.x>0. and start.y>0. and start.x+size.x<screen.edge and start.y+size.y<screen.size.y,"границы "+what)
	var color:=image.get_pixelv(Vector2i(Vector2(screen.edge+5.,16.)*ratio))
	check(color.r>.92 and color.g<.08 and color.b<.08,"сброс трансформации "+what)
	var clip:=Rect2i(Vector2i((start+Vector2(39.,113.))*ratio),Vector2i(Vector2(586.,303.)*ratio))
	var code:=hash(image.get_region(clip).get_data())
	if not previous.has(what):previous[what]={}
	var table:Dictionary=previous[what]
	check(table.get(code,state)==state,"картинка неподвижна "+what+" "+str(state))
	table[code]=state
	if label!="":
		var picture:=image.get_region(Rect2i(Vector2i((start-Vector2(18.,18.))*ratio),Vector2i((size+Vector2(36.,36.))*ratio)))
		check(picture.save_png(output+label+".png")==OK,"файл "+label)
		print(label,"   ",screen.cost," мкс   ",image.get_size(),"   ",screen.size)
	count+=1

func _stand()->void:
	screen=Instrument.new()
	root.add_child(screen)
	for j in 3:await process_frame
	for entry in TESTS:await show(entry[0],entry[1],entry[2])
	if "all" in args:
		for i in 3:
			await show("winch",{"level":i})
			for j in 3:await show("cradle",{"level":i,"focus":j})
		for i in range(-3,4):
			for j in range(-2,3):await show("photos",{"turn":i,"slide":j})
		for i in 5:
			for j in 5:
				for k in 5:await show("lens",{"beams":[i,j,k]})
		for key in ["winch","cradle","photos","lens"]:
			var n:int=previous[key].size()
			print(key,"   ",n," разных изображений")
			check(n=={"winch":3,"cradle":9,"photos":35,"lens":125}[key],"число состояний "+key)
	screen.queue_free()

func go()->void:
	var prefix:="restore_" if "restore" in args else "game_" if "game" in args else ""
	output=("res://.cache/loupe/" if "loupe" in args else OUT)+prefix+str(root.size.y)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if prefix!="":await _world()
	else:await _stand()
	var expected:int=TESTS.size()+(172 if "all" in args else 0)
	if prefix!="":expected=2 if "restore" in args else 13
	if "loupe" in args and "game" in args:expected+=4
	check(count==expected,"проверено %d кадров из %d"%[count,expected])
	for j in 3:await process_frame
	print("HALT OPTICS  кадров=",count,"  ошибок=",failures)
	quit(1 if failures else 0)

func _device(id:String,place:=true)->void:
	if game.ui.page!="":game.close_menu()
	var stop=game.route.land.halt
	var person:bool=stop.residents.has(id)
	if not stop.yard or not (person or stop.yard.props.has(id)):
		check(false,"нет прибора "+id)
		quit(1)
		await process_frame
		return
	if place:
		var offset:Vector3={
			"cradle":Vector3(24.5,.05,5.72),
			"photos":Vector3(23.,.075,-7.41),
			"tripod":Vector3(16.,.14,-11.2),
			"panorama":Vector3(23.3,.075,-1.47),
			"arkady":Vector3(16.22,.11,-3.067),
			"ship":Vector3(23.3,.12,-5.7),
			"buoys":Vector3(28.86,.12,3.54),
			"lens":Vector3(20.6,.12,1.33)
		}[id]
		var p:Vector3=stop.global_position+offset
		var target:Vector3=stop.residents[id].person.global_position+Vector3.UP*1.34 if person else stop.yard.props[id].global_position
		var to:Vector3=target-p-Vector3.UP*1.619
		game.player.warp(p,atan2(-to.x,-to.z),asin(to.normalized().y))
		game.run.d.player=p
		game.route.sync(p,.0,true)
	await physics_frame
	await physics_frame
	game.player.update_cursor()
	var hit:Dictionary=game.player.cross
	var tag:String=hit.collider.get_meta("point","") if not hit.is_empty() else ""
	check(tag==id,"в прицеле %s вместо %s"%[tag,id])
	var key:=InputEventAction.new()
	key.action="interact"
	key.pressed=true
	game._input(key)
	key.pressed=false
	game._input(key)
	check(game.ui.page=="dialogue" and game.route.local.card.has("halt") and stop.tasks.object==id,"осмотр "+id)
	if failures:
		quit(1)
		await process_frame

func _click(code:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var stop=game.route.land.halt
	var rev:int=stop.tasks.ticket
	for b in game.ui.buttons:
		if b[1]!="answer" or b[2]!=code:continue
		var m:=InputEventMouseButton.new()
		m.button_index=MOUSE_BUTTON_LEFT
		m.position=b[0].get_center()
		m.pressed=true
		m.double_click=true
		game._input(m)
		check(stop.tasks.ticket==rev,"повторное нажатие "+code)
		m.double_click=false
		game._input(m)
		m.pressed=false
		game._input(m)
		check(stop.tasks.ticket>rev,"ответ "+code)
		check(not stop.reply(code,rev),"старый ответ "+code)
		return
	check(false,"нет кнопки "+code)

func _save_and_load()->void:
	var stop=game.route.land.halt
	var s:Dictionary=stop.state.duplicate(true)
	var id:String=stop.tasks.object
	check(game.save_game(),"запись")
	check(game.begin(true) and not game.run.from_backup,"чтение")
	await _device(id,false)
	for k in s:
		if k not in ["crew","time"]:check(game.route.land.halt.state[k]==s[k],"изменено при загрузке "+k)

func _capture(label:String,kind:String)->void:
	var card:Dictionary=game.route.local.card
	check(card.get("extra","")==kind,"вкладыш "+label)
	var initial:Dictionary=game.route.land.halt.state.duplicate(true)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	check(game.route.land.halt.state==initial,"изменилось дело при отрисовке "+label)
	if kind=="photo":
		check(Art._plate.handover==(game.route.local.actor=="arkady"),"увеличение "+label)
	var bounds:=Rect2(Vector2.ZERO,game.ui.size)
	var answers:=[]
	for b in game.ui.buttons:
		check(bounds.encloses(b[0]),"кнопка за краем "+str(b))
		if b[1]=="answer":answers.append(b[2])
	for row in card.rows:check(answers.has(row[1]),"нет клавиши "+str(row[1]))
	var image:=root.get_texture().get_image()
	if kind=="photo" and game.route.local.actor=="arkady":
		# Внутри стекла должны быть видны тёмный верх, светлый пояс
		# и красная труба. Смотрим именно на отрисованный кадр.
		var center:Vector2=Art._plate.anchor+Art.Plate.LOUPE
		var scale:float=image.get_width()/game.ui.size.x
		var cap:=image.get_pixelv(Vector2i((center+Vector2.UP*29.)*scale))
		var band:=image.get_pixelv(Vector2i((center+Vector2.DOWN*23.)*scale))
		var pipe:=image.get_pixelv(Vector2i((center+Vector2.DOWN*71.)*scale))
		check(cap.r<.52 and band.r>.72 and band.g>.68 and pipe.r>.5 and pipe.g<.42,"деталь в стекле "+label)
	check(image.save_png(output+label+".png")==OK,"кадр "+label)
	count+=1

func _offer(available:bool)->void:
	var found:=0
	for row in game.route.local.card.rows:
		if row[1]=="frame":found+=1
	check(found==int(available),"предложение показать отпечаток")
	check(game.route.local.card.extra=="","отпечаток до выбора или в повторном разговоре")

func _world()->void:
	var profile:="user://loupe/" if "loupe" in args else "user://halt_optics/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(profile))
	game=load("res://main.tscn").instantiate()
	if not game.has_method("begin"):
		check(false,"основная сцена не загрузилась")
		game.free()
		return
	game.test_mode=true
	root.add_child(game)
	game.run.save_path=profile+"probe.sav"
	game.prefs.save_path=profile+"settings.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.configure()
	if "restore" in args:
		if not game.begin(true) or game.run.from_backup:
			check(false,"нет основного сохранения после game")
			game.queue_free()
			return
		for i in [3,5,7]:
			var data:Dictionary=game.run.d.halts.get(i,{})
			check(data.get("done",false) and data.get("help",-1)==0,"прогресс станции "+str(i))
		await _device("lens",false)
		await _capture("match","lens")
		await _device("ship")
		await _capture("framed","photo")
		if "loupe" in args:
			await _device("arkady")
			_offer(false)
			check(game.route.land.halt.state.framed,"отпечаток после перезапуска")
		game.queue_free()
		return
	check(game.begin(false),"новая игра")
	for i in 3:await process_frame
	if "loupe" in args:
		game.travel(499,-1,true)
		await _device("arkady")
		_offer(false)
		await _capture("early","")
	game.travel(193,-1,true)
	await _device("cradle")
	await _capture("start","cradle")
	await _click("snap")
	check(game.route.land.halt.state.misses==1 and not game.route.land.halt.state.help,"навязана подсказка")
	await _click("down")
	await _click("down")
	await _capture("near","cradle")
	await _save_and_load()
	await _click("focus")
	await _capture("sharp","cradle")
	await _click("snap")
	check(game.route.land.halt.state.done,"снимок")
	await _capture("print","photo")
	game.travel(280,-1,true)
	await _device("photos")
	await _capture("pair","photos")
	await _click("align")
	await _click("ccw")
	await _click("ccw")
	await _save_and_load()
	await _click("plus")
	await _click("align")
	check(game.route.land.halt.state.aligned and not game.route.land.halt.state.done,"опознана щель")
	await _capture("aligned","photos")
	await _device("tripod")
	await _click("left_leg")
	check(not game.route.land.halt.state.done,"левая опора")
	await _click("right_leg")
	check(game.route.land.halt.state.done,"площадка")
	game.travel(280,-1,true)
	await _device("panorama")
	await _capture("portal","panorama")
	game.travel(499,-1,true)
	await _device("arkady")
	if "loupe" in args:
		_offer(true)
		await _save_and_load()
		_offer(true)
		await _capture("ready","")
	await _click("frame")
	await _capture("copy","photo")
	if "loupe" in args:
		game.prefs.opts.caption_scale=1.35
		await _capture("copy_large","photo")
		game.prefs.opts.caption_scale=1.
	await _click("back")
	_offer(false)
	if "loupe" in args:
		await _save_and_load()
		_offer(false)
		check(game.route.land.halt.state.framed,"отпечаток после загрузки")
		await _capture("after","")
	await _device("ship")
	await _capture("framed","photo")
	await _device("buoys")
	await _capture("cord","buoys")
	await _device("lens")
	await _capture("signals","lens")
	await _click("shine")
	await _click("beam1")
	await _click("beam2")
	await _save_and_load()
	await _capture("close","lens")
	await _click("beam2")
	await _click("beam2")
	await _click("shine")
	check(game.route.land.halt.state.done,"створы")
	await _capture("match","lens")
	await _save_and_load()
	check(game.route.land.halt.state.done and game.route.land.halt.state.beams==[3,1,4],"повторное посещение")
	game.queue_free()
