extends "res://ui/station.gd"
var choice:=-1
var line_time:=-1.
var line_pos:=-1
var talk_error_until:=.0
var talk_success_until:=.0
var _last_card:Dictionary={}
var _last_layout:Dictionary={}

var reading_item:=false
var reading_scroll:=.0
const SHEETS:=["timetable","map","bus","feed","tins","vents","winch","cradle","photo","photos","panorama","lens","buoys"]
const RECORDS:=["parcel","plate","line","manifest","log","box0","box1","box2"]
const SHEET_WIDTH:=682.
const SHEET_HEIGHT:=594.
const READING_MARGIN:=74.

func _has_item_view(card:Dictionary)->bool:
	return card.get("extra","") in (SHEETS if card.has("halt") else RECORDS)

func inspect_item()->void:
	if page!="dialogue" or not _has_item_view(game.route.local.card):return
	reading_item=not reading_item
	reading_scroll=0.
	buttons.clear()
	queue_redraw()

func reading_scale()->float:
	var base:=minf(1.7,(size.x-64.)/(SHEET_WIDTH*1.35))
	return base*prefs.opts.caption_scale

func reading_travel()->float:
	return maxf(0.,SHEET_HEIGHT*reading_scale()-(size.y-2.*READING_MARGIN))

func scroll_item(direction:float)->void:
	if not reading_item:return
	var distance:=reading_travel()
	if distance>0.:reading_scroll=clampf(reading_scroll+direction*128./distance,0.,1.)
	queue_redraw()

func _read_item(card:Dictionary)->void:
	var magnification:=reading_scale()
	var view_height:=size.y-2.*READING_MARGIN
	var top:=READING_MARGIN+maxf(0.,(view_height-SHEET_HEIGHT*magnification)*.5)-reading_scroll*reading_travel()
	# Обычный стол мысленно центрируем в прямоугольнике шириной 800.
	# Все печатные листы и оправы помещаются в область 682 × 594.
	var paper_origin:=Vector2(400.,center.y-SHEET_HEIGHT*.5)
	var offset:=Vector2(center.x,top)-paper_origin*magnification
	panel(0.,0.,size.x,size.y,DARK,0)
	sheet_view=Transform2D(0.,Vector2.ONE*magnification,0.,offset)
	sheet_pose()
	_draw_talk_item(card,800.,game.route.local)
	sheet_view=Transform2D.IDENTITY
	sheet_pose()
	panel(0.,0.,size.x,READING_MARGIN,PANEL,0)
	panel(0.,size.y-READING_MARGIN,size.x,READING_MARGIN,PANEL,0)
	txt(44.,48.,card.name,roundi(26.*prefs.opts.caption_scale),PAPER,title,size.x-380.)
	var font_size:=roundi(19.*prefs.opts.caption_scale)
	btn(size.x-316.,12.,272.,50.,"0   Вернуться","inspect",null,"selected",font_size)
	var bottom:=size.y-READING_MARGIN+12.
	txt(44.,size.y-28.,"↑ ↓   Прокрутка",font_size,SUB,heavy)
	btn(340.,bottom,305.,50.,_talk_save_label(),"talk_save",null,"",font_size)
	var move:=reading_travel()>0.
	btn(size.x-410.,bottom,170.,50.,"↑   Выше","inspect_scroll",-1,"" if move and reading_scroll>0. else "muted",font_size)
	btn(size.x-220.,bottom,170.,50.,"↓   Ниже","inspect_scroll",1,"" if move and reading_scroll<1. else "muted",font_size)
	var track:=Rect2(size.x-18.,READING_MARGIN,5.,view_height)
	panel(track.position.x,track.position.y,track.size.x,track.size.y,LINE,2)
	var thumb:=view_height*minf(1.,view_height/(SHEET_HEIGHT*magnification))
	panel(track.position.x,track.position.y+(view_height-thumb)*reading_scroll,track.size.x,thumb,BRASS,2)

func _talk_save_label()->String:
	var label:String=prefs.label("save")+"   Сохранить"
	if prefs.keys.save==-MOUSE_BUTTON_LEFT:label="Сохранить"
	if clock<talk_success_until:label="Сохранено"
	if clock<talk_error_until:label="Ошибка записи"
	return label

func save_talk()->void:
	if page!="dialogue":return
	talk_error_until=.0
	talk_success_until=.0
	if game.save_game():talk_success_until=clock+1.6
	else:talk_error_until=clock+3.55

