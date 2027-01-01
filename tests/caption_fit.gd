extends "res://tests/chapter_flow.gd"
## Все субтитры и архив на крайних размерах. Для снимков берём
## середины реплик через штатный повтор прямо в сценах игры.
const Desk=preload("res://ui/dispatcher.gd")
const Air=preload("res://story/channel.gd")
const Voices=preload("res://station/stops/yard_talk.gd")
const Cast=preload("res://station/stops/speech.gd")
var counts:=[0,0,0]
var max_lines:=[0,0,0]
var rates:=[.0,.0]
var min_font:=100

func go()->void:
	_setup("caption_fit")
	var id:="%dx%d"%[root.size.x,root.size.y] if graphic else "logic"
	folder="user://caption_fit/"+id+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene.prefs.opts.autosave=false
	scene.prefs.opts.voice=.94
	scene.prefs.opts.music=.0
	scene.prefs.opts.fullscreen=false
	scene.configure()
	check(scene.begin(),"Игра запущена")
	await frames(9)
	for size in [1.,1.05,1.1,1.15,1.2,1.25,1.3,1.35]:
		scene.prefs.opts.caption_scale=size
		_text(size)
	if graphic:await _pictures()
	print("CAPTIONS ",id," ",ui.size," rows ",counts," lines ",max_lines," cps ",rates," archive min ",min_font," at 135%   ",ProjectSettings.globalize_path(folder))
	await _end_run()

func _text(zoom:float)->void:
	for mode in 2:
		var library:Dictionary=Cuts.WORDS if mode==0 else Air.LINES
		for tag in library:
			var rows:Array=library[tag]
			var was:=.0
			for row in rows:
				var at:float=(row[0]+row[1])*.5
				check(Air.sentence(rows,at)==row,tag+" содержание")
				check(row[1]-row[0]>=1.32 and row[0]>=was,tag+" хватает времени")
				if mode==0:check(row[1]<=Cuts.TIME[tag],tag+" до склейки")
				var speed:float=row[3].length()/(row[1]-row[0])
				rates[mode]=maxf(rates[mode],speed)
				check(speed<=15.6,tag+" скорость")
				was=row[1]
				_row(row,mode,zoom)
			if mode==1:
				var lay:Dictionary=ui._transcript_layout(rows)
				check(lay.gap>=lay.tag+6. and lay.last<=332.1,tag+" границы записи "+str(lay))
				if zoom>=1.35:min_font=mini(min_font,lay.font)
	for key in Desk.T.EXCHANGES:
		if key in ["motion","rewind","last"]:continue
		var lines:Array=Desk.T.EXCHANGES[key]
		var spare:=330. if key in Desk.W.TRACKS or key=="feed" else 428.
		var layout:=Desk.speech_layout(ui,lines,spare)
		check(layout.gap>=layout.tag+6. and layout.last<=spare+.1,"Строки на приборе "+key+" "+str(layout))
	for n in 8:
		for group in Voices.EXCHANGES[n]+[Voices.SECOND[n]]:
			for line in group:_row([0.,0.,Cast.STAFF[line[0]][0],line[1]],2,zoom)

func _row(row:Array,mode:int,zoom:float)->void:
	if zoom==1.:counts[mode]+=1
	var w:float=ui.size.x
	var width:float=[minf(914.,w*.72),minf(761.,w*.52),minf(815.,w*.6)][mode]
	var font_size:=roundi([25.,21.,19.][mode]*zoom)
	var tag:=roundi(16.*zoom)
	var words:Array=ui._break_at(row[3],width-52.,font_size)
	var speaker:String=row[2].to_upper()
	check(speaker!="" and ui.length(speaker,tag,ui.heavy)<width-(75. if mode==1 else 47.),"Имя "+speaker)
	check(" ".join(words)==row[3],"Точное совпадение "+speaker)
	for word in words:
		check(ui.length(word,font_size,ui.heavy)<=width-52.,"Строка "+speaker)
	if mode==1:
		var edge:float=minf(width,ui.center.x-120.)
		var shifted:Array=ui._break_at(row[3],edge-52.,font_size)
		check(ui.length(speaker,tag,ui.heavy)<edge-75.,"Имя у трапа "+speaker)
		check(28.+ceilf(font_size*1.29)*shifted.size()+tag<213.,"Указатель у трапа "+speaker)
		check(" ".join(shifted)==row[3],"Текст у трапа "+speaker)
		for word in shifted:check(ui.length(word,font_size,ui.heavy)<=edge-52.,"Узкая строка "+speaker)
	max_lines[mode]=maxi(max_lines[mode],words.size())
	var height:=28.+ceilf(font_size*1.29)*words.size()+tag
	if mode==0:
		check(ui.center.y+167.+12.<ui.size.y-25.-height,"Свободное место на паузе "+speaker)
	else:
		check(height+150.<ui.center.y,"Прицел открыт "+speaker)

func _pictures()->void:
	var v:Dictionary=run.d.chapter
	v.ribbon=true
	Ch.finish(run.d,"switch",false)
	for i in [6,20,52]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"phone",false)
	v.receiver=1
	Ch.finish(run.d,"exchange",false)
	v.radio=[]
	for pair in [["intro","ribbon",3.9],["intro","boxes",2.5],["switch","tape",3.41],["phone","pickup",1.24],["exchange","spool",2.2]]:
		if ui.page!="":scene.close_menu()
		m.start(pair[0],true)
		if not m.cinematic:check(false,"Повтор начался");return
		m._take(Cuts.FILMS[pair[0]].find(pair[1]),pair[2])
		await snap(pair[1],6)
		_bounds(pair[1])
		m.pause(true)
		await snap(pair[1]+"_stop",4)
		_bounds(pair[1])
		m.pause(false)
		m.skip()
		await frames(3)
		check(not m.cinematic,"Выход в дело")
	if ui.page!="":scene.close_menu()
	for tag in ["water","green","complete"]:
		m.channel.reset()
		m.channel.delay=.0
		v.reaction=.0
		v.radio=[tag]
		v.cursor=3.1
		v.pending.clear()
		await snap("radio_"+tag,6)
		check(m.channel.current==tag and not m.channel.caption.is_empty(),"Идёт передача "+tag)
		_bounds(tag)
		v.echoes=[tag]
		scene.open_menu("casebook")
		ui.call_page=0
		m.play_readback(tag)
		m.listen_at=3.1
		await snap("book_"+tag,4)
		check(m.readback==tag,"Архив "+tag)
		scene.close_menu()
		await frames(3)

func _bounds(tag:String)->void:
	var bounds:=Rect2(Vector2.ZERO,ui.size)
	var area:Rect2=ui.caption_area
	check(area.has_area() and bounds.encloses(area),tag+" плашка")
	for b in ui.buttons:check(not area.intersects(b[0]),tag+" над кнопкой "+str(b[1]))
	if m.paused:check(area.position.y>ui.center.y+167.,tag+" не задевает меню")
	for slot in [0,1]:check(not m.sound.pools[slot].playing,tag+" голос выключен")
