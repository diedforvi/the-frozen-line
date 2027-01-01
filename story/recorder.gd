extends Node3D
## Узловой коммутатор. Одна модель для обычного ракурса и макросъёмки.
## Две катушки, прижим, контрольная стрелка, живой шнур и пара гнёзд.
const P=preload("res://story/reels/props.gd")
const G=preload("res://world/geometry.gd")
const Bay=preload("res://story/post_bay.gd")
const W=preload("res://core/wire.gd")
const MOUNT=Vector3(-1.307,2.4,5.84)
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const TRIM=Color("#b28a5c")
const LIGHT=Color("#eed39d")
const ENAMEL=Color("#19443e")
const RED=Color("#a53123")
const NIGHT=Color("#211e21")
const PAPER=Color("#eee1bf")
const WIRE=Vector3(.462,-.341,.158)
const PARK=Vector3(.406,-.136,.174)
const LEFT=Vector3(-.171,-.133,.174)
const RIGHT=Vector3(.171,-.133,.174)
const SELECTORS=[Vector3(-.216,.233,.253),Vector3(.216,.233,.253)]
const DATE="15  ФЕВРАЛЯ"
var wheels:Array[Node3D]=[]
var contacts:Array[StaticBody3D]=[]
var plugs:Array[MeshInstance3D]=[]
var selectors:Array[Node3D]=[]
var chosen:Array[MeshInstance3D]=[]
var last_mark:=-1
var seek_time:=-1.
var fault:MeshInstance3D
var plug:Node3D
var cord:MeshInstance3D
var pointer:Node3D
var glow:OmniLight3D
var last:=Vector3.INF
var status:Label3D

