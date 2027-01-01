extends RefCounted
## Отдельная рамка проектора. Последний план занимает всё окно.
## Буквы и кнопки рисуются в масштабе интерфейса поверх кадра.
const Paper=preload("res://story/line_text.gd")
const C=preload("res://core/catalog.gd")
const LENS=Color("#0a0e0e")
const VELVET=Color("#111916ec")
const LIGHT=Color("#e9e4d7")
const COPPER=Color("#e5ba79")

# Текст остаётся до ручного перехода. Положение плёнки и текущая пауза
# достаточны для восстановления субтитров, в том числе в материалах.
static func _speech(u,q,words:Array,at:float,bottom:float,zoom:float)->float:
	var rows:=[]
	var k:String=q.kind()
	if k=="motion":
		if at<2.32:return bottom
		var first:=str(words[3]).split("|")
		if at<3.96:first[1]=first[1].get_slice(". ",0)+"."
		rows.append([first[0],first[1],LIGHT])
		if at>=6.45:
			var reply:=str(words[4]).split("|")
			rows.append([reply[0],reply[1],LIGHT])
	elif k=="rewind":
		# При движении ручки предыдущие реплики уже нужны для сверки.
		# Не разрываем разговор и после загрузки на выбранном делении.
		var active:bool=q.model.x!=Paper.W.range_x(k).y or q.message!="" or (not q.replaying and q.help()>0)
		for j in 3:
			if not active and q.timer<[.0,2.1,4.0][j]:break
			var speech:=str(words[j+3]).split("|")
			rows.append([speech[0],speech[1],LIGHT])
		# Сообщения ручки не замещают реплики. В повтор не переносим
		# запрошенное в первом прохождении решение.
		if q.message!="":
			var note:=str(q.message).split("    ",true,1)
			if rows.back()[1]==note[-1]:rows.back()[2]=u.WARN
			else:rows.append([note[0] if note.size()>1 else "Проверка",note[-1],u.WARN])
		elif not q.replaying and q.help()>0:
			rows.append(["Подсказка",Paper.SUPPORT[k][q.help()-1],u.AMBER])
	else:
		var last:=str(words[3]).split("|")
		rows.append([last[0],last[1],LIGHT])
	var sz:=roundi(24.*zoom)
	var tag:=roundi(16.*zoom)
	var step:=ceilf(sz*1.35)
	var col:=.0
	for row in rows:col=maxf(col,u.length(row[0].to_upper(),tag,u.heavy))
	var limit:=minf(u.size.x-88.,1084.*zoom)-col-68.
	var width:=.0
	var height:=18.
	for row in rows:
		row[1]=u._break_at(row[1],limit,sz)
		height+=row[1].size()*step+8.
		for line in row[1]:width=maxf(width,u.length(line,sz,u.heavy))
	width+=col+68.
	var x:float=roundf(u.center.x-width*.5)
	var top:=bottom-height
	u.panel(x,top,width,height,VELVET,9)
	var y:=top+10.+sz
	for row in rows:
		var tone:Color=u.AMBER if row[0]=="Илья" else COPPER
		if row[2]==u.WARN:u.txt(x+8.,y-2.,"!",tag,u.WARN,u.heavy)
		u.right(x+23.,y-2.,col,row[0].to_upper(),tag,tone,u.heavy)
		for line in row[1]:
			u.txt(x+col+45.,y,line,sz,row[2],u.heavy)
			y+=step
		y+=8.
	return top

