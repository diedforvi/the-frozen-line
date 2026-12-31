extends Node3D
## Спасатели у перрона. Синие карандашные отметки относятся к обходу,
## в данных расчистки и в наградах они не участвуют.
const P=preload("res://story/reels/props.gd")
const G=preload("res://world/geometry.gd")
const TARP=Color("#b94c24")
const STITCH=Color("#ee7d35")
const INK=Color("#333539")
const IVORY=Color("#fbefca")
const CHALK=Color("#3874ae")
const STEEL=Color("#6e7c7c")
const DARK=Color("#4f3f32")
const SNOW=Color("#dfedf6")
const CLAY=Color("#8f491d")
const BLUE=Color("#244876")
const FOLD=Color("#9a3e1e")
const U=Vector3.UP
const Z=Vector3.BACK
const R=Vector3.RIGHT
var board:Node3D
var wire:MeshInstance3D
var canvas:Node3D
var light:OmniLight3D
var other:Node3D

func install(live:=false)->void:
	var spot:=Vector3(16.24,0.,18.72)
	canvas=P.pivot(self,spot,Basis(U,-1.62))
	_shelter(canvas,true,live)
	other=P.pivot(self,Vector3(17.79,0.,25.392),Basis(U,-2.14))
	_shelter(other,false,live)
	board=P.pivot(self,Vector3(12.97,.0,16.371),Basis(U,-1.849))
	_board(live)
	var details:=P.new()
	# Конец кабеля у почтового. Лежит на снегу, не перехватывает
	# прицел и не образует ступеньку на пути с грузом.
	var points:=[Vector3(13.686,.047,19.394),Vector3(12.587,.039,18.022),Vector3(10.27,.039,16.26),
		Vector3(6.94,.054,15.92),Vector3(4.79,.048,13.69),Vector3(4.22,.041,12.77),
		Vector3(3.43,.039,12.02),Vector3(3.083,.024,10.671),Vector3(2.42,.022,10.15),Vector3(1.43,.022,9.3)]
	details.cord(points,.02,INK,7)
	for j in [1,3,5,7]:
		var p:Vector3=points[j]
		var axis:Vector3=(points[j+1]-p).normalized()
		details.tube(p-axis*.077,p+axis*.077,.026,.026,STITCH,7)
	wire=details.join(self,P.PAINT,false)
	var boxes:=P.new()
	for i in 5:
		var q:=Vector3(14.93+i*.65,.193,21.703)
		boxes.slab(q,Vector3(.581,.384,.422),.026,Color("#4a584a"),Basis.IDENTITY,.009)
		boxes.box(q+U*.165,Vector3(.59,.024,.429),STEEL)
		for s in [-1,1]:
			boxes.box(q+R*.156*s,Vector3(.035,.407,.434),DARK)
			boxes.box(q+R*.156*s-Z*.221,Vector3(.051,.092,.01),P.BRASS)
	boxes.join(self,P.PAINT)
	if live:G.collider(self,Vector3(16.23,.193,21.703),Vector3(3.19,.386,.455))

