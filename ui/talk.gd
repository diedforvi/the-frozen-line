extends "res://ui/records.gd"
## Разговор использует тот же слой, что остальные меню. И время, и
## производственные цепочки останавливаются на весь срок чтения.
const Local=preload("res://station/course.gd")
const VERMILION=Color("#9a4131")
const LEAD=Color("#494338")
const STAMP=Color("#71592b")
var choice:=-1
var return_ticket:=false
var scroll_focus:=-1

func _talk_key(k:int) -> bool:
	var rows:Array=game.route.local.card.get("rows",[])
	if rows.is_empty():return false
	if k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
		var signum:=-1 if k in [KEY_UP,KEY_LEFT] else 1
		choice=posmod(choice+signum if choice>=0 else (0 if signum==1 else -1),rows.size())
		return true
	if k>=KEY_1 and k<KEY_1+rows.size():
		_answer(rows[k-KEY_1][1])
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		_answer(rows[maxi(0,choice)][1])
		return true
	return false

func _answer(code:String) -> void:
	if page!="dialogue":return
	var course=game.route.local
	if not course.reply(code):return
	buttons.clear()
	choice=-1
	if course.card.is_empty():
		game.close_menu()

func _talk_panel() -> void:
	var local=game.route.local
	var page_data:Dictionary=local.card
	if page_data.is_empty():return
	var w:=558.
	var x:=size.x-w-clampf(size.x*.046,42.,96.)
	var pad:=33.
	var inside:=w-2.*pad
	var cnt:int=page_data.rows.size()
	var font_size:=22
	var line_count:=0
	for line in page_data.body.split("\n"):
		var words:=""
		for word in line.split(" "):
			if words!="" and length(words+" "+word,font_size)>inside:
				line_count+=1
				words=""
			words+=(" " if words!="" else "")+word
		line_count+=1
	var height:=230.+31.*line_count+cnt*67.
	var y:=roundf((size.y-height)*.5)
	var dy:=y+142.
	panel(0.,0.,size.x,size.y,Color("#120e081e"),0)
	if page_data.extra=="log":_air_book(x,local)
	if page_data.extra.begins_with("box"):_postmark(x,int(page_data.extra.right(1)),local)
	panel(x+1.,y+10.,w,height,SHADOW,19)
	panel(x,y,w,height,Color("#211f1cfb"),19,Color("#857154"))
	draw_texture_rect(big_glow,Rect2(x+2.,y+2.,w-4.,height-4.),false)
	var a:=x+pad
	# Латунный знак станции. Медная полоска слева отмечает реплику.
	hatch(a,y+31.,3,AMBER,4.,14.)
	txt(a+37.,y+45.,String(page_data.kicker).to_upper(),15,BRASS,heavy,inside-93.)
	small_icon(Rect2(x+w-66.,y+17.,45.,45.),"close","back",null,true,PANEL)
	txt(a,y+92.,page_data.name,31,PAPER,title,inside)
	rule(a,y+114.,inside,Color("#766955"))
	lines(a,dy+11.,page_data.body,inside,font_size,PAPER,31.)
	var ry:=dy+line_count*31.+18.
	for i in cnt:
		var row:Array=page_data.rows[i]
		var r:=Rect2(a,ry+i*67.,inside,57.)
		var h:=clickable(r,"answer",row[1])
		var pick:=choice==i
		var focused:=pick or h
		var accent:bool=i==0 and cnt>1 and row[1] not in ["leave","listen","again"]
		var bg:=Color("#4f4230") if focused else (Color("#3b352b") if accent else Color("#2d2b28"))
		slab(r,bg,9,BRASS if focused else (PATINA if accent else LINE))
		var bg_button:=BRASS if focused else (AMBER if accent else OVER)
		panel(a+13.,r.position.y+13.,32.,31.,bg_button,7)
		middle(a+14.,r.position.y+34.,30.,str(i+1),17,INK if focused or accent else PAPER,heavy)
		txt(a+60.,r.position.y+36.,row[0],19,PAPER if focused or row[1]!="leave" else SILVER,heavy,inside-103.)
		if row[1]!="leave":
			icon("arrow",r.position+Vector2(inside-25.,28.),BRASS if accent or focused else DIM)
	rule(a,y+height-55.,inside)
	txt(a,y+height-22.,"↑  ↓    Выбор     ·     Ввод    Ответить",15,SUB,heavy,302.)
	right(a+312.,y+height-22.,inside-312.,prefs.label("menu")+"    Закрыть",15,SUB,heavy)

