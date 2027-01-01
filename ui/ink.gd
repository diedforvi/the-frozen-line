extends Control

## Векторный набор интерфейса. Координаты в логическом холсте, не в пикселях экрана.
# «Хвоя» · общие цвета меню и диалогов.
const INK=Color("#142423")
const DARK=Color("#0b1717")
const PANEL=Color("#1b302e")
const CONTROL=Color("#243b37")
const OVER=Color("#344e47")
const LINE=Color("#43625c")
const PAPER=Color("#f2f8f3")
const SUB=Color("#b5cbc5")
const SILVER=Color("#d1e0db")
const DIM=Color("#9ab4ab")
const AMBER=Color("#ffb572")
const BRASS=Color("#a1e5c7")
const LIGHT=Color("#99e2a8")
const SELECTED=Color("#254d41")
const EDGE=Color("#578772")
const FOCUS_BG=Color("#214e43")
const ACCENT=Color("#70d3a6")
const BOUNDARY=Color("#77958a")
const RAIL=Color("#53796b")
const LOCKED=Color("#203a33")
const SHINE=Color("#a7f3d9")
const VARNISH=Color("#0d1e1b")
const FIRE=Color("#dc7745")
const WARN=Color("#ffa082")
const PATINA=Color("#3e5247")
const ENAMEL=Color("#f2ede1")
const SNOW=Color("#f2f8f3")
const COMET=Color("#fb995c")
const FOG=Color("#d4d7c9")
const SHADOW=Color("#03090666")

# «Сигнал» · отдельная палитра поверх игрового мира. Не зависит от
# положения игрока, времени суток или того, что попало в прицел.
class Road:
	const DARK=Color("#101114")
	const INK=Color("#1a1b20")
	const PANEL=Color("#22252b")
	const CONTROL=Color("#2c3036")
	const OVER=Color("#3a3f46")
	const LINE=Color("#4c505a")
	const PAPER=Color("#f6f7f8")
	const SUB=Color("#bec3cd")
	const SILVER=Color("#d8dce2")
	const DIM=Color("#999fae")
	const AMBER=Color("#ff796a")
	const BRASS=Color("#fff9f6")
	const LIGHT=Color("#8dd6b6")
	const SELECTED=Color("#502629")
	const EDGE=Color("#823b38")
	const FOCUS_BG=Color("#81382f")
	const ACCENT=Color("#ff695b")
	const BOUNDARY=Color("#808793")
	const RAIL=Color("#585e69")
	const LOCKED=Color("#24252b")
	const SHINE=Color("#f98878")
	const VARNISH=Color("#15161a")
	const WARN=Color("#ffa287")
	const FIRE=Color("#ff695b")
	const COMET=Color("#ff796a")
	const SNOW=Color("#f6f7f8")
	const PATINA=Color("#4c505a")
	const ENAMEL=Color("#fff9f6")
	const FOG=Color("#bec3cd")
	const SHADOW=Color("#04030666")

var body:=FontVariation.new()
var heavy:=FontVariation.new()
var title:=FontVariation.new()
var thin:=FontVariation.new()
var styles:Dictionary={}
var buttons:Array=[]
var mouse:=Vector2(-1.,-1.)
var center:=Vector2.ZERO
var origin:=Vector2.ZERO
var tiles:Dictionary={}
var unit:=1.
var size_ui:=Vector2(1440.,900.)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for f in [body,heavy,thin]:
		f.base_font=preload("res://ui/fonts/Manrope.ttf")
	title.base_font=preload("res://ui/fonts/Unbounded.ttf")
	body.variation_opentype={0x77676874:545}
	heavy.variation_opentype={0x77676874:700}
	title.variation_opentype={0x77676874:720}
	thin.variation_opentype={0x77676874:470}

func begin() -> void:
	buttons.clear()
	size_ui=size
	center=size*.5
	origin=(size-Vector2(1280.,760.))*.5
	mouse=get_local_mouse_position()