func install(live:=true)->void:
	var casework:=P.new()
	var front:=P.new()
	var brass:=P.new()
	casework.slab(Vector3(0,.01,-.006),Vector3(1.139,.966,.225),.048,Color("#5f3927"),Basis.IDENTITY,.016)
	casework.slab(Vector3(0,.01,.095),Vector3(1.081,.905,.047),.03,Color("#834c2e"),Basis.IDENTITY,.009)
	front.slab(Vector3(0,.01,.117),Vector3(1.036,.861,.035),.021,ENAMEL,Basis.IDENTITY,.009)
	brass.face_frame(Vector3(0,.01,.135),.984,.809,.004,.004,TRIM)
	for row in [-1,1]:
		for side in [-1,1]:
			var bolt:=Vector3(.472*side,.386*row+.01,.139)
			brass.disc(bolt,.013,.009,TRIM,12)
			front.box(bolt+Z*.005,Vector3(.016,.003,.001),NIGHT,Basis(Z,.68*side*row))
	for k in 2:
		var s:=2*k-1
		var q:=Vector3(.216*s,.233,.149)
		front.disc(q,.155,.029,NIGHT,48)
		var rotor:=P.pivot(self,q+Z*.037)
		var spool:=P.new()
		spool.disc(Vector3.ZERO,.121 if k==0 else .071,.029,Color("#643326"),60)
		for j in 17:
			spool.loop(Z*.015,(.119 if k==0 else .071)-.0022*j,.00081,Color("#884934"),Basis.IDENTITY,44,4)
		spool.loop(Z*.02,.137,.011,TRIM,Basis.IDENTITY,46,8)
		for spoke in 3:
			var dir:=R.rotated(Z,TAU*spoke/3.)
			spool.rod(Z*.021+dir*.028,Z*.021+dir*.135,.031,TRIM,.008)
			spool.disc(Z*.027+dir*.088,.008,.003,NIGHT)
		spool.disc(Z*.023,.039,.013,TRIM,36)
		spool.join(rotor,P.STEEL)
		wheels.append(rotor)
		_key(front,brass,k,live)
		var pt:=LEFT if k==0 else RIGHT
		_socket(front,brass,pt)
		var stamp:=pt+Vector3(0,-.139,-.032)
		brass.disc(stamp,.102,.018,P.BRASS,36)
		Bay.imprint(self,stamp+Z*.01,.183,k==1)
		P.type(self,"ИНЕЙ",pt+Vector3(.008,.094,-.033),.159,.032,PAPER,Basis.IDENTITY,2,true)
		var diode:=P.new()
		diode.round_part(pt+Vector3(-.118,.093,-.025),Vector3.ONE*.014,Color("#ffb735"),14,9)
		plugs.append(diode.join(self,P.LIT,false))
		if k==0:
			var lamp:=P.new()
			lamp.round_part(Vector3(.0,-.073,.151),Vector3.ONE*.014,Color("#ff3524"),14,9)
			fault=lamp.join(self,P.LIT,false)
			fault.visible=false
		if live:
			var area:=G.collider(self,pt+Vector3(.0,-.053,.008),Vector3(.324,.351,.158),"patch_jack",k)
			area.collision_layer=8
			area.collision_mask=0
			contacts.append(area)
		var pin:=Vector3(s*.105,.066,.186)
		brass.disc(pin,.026,.057,P.BRASS)
		front.disc(pin+Z*.027,.013,.015,NIGHT)
		front.rod(q+Vector3(.0,-.117 if k==0 else -.07,.0)+Z*.036,pin-U*.024,.006,NIGHT)
	front.rod(Vector3(-.105,.042,.185),Vector3(.105,.042,.185),.007,NIGHT)
	front.slab(Vector3(0,.05,.19),Vector3(.133,.064,.08),.009,P.IRON)
	brass.face_frame(Vector3(0,.05,.232),.111,.047,.004,.003,TRIM)
	P.type(self,"ПУСК",Vector3(0,.051,.234),.088,.024,PAPER,Basis.IDENTITY,2,true)
	_socket(front,brass,PARK)
	P.type(self,"РЕЗЕРВ",PARK+Vector3(0,.073,-.032),.112,.021,PAPER,Basis.IDENTITY,0,true)
	brass.disc(WIRE,.026,.036,TRIM)
	for n in 10:front.box(Vector3(-.407,-.049-.023*n,.137),Vector3(.096,.012,.007),NIGHT)
	front.slab(Vector3(0,.264,.14),Vector3(.148,.122,.015),.012,PAPER)
	for j in 12:
		var dir:=U.rotated(Z,(j-5.5)*.136)
		var p:=Vector3(0,.218,.153)
		front.rod(p+.065*dir,p+.079*dir,.003,NIGHT if j<9 else RED)
	pointer=P.pivot(self,Vector3(0,.219,.156))
	var gauge:=P.new()
	gauge.rod(Vector3.ZERO,U*.073,.004,RED)
	gauge.disc(Vector3.ZERO,.01,.008,NIGHT)
	gauge.join(pointer,P.PAINT)
	# Шильдик на двух стойках на уровне обода. На косом ракурсе
	# катушка не должна перекрывать первую цифру на бумажной вставке.
	for s in [-1,1]:brass.disc(Vector3(.043*s,.155,.171),.014,.077,P.BRASS,12)
	front.slab(Vector3(0,.155,.211),Vector3(.15,.049,.01),.005,PAPER)
	brass.face_frame(Vector3(0,.155,.216),.145,.044,.002,.003,TRIM)
	P.type(self,DATE,Vector3(.0,.155,.218),.118,.017,NIGHT,Basis.IDENTITY,1,true)
	status=P.type(self,"СВЯЗЬ",Vector3(.0,-.125,.141),.129,.02,PAPER,Basis.IDENTITY,2,true)
	P.type(self,"УЗЛОВАЯ   ПОЧТА     •     100",Vector3(.0,.574,.061),.941,.053,LIGHT,Basis.IDENTITY,2,true)
	casework.slab(Vector3(0,.544,.015),Vector3(1.102,.18,.082),.014,NIGHT)
	brass.face_frame(Vector3(.0,.57,.057),1.072,.106,.005,.004,TRIM)
	# Памятка над катушками видна поверх инструмента и субтитров.
	front.slab(Vector3(0.,.44,.144),Vector3(.914,.075,.016),.009,PAPER)
	brass.face_frame(Vector3(0.,.44,.153),.906,.068,.004,.003,TRIM)
	P.type(self,W.TAPE_NOTE.to_upper(),Vector3(.0,.44,.155),.858,.032,NIGHT,Basis.IDENTITY,1,true)
	casework.join(self,P.UPRIGHT)
	front.join(self,P.PAINT)
	brass.join(self,P.STEEL)
	plug=P.pivot(self)
	var pin:=P.new()
	pin.tube(-Z*.053,Z*.032,.009,.009,P.BRASS,16)
	pin.tube(-Z*.012,Z*.014,.021,.022,TRIM,16)
	pin.tube(Z*.013,Z*.158,.018,.018,RED,24)
	for m in 17:pin.loop(Z*(.034+.006*m),.018,.0015,Color("#802e1e"),Basis.IDENTITY,18,4)
	pin.disc(Z*.024,.023,.009,P.BRASS)
	pin.disc(Z*.153,.023,.009,P.BRASS)
	pin.tube(Z*.158,Z*.185,.018,.009,NIGHT,16)
	pin.join(plug,P.PAINT)
	cord=MeshInstance3D.new()
	add_child(cord)
	glow=P.omni(self,Vector3(-.12,.182,.542),P.HONEY,.38,1.35)
	pose(PARK,0.,0.,false,false,0)