func _talk_key(k:int) -> bool:
	if k in [KEY_0,KEY_KP_0] and _has_item_view(game.route.local.card):
		inspect_item()
		return true
	if reading_item:
		match k:
			KEY_DOWN:scroll_item(1.)
			KEY_UP:scroll_item(-1.)
			KEY_PAGEDOWN:scroll_item(4.)
			KEY_PAGEUP:scroll_item(-4.)
			KEY_HOME:reading_scroll=0.
			KEY_END:reading_scroll=1.
			KEY_ENTER,KEY_KP_ENTER:inspect_item()
		return true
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
	if page!="dialogue" or reading_item:return
	var course=game.route.local
	if course.card.has("halt"):
		var halt=game.route.land.halt
		if not halt or not halt.reply(code,course.card.ticket):return
		if halt.tasks.parcel>0:
			var id:int=halt.tasks.parcel
			halt.tasks.parcel=-1
			game.close_menu()
			game._take_event(id)
			return
	elif not course.reply(code):return
	talk_error_until=.0
	talk_success_until=.0
	line_time=.0 if course.card.get("play",false) else -1.
	line_pos=-1
	buttons.clear()
	choice=-1
	# При настройке прибора оставляем фокус на том же регуляторе.
	# Если кнопка пропала, не переносим его на соседнее действие.
	if course.card.has("halt") and code in ["turn_bus","focus","up","down","ccw","cw","plus","minus","flip0","flip1","flip2","vent0","vent1","vent2","beam0","beam1","beam2"]:
		for i in course.card.rows.size():
			if course.card.rows[i][1]==code:choice=i
	if course.card.is_empty():
		game.close_menu()

## Меняем размер и самой реплики, и вариантов ответа. Длинный вопрос
## занимает две строки. У каждой кнопки своя высота и область нажатия.
func talk_layout(card:Dictionary,zoom:float)->Dictionary:
	if is_same(card,_last_card) and _last_layout.get("size")==size and _last_layout.zoom==zoom:
		return _last_layout
	var font_size:=roundi(22.*zoom)
	var option_size:=roundi(19.*zoom)
	var count:int=card.rows.size()
	var layout:Dictionary={}
	while true:
		var step:=ceilf(1.38*font_size)
		var body_lines:=paragraph(card.body,492.,font_size)
		var lines_h:=step*body_lines.size()
		var answer_step:=ceilf(option_size*1.17)
		var required:=252.+lines_h
		var options:=[]
		for row in card.rows:
			var words:=paragraph(row[0],389.,option_size,heavy)
			var gap:=maxf(54.,answer_step*words.size()+22.)
			options.append({"words":words,"gap":gap})
			required+=gap
		if required<=size.y or (font_size<=18 and option_size<=17):
			var extra:=clampf(floorf((size.y-required)/maxi(1,count)),0.,13.)
			var top:=160.+lines_h
			for option in options:
				option.top=top
				option.gap+=extra
				top+=option.gap
			layout={"size":size,"zoom":zoom,"font":font_size,"step":step,"body":body_lines,
				"option_size":option_size,"answer_step":answer_step,"options":options,"height":top+70.}
			break
		if option_size>=font_size-2 and option_size>17:option_size-=1
		elif font_size>18:font_size-=1
		else:option_size-=1
	_last_card=card
	_last_layout=layout
	return layout

