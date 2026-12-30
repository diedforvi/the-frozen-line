extends "res://landmarks/iney_stock.gd"
## Водонапорная башня. Гранёный кирпичный ствол, вынесенный бак с
## деревянной обшивкой, водомер и утеплённый поворотный гусак.

const BRICK=preload("res://landmarks/iney_brick.gdshader")
const RADIUS:=1.785
const TURN:=PI*.25
const WALL_LEN:=2.*.41421356
const OFFSET:=2.171
const COPPER:=Color("387466")
const SLATE:=Color("475455")
const CHERRY:=Color("913e2e")
var center:Vector3
var face_at:Vector3
var pointer:MeshInstance3D
var windows:MeshInstance3D
var phase:=0.

func install(parent:Node3D,state:Dictionary) -> void:
	face_at=Course.NODES.tower
	center=Vector3(face_at.x+OFFSET,0.,face_at.z)
	var code:="tower_%d"%state.seal
	var pieces:=recall(parent,code)
	if not pieces.is_empty():
		pointer=pieces[0]
		windows=pieces[1]
	else:
		start(parent,"Водонапорная башня")
		seat(center,3.116,3.11,.437)
		seat(center+Vector3(-1.892,0.,-.894),.628,.556,.35)
		shadows()
		_tower()
		_cap()
		_tap()
		_panel(state.seal)
		_spares()
		finish()
		remember(code,[pointer,windows])
	tick(0.,state,0.)

func tick(dt:float,state:Dictionary,dark:float) -> void:
	phase=fmod(phase+dt,TAU*10.)
	pointer.rotation.x=-.418 if not state.grid else .397+.028*sin(2.3*phase)
	windows.visible=state.grid
	for pair in lamps:
		pair[0].light_energy=pair[1]*(.128+.806*dark)

func _ring(data,y:float,h:float,apothem:float,w:float,tone:Color) -> void:
	for i in 8:
		var rot:=Basis(PIN,i*TURN)
		data.box(center+rot*Vector3(-apothem+w*.5,y,0.),
			Vector3(w,h,apothem*WALL_LEN+.008),tone,rot)

