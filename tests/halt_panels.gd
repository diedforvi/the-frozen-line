extends SceneTree
## Карточки станций. Без окна проверяем времена и связи. С окном
## снимаем сами приборы и проверяем, что их состояние не меняется.
const Art=preload("res://ui/halt_panels.gd")
const FOLDER:="res://.cache/halt_panels/"
var failed:=0
var count:=0

class Preview:
	extends "res://ui/ink.gd"
	var mode:=""
	var state:={}
	var clock:=.37
	var prefs:={"opts":{"motion":true}}
	var edge:=0.
	var smallest:=99
	var clipped:=0
	func _draw()->void:
		begin()
		edge=size.x-558.-clampf(size.x*.046,42.,96.)
		draw_rect(Rect2(Vector2.ZERO,size),Color("#92908c"))
		panel(edge,182,558,536,PANEL,19,BOUNDARY)
		Art.draw(self,edge,mode,state)
		draw_circle(Vector2(15.,15.),5.,Color.RED)
	func txt(x:float,y:float,words:String,font_size:int=18,color:Color=PAPER,f:Font=null,width:float=-1.,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT)->void:
		var actual:=font_size
		while actual>12 and width>0. and length(words,actual,f)>width+.5:actual-=1
		smallest=mini(smallest,actual)
		var total:=length(words,actual,f)
		if (width>0. and total>width+1.) or x<0. or x+maxf(width,total)>665. or y>560. or y-actual<0.:
			clipped+=1
			print("Край текста  ",mode,"   ",words)
		super.txt(x,y,words,font_size,color,f,width,align)

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func check(ok:bool,what:String)->void:
	count+=1
	if not ok:
		failed+=1
		print("ОШИБКА   ",what)

func go()->void:
	for route in 3:
		check(Art.arrivals(route)==[[6,10,14,18],[6,9,13,18],[6,10,14,18,23]][route],"маршрут %d"%route)
	for mask in 8:
		var switches:=Art.levers(mask)
		var target:=0
		for i in 3:
			if switches[i]:target^=[3,6,1][i]
		check(target==mask,"коммутатор %d"%mask)
	if DisplayServer.get_name()!="headless":
		var u:=Preview.new()
		root.add_child(u)
		await process_frame
		var folder:=FOLDER+"%dx%d/"%[root.size.x,root.size.y]
		check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"каталог кадров")
		var rows:=[["timetable",{}],["map",{}]]
		for j in 3:rows.append(["bus",{"route":j}])
		for j in 8:rows.append(["feed",{"lights":j}])
		for j in 4:rows.append(["tins",{"heft":j,"lunch":false}])
		rows.append(["tins",{"heft":3,"lunch":true}])
		for i in 3:
			for j in 3:
				for k in 3:rows.append(["vents",{"air":[i,j,k]}])
		for i in rows.size():
			var row:Array=rows[i]
			u.mode=row[0]
			u.state=row[1].duplicate(true)
			u.queue_redraw()
			await RenderingServer.frame_post_draw
			check(u.state==row[1],"данные изменились при рисовании %s"%u.mode)
			check(u.edge>=780. and u.size.y>=900.,"окно слишком мало")
			if i in [0,1,2,3,4,5,8,11,12,13,14,16,17,18,23,36,44]:
				var image:=root.get_texture().get_image()
				var scale:=image.get_width()/u.size.x
				var bounds:=Rect2i(roundi((u.edge*.5-350.)*scale),roundi((u.size.y*.5-296.)*scale),roundi(700.*scale),roundi(592.*scale))
				var crop:=image.get_region(bounds)
				check(image.get_pixel(roundi(15.*scale),roundi(15.*scale)).r>.96,"сброс трансформации %s"%u.mode)
				check(crop.save_png(folder+"%02d_%s.png"%[i,u.mode])==OK,"кадр %s"%u.mode)
		check(u.smallest>=15 and u.clipped==0,"минимальный шрифт и границы")
		print("Холст ",u.size,"   левое поле ",u.edge,"   шрифт от ",u.smallest,"   кадров ",rows.size())
		u.queue_free()
		await process_frame
	print("HALT_PANELS checks=",count," failures=",failed)
	quit(1 if failed>0 else 0)