func _air_book(edge:float,local) -> void:
	var w:=minf(594.,edge-108.)
	var h:=493.
	var x:=roundf((edge-w)*.5)
	var y:=center.y-h*.5
	var inkcopy:=Color("#6a614f")
	var grid:=Color("#96785580")
	panel(x-14.,y-12.,w+28.,h+31.,Color("#593528"),13,Color("#916440"))
	_paper(x,y,w,h,false)
	for k in 9:
		draw_circle(Vector2(x+7.,y+31.+54.*k),6.,INK)
		panel(x-19.,y+28.+54.*k,27.,6.,STAMP,3)
	var b:=x+39.
	txt(b,y+53.,"Служба связи",29,INK,title,w-146.)
	right(x+w-121.,y+52.,88.,"лист  47",16,inkcopy,heavy)
	txt(b,y+95.,"ИНЕЙ    /    ОЛЬХОВАЯ",18,VERMILION,heavy)
	var cols:=[b,b+(.15*w),b+.399*w,b+.628*w,x+w-29.]
	for j in 8:rule(b,y+123.+j*44.,w-68.,grid)
	for pos in cols:draw_line(Vector2(pos,y+123.),Vector2(pos,y+431.),grid)
	for k in 4:middle(cols[k]+4.,y+151.,cols[k+1]-cols[k]-8.,["Смена","Вызов","Ответ","Дежурный"][k],17,inkcopy,heavy)
	for k in 6:
		var yy:=y+196.+k*44.
		middle(cols[0],yy,cols[1]-cols[0],str(42+k+int(local.state.calls)),18,LEAD,body)
		middle(cols[1],yy,cols[2]-cols[1],"19:10",19,VERMILION,heavy)
		middle(cols[3],yy,cols[4]-cols[3],"В. Ланская",18,LEAD,body)
	if local.state.signed:
		draw_arc(Vector2(x+w-85.,y+417.),49.,.0,TAU,55,VERMILION,2.,true)
		draw_arc(Vector2(x+w-85.,y+417.),45.,.0,TAU,55,VERMILION,1.,true)
		middle(x+w-128.,y+412.,86.,"ПРИНЯТО",14,VERMILION,heavy)
		middle(x+w-123.,y+435.,77.,"№ 001",17,VERMILION,title)
	txt(b,y+466.,"Ответ записать по местному времени",16,inkcopy,heavy,w-198.)

func _postmark(edge:float,num:int,local) -> void:
	var w:=minf(455.,edge-108.)
	var b:=roundf((edge-w)*.5)
	var y:=center.y-168.
	_paper(b,y,w,336.,false)
	var at:=Vector2(b+w*.5,y+115.)
	draw_circle(at,83.,VERMILION,true,-1.,true)
	draw_arc(at,76.,.0,TAU,56,ENAMEL,2.,true)
	_rubber_stamp(at,num,ENAMEL)
	middle(b+12.,y+248.,w-24.,Local.TAGS[num]+"     •     "+Local.SYMBOLS[num],26,INK,title)
	rule(b+38.,y+267.,w-76.,Color("#946c4180"))
	var word:="ПОЧТОВЫЙ  ДВОР    •    ИНЕЙ"
	if local.knows():word="ПЛОМБА  МАСТЕРСКОЙ" if num==local.state.seal else "ДЛЯ  ДРУГОГО  ПОСТА"
	middle(b+24.,y+307.,w-48.,word,17,LEAD,heavy)