func _tower() -> void:
	var brick=G.new()
	var lit=G.new()
	g.drum(center+PIN*.408,1.707,.932,STONE,16)
	solid(center+PIN*2.351,Vector3(3.498,4.729,1.422))
	solid(center+PIN*2.351,Vector3(1.422,4.729,3.498))
	for i in 8:
		var rot:=Basis(PIN,i*TURN)
		var heading:=rot*FRONT
		var along:=rot*SIDE
		var panel:=center+heading*RADIUS
		brick.box(panel+PIN*2.451-heading*.061,Vector3(.126,4.558,RADIUS*WALL_LEN),Color.WHITE,rot)
		solid(panel+PIN*2.361-heading*.132,Vector3(.259,4.723,RADIUS*WALL_LEN),rot)
		var edge:=panel+along*.739
		g.box(edge+PIN*2.492,Vector3(.192,4.469,.16),Color("8f7160"),Basis(PIN,i*TURN+TURN*.5))
		for y in [.531,1.217,1.902,2.617,3.337,4.076]:
			g.box(edge+PIN*y,Vector3(.225,.151,.277),Color("af8e6e"),Basis(PIN,i*TURN+TURN*.5))
		for s:int in [-1,1]:
			var foot:=panel+along*s*.531
			wood.rod(foot+PIN*3.509,foot+PIN*4.706+heading*.455,.138,BEAM,.159)
			wood.box(foot+PIN*4.583+heading*.233,Vector3(.632,.151,.17),BEAM,rot)
		var upper:=panel+PIN*5.887+heading*.413
		wood.box(upper,Vector3(.107,2.376,1.825),CHEST,rot)
		for j in 11:
			var spot:=upper+heading*.063+along*(j-5)*.165
			wood.box(spot,Vector3(.039,2.319,.158),CHERRY.lightened(rng.randf_range(-.081,.051)),rot)
		wood.box(upper+along*.884+heading*.087,Vector3(.173,2.391,.164),FOREST,rot)
		# В верхнем поясе чередуются смотровые окна и щели вентиляции.
		var eye:=upper+heading*.132+PIN*.236
		wood.box(eye,Vector3(.118,1.076,.814),FOREST,rot)
		g.box(eye+heading*.071,Vector3(.048,.974,.71),IRON,rot)
		if i%2==0:
			wood.box(eye+heading*.096,Vector3(.045,.903,.625),SLATE,rot)
			lit.box(eye+heading*.122,Vector3(.008,.864,.588),Color("ffcc83"),rot)
			wood.box(eye+heading*.146,Vector3(.054,.921,.044),FOREST,rot)
			wood.box(eye+heading*.144+PIN*.144,Vector3(.053,.056,.654),FOREST,rot)
		else:
			for j in 7:
				var pos:=eye+heading*.128+PIN*(j-3)*.116
				wood.box(pos,Vector3(.075,.08,.644),BEAM,rot*Basis(SIDE,.343))
		wood.box(eye+heading*.095-PIN*.551,Vector3(.315,.12,.976),TRIM,rot)
		g.box(eye+heading*.176-PIN*.464,Vector3(.157,.071,.952),SNOW,rot)
		for s:int in [-1,1]:
			wood.box(eye+heading*.113+along*s*.391,Vector3(.064,1.162,.097),TRIM,rot)
		wood.box(eye+heading*.099+PIN*.573,Vector3(.17,.142,.903),TRIM,rot)
		# Толстые стяжки и деревянные подпятники.
		for y in [4.996,6.918]:
			var head:Vector3=upper+along*.616+heading*.199+PIN*(y-5.887)
			g.box(head,Vector3(.089,.146,.114),BRASS,rot)
	_ring(g,.177,.428,1.904,.28,STONE)
	_ring(g,.422,.114,1.924,.181,GREY)
	_ring(g,.498,.063,1.934,.138,SNOW)
	_ring(g,3.387,.11,1.866,.137,Color("d1b28e"))
	_ring(g,4.251,.225,1.932,.259,Color("bf916c"))
	_ring(wood,4.644,.214,2.364,.534,FOREST)
	_ring(wood,4.767,.087,2.39,.153,TRIM)
	_ring(g,4.996,.125,2.385,.097,IRON)
	_ring(g,6.918,.121,2.385,.097,IRON)
	_ring(wood,7.084,.225,2.432,.263,FOREST)
	_ring(wood,7.202,.081,2.516,.114,TRIM)
	var brickmat:=ShaderMaterial.new()
	brickmat.shader=BRICK
	var outer:MeshInstance3D=brick.node(shell,brickmat)
	outer.visibility_range_end=108.
	windows=lit.node(shell,G.material(true),false)
	windows.visibility_range_end=108.
	var sign_at:=center+Vector3(-1.884,3.019,-.084)
	plate(sign_at,1.063,.397,COPPER,TRIM)
	caption("ВОДА",sign_at+Vector3(-.011,.019,0.),.254,-PI*.5,TRIM,31.)

func _cap() -> void:
	# Фальцевая кровля, отдельные снеговые языки у свеса и вытяжной фонарь.
	var path:=[Vector2(2.843,7.161),Vector2(2.857,7.278),Vector2(2.621,7.412),
		Vector2(1.951,8.017),Vector2(.733,8.631),Vector2(.58,8.641)]
	var tones:=[IRON,COPPER,SNOW,SNOW,SLATE]
	for i in 8:
		var a:=FRONT.rotated(PIN,TURN*(i-.5))
		var b:=FRONT.rotated(PIN,TURN*(i+.5))
		for j in path.size()-1:
			var r0:Vector2=path[j]
			var r1:Vector2=path[j+1]
			var e:=center+PIN*r0.y
			var h:=center+PIN*r1.y
			g.quad(e+a*r0.x,e+b*r0.x,h+b*r1.x,h+a*r1.x,tones[j])
			if j in [2,3]:
				g.tube(e+a*r0.x,h+a*r1.x,.041,.039,WAKE,7)
		for k in 6:
			var p:=center+PIN*7.346+a.lerp(b,k/6.)*2.723
			g.ellipsoid(p,Vector3(.227,.13,.224),SNOW,6,3)
			if k in [1,2,5]:
				g.tube(p-PIN*.06,p-PIN*rng.randf_range(.271,.653),.038,0.,WAKE,7)
	g.drum(center+PIN*7.179,2.661,.112,BEAM,8)
	wood.drum(center+PIN*8.867,.607,.562,FOREST,8)
	for i in 8:
		var rot:=Basis(PIN,TURN*(i+.5))
		var q:=center+rot*Vector3(-.566,8.876,0.)
		wood.box(q,Vector3(.066,.426,.349),IRON,rot)
		for j in 4:
			wood.box(q+rot*Vector3(-.053,-.122+j*.083,0.),Vector3(.061,.049,.309),CHEST,rot)
	g.drum(center+PIN*9.161,.772,.095,BRASS,8)
	g.drum(center+PIN*9.528,.777,.654,COPPER,8,.112)
	g.drum(center+PIN*9.623,.778,.654,SNOW,8,.113)
	g.drum(center+PIN*10.119,.043,.481,IRON,9,.022)
	g.ellipsoid(center+PIN*10.332,Vector3(.083,.11,.083),BRASS)
	g.rod(center+Vector3(-.586,10.173,.097),center+Vector3(.404,10.173,-.067),.039,IRON)
	g.box(center+Vector3(.281,10.181,-.047),Vector3(.321,.171,.033),VERMILION,Basis(PIN,.164))

