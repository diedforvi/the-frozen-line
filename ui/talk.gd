extends "res://ui/station.gd"
var choice:=-1
var line_time:=-1.
var line_pos:=-1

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
	line_time=.0 if course.card.get("play",false) else -1.
	line_pos=-1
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
	var gap:=clampf((size.y-252.-31.*line_count)/maxi(cnt,1),54.,67.)
	var height:=230.+31.*line_count+cnt*gap
	var y:=roundf((size.y-height)*.5)
	var dy:=y+142.
	panel(0.,0.,size.x,size.y,Color("#08151014"),0)
	if page_data.extra=="parcel":_bill(x,local)
	if page_data.extra=="plate":_postmark(x,local.state.seal,true)
	if page_data.extra=="line":_receiver_panel(x,local)
	if page_data.extra=="manifest":_manifest(Vector2((x-541.)*.5,center.y-283.),local,false)
	if page_data.extra=="log":_air_book(x,local)
	if page_data.extra.begins_with("box"):_postmark(x,int(page_data.extra.right(1)))
	panel(x+1.,y+10.,w,height,SHADOW,19)
	panel(x,y,w,height,Color("#1b302efb"),19,BOUNDARY)
	draw_texture_rect(big_glow,Rect2(x+2.,y+2.,w-4.,height-4.),false)
	var a:=x+pad
	# Латунный знак станции. Медная полоска слева отмечает реплику.
	hatch(a,y+31.,3,AMBER,4.,14.)
	txt(a+37.,y+45.,String(page_data.kicker).to_upper(),15,BRASS,heavy,inside-93.)
	small_icon(Rect2(x+w-66.,y+17.,45.,45.),"close","back",null,true,CONTROL)
	txt(a,y+92.,page_data.name,31,PAPER,title,inside)
	rule(a,y+114.,inside,LINE)
	lines(a,dy+11.,page_data.body,inside,font_size,PAPER,31.)
	var ry:=dy+line_count*31.+18.
	for i in cnt:
		var row:Array=page_data.rows[i]
		var r:=Rect2(a,ry+i*gap,inside,gap-10.)
		var h:=clickable(r,"answer",row[1])
		var pick:=choice==i
		var focused:=pick or h
		var accent:bool=i==0 and cnt>1 and row[1] not in ["leave","listen","again","pulse0","fox_sold","post_give"]
		var bg:=FOCUS_BG if focused else (SELECTED if accent else CONTROL)
		slab(r,bg,9,EDGE if focused or accent else LINE)
		var bg_button:=AMBER if focused or accent else OVER
		var cy:=r.get_center().y
		panel(a+13.,cy-15.,32.,31.,bg_button,7)
		middle(a+14.,cy+6.,30.,str(i+1),17,INK if focused or accent else PAPER,heavy)
		txt(a+60.,cy+7.,row[0],19,PAPER if focused or row[1]!="leave" else SILVER,heavy,inside-103.)
		if row[1]!="leave":
			icon("arrow",Vector2(a+inside-25.,cy),BRASS if accent or focused else DIM)
	rule(a,y+height-55.,inside)
	txt(a,y+height-22.,"↑  ↓    Выбор     ·     Ввод    Ответить",15,SUB,heavy,302.)
	right(a+312.,y+height-22.,inside-312.,prefs.label("menu")+"    Закрыть",15,SUB,heavy)

func _bill(edge:float,local)->void:
	var job:=S.Post.letter(run.d,local.parcel_id)
	if job.is_empty():return
	var w:=minf(496.,edge-105.)
	var x:=roundf((edge-w)*.5)
	var y:=center.y-217.
	_paper(x,y,w,434.,false)
	var a:=x+32.
	hatch(a,y+23.,7,PATINA)
	right(x+131.,y+40.,w-163.,"СЕВЕРНАЯ ПОЧТА",16,LEAD,heavy)
	_object_icon(-2,Rect2(x+w*.5-68.,y+57.,136.,136.))
	rule(a,y+206.,w-64.,Color("#93795780"))
	middle(a,y+246.,w-64.,"СТАНЦИЯ     /     ИНЕЙ",16,VERMILION,heavy)
	middle(a,y+295.,w-64.,S.Post.NAMES[job.to],25,INK,title)
	middle(a,y+331.,w-64.,S.Post.LOCATIONS[job.to].capitalize(),18,PATINA,heavy)
	rule(a,y+367.,w-64.,Color("#93795780"))
	txt(a,y+405.,"ИЗ-ПОД СНЕГА    ·    № %03d"%(job.index+1),15,LEAD,heavy)
	right(x+w-175.,y+405.,143.,"Пломба цела",15,VERMILION,heavy)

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

