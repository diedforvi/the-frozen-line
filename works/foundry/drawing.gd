extends "res://works/form.gd"
## Общий чертёж. Нулевая высота на снегу. Все сменные узлы крепятся к
## настилу на отметке .265, даже если на разных уровнях меняется рама.
const DECK := .265
const FIR := Color("#a06640")
const OAK := Color("#c3834d")
const CUT := Color("#e8bf84")
const ASH := Color("#523329")
const SKY := Color("#87dad4")
const TEAL := Color("#13757a")
const GREEN := Color("#07525b")
const RED := Color("#be3727")
const CLAY := Color("#97351e")
const SAFETY := Color("#f65b24")
const GOLD := Color("#fcb63d")
const PEARL := Color("#ffedc8")
const IRON := Color("#394249")
const NAVY := Color("#1e333b")
const TIN := Color("#a4b2b1")
const ZENITH := Color("#677982")
const SOOT := Color("#292427")
const BRONZE := Color("#bd602e")
const HONEY := Color("#ffaa56")
const PITCH := Color("#211b1b")
const RUBBER := Color("#253635")
const COP := Color("#d07740")
const COAL := Vector3(-.54,.0,-.17)
const FEED := Vector3(.567,.0,-.055)
const DUCT := Vector3(-.974,.0,.439)
const WARM := Color("#ffbf48")
const FOAM := Color("#f1f8ff")
const WOOD := 70
const CHOP := 73
const BRICK := 74
const CHAR := 75
const LIVE := 76
const ZINC_PLATE := 77
const GLOW := 78
const FLUID := 79
const GAUGE := 80
const DIAL := 81
const AIR := 82
const BLADE := 83
const SHAFT := 84
const BEAM := 85
const FILTER := 86
const GLASS := 87
const ARROW := 88
const PUMP := 89
const TUBE := 91
const FLOE := 92
const ROTOR := 93
const VANES := 94
const GEAR := 95
const INTAKE := 96
const INDICATOR := 97

func timber(p:Vector3,size:Vector3,hue:=FIR,b:=Basis.IDENTITY,edge:=.009):
	paint(hue,.78,.0,WOOD+size.max_axis_index())
	box(p,size,edge,b,1)

func beam(a:Vector3,b:Vector3,size:Vector2,hue:Color,r:=.005):
	var axis := b-a
	var frame := basis(axis)
	paint(hue,.53,.42,4)
	box((a+b)*.5,Vector3(size.x,axis.length(),size.y),r,frame,1)

func rivet(p:Vector3,dir:=Vector3.FORWARD,r:=.014,hue:=IRON) -> void:
	paint(hue,.43,.66)
	rod(p-dir*.005,p+dir*r*.44,r,r*.79,.0,7)

func ring(p:Vector3,axis:Vector3,r:float,gauge:float,hue:Color,n:=26):
	paint(hue,.38,.62,4)
	torus(p,axis,r,gauge,n,6)

func rope(points:Array,r:float,hue:=COP,n:=9,metal:=.66,smooth:=3):
	paint(hue,.39,metal,4)
	path(points,r,n,Vector3.RIGHT,1.,smooth)

func strap(p:Vector3,r:float,y:float,h:float,col:Color,metal:=.54):
	var start := p+Vector3.UP*(y-h*.5)
	pipe(start,start+Vector3.UP*h,r,col,minf(.007,h*.22),metal,28)

func bolt_row(x:float,y:float,z:float,width:float,count:int,dir:=Vector3.FORWARD):
	for j in count:
		rivet(Vector3(x+width*(j/float(count-1)-.5),y,z),dir,.011)

func plate_light(p:Vector3,r:float,face:=FRONT):
	for j in 3:
		var point := p+face.x*(j-1)*r*3.1
		lamp(point,face,r,CYAN,50+j,.4)

func ice_strip(center:Vector3,span:float):
	# Груз виден и с дорожки, когда игрок ниже высокой горловины.
	block(center,Vector3(span+.017,.041,.012),NAVY,.005)
	for slot in 8:
		var ph:float=(slot+.5)/8.
		var p:=center+Vector3((.5-ph)*span,.0,-.008)
		paint(CYAN,.31,.16,INDICATOR,ph)
		box(p,Vector3(span*.094,.021,.007),.002,Basis.IDENTITY,1)