func _rubber_stamp(at:Vector2,num:int,color:Color) -> void:
	if num==0:
		for i in 3:
			var v:=at+Vector2(0.,-53.+23.*i)
			var q:=30.+i*8.
			draw_colored_polygon(PackedVector2Array([v,v+Vector2(-q,39.),v+Vector2(q,39.)]),color)
		draw_rect(Rect2(at+Vector2(-7.,31.),Vector2(14.,21.)),color)
	elif num==1:
		var poly:=PackedVector2Array()
		for j in 10:poly.append(at+Vector2.UP.rotated(TAU*j/10.)*(54. if j%2==0 else 23.))
		draw_colored_polygon(poly,color)
	else:
		draw_arc(at,45.,0.,TAU,40,color,8.,true)
		for j in 8:draw_line(at,at+Vector2.UP.rotated(j*TAU/8.)*42.,color,6.,true)
		draw_circle(at,12.,color,true,-1.,true)
		draw_circle(at,5.,VERMILION,true,-1.,true)

func _map() -> void:
	var local=game.route.local
	var names:=["Железная дорога","Иней   ·   %d / 5"%local.flags().count(true)]
	if run.d.won:names.append("Ледовый полигон")
	_tabs(names,2 if group==1 else (1 if group==2 else 0),"station_tab")
	if group==1 and run.d.won:_quarry()
	elif group==2:_station_page(local)
	else:_rail_view()