func slab(r:Rect2,bg:Color,radius:int=12,stroke:Color=Color.TRANSPARENT,border:int=1) -> void:
	if radius<=0:
		draw_rect(r,bg)
		if stroke.a>0.: draw_rect(r,stroke,false,border)
		return
	var key:=[bg,radius,stroke,border]
	if not styles.has(key):
		if styles.size()>512: styles.clear()
		var theme:=StyleBoxFlat.new()
		theme.bg_color=bg
		theme.set_corner_radius_all(radius)
		if stroke.a>.0:
			theme.set_border_width_all(border)
			theme.border_color=stroke
		theme.anti_aliasing=true
		theme.anti_aliasing_size=.8
		styles[key]=theme
	draw_style_box(styles[key],r)

func panel(x:float,y:float,w:float,h:float,background:Color=PANEL,radius:int=12,stroke:Color=Color.TRANSPARENT) -> void:
	slab(Rect2(x,y,w,h),background,radius,stroke)

func length(text:String,font_size:int=18,f:Font=null) -> float:
	if f==null: f=body
	return f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,font_size).x

func txt(x:float,y:float,text:String,font_size:int=18,color:Color=PAPER,f:Font=null,width:float=-1.,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if not f: f=body
	var sz:=font_size
	while sz>12 and width>0. and length(text,sz,f)>width+.5: sz-=1
	# В крупном виде растрируем глифы с запасом под масштаб рисунка.
	var oversampling:=ceilf(sheet_view.get_scale().x) if sheet_view!=Transform2D.IDENTITY else 0.
	draw_string(f,Vector2(roundf(x),roundf(y)),text,align,width,sz,color,
		TextServer.JUSTIFICATION_WORD_BOUND|TextServer.JUSTIFICATION_KASHIDA,
		TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,oversampling)

func middle(x:float,y:float,w:float,text:String,font_size:int=18,color:Color=PAPER,f:Font=null) -> void:
	txt(x,y,text,font_size,color,f,w,HORIZONTAL_ALIGNMENT_CENTER)

func right(x:float,y:float,w:float,text:String,font_size:int=18,color:Color=PAPER,f:Font=null) -> void:
	txt(x,y,text,font_size,color,f,w,HORIZONTAL_ALIGNMENT_RIGHT)

func paragraph(text:String,w:float,sz:int,f:Font=null)->PackedStringArray:
	if not f:f=body
	var phrases:=PackedStringArray()
	for line in text.split("\n"):
		var t:=""
		for word in line.split(" "):
			if not t.is_empty() and length(t+" "+word,sz,f)>w:
				phrases.append(t)
				t=""
			t+=(" " if t!="" else "")+word
		phrases.append(t)
	return phrases

func lines(x:float,y:float,text:String,w:float,sz:int=18,color:Color=SUB,step:float=26.,f:Font=null) -> float:
	var yy:=y
	for phrase in paragraph(text,w,sz,f):
		txt(x,yy,phrase,sz,color,f if f else body)
		yy+=step
	return yy

func bar(x:float,y:float,w:float,fill:float,tone:Color=BRASS,h:float=6.,base:Color=LINE) -> void:
	slab(Rect2(x,y,w,h),base,roundi(h*.5))
	if fill>0.:
		slab(Rect2(x,y,maxf(h,minf(1.,fill)*w),h),tone,roundi(h*.5))

# При чтении предмета увеличиваем векторные линии, шрифт и вложенные
# рисунки в одной системе координат. Обычная карточка использует единичную матрицу.
var sheet_view:=Transform2D.IDENTITY

func sheet_pose(point:=Vector2.ZERO,scale_by:=1.)->void:
	draw_set_transform_matrix(sheet_view*Transform2D(0.,Vector2.ONE*scale_by,0.,point))

func clickable(r:Rect2,act:String,data:Variant=null) -> bool:
	if sheet_view!=Transform2D.IDENTITY:return false
	buttons.append([r,act,data])
	return r.has_point(mouse)

func btn(x:float,y:float,w:float,h:float,text:String,act:String,data:Variant=null,style:String="",sz:int=18) -> void:
	var r:=Rect2(x,y,w,h)
	var hover:=clickable(r,act,data) if style!="muted" else false
	var bg:=OVER if hover else CONTROL
	var fg:=PAPER
	var edge:=LINE
	if style=="focus" or style=="amber":
		bg=BRASS if style=="amber" else ACCENT
		if hover: bg=SHINE
		fg=INK
		edge=Color.TRANSPARENT
	elif style=="selected":
		bg=SELECTED
		edge=BRASS
		fg=BRASS
	elif style=="muted":
		fg=DIM
		bg=LOCKED
		edge=LINE
	elif style=="quiet":
		edge=Color.TRANSPARENT
		bg=OVER if hover else Color.TRANSPARENT
		fg=PAPER if hover else SUB
	elif style=="danger":
		fg=WARN
		edge=WARN if hover else LINE
	slab(r,bg,7,edge)
	middle(x+7.,y+h*.5+sz*.34,w-14.,text,sz,fg,heavy)

func pill(x:float,y:float,words:String,tone:Color=BRASS) -> float:
	var w:=length(words,14,heavy)+22.
	panel(x,y,w,27.,Color(tone,.14),8)
	middle(x,y+18.5,w,words,14,tone,heavy)
	return w

func keycap(x:float,y:float,key:String) -> float:
	var w:=maxf(28.,length(key,15,heavy)+15.)
	panel(x,y,w,27.,PAPER,6)
	middle(x,y+19,w,key,15,INK,heavy)
	return w+9.

func token(x:float,y:float,key:String,label:String) -> float:
	var k:=keycap(x,y,key)
	txt(x+k,y+19.,label,16,PAPER,body)
	return k+length(label,16)+21.

func emblem(p:Vector2,s:float,color:Color=BRASS) -> void:
	# Снежинка в ромбе из двух сходящихся рельсов.
	var pts:=PackedVector2Array()
	for i in range(7):
		var a:=PI/3.*i+PI*.5
		pts.append(p+Vector2(cos(a),sin(a))*s)
	draw_polyline(pts,color,s*.095,true)
	for j in range(6):
		var v:=Vector2.UP.rotated(TAU*j/6.)
		draw_line(p,p+v*s*.71,color,s*.094,true)
		for side in [-1,1]:
			draw_line(p+v*s*.39,p+v*s*.39+v.rotated(.83*side)*s*.24,color,s*.072,true)

func bag_icon(p:Vector2,c:Color=BRASS) -> void:
	draw_arc(p+Vector2(0,-8),5,PI,TAU,14,c,2.,true)
	slab(Rect2(p-Vector2(10,9),Vector2(20,21)),Color.TRANSPARENT,5,c,2)
	draw_line(p+Vector2(-6,3),p+Vector2(6,3),c,2.,true)
	draw_line(p+Vector2(-3,4),p+Vector2(-3,7),c,2.,true)

func train_icon(p:Vector2,c:Color=BRASS) -> void:
	slab(Rect2(p-Vector2(10,12),Vector2(20,21)),Color.TRANSPARENT,5,c,2)
	draw_line(p+Vector2(-8,-2),p+Vector2(8,-2),c,2.,true)
	for side in [-1,1]:
		draw_circle(p+Vector2(side*5,4),2.,c,true,-1.,true)
		draw_line(p+Vector2(side*5,8),p+Vector2(side*9,13),c,2.,true)

func drop_icon(p:Vector2,c:Color=BRASS) -> void:
	draw_arc(p+Vector2(0,3),8,-.52,PI+.52,24,c,2.,true)
	draw_polyline(PackedVector2Array([p+Vector2(-7,-1),p+Vector2(0,-12),p+Vector2(7,-1)]),c,2.,true)
	draw_arc(p+Vector2(0,3),4,.24,1.3,9,c,2.,true)

func arrow(p:Vector2,a:float,c:Color) -> void:
	var v:=Vector2.RIGHT.rotated(a)
	draw_colored_polygon(PackedVector2Array([p+v*9.,p-v.rotated(.53)*9.,p-v*4.,p-v.rotated(-.53)*9.]),c)


# Небольшие знаки на табличках и билетах рисуются в логических координатах.
func _path(p:Vector2,pts:Array,c:Color,thick:float=2.) -> void:
	var a:=PackedVector2Array()
	for point in pts: a.append(p+Vector2(point[0],point[1]))
	draw_polyline(a,c,thick,true)

func icon(id:String,p:Vector2,c:Color) -> void:
	match id:
		"pack": bag_icon(p,c)
		"train": train_icon(p,c)
		"water": drop_icon(p,c)
		"tools":
			_path(p,[[-10,-4],[-5,-9],[3,-9],[6,-6],[8,-7],[11,-4],[5,2],[2,-1],[3,-3],[0,-5],[-5,-5],[-10,-3],[-10,-4]],c,1.8)
			_path(p,[[1,-4],[-11,8],[-8,11],[4,-1]],c)
		"factory":
			_path(p,[[-10,9],[-10,-2],[-3,-7],[-3,-2],[4,-7],[4,-1],[6,-1],[7,-10],[10,-10],[11,9],[-11,9]],c)
			for i in range(3): draw_line(p+Vector2(-7+i*6,4),p+Vector2(-4+i*6,4),c,2.,true)
		"map":
			_path(p,[[-11,-7],[-4,-10],[4,-7],[11,-10],[11,7],[4,10],[-4,7],[-11,10],[-11,-8]],c)
			for i in [-1,1]: draw_line(p+Vector2(i*4,-8+i),p+Vector2(i*4,8+i),c,1.7,true)
		"archive":
			slab(Rect2(p-Vector2(9,11),Vector2(18,22)),Color.TRANSPARENT,3,c,2)
			draw_line(p+Vector2(-4,-10),p+Vector2(-4,10),c,1.8,true)
			draw_line(p+Vector2(-1,-5),p+Vector2(6,-5),c,2.,true)
			draw_line(p+Vector2(-1,0),p+Vector2(5,0),c,1.8,true)
		"help":
			draw_circle(p,11.,c,false,2.,true)
			middle(p.x-9.,p.y+6.,18.,"?",17,c,heavy)
		"settings":
			for i in [-1,0,1]:
				var pos:=p+Vector2(0,i*8)
				draw_line(pos+Vector2(-11,0),pos+Vector2(11,0),c,2.,true)
				draw_circle(pos+Vector2(-4 if i!=0 else 4,0),3.,c,true,-1.,true)
		"close":
			for s in [-1,1]: draw_line(p+Vector2(-7,-7*s),p+Vector2(7,7*s),c,2.4,true)
		"ok": _path(p,[[-7,0],[-2,5],[8,-6]],c,2.6)
		"lock":
			draw_arc(p+Vector2(0,-2),5,PI,TAU,14,c,2.,true)
			slab(Rect2(p-Vector2(8,3),Vector2(16,13)),Color.TRANSPARENT,3,c,2)
			draw_line(p+Vector2(0,2),p+Vector2(0,5),c,2.,true)
		"crystal":
			_path(p,[[-10,-4],[-6,-9],[6,-9],[10,-4],[0,9],[-10,-4],[10,-4]],c,1.8)
			_path(p,[[0,-9],[-4,-4],[0,9],[4,-4],[0,-9]],c,1.4)
		"coin":
			draw_circle(p,11.,c,false,2.,true)
			middle(p.x-9.,p.y+5.,18.,"₽",14,c,heavy)
		"prev","next":
			var side:=1 if id=="next" else -1
			_path(p,[[-4*side,-8],[4*side,0],[-4*side,8]],c,2.5)
		"rotate":
			draw_arc(p,10.,-.83,4.11,21,c,1.9,true)
			_path(p,[[0,-7],[-6,-9],[-5,-3]],c,2.)
			draw_circle(p,2.2,c,true,-1.,true)
		"clock":
			draw_circle(p,10.,c,false,1.8,true)
			_path(p,[[0,-7],[0,0],[5,3]],c)
		"pin":
			draw_arc(p+Vector2.UP*3,7.,PI-.45,TAU+.45,22,c,2.,true)
			_path(p,[[-6.3,0],[0,10],[6.3,0]],c)
			draw_circle(p+Vector2.UP*3,2.5,c,true,-1.,true)
		"arrow":
			draw_line(p+Vector2(-10,0),p+Vector2(9,0),c,1.8,true)
			_path(p,[[3,-6],[10,0],[3,6]],c,1.8)
		"mouse":
			slab(Rect2(p-Vector2(7,11),Vector2(14,22)),Color.TRANSPARENT,7,c,2)
			draw_line(p+Vector2(0,-6),p+Vector2(0,-1),c,2.,true)
		_: emblem(p,11.,c)

func small_icon(r:Rect2,symbol:String,action:String,data:Variant=null,enabled:bool=true,base:Color=Color.TRANSPARENT) -> void:
	var over:=enabled and clickable(r,action,data)
	slab(r,OVER if over else base,7)
	icon(symbol,r.get_center(),PAPER if over else (SUB if enabled else LINE))

func texture_fit(tex:Texture2D,r:Rect2,tint:Color=Color.WHITE,shadow:bool=false) -> void:
	var d:=tex.get_size()
	if d.y<=0. or d.x<=0.: return
	d*=minf(r.size.x/d.x,r.size.y/d.y)
	var p:=r.get_center()-d*.5
	if shadow:
		draw_texture_rect(tex,Rect2(p+Vector2(2.,5.),d),false,Color("#03120e40"))
	draw_texture_rect(tex,Rect2(p,d),false,tint)

func tile(menu:String,id:int,r:Rect2,tint:Color=Color.WHITE,shadow:bool=true) -> void:
	var name_key:=menu+str(id)
	if not tiles.has(name_key): tiles[name_key]=load("res://ui/tiles/"+name_key+".png")
	if tiles[name_key]: texture_fit(tiles[name_key],r,tint,shadow)

func hatch(x:float,y:float,count:int,c:Color=AMBER,w:float=4.,h:float=12.) -> void:
	for i in range(count):
		var p:=Vector2(x+i*w*2.,y)
		draw_line(p+Vector2(0,h),p+Vector2(h*.52,0),c,w,true)

func rule(x:float,y:float,w:float,c:Color=LINE) -> void:
	draw_line(Vector2(x,y),Vector2(x+w,y),c,1.)

func decimal(v:float,places:int=2) -> String:
	var s:=("%.*f" % [places,v])
	if s.contains("."):
		while s.ends_with("0"): s=s.left(-1)
		s=s.trim_suffix(".")
	return s.replace(".",",")

func badge(x:float,y:float,key:String,dark:bool=false) -> float:
	var w:=maxf(29.,length(key,15,heavy)+16.)
	panel(x,y,w,26.,INK if dark else OVER,6)
	middle(x,y+18.,w,key,15,PAPER,heavy)
	return w

func ice_chip(at:Vector2,tone:Color,scale_factor:float=1.) -> void:
	var a:=at+Vector2(-15.,2.)*scale_factor
	var b:=at+Vector2(-8.,-13.)*scale_factor
	var c:=at+Vector2(6.,-16.)*scale_factor
	var d:=at+Vector2(15.,2.)*scale_factor
	var e:=at+Vector2(3.,14.)*scale_factor
	var f:=at+Vector2(-10.,10.)*scale_factor
	var m:=at+Vector2(2.,0.)*scale_factor
	draw_colored_polygon(PackedVector2Array([a,b,c,m]),tone.lightened(.25))
	draw_colored_polygon(PackedVector2Array([a,m,e,f]),tone.darkened(.22))
	draw_colored_polygon(PackedVector2Array([m,c,d]),tone)
	draw_colored_polygon(PackedVector2Array([m,d,e]),tone.darkened(.42))
	draw_polyline(PackedVector2Array([a,b,c,d,e,m,c,b]),Color(tone.lightened(.63),.87),1.3,true)

func _relic_image(id:int,rect:Rect2,known:bool) -> void:
	var key:="relic"+str(id)
	if not tiles.has(key):
		var path:="res://ui/relics/%d.png"%id
		if not ResourceLoader.exists(path):
			icon("lock",rect.get_center(),DIM)
			return
		tiles[key]=load(path)
	texture_fit(tiles[key],rect,Color.WHITE if known else Color("#00000092"),known)