func snow_on(p:Vector3,w:float,d:float,seed_id:int,axis:=Basis.IDENTITY):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	paint(FOAM,.89)
	var n := maxi(2,floori(w/.19))
	for i in n:
		var pos := p+axis.x*((i+.5)/n-.5)*w+axis.z*rng.randf_range(-.09,.09)*d
		var hi := minf(.059,d*.42)
		bulb(pos,Vector3(.687*w/n,hi*rng.randf_range(.33,.86),d*rng.randf_range(.389,.58)),axis,9,5,.81)

func elbow(p:Vector3,d:Vector3,r:=.037,hue:=BRASS):
	pipe(p-d*r*.64,p+d*r*.64,r*1.35,hue,.003,.6,8)
	pipe(p-d*r*.16,p+d*r*.16,r*1.40,IRON,.001,.63,10)

func lamp_glass(center:Vector3,scale:=1.):
	var b := _v.size()
	var p := center
	# Низ лампы несёт фитиль, согнутые дужки держат колпак.
	paint(RED,.41,.42,4)
	loft(p,[[-.124,.074,.074],[-.116,.091,.091],[-.085,.087,.087],[-.066,.054,.054]],14)
	strap(p,.06,-.068,.022,BRASS)
	paint(Color("#ffad43"),.22,.13,GLOW,1.8)
	loft(p,[[-.061,.045,.045],[-.042,.059,.059],[.009,.063,.063],[.090,.046,.046]],16)
	paint(GRAPHITE,.48,.65,4)
	loft(p,[[.068,.066,.066],[.075,.083,.083],[.088,.083,.083],[.109,.052,.052],[.133,.048,.048]],14)
	strap(p,.052,.137,.012,COP)
	for s in [-1.,1.]:
		rope([p+Vector3(.065*s,-.089,.0),p+Vector3(.094*s,-.042,.0),p+Vector3(.083*s,.071,.0),p+Vector3(.046*s,.103,.0)],.008,IRON,6)
		rope([p+Vector3(-.064*s,-.064,.0),p+Vector3(-.05*s,-.017,-.052),
			p+Vector3(.017*s,.03,-.063),p+Vector3(.041*s,.077,-.033)],.004,BRASS,6)
	ring(p+Vector3.UP*.172,Vector3.FORWARD,.034,.006,IRON,12)
	if scale!=1.:
		for i in range(b,_v.size()): _v[i]=p+(_v[i]-p)*scale

func water_scale(point:Vector3,face:Basis,length:float,width:=.041):
	block(point-face.z*.004,Vector3(width*1.8,length+.04,.031),IRON,.011,face,.66)
	var a := point-face.y*(length*.5)
	var b := point+face.y*(length*.5)
	paint(CYAN,.21,.21,TUBE,.0)
	var first := _v.size()
	rod(a+face.z*.019,b+face.z*.019,width*.55,-1,.0,11)
	for i in range(first,_v.size()):
		_d[i].y = clampf((_v[i].y-a.y)/length,.0,1.)
	for p in [a,b]:
		pipe(p+face.z*.024-face.y*.011,p+face.z*.024+face.y*.011,.86*width,BRASS,.002,.57,9)
	for i in 4:
		var p := a.lerp(b,(i+1.)/5.)+face.z*.04
		pipe(p+face.x*width*.1,p+face.x*width*.91,.0036,CREAM,.0,.22,6)

func rotor(point:Vector3,face:Basis,r:float,hue:Color,tag:int,n:=6):
	# Лопатки крепятся к единой ступице. Неподвижная корзина отделяет
	# их от корпуса и позволяет видеть вращение в трёхчетвертном ракурсе.
	pipe(point-face.z*r*.32,point-face.z*r*.09,r*1.135,GASKET,.005,.42,20)
	ring(point,face.z,r*1.062,r*.087,IRON,23)
	var start:=_v.size()
	for i in n:
		var b:=face*Basis(Vector3.BACK,i*TAU/n)
		var c:=point+b.x*r*.535
		paint(hue if i!=0 else PEARL,.41,.42,4)
		box(c,Vector3(.82,.326,.081)*r,r*.034,b*Basis(Vector3.RIGHT,.519)*Basis(Vector3.BACK,.173),1)
	pipe(point,point+face.z*r*.171,r*.241,TIN,.004,.71,10)
	rivet(point+face.z*r*.169,face.z,r*.113,IRON)
	mark(start,tag)
	for i in 3:
		var b:=face*Basis(Vector3.BACK,i*PI/3.)
		pipe(point-b.x*r*1.051+face.z*r*.204,point+b.x*r*1.051+face.z*r*.204,r*.028,ZENITH,.0,.63,6)
	for r1 in [.56,1.05]:
		ring(point+face.z*r*.208,face.z,r*r1,r*.0295,ALLOY,19)
