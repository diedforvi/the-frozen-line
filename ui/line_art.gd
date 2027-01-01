extends RefCounted
## Рабочее поле. Одна координатная сетка для туши, чертежей и точек
## захвата. Палитра карты и отпечатков не участвует в цветах HUD.
const T=preload("res://story/line_text.gd")
const W=T.W
const R=W.R
const COAL=Color("#162422")
const PAPER=Color("#ece2c8")
const SHEET=Color("#f8f0da")
const INK=Color("#283c38")
const DIM=Color("#58615a")
const PALE=Color("#b2ad95")
const SEAL=Color("#a43f2b")
const WATER=Color("#92b8af")
const GLOW=Color("#ffc877")
const WHITE=Color("#fdffef")
const NIGHT=Color("#081411")
const PATROL=Color("#285a4c")
const KEY=Color("#8fe3b7")
const COPPER=Color("#b77c50")
var u
var q
var anchor:=Vector2.ZERO
var b:Dictionary
var a:Dictionary
var k:String
var t:float
var grain:Texture2D
var speckle:Texture2D
static var sheets:Array[Texture2D]=[]

func _init()->void:
	# Вкладыши приборов и путевой связи напечатаны на одной бумаге.
	if not sheets.is_empty():
		grain=sheets[0]
		speckle=sheets[1]
		return
	var g:=RandomNumberGenerator.new()
	g.seed=741017
	for coarse in [false,true]:
		var img:=Image.create(398,263,false,Image.FORMAT_RGBA8)
		for j in 263:
			var fiber:=g.randf()*.027
			for i in 398:
				var intensity:=g.randf()
				var col:=Color.WHITE if intensity>.48 else COAL
				col.a=absf(.5-intensity)*(.27 if coarse else .091)+fiber
				if coarse and g.randf()<.0007:col.a=.72
				img.set_pixel(i,j,col)
		var tex:=ImageTexture.create_from_image(img)
		sheets.append(tex)
		if coarse:speckle=tex
		else:grain=tex

func xf(place:=Vector2.ZERO,r:=0.,scale:=1.)->void:
	u.draw_set_transform(anchor+place,r,Vector2.ONE*scale)

func rect(x:float,y:float,w:float,h:float,col:Color,corner:=0,line:=Color.TRANSPARENT)->void:
	u.panel(x,y,w,h,col,corner,line)

func seg(x:float,y:float,ex:float,ey:float,col:Color,width:=1.5)->void:
	u.draw_line(Vector2(x,y),Vector2(ex,ey),col,width,true)

func dot(x:float,y:float,r:float,col:Color)->void:
	u.draw_circle(Vector2(x,y),r,col,true,-1.,true)

func ring(x:float,y:float,r:float,col:Color,w:=1.5)->void:
	u.draw_arc(Vector2(x,y),r,.0,TAU,55,col,w,true)

func shape(p:Array,col:Color)->void:
	u.draw_colored_polygon(PackedVector2Array(p),col)

func poly(p:Array,col:Color,w:=2.)->void:
	u.draw_polyline(PackedVector2Array(p),col,w,true)

func write(x:float,y:float,words:String,sz:=17,col:=INK,w:=-1.,face:Font=null)->void:
	u.txt(x,y,words,sz,col,face if face else u.heavy,w)

func mid(x:float,y:float,width:float,words:String,sz:=17,col:=INK,face:Font=null)->void:
	u.middle(x,y,width,words,sz,col,face if face else u.heavy)

func hit(x:float,y:float,w:float,h:float,arg:int)->bool:
	return u.clickable(Rect2(anchor+Vector2(x,y),Vector2(w,h)),"line_pick",arg)

func tag(x:float,y:float,w:float,h:float,words:String,arg:int,chosen:bool,sz:=17)->void:
	var hot:=hit(x,y,w,h,arg)
	var ink:Color=NIGHT if chosen else WHITE
	rect(x,y,w,h,KEY if chosen else u.OVER if hot else u.PANEL,6,KEY if chosen else u.EDGE)
	mid(x+8.,y+h*.5+sz*.34,w-16.,words,sz,ink)

func stock(light:=true,with_grid:=false)->void:
	rect(0,0,796,526,PAPER if light else NIGHT,9)
	if with_grid:
		for i in range(16,785,21):seg(i,5,i,521,Color(INK if light else KEY,.089),1.)
		for j in range(12,520,21):seg(4,j,792,j,Color(INK if light else KEY,.089),1.)
	if light:
		rect(7,9,782,510,Color.TRANSPARENT,5,Color(DIM,.24))
		u.draw_texture_rect(grain,Rect2(0,0,796,526),false)
	else:
		for px in [13.,783.]:
			for py in [13.,513.]:screw(px,py,4.)

func screw(x:float,y:float,r:=6.)->void:
	dot(x,y+1.5,r+1.8,NIGHT)
	dot(x,y,r,Color("#978568"))
	dot(x,y+.9,r*.83,DIM)
	seg(x-r*.65,y+r*.31,x+r*.65,y-r*.31,COAL,1.8)