func _postmark(edge:float,num:int,plate:bool=false) -> void:
	var w:=minf(455.,edge-108.)
	var b:=roundf((edge-w)*.5)
	var y:=center.y-168.
	_paper(b,y,w,336.,false)
	var at:=Vector2(b+w*.5,y+115.)
	_stamp_face(at,num,83.,plate)
	middle(b+12.,y+248.,w-24.,"Обмотка    /    24 В" if plate else Local.TAGS[num]+"     •     "+Local.SYMBOLS[num],26,INK,title)
	rule(b+38.,y+267.,w-76.,Color("#946c4180"))
	var word:="ПОЧТОВЫЙ  ДВОР    •    ИНЕЙ"
	if plate:word="ОТТИСК С ВОДОМЕРА"
	middle(b+24.,y+307.,w-48.,word,17,LEAD,heavy)


func _line_tick(dt:float)->void:
	if line_time<0.:return
	if page!="dialogue" or not game.route or game.route.local.card.get("extra","")!="line":
		line_time=-1.
		return
	line_time+=dt
	var beat:=floori(line_time/.835)
	if beat>=3:
		line_time=-1.
		return
	if line_pos!=beat:
		line_pos=beat
		run.sound.emit("tap"+game.route.local.message()[beat])

func _contact(x:float,y:float,key:String,on:bool)->void:
	var x0:=x+57.
	var tint:=AMBER if on else BRASS
	panel(x,y,114.,79.,INK,8,tint if on else LINE)
	if key.is_empty():
		draw_circle(Vector2(x0,y+37.),5.,DIM,true,-1.,true)
	else:
		var w:=23. if key=="0" else 71.
		if on:panel(x0-w*.5-5.,y+15.,w+10.,21.,Color("#915d33"),11)
		panel(x0-w*.5,y+20.,w,11.,tint,5)
		middle(x+7.,y+61.,100.,Local.STROKES[int(key)],16,PAPER,heavy)

func _receiver_panel(edge:float,local)->void:
	var w:=minf(502.,edge-70.)
	var x:=(edge-w)*.5
	var y:=center.y-211.
	var line:String=local.message()
	panel(x,y,w,422.,EDGE,18,AMBER)
	panel(x+11.,y+11.,w-22.,400.,PANEL,14,DARK)
	for i in [x+25.,x+w-25.]:
		for j in [y+25.,y+397.]:
			draw_circle(Vector2(i,j),5.,STAMP)
			draw_line(Vector2(i-3.,j+3.),Vector2(i+3.,j-3.),INK,1.,true)
	panel(x+40.,y+30.,w-80.,49.,FOG,5)
	middle(x+53.,y+62.,w-106.,"ИНЕЙ    /    ПОСТ   01",18,INK,title)
	txt(x+49.,y+121.,"ИЗ ЗАЛА",16,BRASS,heavy)
	var show_light:=line_time>=.0 and fmod(line_time,.835)<(.215 if line[maxi(0,line_pos)]=="0" else .551)
	var t:=Vector2(x+w-56.,y+116.)
	draw_circle(t,14.,LEAD,true,-1.,true)
	draw_circle(t,10.,AMBER if show_light and prefs.opts.motion else STAMP,true,-1.,true)
	txt(x+49.,y+262.,"ОТВЕТ",16,BRASS,heavy)
	if local.state.verified:right(x+202.,y+262.,w-256.,"ПРИНЯТ",16,LIGHT,heavy)
	for k in 3:
		var pos:=x+w*.5-189.+132.*k
		_contact(pos,y+137.,line[k],show_light and line_pos==k and prefs.opts.motion)
		_contact(pos,y+278.,local.state.input[k] if k<local.state.input.length() else "",false)
	middle(x+31.,y+392.,w-62.,"Лента вызова и ваш ответ" if not local.state.verified else "Проверка местной линии",16,SILVER,heavy)