func _talk_panel() -> void:
	var local=game.route.local
	var page_data:Dictionary=local.card
	if page_data.is_empty():return
	if reading_item:
		_read_item(page_data)
		return
	var w:=558.
	var x:=size.x-w-clampf(size.x*.046,42.,96.)
	var pad:=33.
	var inside:=w-2.*pad
	var cnt:int=page_data.rows.size()
	var zoom:float=prefs.opts.caption_scale
	var layout:=talk_layout(page_data,zoom)
	var height:float=layout.height
	var y:=roundf((size.y-height)*.5)
	var dy:=y+142.
	panel(0.,0.,size.x,size.y,Color("#08151014"),0)
	_draw_talk_item(page_data,x,local)
	if _has_item_view(page_data):
		var inspect_width:=328.
		# Вручённый отпечаток лежит ниже всего остального реквизита.
		var at_y:=size.y-65. if page_data.extra=="photo" and local.actor=="arkady" else center.y+312.
		btn((x-inspect_width)*.5,at_y,inspect_width,51.,"0   Рассмотреть крупно","inspect",null,"",roundi(20.*zoom))
	panel(x+1.,y+10.,w,height,SHADOW,19)
	panel(x,y,w,height,Color("#1b302efb"),19,BOUNDARY)
	draw_texture_rect(big_glow,Rect2(x+2.,y+2.,w-4.,height-4.),false)
	var a:=x+pad
	# Латунный знак станции. Медная полоска слева отмечает реплику.
	hatch(a,y+31.,3,AMBER,4.,14.)
	txt(a+37.,y+45.,String(page_data.kicker).to_upper(),roundi(15.*zoom),BRASS,heavy,inside-93.)
	small_icon(Rect2(x+w-66.,y+17.,45.,45.),"close","back",null,true,CONTROL)
	txt(a,y+92.,page_data.name,mini(36,roundi(31.*zoom)),PAPER,title,inside)
	rule(a,y+114.,inside,LINE)
	for j in layout.body.size():
		txt(a,dy+11.+layout.step*j,layout.body[j],layout.font,PAPER)
	for i in cnt:
		var row:Array=page_data.rows[i]
		var option:Dictionary=layout.options[i]
		var r:=Rect2(a,y+option.top,inside,option.gap-10.)
		var h:=clickable(r,"answer",row[1])
		var pick:=choice==i
		var focused:=pick or (choice<0 and h)
		var accent:bool=choice<0 and i==0 and cnt>1 and row[1] not in ["leave","listen","again","pulse0","fox_sold","post_give"]
		var bg:=FOCUS_BG if focused else (SELECTED if accent else CONTROL)
		slab(r,bg,9,EDGE if focused or accent else LINE)
		var bg_button:=AMBER if focused or accent else OVER
		var cy:=r.get_center().y
		panel(a+13.,cy-15.,32.,31.,bg_button,7)
		middle(a+14.,cy+6.,30.,str(i+1),17,INK if focused or accent else PAPER,heavy)
		var baseline:float=cy+.36*layout.option_size-.5*layout.answer_step*(option.words.size()-1)
		for j in option.words.size():
			txt(a+60.,baseline+layout.answer_step*j,option.words[j],layout.option_size,PAPER if focused or row[1]!="leave" else SILVER,heavy,inside-103.)
		if row[1]!="leave":
			icon("arrow",Vector2(a+inside-25.,cy),BRASS if accent or focused else DIM)
	rule(a,y+height-55.,inside)
	txt(a,y+height-22.,"↑ ↓   Выбор   ·   Ввод   Ответ",15,SUB,heavy,207.)
	var save_rect:=Rect2(a+210.,y+height-46.,164.,38.)
	var over:=clickable(save_rect,"talk_save")
	slab(save_rect,OVER if over else CONTROL,7)
	var label:=_talk_save_label()
	middle(save_rect.position.x+4.,y+height-22.,save_rect.size.x-8.,label,15,AMBER if clock<talk_error_until else BRASS,heavy)
	right(a+379.,y+height-22.,inside-379.,prefs.label("menu")+"  Закрыть",15,SUB,heavy)

func _draw_talk_item(page_data:Dictionary,x:float,local)->void:
	if page_data.has("halt") and page_data.extra!="":
		var s:Dictionary=run.d.halts[page_data.halt]
		if page_data.extra in ["timetable","map","bus","feed","tins","vents"]:
			preload("res://ui/halt_panels.gd").draw(self,x,page_data.extra,s)
		else:preload("res://ui/halt_optics.gd").draw(self,x,page_data.extra,s)
	if page_data.extra=="parcel":_bill(x,local)
	if page_data.extra=="plate":_postmark(x,local.state.seal,true)
	if page_data.extra=="line":_receiver_panel(x,local)
	if page_data.extra=="manifest":_manifest(Vector2((x-541.)*.5,center.y-283.),local,false)
	if page_data.extra=="log":_air_book(x,local)
	if page_data.extra.begins_with("box"):_postmark(x,int(page_data.extra.right(1)))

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
	var address:String=S.Post.LOCATIONS[job.to]
	middle(a,y+331.,w-64.,address.left(1).to_upper()+address.substr(1),18,PATINA,heavy)
	rule(a,y+367.,w-64.,Color("#93795780"))
	txt(a,y+405.,"ИЗ-ПОД СНЕГА    ·    № %03d"%(job.index+1),15,LEAD,heavy)
	right(x+w-175.,y+405.,143.,"Пломба цела",15,VERMILION,heavy)