func tape(x:float,y:float,dx:float,h:=25.)->void:
	var end:=x+dx
	shape([Vector2(x,y),Vector2(end,y-6),Vector2(end+4,y+h-5),Vector2(x+5,y+h)],Color("#dfce98bf"))
	seg(x,y+2,end,y-5,Color(WHITE,.48))
	for j in int(dx/5):
		seg(x+j*5.,y-j*.23+3.,x+j*5.+4.,y+h-j*.23-2.,Color(COAL,.056),1.)

func seal(place:Vector2,text:String,width:=161.,angle:=-.12)->void:
	xf(place,angle)
	rect(.0,.0,width,51.,Color(SEAL,.04),4,SEAL)
	rect(4.,4.,width-8.,43.,Color.TRANSPARENT,2,Color(SEAL,.5))
	mid(12.,32.,width-24.,text,18,SEAL,u.title)
	xf()

func ruled(y:float,h:float,step:=32.)->void:
	for j in int(h/step)+1:seg(42.,y+j*step,749.,y+j*step,Color(DIM,.34),1.)

func caption(s:String)->void:
	rect(32.,447.,732.,58.,COAL,7)
	mid(49.,484.,698.,s,18,SHEET)

func circle(x:float,y:float,r:float,col:Color)->void:
	var pts:=[]
	for i in 58:
		var step:=i*.115
		pts.append(Vector2(x+sin(step)*(r+sin(i*.28)),y+cos(step)*r*.85+sin(i*.64)))
	poly(pts,col,2.4)

func spike(x:float,y:float,h:float,col:Color)->void:
	seg(x,y,x,y-h,col,maxf(1.,h*.026))
	for j in 8:
		var top:=y-h+h*.087*j
		var w:float=(.049+j*.018)*h
		shape([Vector2(x,top),Vector2(x-w,top+h*.26),Vector2(x+.016*h,top+h*.19),Vector2(x+w*.89,top+h*.234)],col)

func tree_line(x:float,y:float,width:float,height:float,col:Color)->void:
	for j in int(width/12):
		spike(x+9.+j*12.,y+sin(j*3.12)*2.,height*(.45+.36*cos(j*2.7)+.21*absf(sin(j*.3))),col)

func man(x:float,y:float,h:float,col:Color=COAL,stride:=.0,cap:=true)->void:
	# Высота от подошв, проекция со спины.
	var top:=y-h
	dot(x,top+h*.101,.081*h,col)
	if cap:seg(x-h*.08,top+h*.068,x+h*.086,top+h*.068,col,h*.076)
	seg(x,top+.142*h,x,top+.23*h,col,.088*h)
	shape([Vector2(x-h*.124,top+h*.207),Vector2(x-h*.04,top+h*.17),Vector2(x+h*.123,top+h*.224),Vector2(x+h*.149,top+h*.63),Vector2(x-h*.161,top+h*.639)],col)
	for side in [-1.,1.]:
		var foot:float=x+h*side*(.049+stride*.16)
		seg(x+h*.065*side,top+h*.61,foot,y-h*.031,col,h*.082)
		seg(foot-.041*h,y-.032*h,foot+.06*h,y-.032*h,col,.061*h)
		seg(x+h*.106*side,top+h*.238,x+side*h*(.183+.06*stride),top+h*.519,col,h*.075)
		dot(x+side*h*(.183+.06*stride),top+h*.539,.044*h,col)

func clock(x:float,y:float,r:float,minute:int)->void:
	dot(x+1.,y+2.,r+4.,Color(COAL,.32))
	dot(x,y,r+3.,INK)
	dot(x,y,r,SHEET)
	ring(x,y,r-2.,PALE,1.2)
	for j in 60:
		var p:=Vector2.UP.rotated(TAU*j/60.)
		u.draw_line(Vector2(x,y)+p*(r-5.),Vector2(x,y)+p*(r-(12. if j%5==0 else 7.)),INK,2. if j%5==0 else 1.,true)
	u.draw_line(Vector2(x,y),Vector2(x,y)+Vector2.UP.rotated(TAU*7.15/12.)*r*.52,INK,4.,true)
	u.draw_line(Vector2(x,y),Vector2(x,y)+Vector2.UP.rotated(TAU*minute/60.)*r*.82,SEAL,2.5,true)
	dot(x,y,3.8,SEAL)

func tower(x:float,y:float,h:float,col:=INK)->void:
	shape([Vector2(x-.16*h,y),Vector2(x-h*.114,y-h*.77),Vector2(x+h*.114,y-h*.77),Vector2(x+h*.16,y)],col)
	rect(x-.202*h,y-.868*h,.404*h,h*.328,col)
	shape([Vector2(x-h*.24,y-h*.864),Vector2(x,y-h),Vector2(x+.24*h,y-h*.864)],col)
	for j in [-1,0,1]:rect(x+j*h*.119-h*.029,y-h*.77,h*.059,h*.126,PAPER)
	seg(x-h*.205,y-h*.546,x+h*.204,y-h*.546,COPPER,2.1)

func noise(x:float,y:float,w:float,h:float,amount:=1.)->void:
	u.draw_texture_rect(speckle,Rect2(x,y,w,h),false,Color(1.,1.,1.,amount))
