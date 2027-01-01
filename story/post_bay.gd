extends Node3D
## Рабочая часть каждой муфты совпадает с малым объёмом проверки льда.
## Подвижная рукоять меняет адрес существующего лотка. За чтение денег нет.
const W=preload("res://core/wire.gd")
const G=preload("res://world/geometry.gd")
const P=preload("res://story/reels/props.gd")
const Seal=preload("res://story/switchboard/dispatch.gd")
const RED=Color("#b54029")
const MOSS=Color("#22453c")
const SOOT=Color("#292526")
const GOLD=Color("#e4ac63")
const CARD=Color("#fae6bd")
const Z=Vector3.BACK
const R=Vector3.RIGHT
const U=Vector3.UP
var body:StaticBody3D
var knob:Node3D
var shutter:Node3D
var ready_lamp:MeshInstance3D
var arrow:Label3D
var run
var index:int
var last:=-1.
var destination:=-1
var was_live:=false
var contact:=Vector3.ZERO
var last_progress:=-1.

static var seals:={}
static func imprint(parent:Node3D,at:Vector3,w:float,mirror:bool,rot:=Basis.IDENTITY):
	if not seals.has(mirror):
		var code:='<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="-192 -192 384 384"><circle fill="#fae6bd" r="189"/>'+Seal._stamp(mirror)+'</svg>'
		var im:=Image.new()
		if im.load_svg_from_string(code)!=OK:return
		im.generate_mipmaps()
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(im)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.roughness=.69
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		seals[mirror]=mat
	P.patch(parent,at,w,w,seals[mirror],rot)

func install(session,i:int)->void:
	run=session
	index=i
	position=W.center(i)+Z*20.*i
	basis=P.SIDE
	var outer:=P.new()
	var brass:=P.new()
	var is_switch:=i in [W.FUSE,W.PINE]
	var is_box:=i in [W.DINER,W.OFFICE]
	var shell:=MOSS if i in [W.GARDEN,W.PINE,W.OFFICE] else RED
	outer.slab(Vector3(0,0,-.061),Vector3(.696,.561,.182),.04,SOOT,Basis.IDENTITY,.018)
	outer.slab(Vector3(0,0,.014),Vector3(.678,.543,.074),.036,shell,Basis.IDENTITY,.013)
	outer.slab(Vector3(0,.274,.021),Vector3(.746,.041,.312),.015,shell,Basis.IDENTITY,.009)
	outer.slab(Vector3(0,.298,.012),Vector3(.683,.026,.26),.013,Color("#cfd8dc"))
	brass.face_frame(Vector3(0,0,.054),.619,.491,.007,.006,GOLD)
	for x in [-1,1]:
		for y in [-1,1]:
			var bolt:=Vector3(x*.284,y*.216,.054)
			brass.disc(bolt,.014,.013,P.BRASS,8)
			outer.box(bolt+Z*.007,Vector3(.016,.004,.002),SOOT,Basis(Z,.63*x))
	var tag:="ПЕРЕВОД" if is_switch else ("ПРИЁМ" if is_box else ("ПОЧТА" if i==W.LETTER else "ОБОГРЕВ"))
	P.type(self,tag+"    /    %03d"%(i+1),Vector3(0,.196,.059),.439,.042,CARD,Basis.IDENTITY,2,true)
	for j in 2:
		var s:=2*j-1
		var point:=Vector3(.192*s if is_switch else -.2+s*.052,0.,-.088)
		var dy:=3.46-position.y
		var tint:=RED if j else SOOT
		outer.cord([point+.24*U,point+U*(dy-.44),point+Vector3(-.13,.0,.0)+U*(dy-.11),point+Vector3(-.24,.0,.0)+U*(dy-.038),point+Vector3(-.47,.0,.0)+U*dy],.022,tint,10)
		brass.drum(point+U*.324,.039,.092,P.BRASS)
		for n in 3:outer.drum(point+U*(dy-.55+.044*n),.049,.032,P.CREAM)
	if i==W.LETTER:
		outer.slab(Vector3(0,-.012,.063),Vector3(.496,.268,.024),.014,SOOT)
		var skew:=Basis(Z,-.064)
		outer.slab(Vector3(0,-.018,.081),Vector3(.441,.227,.006),.008,CARD,skew)
		for k in 6:
			outer.box(Vector3(-.041,.038-k*.02,.085),Vector3(.11 if k==5 else .178,.004,.001),Color("#705132"),skew)
		P.type(self,"Вере лично",Vector3(-.06,.061,.088),.204,.029,SOOT,skew,1,true)
		imprint(self,Vector3(.125,-.021,.088),.142,false,skew)
		imprint(self,Vector3(-.129,-.05,.089),.132,true,skew)
		brass.rod(Vector3(-.225,.112,.103),Vector3(.225,.112,.103),.012,GOLD)
	elif i==W.GARDEN:
		brass.disc(Vector3(0,-.016,.054),.151,.018,P.BRASS)
		outer.disc(Vector3(0,-.016,.065),.134,.014,CARD)
		for n in 15:
			var dir:=U.rotated(Z,(n-7)*.28)
			var p:=Vector3(0,-.016,.082)
			outer.rod(p+.103*dir,p+.127*dir,.009,SOOT if n>3 else RED)
		knob=P.pivot(self,Vector3(0,-.016,.086))
		var needle:=P.new()
		needle.rod(U*-.045,U*.117,.012,RED)
		needle.disc(Z*.01,.024,.014,SOOT)
		needle.join(knob,P.PAINT)
		P.type(self,"°C",Vector3(0,-.09,.075),.056,.027,SOOT,Basis.IDENTITY,0,true)
	elif is_switch:
		knob=P.pivot(self,Vector3(0,-.07,.145))
		brass.disc(Vector3(0,-.07,.084),.078,.075,P.BRASS)
		var lever:=P.new()
		lever.rod(Vector3.ZERO,U*.154,.039,P.BRASS)
		lever.slab(Vector3(0,.15,.027),Vector3(.078,.106,.091),.023,CARD,Basis.IDENTITY,.015)
		lever.disc(Z*.013,.043,.039,SOOT)
		lever.disc(Z*.051,.019,.036,GOLD,8)
		lever.join(knob,P.STEEL)
		# Красная жила видна на лицевой панели даже через узкую
		# лунку. Фарфоровые вводы уходят прямо к двум разным пломбам.
		for k in 2:
			var side:=float(2*k-1)
			var p:=Vector3(side*.192,-.02,.079)
			var tint:=Color("#fa4824") if k==1 else SOOT
			var terminal:=Vector3(side*.192,.096,.116)
			outer.cord([Vector3(side*.192,.344,-.088),
				Vector3(side*.192,.32,.151),Vector3(side*.192,.242,.158),terminal],.016,tint,10)
			brass.drum(terminal,.026,.043,P.BRASS)
			outer.disc(p,.105,.034,SOOT)
			outer.disc(p+Z*.019,.099,.009,tint)
			imprint(self,p+Z*.025,.168,k==1)
	else:
		outer.slab(Vector3(0,-.004,.068),Vector3(.514,.211,.041),.028,SOOT)
		shutter=P.pivot(self,Vector3(0,.086,.102))
		var mouth:=P.new()
		mouth.slab(Vector3(0,-.087,.0),Vector3(.482,.177,.019),.011,P.IRON)
		mouth.rod(Vector3(-.2,-.164,.019),Vector3(.2,-.164,.019),.019,P.BRASS)
		mouth.join(shutter,P.STEEL)
		P.type(shutter,"ЛЁД",Vector3(0,-.083,.014),.152,.061,CARD,Basis.IDENTITY,2,true)
	brass.join(self,P.STEEL)
	outer.join(self,P.PAINT)
	arrow=G.caption(self,"",Vector3(.015,-.189,.068),.042,0.,CARD)
	var lit:=P.new()
	lit.disc(Vector3(-.232,-.187,.076),.021,.022,Color("#adffd3"))
	ready_lamp=lit.node(self,G.material(true),false)
	body=G.collider(self,Vector3(.0,.003,.097),Vector3(.612,.439,.158),"wire_bay",i)
	body.collision_mask=0
	body.collision_layer=0
	tick()