func _air_book(edge:float,local) -> void:
	# На старой записи слышна только тишина. В живом журнале ответ
	# занимает свою строку, время вечерних вызовов остаётся на месте.
	var answered:bool=run.d.chapter.line.doors and not local.card.get("air_archive",false)
	var extra:=44. if answered else 0.
	var w:=minf(594.,edge-108.)
	var h:=493.+extra+(46. if local.state.signed else 0.)
	var x:=roundf((edge-w)*.5)
	var y:=center.y-h*.5
	var inkcopy:=Color("#6a614f")
	var grid:=Color("#96785580")
	panel(x-14.,y-12.,w+28.,h+31.,Color("#593528"),13,Color("#916440"))
	_paper(x,y,w,h,false)
	for k in floori(h/54.+.2):
		draw_circle(Vector2(x+7.,y+31.+54.*k),6.,INK)
		panel(x-19.,y+28.+54.*k,27.,6.,STAMP,3)
	var b:=x+39.
	txt(b,y+53.,"Служба связи",29,INK,title,w-146.)
	right(x+w-121.,y+52.,88.,"лист  47",16,inkcopy,heavy)
	txt(b,y+95.,"ИНЕЙ    /    ОЛЬХОВАЯ",18,VERMILION,heavy)
	var blue:=Color("#1b5082")
	var wood:=Color("#bc8750")
	var tip:=Vector2(x+w-194.,y+94.)
	var end:=tip+Vector2(157.,-14.)
	if answered:
		# У очиненного карандаша видны дерево, грифель и завиток стружки.
		var point:=tip+Vector2(-24.,2.)
		draw_colored_polygon(PackedVector2Array([tip+Vector2.UP*7.,tip+Vector2.DOWN*7.,point]),wood)
		draw_line(point,point+Vector2(5.,-.45),blue,3.,true)
		draw_arc(Vector2(x+29.,y+332.),7.,-.7,3.8,14,wood,5.,true)
		draw_arc(Vector2(x+29.,y+332.),9.,-.7,3.8,14,blue,1.8,true)
	draw_line(tip+Vector2.DOWN*3.,end+Vector2.DOWN*3.,Color("#50391152"),14.,true)
	draw_line(tip,end,blue,14.,true)
	draw_line(tip+Vector2.UP*3.,end+Vector2.UP*3.,Color("#417fb2"),5.,true)
	draw_line(end-Vector2(8.,-.7),end-Vector2(4.,-.35),wood,14.,true)
	var cols:=[b,b+(.15*w),b+.399*w,b+.628*w,x+w-29.]
	for j in (9 if answered else 8):rule(b,y+123.+j*44.,w-68.,grid)
	for pos in cols:draw_line(Vector2(pos,y+123.),Vector2(pos,y+431.+extra),grid)
	for k in 4:middle(cols[k]+4.,y+151.,cols[k+1]-cols[k]-8.,["Смена","Вызов","Ответ","Дежурный"][k],17,inkcopy,heavy)
	for k in 6:
		var yy:=y+196.+k*44.
		middle(cols[0],yy,cols[1]-cols[0],str(42+k+int(local.state.calls)),18,LEAD,body)
		middle(cols[1],yy,cols[2]-cols[1],"19:10",19,VERMILION,heavy)
		middle(cols[3],yy,cols[4]-cols[3],"В. Ланская",18,LEAD,body)
	if answered:
		middle(cols[1],y+460.,cols[2]-cols[1],"Ольховая",18,VERMILION,heavy)
		# Слегка наклонённая карандашная пометка рядом с ровными цифрами.
		var mark:=Vector2((cols[2]+cols[3])*.5,y+460.)
		draw_set_transform_matrix(sheet_view*Transform2D(Vector2(1.,-.052),Vector2(-.21,1.),mark))
		middle(-53.,0.,106.,"Слышу",25,blue,heavy)
		sheet_pose()
		middle(cols[3],y+460.,cols[4]-cols[3],"В. Ланская",18,LEAD,body)
	if local.state.signed:
		var stamp:=Vector2(x+w-85.,y+484.+extra)
		draw_arc(stamp,49.,.0,TAU,55,VERMILION,2.,true)
		draw_arc(stamp,45.,.0,TAU,55,VERMILION,1.,true)
		middle(stamp.x-43.,stamp.y-5.,86.,"ПРИНЯТО",14,VERMILION,heavy)
		middle(stamp.x-38.,stamp.y+18.,77.,"№ 001",17,VERMILION,title)
	txt(b,y+466.+extra,"Ответ записать по местному времени",16,inkcopy,heavy,w-198.)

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