func _tap() -> void:
	var p:=center+Vector3(-1.892,0.,-.894)
	g.drum(p+PIN*1.791,.133,3.719,COPPER,14)
	g.drum(p+PIN*.248,.248,.578,IRON,14,.176)
	for y in [.531,1.887,3.201,3.584]:
		g.drum(p+PIN*y,.175,.094,IRON,14)
		g.drum(p+PIN*(y+.038),.18,.014,BRASS,16)
		g.tube(p+PIN*y,p+PIN*y-FRONT*.604,.089,.089,GREY,10)
	# Два чугунных колена подают воду с бака на поворотный гусак.
	var last:=p+PIN*3.569
	for i in range(1,7):
		var angle:=i*PI/12.
		var q:=p+Vector3(-.278+.278*cos(angle),3.569+.278*sin(angle),0.)
		g.tube(last,q,.134,.134,COPPER,14,false)
		last=q
	var joint:=last
	face(joint,.134,1.382,COPPER)
	for dx in [.055,.879,1.331]:
		face(joint+FRONT*dx,.183,.091,IRON)
		face(joint+FRONT*(dx+.038),.186,.016,BRASS)
		g.drum(joint+Vector3(-dx,.168,0.),.021,.062,GREY,6)
	g.rod(joint+Vector3(-1.109,-.081,0.),p+PIN*2.311,.088,IRON)
	last=joint+FRONT*1.382
	for i in range(1,7):
		var angle:=i*PI/12.
		var q:=joint+Vector3(-1.382-.248*sin(angle),-.248+.248*cos(angle),0.)
		g.tube(last,q,.134,.134,COPPER,14,false)
		last=q
	g.drum(last-PIN*.243,.113,.491,IRON,14,.142)
	g.drum(last-PIN*.516,.147,.086,GREY,14)
	g.drum(last-PIN*.566,.118,.023,RUBBER,14)
	for i in 8:
		var q:=last-PIN*.578+SIDE.rotated(PIN,TAU*i/8.)*.116
		g.tube(q,q-PIN*rng.randf_range(.032,.341),.017,0.,WAKE,7)
	g.ellipsoid(joint+Vector3(-.734,.119,0.),Vector3(1.121,.097,.128),SNOW,12,4)
	# Запорный вентиль.
	var stem:=p+PIN*.907
	face(stem,.053,.291,BRASS)
	var hub:=stem+FRONT*.29
	face(hub,.043,.039,IRON,8)
	var prev:=SIDE
	for j in range(1,17):
		var next:=SIDE.rotated(Vector3.RIGHT,TAU*j/16.)
		if j%4==0:g.rod(hub,hub+next*.216,.023,FASCIA)
		g.tube(hub+prev*.211,hub+next*.211,.019,.019,VERMILION,7,false)
		prev=next
	solid(p+PIN*1.701,Vector3(.302,3.474,.355))

