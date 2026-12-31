extends Node3D
## Стрелочный пост за локомотивом. В пешей части путь за шлагбаумом
## закрыт. В первом рейсе огни и шлагбаумы меняются до начала движения.
const G=preload("res://world/geometry.gd")
const STEEL=Color("#3c4246")
const IRON=Color("#66635c")
const DARK=Color("#23292a")
const PAINT=Color("#9a4027")
const IVORY=Color("#f2e7c7")
const TOP=Color("#ecf3f5")
const AMBER=Color("#ffbc56")
const WHITE=Color("#fff6e3")
var leaves:=[]
var lamps:=[]
var sign_lights:=[]
var open:=false

func install(rail:Mesh):
	position.z=-10018.-get_parent().position.z
	var frame=G.new()
	var lit=G.new()
	# Путь продолжается сквозь галерею. Снег и балласт под рельсами
	# доходят до тёмной части, в поле зрения конца рельсов нет.
	for j in range(504,508):
		G.instance(self,rail,Vector3(0.,0.,-20.*j+10018.))
	frame.box(Vector3(.0,-.139,-92.),Vector3(23.,.26,88.),Color("#958f84"))
	_portal(frame,lit)
	for s in [-1,1]:
		var x:float=3.63*s
		frame.box(Vector3(x,.66,.0),Vector3(.61,1.43,.57),STEEL)
		frame.box(Vector3(x,1.39,.0),Vector3(.68,.182,.66),TOP)
		frame.box(Vector3(x,.38,.0),Vector3(.75,.146,.72),IRON)
		frame.box(Vector3(x,.87,.302),Vector3(.34,.52,.056),PAINT)
		frame.tube(Vector3(x,1.14,-.27),Vector3(x,1.14,.47),.155,.155,DARK,16)
		frame.box(Vector3(15.78*s,1.05,.0),Vector3(23.8,.086,.084),IRON)
		frame.box(Vector3(15.78*s,.55,.0),Vector3(23.8,.071,.074),IRON)
		for j in range(12):
			var xx:float=(4.46+j*2.)*s
			frame.box(Vector3(xx,.63,.0),Vector3(.124,1.331,.14),STEEL)
			frame.box(Vector3(xx,1.08,.0),Vector3(.17,.24,.188),PAINT if j%2==0 else IVORY)
			frame.box(Vector3(xx,1.295,.0),Vector3(.18,.12,.19),TOP)
		var bar=G.new()
		for j in range(10):bar.box(Vector3(-(j+.5)*.359*s,.0,.0),Vector3(.359,.182,.113),PAINT if j%2==0 else IVORY)
		bar.box(Vector3(s*.414,.0,.0),Vector3(.75,.28,.192),DARK)
		var leaf:Node3D=bar.node(self)
		leaf.position=Vector3(x,1.14,.404)
		leaves.append(leaf)
	# Выходной светофор. Видим и из кабины, и с тропы.
	var a:=Vector3(-3.12,.0,-3.85)
	frame.drum(a+Vector3.UP*2.7,.124,5.4,STEEL,14)
	frame.box(a+Vector3(0.,4.57,0.),Vector3(.71,1.43,.312),DARK)
	frame.box(a+Vector3(0.,5.327,.09),Vector3(.81,.125,.64),TOP)
	for j in 2:
		var p:=a+Vector3(.0,4.87-.618*j,.21)
		frame.tube(p-Vector3.BACK*.15,p,.277,.267,STEEL,24)
		frame.tube(p,p+Vector3.BACK*.041,.204,.203,DARK,24)
		frame.box(p+Vector3(.0,.27,.12),Vector3(.535,.077,.464),STEEL)
		var m:=G.new()
		m.tube(p+Vector3.BACK*.049,p+Vector3.BACK*.062,.189,.189,Color("#ff4231") if j==0 else Color("#81ff8f"),24)
		lamps.append(m.node(self,G.material(true),false))
		var l:=OmniLight3D.new()
		l.position=p+Vector3.BACK*.25
		l.light_color=Color("#ff4a30") if j==0 else Color("#54ff89")
		l.omni_range=2.14
		l.light_energy=3.
		add_child(l)
		sign_lights.append(l)
	frame.box(a+Vector3(.0,3.55,.18),Vector3(.75,.3,.06),DARK)
	G.caption(self,"Ч • 5",a+Vector3(.0,3.55,.22),.176,.0,WHITE)
	frame.node(self)
	lit.node(self,G.material(true),false)
	shift(.0)

func shift(amount:float):
	open=amount>.05
	for k in range(leaves.size()):
		leaves[k].rotation.z=(1. if k==0 else -1.)*amount*1.48
		lamps[k].visible=(k==int(open))
		sign_lights[k].visible=lamps[k].visible

func _portal(g,w):
	var face:=Vector3(.0,.0,-48.)
	var radius:=4.68
	var belt:=Color("#514f49")
	for s in [-1,1]:
		g.box(face+Vector3(s*9.41,2.77,-2.36),Vector3(9.86,5.64,4.72),Color("#77756d"))
		g.box(face+Vector3(s*8.15,5.63,-1.47),Vector3(8.548,.39,3.46),TOP)
		for k in 6:
			g.box(face+Vector3(s*(5.+k*1.64),2.72,.13),Vector3(.476,5.44,.36),belt)
		for j in range(7):
			var x:float=(10.67+j*3.48)*s
			g.ellipsoid(face+Vector3(x,1.17,-10.-sin(j*.8)*4.),Vector3(6.18,7.36+1.31*j,12.+j),Color("#bbcad1"),18,10)
		for j in 11:
			w.box(face+Vector3(3.887*s,3.18,-.34-j*6.75),Vector3(.201,.165,.58),AMBER)
			g.box(face+Vector3(3.99*s,3.365,-.34-j*6.75),Vector3(.38,.178,.81),DARK)
	var p:=face+Vector3.UP*1.86
	g.box(p+Vector3(.0,5.19,-3.44),Vector3(12.54,1.73,6.43),belt)
	g.box(p+Vector3(.0,6.19,-3.44),Vector3(12.83,.48,7.24),TOP)
	g.box(p+Vector3(.0,1.24,-64.54),Vector3(11.,8.44,.76),Color("#0c0e0e"))
	for k in 30:
		var a:=PI*k/30.
		var b:=PI*(k+1)/30.
		var v:=Vector3(cos(a),sin(a),.0)
		var u:=Vector3(cos(b),sin(b),.0)
		var from:=p+radius*v
		var to:=p+radius*u
		g.quad(from,to,to+Vector3.FORWARD*64.,from+Vector3.FORWARD*64.,Color("#1a1d1b"))
		g.quad(from,p+v*5.81,p+u*5.81,to,Color("#8e8879") if k%2 else Color("#777267"))
		g.rod(from,to,.24,STEEL)
		for j in range(1,9):
			var at:=Vector3.FORWARD*(j*6.7)
			g.rod(from+at,to+at,.22,belt)
	g.box(p+Vector3(.0,5.46,.21),Vector3(5.15,.82,.22),STEEL)
	G.caption(self,"СЕВЕРНЫЙ ХОД",p+Vector3(.0,5.46,.344),.369,.0,IVORY)