func _shelter(base:Node3D,first:bool,live:bool)->void:
	var g:=P.new()
	var frame:=P.new()
	var cloth:=P.new()
	var glow:=P.new()
	var c:=TARP if first else Color("#375851")
	g.box(U*1.03,Vector3(4.76,2.1,4.7),c)
	g.box(U*.16,Vector3(4.86,.329,4.77),INK)
	for side in [-1,1]:
		var s:=float(side)
		var rot:=Basis(Z,-s*.397)
		cloth.box(Vector3(s*1.23,2.625,.0),Vector3(2.779,.109,4.933),c,rot)
		g.box(Vector3(s*1.259,2.724,.0),Vector3(2.674,.136,4.958),SNOW,rot)
		frame.rod(Vector3(s*2.39,2.004,2.391),Vector3(.0,3.151,2.391),.069,INK)
		g.tri(Vector3(s*2.461,2.026,s*2.35),Vector3(-s*2.461,2.026,s*2.35),Vector3(0.,3.18,s*2.35),c)
		for j in 4:
			var z:=j*1.51-2.27
			frame.tube(Vector3(s*2.416,.0,z),Vector3(s*2.416,2.12,z),.025,.025,STEEL,8)
			frame.box(Vector3(s*2.388,1.04,z),Vector3(.035,2.063,.09),FOLD if first else INK)
		for j in 3:
			var p:=Vector3(s*2.404,1.284,-1.52+j*1.51)
			frame.box(p,Vector3(.041,.756,1.274),DARK)
			glow.box(p+R*.023*s,Vector3(.015,.646,1.156),Color("#f7b467"))
			for k in range(-1,2):frame.box(p+R*.038*s+Z*.291*k,Vector3(.036,.727,.034),INK)
			frame.box(p+R*.037*s,Vector3(.037,.045,1.192),INK)
		var p:=Vector3(s*1.674,1.193,2.37)
		frame.slab(p,Vector3(.913,.821,.056),.06,CLAY)
		frame.box(p+Z*.031,Vector3(.478,.178,.028),IVORY)
		frame.box(p+Z*.031,Vector3(.178,.478,.028),IVORY)
		cloth.box(Vector3(s*.493,1.054,2.436),Vector3(.964,2.1,.164),FOLD if first else DARK)
		frame.tube(Vector3(s*.986,.0,2.472),Vector3(s*.986,2.136,2.472),.042,.042,STEEL,10)
		for j in 10:
			var q:=Vector3(s*(.087+j*.09),1.032,2.515)
			cloth.round_part(q,Vector3(.061,1.029,.022+.013*sin(j*4.)),c,8,7)
	frame.slab(Vector3(0.,2.324,2.403),Vector3(2.146,.453,.064),.031,INK)
	P.type(base,"СПАСАТЕЛИ" if first else "МЕДПУНКТ",Vector3(.0,2.345,2.439),1.792,.215,IVORY,Basis.IDENTITY,2,true)
	glow.slab(Vector3(.0,2.076,2.409),Vector3(.83,.038,.113),.018,Color("#fff6bb"))
	frame.box(Vector3(.0,1.02,2.534),Vector3(.042,2.064,.052),INK)
	frame.box(Vector3(.0,2.036,2.476),Vector3(2.23,.042,.083),STEEL)
	for j in 11:
		frame.tube(Vector3(-.052,.133+j*.17,2.574),Vector3(.052,.126+j*.17,2.574),.008,.008,P.BRASS,6)
	g.join(base,P.PAINT)
	frame.join(base,P.STEEL)
	cloth.join(base,P.CLOTH)
	glow.join(base,P.LIT,false)
	if live:G.collider(base,U*1.462,Vector3(4.832,2.973,4.98))
	if first:light=P.omni(base,Vector3(.0,2.024,2.764),P.HONEY,1.09,3.15)

func _board(live:bool)->void:
	var g:=P.new()
	for s in [-1,1]:
		g.box(Vector3(s*.61,.996,.0),Vector3(.062,1.996,.083),STEEL)
		g.box(Vector3(s*.61,.027,.0),Vector3(.315,.059,.499),INK)
	g.slab(Vector3(0.,1.382,.05),Vector3(1.642,1.123,.06),.039,INK)
	g.slab(Vector3(0.,1.385,.088),Vector3(1.54,1.031,.02),.021,IVORY)
	g.box(Vector3(.0,1.949,.03),Vector3(1.683,.045,.147),SNOW)
	P.type(board,"ОБХОД    /    ИНЕЙ",Vector3(.0,1.75,.104),1.246,.077,BLUE,Basis.IDENTITY,2)
	P.type(board,"СИНИМ    /    ПРОВЕРЕНО СПАСАТЕЛЯМИ",Vector3(.0,1.012,.104),1.392,.031,INK,Basis.IDENTITY,1)
	for i in 5:
		for j in 14:
			var q:=Vector3(.096*j-.629,1.587-.11*i,.104)
			g.face_frame(q,.086,.093,.003,.004,STEEL)
			if i==0 and j<3 or i==4 and j>11 or i==1 and j>10:
				g.rod(q+Vector3(-.031,.0,.003),q+Vector3(-.011,-.029,.003),.011,CHALK)
				g.rod(q+Vector3(-.011,-.029,.004),q+Vector3(.046,.044,.004),.015,CHALK)
	g.join(board,P.PAINT)
	if live:G.collider(board,Vector3(.0,.948,.075),Vector3(1.639,1.91,.132),"rescue_sheet")