func mark(ice)->Vector3:
	if run.d.chapter.trace.has(index):return Vector3.ZERO
	if not is_equal_approx(last_progress,ice.progress()) and not ice.is_rebuilding():
		last_progress=ice.progress()
		contact=W.obstacle(index,ice)
	return contact if contact!=Vector3.ZERO else global_position

func tick()->void:
	var v:Dictionary=run.d.chapter
	var free:bool=v.trace.has(index)
	var up:bool=W.assigned(v,index)
	var moved:bool=v.fork if index==W.FUSE else v.bypass
	var t:float=run.d.elapsed
	var speed:=99. if last<0. else maxf(.0,t-last)*5.5
	last=t
	body.collision_layer=8 if free else 0
	ready_lamp.visible=free and (up or (W.heat(v) if index==W.GARDEN else index in W.POINTS and v.panel))
	if knob:
		var to:=(-.73 if moved else .73) if index!=W.GARDEN else (-.94 if free else 1.15)
		knob.rotation.z=move_toward(knob.rotation.z,to,speed)
	if shutter:
		var hit:bool=t-run.d.cars.get(index,{}).get("post_time",-5.)<1.
		shutter.rotation.x=move_toward(shutter.rotation.x,1.3 if up and hit else (.61 if up else .0),speed)
	var dest:=index
	if index in [W.FUSE,W.PINE] and moved:dest=W.other(index)
	var live:=W.heat(v) if index==W.GARDEN else up
	if destination!=dest or was_live!=live:
		destination=dest
		was_live=live
		if index in [W.FUSE,W.PINE]:arrow.text="РУКАВ   →   %03d"%(dest+1)
		elif index==W.LETTER:arrow.text="ПИСЬМО"
		elif index==W.GARDEN:arrow.text="ЛИНИЯ   100" if live else "НЕТ СИГНАЛА"
		else:arrow.text="ПРИЁМ ОТКРЫТ" if up else "РЕЗЕРВ"