func _station_page(local) -> void:
	var x:=bx
	var y:=by
	_paper(x,y,541.,566.)
	txt(x+29.,y+48.,"Иней",31,INK,title)
	right(x+188.,y+47.,316.,"ПУТЬ  01     /     ВАГОН  № 001",15,STAMP,heavy)
	var c:=Vector2(x+52.,y+396.)
	var scale:=9.21
	var mark:String=local.destination(local.state.selected)
	var places:Dictionary={"power":Vector2(0.,2.8),"board":Vector2(16.24,.0),"bench":Vector2(27.7,-9.3),
		"key":Vector2(12.,-8.51),"yard":Vector2(36.8,9.1),"tower":Vector2(32.,-30.12),"box0":Vector2(13.13,6.56),
		"box1":Vector2(32.4,2.1),"box2":Vector2(16.2,-22.24)}
	# Схема ориентирована одинаково с картой состава, первый вагон внизу.
	var stroke:=Color("#857858")
	for n in 43:
		draw_line(c+Vector2(-16.,103.-n*9.72),c+Vector2(15.,103.-n*9.72),stroke,2.)
	for dx in [-7.,7.]:draw_line(c+Vector2(dx,106.),c+Vector2(dx,-302.),LEAD,2.7,true)
	var roads:=[
		[[1.5,5.8],[8.,6.5],[11.,.8],[16.,.8],[21.,-1.42],[24.,-2.6],[27.7,-9.3]],
		[[11.,.8],[11.3,-7.2],[19.,-7.2],[24.,-2.6],[30.,.5],[32.4,2.1],[33.,7.],[36.8,9.1]],
		[[11.,-7.2],[12.5,-11.],[20.,-14.2],[23.,-21.],[24.,-25.],[29.,-30.],[32.,-30.]],
		[[20.,-14.2],[16.4,-20.3],[16.2,-22.2],[14.,-22.6]],
		[[11.,.8],[13.,6.6],[16.,9.4],[24.,6.2],[24.,-2.6]]]
	for row in roads:
		for j in range(1,row.size()):
			var a:=c+Vector2(row[j-1][0],row[j-1][1])*scale
			var b:=c+Vector2(row[j][0],row[j][1])*scale
			draw_dashed_line(a,b,stroke,3.,5.,true,true)
	for j in range(2):
		var v:=c+Vector2(0.,-20.*scale*j)
		panel(v.x-16.,v.y-75.,32.,153.,LEAD,5)
		for k in 5:panel(v.x-9.,v.y-64.+k*29.,18.,11.,FOG if not S.Power.on(run.d,j) else AMBER,2)
		txt(v.x+26.,v.y-62.,"00"+str(j+1),14,LEAD,heavy)
	for k in places:
		var v:Vector2=c+places[k]*scale
		var active:bool=mark==k or (mark=="log" and k=="board") or (mark=="port" and k=="power")
		if active:
			draw_circle(v,37.,Color("#af3a1929"),true,-1.,true)
			draw_arc(v,35.,.0,TAU,48,VERMILION,2.,true)
		if k=="power":continue
		if k.begins_with("box"):
			panel(v.x-8.,v.y-8.,16.,16.,VERMILION if active else STAMP,2)
			txt(v.x+13.,v.y+5.,Local.TAGS[int(k.right(1))],14,LEAD,heavy,62.)
		elif k=="key":
			draw_circle(v,9.,VERMILION,true,-1.,true)
			draw_circle(v,5.,LIGHT if local.fixed() else AMBER,true,-1.,true)
			txt(v.x-15.,v.y-17.,"Семафор",15,LEAD,heavy)
		elif k=="tower":
			draw_circle(v,23.,VERMILION,true,-1.,true)
			draw_circle(v,16.,INK,false,3.,true)
			right(v.x-173.,v.y+5.,134.,"Водомер",17,INK,heavy)
		else:
			var shade:=VERMILION if k=="board" else Color("#4c584a")
			var u:=.0 if k=="board" else (1.134 if k=="bench" else -.218)
			var box:=PackedVector2Array()
			for pt in [Vector2(-27.,-26.),Vector2(27.,-26.),Vector2(27.,26.),Vector2(-27.,26.)]:box.append(v+pt.rotated(-u))
			draw_colored_polygon(box,shade)
			draw_line(v+Vector2(-23.,0.).rotated(-u),v+Vector2(23.,0.).rotated(-u),FOG,2.,true)
			if k=="bench":middle(v.x-95.,v.y-45.,190.,"Мастерская",17,INK,heavy)
			if k=="board":txt(v.x+42.,v.y-11.,"Вокзал",17,INK,heavy)
			if k=="yard":middle(v.x-92.,v.y+55.,184.,"Дом обходчика",16,INK,heavy)
	var at:Vector3=run.d.player
	if at.x>=-3.1 and at.x<44. and at.z>=-34.4 and at.z<14.:
		var me:=c+Vector2(at.x,at.z)*scale
		draw_circle(me,10.,INK,true,-1.,true)
		draw_circle(me,7.,Color("#ffb44c"),true,-1.,true)
		arrow(me+Vector2.UP.rotated(-game.player.yaw)*16.,-game.player.yaw-PI*.5,INK)
	txt(x+30.,y+541.,"К  ЛОКОМОТИВУ     ↑",14,STAMP,heavy)
	btn(x,y+581.,541.,55.,"К вагону № 001","move",0,"focus")
	var xx:=x+558.
	var flags:Array=local.flags()
	for j in flags.size():
		var a:=y+j*112.
		var has:bool=flags[j]
		var current:bool=local.state.selected==j
		var col:=LIGHT if has else (AMBER if current else BRASS)
		panel(xx,a,728.,102.,Color("#383329") if current else PANEL,11,col if current else LINE)
		if has:icon("ok",Vector2(xx+29.,a+31.),LIGHT)
		else:txt(xx+17.,a+37.,"%02d"%(j+1),17,col,title)
		txt(xx+58.,a+36.,Local.TITLES[j],21,PAPER,title,449.)
		lines(xx+58.,a+66.,local.status(j),481.,17,SUB,22.)
		if has:middle(xx+545.,a+58.,168.,"Готово",18,LIGHT,heavy)
		else:btn(xx+549.,a+27.,162.,48.,"Снять метку" if current else "Отметить","station_mark",j,"selected" if current else "",17)
	panel(xx,y+565.,728.,71.,DARK,11)
	var note:="Мастерская откроет бесплатную правку кромки после проверки семафора."
	if local.fixed():note="На верстаке у Тимура можно сменить профиль. Сейчас — "+Local.JIG[local.state.jig].to_lower()+" кромка."
	elif local.state.coil and local.state.grid:note="Проверьте рычаг у семафора. Тимур ждёт вас с готовым станком."
	elif local.state.grid and not local.state.coil:note="Тимур работает во дворе. Из зала к нему ведёт вторая дверь."
	lines(xx+22.,y+594.,note,689.,17,BRASS,22.,heavy)