func _panel(n:int) -> void:
	var q:=face_at
	g.box(q+Vector3(.259,.116,0.),Vector3(.424,1.291,.941),SLATE)
	g.box(q+Vector3(.05,.119,0.),Vector3(.061,1.204,.884),FOREST)
	g.box(q+Vector3(.036,.121,0.),Vector3(.063,1.171,.829),PATINA)
	g.box(q+Vector3(.214,.784,0.),Vector3(.757,.082,1.196),IRON)
	g.box(q+Vector3(.211,.844,0.),Vector3(.764,.067,1.217),SNOW)
	g.ellipsoid(q+Vector3(.164,.876,-.081),Vector3(.341,.052,.553),SNOW)
	label_mark(q,n,true)
	plate(q+Vector3(-.005,-.289,0.),.621,.149,COPPER,GOLD)
	caption("ВОДОМЕР",q+Vector3(-.015,-.281,0.),.076,-PI*.5,TRIM,12.)
	pointer=dial(q+Vector3(-.026,.428,.016),.232,"м³")
	g.drum(q+Vector3(.131,-.758,0.),.071,.699,COPPER,12)
	g.tube(q+Vector3(.131,-1.06,0.),q+Vector3(.167,-1.06,-.876),.069,.069,COPPER,12)
	for k in [-1,1]:
		g.drum(q+Vector3(.04,.081*k,-.441),.026,.273,BRASS)
		g.box(q+Vector3(.001,.131*k,.387),Vector3(.071,.061,.17),GREY)
		face(q+Vector3(-.04,.131*k,.395),.011,.012,IRON,6)
		g.drum(q+Vector3(.131,-.781+.121*k,0.),.093,.055,BRASS,10)
		g.drum(q+Vector3(.131,-1.06,.308*k-.461),.082,.159,IRON,10)
	solid(q+Vector3(.257,.149,0.),Vector3(.439,1.286,.919))
	item("tower",Vector3(.441,1.171,.987))
	deck_lamp(q+Vector3(-.442,1.031,.55),.831,3.912)
	bulb(q+Vector3(-.597,.311,-.321),.356,1.926,Color("ffd69e"),true)

func _spares() -> void:
	# Тимур оставил две пары рукавиц и записку в открытой нише.
	var rot:=Basis(PIN,TURN)
	var shelf:=center+rot*Vector3(-2.024,1.056,0.)
	wood.box(shelf,Vector3(.54,.079,.979),BEAM,rot)
	wood.box(shelf+PIN*.649,Vector3(.586,.059,1.014),FOREST,rot)
	g.box(shelf+PIN*.701,Vector3(.589,.057,1.03),SNOW,rot)
	for t:int in [-1,1]:
		wood.box(shelf+rot*Vector3(0.,.333,.459*t),Vector3(.511,.651,.058),CHEST,rot)
		wood.rod(shelf+rot*Vector3(-.148,-.025,.385*t),shelf+rot*Vector3(.241,-.32,.385*t),.048,BEAM)
	solid(shelf+PIN*.326,Vector3(.518,.706,.976),rot)
	var note:=shelf+rot*Vector3(.176,.401,0.)
	wood.box(note,Vector3(.037,.278,.405),PAPER,rot)
	g.tube(note+rot*Vector3(-.014,.102,0.),note+rot*Vector3(-.042,.102,0.),.014,.014,VERMILION,7)
	caption("БЕРЕГИ РУКИ",note+rot*Vector3(-.026,.02,0.),.034,-TURN,INK,5.)
	for j in 3:
		g.box(note+rot*Vector3(-.025,-.054-j*.022,-.025),Vector3(.006,.006,.285-.03*j),WOOL,rot)
	for i in 4:
		var tone:=Color("ad4932") if i<2 else Color("47665f")
		var pos:=shelf+rot*Vector3(-.037,.103,(i-1.5)*.198)
		var mitten:=rot*Basis(PIN,(i%2*2-1)*.067)
		wood.box(pos,Vector3(.19,.084,.141),tone,mitten)
		g.ellipsoid(pos+mitten*Vector3(-.08,.003,0.),Vector3(.077,.046,.074),tone,9,4)
		g.ellipsoid(pos+mitten*Vector3(-.03,.024,(i%2*2-1)*.071),Vector3(.061,.039,.037),tone,8,4)
		wood.box(pos+mitten*Vector3(.119,.003,0.),Vector3(.103,.108,.142),tone.darkened(.227),mitten)
		wood.box(pos+mitten*Vector3(.088,.003,0.),Vector3(.021,.116,.147),TWINE,mitten)