func _key(front,brass,k:int,live:bool)->void:
	var at:Vector3=SELECTORS[k]
	var mark:int=W.TAPE_KEYS[k+2]
	# Неподвижная ось с подпружиненной кнопкой. Катушка вращается
	# на втулке вокруг оси, поэтому риски читаются и при перемотке.
	front.disc(at-Z*.021,.069,.025,NIGHT,40)
	brass.loop(at-Z*.008,.063,.005,TRIM,Basis.IDENTITY,40)
	var button:=P.pivot(self,at)
	var key:=P.new()
	key.disc(Vector3.ZERO,.053,.037,PAPER,40)
	key.loop(Z*.017,.046,.0019,TRIM,Basis.IDENTITY,36)
	for j in mark:
		var offset:=float(j)*.026-float(mark-1)*.013
		key.slab(Vector3(offset,0.,.019),Vector3(.012,.061,.003),.003,NIGHT,Basis(Z,-.19))
	key.join(button,P.PAINT)
	selectors.append(button)
	var led:=P.new()
	led.loop(at-Z*.004,.062,.004,Color("#ffbf4a"),Basis.IDENTITY,40)
	chosen.append(led.join(self,P.LIT,false))
	if live:
		# Вся катушка с клавишей — одна цель. Не залезаем на
		# табличку с датой, штекер и пару отдельных контактов внизу.
		var area:=G.collider(self,at-Z*.039,Vector3(.287,.317,.131),"patch_jack",k+2)
		area.collision_layer=8
		area.collision_mask=0

func point(i:int)->Vector3:
	if i in W.TAPE_KEYS:return to_global(SELECTORS[i-2]+Z*.019)
	return to_global(RIGHT if i==1 else LEFT)

func at_rest(on:bool,mark:int,missed:bool,completed:bool,now:float)->void:
	if completed:mark=W.CALL_MARK
	if mark!=last_mark:
		# При выгрузке вагона или чтении партии старый выбор показываем
		# сразу на стопоре, без самопроизвольного нового поиска.
		if last_mark>=0 and on:seek_time=now
		last_mark=mark
	var sweep:=smoothstep(.0,.69,now-seek_time)
	pose(RIGHT if completed else PARK,.0,sin(sweep*PI)*.41,on,missed,mark)
	if sweep<1.:
		for i in 2:
			wheels[i].rotation.z+=sweep*TAU*(1.+i)*(-1. if mark==W.CALL_MARK else 1.)

func pose(pos:Vector3,t:float,strength:float,on:bool,missed:=false,mark:=W.CALL_MARK)->void:
	plug.position=pos
	if last.distance_squared_to(pos)>.00000003:
		var start:=pos+Z*.184
		var bend:=P.new()
		var points:=[]
		for j in 33:
			var u:=float(j)/32.
			var first:=start+Vector3(.06,-.53,.129)
			var second:=WIRE+Vector3(.1,-.28,.136)
			points.append(start.bezier_interpolate(first,second,WIRE,u))
		bend.cord(points,.008,Color("#992f21"),9)
		cord.mesh=bend.finish(P.pigment(P.PAINT))
		last=pos
	fault.visible=on and missed
	for i in 2:
		wheels[i].rotation.z=t*(2.14 if i==0 else 3.34)+i*1.127
		plugs[i].visible=on and not missed and (pos!=RIGHT or i==1)
		var pressed:bool=W.TAPE_KEYS[i+2]==mark
		chosen[i].visible=pressed and on and not missed
		selectors[i].position.z=SELECTORS[i].z-(.017 if pressed else .0)
	pointer.rotation.z=.658-1.28*strength
	glow.light_energy=(.37 if on else .114)+strength*.06
	var sign_text:="ЗАПИСЬ" if pos==RIGHT else ("ЕСТЬ ТОК" if on else "ОБРЫВ")
	if missed and on:sign_text="ОТБОЙ"
	if status.text!=sign_text:status.text=sign_text

func _socket(front,brass,q:Vector3)->void:
	front.disc(q-Z*.02,.05,.034,NIGHT,36)
	brass.disc(q-Z*.005,.041,.016,TRIM,8)
	brass.loop(q+Z*.0035,.031,.004,LIGHT,Basis.IDENTITY,31)
	front.disc(q+Z*.004,.023,.005,NIGHT,24)
	brass.loop(q+Z*.0066,.015,.002,TRIM,Basis.IDENTITY,22)