static func show(u,q)->void:
	var k:String=q.kind()
	var v:Vector2=u.size
	u.draw_rect(Rect2(Vector2.ZERO,v),LENS)
	var h:=minf(v.y,v.x*9./16.)
	var extent:=Vector2(h*16./9.,h)
	var bounds:=Rect2((v-extent)*.5,extent)
	q.projector.display(u,bounds)
	for j in 39:
		var y:float=j*5.
		u.draw_rect(Rect2(.0,v.y-198.+y,v.x,5.1),Color(LENS,.96*pow(float(j)/38.,1.54)))
		if j<19:u.draw_rect(Rect2(.0,y,v.x,5.1),Color(LENS,.61*pow(1.-float(j)/19.,1.62)))
	var cx:float=u.center.x
	var at:float=q.projector.progress
	var stamp:="19:09:%02d    ·    %02d"%[floori(at),floori(fposmod(at,1.)*24.)]
	var left:=maxf(26.,bounds.position.x+23.)
	var endp:=minf(v.x-26.,bounds.end.x-23.)
	u.panel(left,22.,305.,39.,VELVET,5)
	u.txt(left+16.,48.,"14   ФЕВ",16,COPPER,u.heavy)
	u.txt(left+133.,48.,stamp,17,LIGHT,u.heavy)
	if k=="motion":u.btn(endp-(343. if q.replaying else 553.),20.,163.,44.,"Сначала","line_again",null,"",16)
	if not q.replaying:u.btn(endp-374.,20.,194.,44.,"Пропустить эпизод","line_skip_ending",null,"quiet",16)
	u.btn(endp-164.,20.,164.,44.,"К записям" if q.replaying else u.prefs.label("dispatch")+"    Закрыть","line_close",null,"",16)
	var words:=Paper.card(q)
	var origin:float=v.y-23.
	var w:=minf(1084.,v.x-88.)
	var x:=cx-w*.5
	var zoom:=clampf(float(u.prefs.opts.get("caption_scale",1.)),1.,1.35)
	var top:=_speech(u,q,words,at,origin-77.,zoom)
	if k=="motion" and at>=5. and at<6.62:
		var horn:="Гудок поезда"
		var sz:=roundi(18.*zoom)
		var width:float=u.length(horn,sz,u.heavy)+34.
		u.panel(left,68.,width,sz+22.,VELVET,5)
		u.txt(left+17.,79.+sz,horn,sz,COPPER,u.heavy)
	var id:String=u.prefs.label("interact")
	if k=="rewind":
		q.clip=Rect2(bounds.position.x,85.,bounds.size.x,top-93.)
		u.panel(x-14.,origin-66.,w+28.,73.,VELVET,10)
		u.btn(x,origin-55.,155.,49.,u.prefs.label("west")+"    Назад","line_move",-1,"",18)
		for j in 9:
			var spot:=Vector2(x+187.+j*23.,origin-31.)
			u.draw_line(spot-Vector2(12.,.0),spot+Vector2(12.,.0),u.LINE,2.)
			u.draw_circle(spot,7. if q.model.x==j else 3.8,COPPER if q.model.x==j else u.SUB)
			if u.clickable(Rect2(spot.x-11.,spot.y-22.,22.,44.),"line_pick",j):u.draw_arc(spot,9.,.0,TAU,24,LIGHT,1.3,true)
		u.btn(x+404.,origin-55.,155.,49.,u.prefs.label("east")+"    Вперёд","line_move",1,"",18)
		if not q.replaying and q.help()<3:u.btn(x+578.,origin-55.,208.,49.,["На что смотреть?","С чем сравнить?","Показать решение"][q.help()],"line_help",q.help(),"",16)
		u.btn(cx+w*.5-277.,origin-55.,277.,49.,id+"    "+words[2],"line_next",null,"focus",18)
	elif k=="motion":
		u.bar(x,origin-31.,w-300.,at/9.5,COPPER,4.,VELVET)
		u.btn(cx+w*.5-274.,origin-56.,274.,51.,id+"    "+("К ручке проектора" if at>=9.49 else words[2]),"line_next",null,"",18)
	else:
		u.btn(cx-139.,origin-55.,278.,49.,id+"    "+("К записям" if q.replaying else words[2]),"line_next",null,"",18)

static func credits(u)->void:
	var tx:float=u.center.x-551.
	var ty:float=u.center.y-310.
	var d:Dictionary=u.run.d
	u.panel(0.,0.,u.size.x,u.size.y,Color("#0a1714d8"),0)
	u.panel(tx,ty,1102.,620.,Color("#12231efd"),20,u.LINE)
	for j in 3:
		var pos:=Vector2(tx+53.+j*47.,ty+55.)
		u.panel(pos.x,pos.y,37.,47.,u.AMBER,4)
		u.draw_line(pos+Vector2(.0,13.),pos+Vector2(37.,13.),u.INK,3.)
		u.draw_line(pos+Vector2(18.,13.),pos+Vector2(18.,47.),u.INK,2.)
	u.txt(tx+53.,ty+165.,"Провожающие",40,LIGHT,u.title,485.)
	u.txt(tx+55.,ty+211.,"СВЕТ В ОКНАХ",20,COPPER,u.heavy)
	u.rule(tx+56.,ty+249.,458.,u.LINE)
	var labels:=[["Экспедиция","Полярная стрела"],["Движок","Godot 4.8"],["Шрифты","Manrope  •  Unbounded"],["Голоса и звуки","Sound  •  синтез в игре"]]
	for l in labels.size():
		var y:float=ty+297.+l*45.
		u.txt(tx+55.,y,labels[l][0],18,u.SUB,u.heavy)
		u.right(tx+239.,y,271.,labels[l][1],18,LIGHT,u.heavy)
	u.rule(tx+56.,ty+480.,458.,u.LINE)
	u.txt(tx+54.,ty+546.,"Спасибо, что дошли до конца.",22,COPPER,u.heavy,456.)
	u._paper(tx+564.,ty+23.,514.,574.,false)
	var edge:=tx+607.
	u.txt(edge,ty+86.,"ПЕРВЫЙ РЕЙС     /     500 ИЗ 500",17,u.PATINA,u.heavy)
	u.txt(edge,ty+141.,C.mass(d.mined)+" льда",31,u.INK,u.title,434.)
	u._finish_sheet(edge,ty+173.,425.,u.INK,u.PATINA)
	u.btn(edge,ty+416.,425.,59.,"Вернуться на линию","back",null,"focus",19)
	u.btn(edge,ty+491.,425.,53.,"Открыть полигон","quarry")

