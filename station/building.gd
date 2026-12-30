extends "res://station/builder.gd"
## Два здания с проходами в реальных наружных стенах. Фасады смотрят на путь.
const BASE=.049
var shop:=false
var tint:=Color.WHITE
var facing:=Color.WHITE
var west:=12.55
var east:=19.96
var north:=-4.82
var south:=5.
var ceiling:=3.64
var ridge:=1.91
var door_leaf:StaticBody3D
var door_x:float
var door_z:float
var door_id:String
var doors:Dictionary
var slide:=0.
var shutter:=0.
var shutters:=[]
var hands:=[]
var key_point:Vector3
var glass_glow:=[]
var clock_at:=Vector3.ZERO
var handle_node:Node3D
var leaf_pos:=0.
var crossing:=false
var yard_door:StaticBody3D
var rear_slide:=0.

func install(parent:Node3D,workshop:bool,state:Dictionary) -> void:
	shop=workshop
	doors=state.door
	shutter=1. if state.grid and not shop else 0.
	if shop:
		west=14.16
		east=20.28
		north=-13.67
		south=-7.55
		ceiling=3.33
		ridge=1.17
	tint=Color("#4b7062") if shop else Color("#8d4636")
	facing=Color("#284a40") if shop else Color("#3d4038")
	door_id="workshop" if shop else "clock"
	door_x=west-.148
	door_z=Course.Plan.GATE.z if shop else Course.Plan.FRONT.z
	slide=1. if doors.get(door_id,false) else 0.
	if not shop:rear_slide=1. if doors.get("rear",false) else 0.
	var code:="workshop" if shop else "station"
	if Kit.ready(code):
		shell=Kit.restore(code,parent,self)
		adjust(0.,Vector3.ZERO,0.,state.grid and not shop,9.25,false)
		return
	start(parent,"Мастерская" if shop else "Вокзал")
	_floor()
	_facade(0,[[-8.724,1.31]] if shop else [[-2.67,1.92],[3.432,1.524]])
	_facade(1,[[-9.392,1.63]] if shop else [[-3.61,1.004],[.671,1.192],[3.212,1.414]])
	_facade(2,[] if shop else [[17.981,1.58]])
	_facade(3,[[17.353,1.611]] if shop else [[14.272,1.37],[18.327,1.392]])
	_roof()
	_entry()
	if not shop:_rear()
	_finish_front()
	finish()
	Kit.record(code,shell,self,LINKS+["door_leaf","shutters","hands","key_point","glass_glow","clock_at","handle_node","leaf_pos","yard_door"])
	adjust(0.,Vector3.ZERO,0.,state.grid and not shop,9.25,false)

func _floor() -> void:
	var size:=Vector3(east-west,.22,south-north)
	var center:=Vector3((east+west)*.5,BASE-.149,(north+south)*.5)
	g.box(center,Vector3(size.x+.18,size.y,size.z+.18),STONE)
	solid(center+Vector3.UP*.039,size)
	var width:float=(south-north)/ceili(size.z/.197)
	for i in ceili(size.z/.197):
		var z:=north+width*(i+.5)
		var x:=west
		while x<east-.001:
			var end:=minf(east,x+rng.randf_range(2.,5.42))
			var c:Color=Color("#966845").darkened(rng.randf_range(.04,.31))
			if shop:c=c.darkened(.16)
			wood.box(Vector3((x+end)*.5,BASE-.024,z),Vector3(end-x-.003,.047,width-.003),c)
			for xx in [x+.039,end-.039]:
				g.drum(Vector3(xx,BASE,z+.036),.006,.002,IRON,5)
			x=end
	g.box(Vector3(west-.45,.005,door_z),Vector3(1.11,.059,2.284),STONE)
	for j in 17:
		g.box(Vector3(west-.06-.056*j,.037,door_z),Vector3(.022,.009,1.875),IRON)
	var run:=3.776 if shop else 5.65
	var hue:=Color("#433e32") if shop else Color("#713529")
	var p:=Vector3(west+.15+run*.5,BASE+.002,door_z)
	if not shop:
		run=2.219
		p.x=west+.15+run*.5
	g.box(p,Vector3(run,.009,1.222),hue)
	for s in [-1,1]:
		for t in [.49,.538]:
			g.box(p+Vector3(0.,.005,s*t),Vector3(run,.004,.018),BRASS)

func _face_point(side:int,u:float,h:float,outer:float) -> Vector3:
	match side:
		0:return Vector3(west-outer,h,u)
		1:return Vector3(east+outer,h,u)
		2:return Vector3(u,h,north-outer)
	return Vector3(u,h,south+outer)

func dims(side:int,w:float,h:float,t:float) -> Vector3:
	return Vector3(t,h,w) if side<2 else Vector3(w,h,t)

func _wall(side:int,a:float,b:float,lo:float,hi:float) -> void:
	if b-a<.014 or hi-lo<.001:return
	var center:=_face_point(side,(a+b)*.5,(hi+lo)*.5,0.)
	var size:=dims(side,b-a,hi-lo,.181)
	solid(center,size)
	wood.box(center,size,BEAM)
	var row:=ceilf((hi-lo)/.196)
	var step:float=(hi-lo)/row
	for k in int(row):
		var y:=lo+(k+.5)*step
		var variation:=rng.randf_range(.0,.13)
		var p:=_face_point(side,(a+b)*.5,y,.102)
		wood.box(p,dims(side,b-a,step-.005,.048),tint.darkened(variation))
		if k%3==0:
			for u in [a+.069,b-.069]:
				g.box(_face_point(side,u,y-.044,.127),dims(side,.012,.014,.006),IRON)
		var inside:Color=Color("#43635c") if y<1.17 else Color("#dbbd8c")
		if shop:inside=Color("#645a45") if y<1.17 else Color("#ac8e65")
		wood.box(_face_point(side,(a+b)*.5,y,-.101),dims(side,b-a,step-.002,.036),inside.darkened(variation*.47))
	for y in [.123,1.152,ceiling-.112]:
		if y>lo+.04 and y<hi-.04:
			wood.box(_face_point(side,(a+b)*.5,y,-.127),dims(side,b-a,.096,.047),BEAM)

func _facade(side:int,holes:Array) -> void:
	var a:=north if side<2 else west
	var b:=south if side<2 else east
	if side==1 and not shop:
		holes.append([Course.Plan.BACK.z,1.646,true])
		holes.sort_custom(func(l,r):return l[0]<r[0])
	if side==0:
		holes.append([door_z,1.642,true])
		holes.sort_custom(func(l,r):return l[0]<r[0])
	var start_u:=a
	for cut in holes:
		var mid:float=cut[0]
		var w:float=cut[1]
		var is_door:bool=cut.size()>2
		_wall(side,start_u,mid-w*.5,.0,ceiling)
		var hi:=2.612 if is_door else 2.757
		if not is_door:
			var sill:=1.07
			_wall(side,mid-w*.5,mid+w*.5,.0,sill)
			_window(side,mid,w,sill,hi)
		_wall(side,mid-w*.5,mid+w*.5,hi,ceiling)
		start_u=mid+w*.5
	_wall(side,start_u,b,.0,ceiling)
	for u in [a,b]:
		wood.box(_face_point(side,u,ceiling*.5,.034),dims(side,.299,ceiling+.036,.272),facing)
		wood.box(_face_point(side,u,ceiling*.5,.182),dims(side,.147,ceiling+.02,.055),TRIM)
		for y in [.281,1.04,ceiling-.222]:
			wood.box(_face_point(side,u,y,.024),dims(side,.326,.084,.374),BEAM)
	wood.box(_face_point(side,(a+b)*.5,ceiling-.105,.113),dims(side,b-a,.167,.176),TRIM)
	if side!=0 and (side!=1 or shop):wood.box(_face_point(side,(a+b)*.5,.178,.113),dims(side,b-a,.126,.112),BEAM)

func _window(side:int,mid:float,w:float,low:float,high:float) -> void:
	var y:float=(low+high)*.5
	var h:=high-low
	var p:=_face_point(side,mid,y,0.)
	solid(p,dims(side,w,h,.051))
	glass.box(p,dims(side,w,h,.008),Color.WHITE)
	for s in [-1,1]:
		var edge:float=mid+w*.5*s
		wood.box(_face_point(side,edge,y,0.),dims(side,.124,h+.19,.308),TRIM)
		wood.box(_face_point(side,edge,y,.173),dims(side,.039,h+.15,.051),facing)
		wood.box(_face_point(side,edge,y,-.132),dims(side,.139,h+.15,.043),WALL)
		wood.box(_face_point(side,mid,y+h*.5*s,0.),dims(side,w+.242,.114,.341),TRIM)
		wood.box(_face_point(side,mid,y+h*.5*s,.172),dims(side,w+.23,.045,.045),facing)
		if side==0:
			wood.box(_face_point(side,mid,y+h*.5*s+.102*s,.125),dims(side,w+.398,.087,.19),facing)
			g.box(_face_point(side,mid,y+h*.5*s+.157*s,.141),dims(side,w+.269,.022,.184),BRASS)
		if side!=0 and not shop:
			g.rod(_face_point(side,mid-w*.6,high+.11,-.23),_face_point(side,mid+w*.6,high+.11,-.23),.023,BRASS)
			for k in 6:
				var u:float=edge-s*(k-.5)*.045
				var cloth:=Color("#ae6047") if k%2==0 else Color("#8c4732")
				g.box(_face_point(side,u,y-.027,-.241-(k%2)*.027),dims(side,.057,h+.284+.019*(k%2),.059),cloth)
			g.box(_face_point(side,edge-s*.083,y-.22,-.258),dims(side,.302,.066,.094),BRASS)
	wood.box(_face_point(side,mid,y,-.041),dims(side,.062,h,.104),BEAM)
	wood.box(_face_point(side,mid,y,.017),dims(side,.044,h,.078),TRIM)
	wood.box(_face_point(side,mid,y+.315,-.041),dims(side,w,.066,.108),BEAM)
	wood.box(_face_point(side,mid,y+.315,.023),dims(side,w,.048,.083),TRIM)
	wood.box(_face_point(side,mid,low-.058,.015),dims(side,w+.313,.099,.568),BEAM)
	g.box(_face_point(side,mid,low+.02,.223),dims(side,w+.261,.069,.235),SNOW)
	# Подлинные проёмы. Ставни уходят в стороны, стекло остаётся прозрачным.
	if side==0 and not shop:
		for s in [-1,1]:
			var frame:=Node3D.new()
			shell.add_child(frame)
			frame.position=_face_point(side,mid+s*(w*.5+.047),y,.245)
			var part:=G.new()
			var center:float=-s*(w*.256)
			for j in 6:
				var a:float=-s*(j+.5)*w*.085
				part.box(Vector3(.0,.0,a),Vector3(.062,h+.103,w*.084),Color("#354a42").lightened(.011*(j%3)))
			for t in [-1,1]:
				part.box(Vector3(-.031,t*h*.353,center),Vector3(.054,.119,w*.521),MOSS)
				part.box(Vector3(-.056,t*h*.353,center*.621),Vector3(.032,.067,w*.351),IRON)
			part.rod(Vector3(-.042,-.518,center*1.94),Vector3(-.042,.504,center*.06),.068,facing)
			part.node(frame,surface("wood"))
			shutters.append([frame,s])

func _roof() -> void:
	var z:float=(south+north)*.5
	var x:float=(east+west)*.5
	var span:=.5*(south-north)
	var peak:=ceiling+ridge
	var dep:=east-west+1.12
	var length:=sqrt(pow(span+.5,2)+pow(ridge+.5*ridge/span,2))
	for s in [-1,1]:
		var y:=peak-.5*(ridge+.5*ridge/span)
		var rot:=Basis(Vector3.RIGHT,s*atan(ridge/span))
		var p:=Vector3(x,y,z+s*(span+.5)*.5)
		wood.box(p,Vector3(dep,.278,length),BEAM,rot)
		g.box(p+rot.y*.134,Vector3(dep+.1,.112,length+.082),IRON,rot)
		g.box(p+rot.y*.242,Vector3(dep+.131,.14,length+.113),SNOW,rot)
		# У кромки кровли снег сбит неравномерно, внизу — тонкие сосульки.
		var eave:Vector3=p+rot.z*(s*length*.5)
		for j in 33:
			var lip:=eave+Vector3((j-16.)*dep/33.,.239,s*.009)
			g.ellipsoid(lip,Vector3(.198,rng.randf_range(.046,.109),.17),SNOW,7,4)
			if rng.randf()<.38:
				glass.tube(lip+Vector3(.0,-.076,s*.082),lip+Vector3(.0,-rng.randf_range(.29,.585),s*.081),.032,.003,SNOW,7)
		wood.box(eave+Vector3(0.,-.016,s*.072),Vector3(dep+.173,.264,.137),facing)
		wood.box(eave+Vector3(0.,-.029,s*.145),Vector3(dep+.191,.055,.036),TRIM)
		for k in 9:
			var xx:float=x+(k-4)*(east-west)/8.
			wood.box(Vector3(xx,y-.072,p.z),Vector3(.129,.297,length),BEAM,rot)
			wood.rod(Vector3(xx,ceiling-.566,z+s*(span+.088)),Vector3(xx,ceiling-.174,z+s*(span+.513)),.118,facing)
		for xx in [west-.57,east+.57]:
			wood.box(Vector3(xx,y,p.z),Vector3(.147,.361,length+.23),TRIM,rot)
			wood.box(Vector3(xx+(-.084 if xx<x else .084),y,p.z),Vector3(.03,.154,length+.238),facing,rot)
	for xx in [west,east]:
		for j in 12:
			var h:=ridge*(1.-(j+.5)/12.)
			wood.box(Vector3(xx,ceiling+ridge-h,z),Vector3(.239,ridge/12.-.003,2.*h/ridge*span),tint.darkened(.13 if j%2==0 else .07))
		g.box(Vector3(xx,ceiling-.1,z),Vector3(.309,.14,span*2.+1.06),facing)
	g.tube(Vector3(west-.684,peak+.24,z),Vector3(east+.612,peak+.24,z),.102,.1,SNOW,10)
	wood.box(Vector3(x,ceiling+.017,z),Vector3(east-west,.148,south-north),BEAM)
	solid(Vector3(x,ceiling+.04,z),Vector3(east-west,.22,south-north))
	for i in 12:
		wood.box(Vector3(west+(i+.5)*(east-west)/12.,ceiling-.041,z),Vector3((east-west)/12.-.004,.088,south-north),CHEST.darkened(rng.randf_range(.09,.24)))
	for k in 5:wood.box(Vector3(x,ceiling-.137,north+(k+.5)*(south-north)/5.),Vector3(east-west,.182,.148),BEAM)
	var pipe:=Vector3(east-1.339,peak+.22,z+1.413)
	for k in 13:g.box(pipe+Vector3.UP*(k-6)*.162,Vector3(.686,.159,.554),Color("#974936").darkened((k%3)*.06))
	g.box(pipe+Vector3.UP*.96,Vector3(.792,.236,.71),IRON)
	g.box(pipe+Vector3.UP*1.11,Vector3(.782,.089,.709),SNOW)
	g.drum(pipe+Vector3.UP*1.27,.122,.42,IRON)

func _entry() -> void:
	var p:=Vector3(door_x,1.311,door_z)
	var width:=1.706
	for s in [-1,1]:
		var a:=p+Vector3(.158,0.,s*.86)
		wood.box(a,Vector3(.226,2.658,.098),TRIM)
		g.box(a+Vector3(-.03,.026,s*.049),Vector3(.194,2.54,.024),facing)
		var pin:=p+Vector3(-.366,1.219,s*1.022)
		g.rod(pin+Vector3(.365,-.295,0.),pin+Vector3(-.326,.286,0.),.063,IRON)
		wood.rod(pin+Vector3(.331,.22,0.),pin+Vector3(-.463,.22,0.),.139,BEAM)
	g.box(p+Vector3(.0,1.284,-.795),Vector3(.096,.126,3.682),IRON)
	g.box(p+Vector3(-.04,1.261,-.795),Vector3(.067,.041,3.75),BRASS)
	wood.box(p+Vector3(-.317,1.466,0.),Vector3(1.194,.164,2.685),facing,Basis(Vector3.BACK,.177))
	g.box(p+Vector3(-.321,1.593,0.),Vector3(1.236,.134,2.75),SNOW,Basis(Vector3.BACK,.177))
	g.box(p+Vector3(-.929,1.353,0.),Vector3(.096,.139,2.702),BRASS)
	g.box(p+Vector3(-.452,1.349,.0),Vector3(.229,.071,.849),IRON)
	light.box(p+Vector3(-.452,1.326,0.),Vector3(.204,.045,.749),GLINT)
	bulb(p+Vector3(-.612,1.082,.031),1.89,3.88,Color("#ffc382"),true)
	door_leaf=use(shell,door_id,p,Vector3(.101,2.5,width),1|8)
	var panels:=G.new()
	var fill:=Color("#733c2c") if shop else Color("#37584d")
	panels.box(Vector3.ZERO,Vector3(.079,2.519,width),fill.darkened(.21))
	for i in 12:
		var hz:=width*((i+.5)/12.-.5)
		panels.box(Vector3(0.,-.067,hz),Vector3(.086,2.331,width/12.-.004),fill.darkened(.062*(i%3)))
	for s in [-1,1]:
		panels.box(Vector3(.0,.0,s*.799),Vector3(.098,2.534,.122),facing)
		for y in [-1.144,-.49,.914]:
			panels.box(Vector3(0.,y,0.),Vector3(.11,.132,width),facing)
			for k in [-1,1]:panels.tube(Vector3(.03*s,y,k*.716),Vector3(.065*s,y,k*.716),.022,.025,BRASS,8)
		panels.box(Vector3(.063*s,.129,-.01),Vector3(.016,.68,.982),IRON)
		panels.box(Vector3(.072*s,.129,-.01),Vector3(.019,.592,.885),Color("#8da1a1"))
		panels.box(Vector3(.082*s,.129,-.01),Vector3(.018,.602,.062),facing)
		panels.box(Vector3(.082*s,.129,-.01),Vector3(.018,.056,.893),facing)
		panels.box(Vector3(.074*s,-.202,.594),Vector3(.04,.391,.081),IRON)
		for t in [-1,1]:
			panels.tube(Vector3(.058*s,-.202+.154*t,.594),Vector3(.162*s,-.202+.154*t,.594),.024,.024,BRASS)
		panels.tube(Vector3(.162*s,-.361,.594),Vector3(.162*s,-.041,.594),.024,.024,GOLD,14)
		panels.box(Vector3(-.073,1.203,.638*s),Vector3(.041,.207,.144),IRON)
		panels.tube(Vector3(-.054,1.27,.638*s),Vector3(-.113,1.27,.638*s),.051,.051,BRASS,12)
		G.caption(door_leaf,"ВХОД" if s<0 else "ВЫХОД",Vector3(.058*s,.612,.0),.142,PI*.5*s,TRIM,false)
	panels.node(door_leaf,surface("wood"))
	door_leaf.name="Дверь"

func _finish_front() -> void:
	var mid:float=(north+south)*.5
	var p:=Vector3(west-.244,ceiling+.159,mid)
	var width:=4.36 if shop else 5.595
	var h:=.786 if shop else .916
	if shop:p.y+=.05
	wood.box(p,Vector3(.171,h+.106,width+.137),BEAM)
	g.box(p+Vector3(-.115,0.,.0),Vector3(.09,h,width),facing if shop else Color("#82322b"))
	for s in [-1,1]:
		g.box(p+Vector3(-.165,s*(.5*h-.064),0.),Vector3(.016,.023,width-.116),GOLD)
		g.box(p+Vector3(-.165,0.,s*(width*.5-.059)),Vector3(.016,h-.119,.023),GOLD)
		var end:=p+Vector3(-.201,.036,(.5*width-.332)*s)
		for ang in [PI*.25,-PI*.25]:
			g.box(end,Vector3(.021,.164,.164),GOLD,Basis(Vector3.RIGHT,ang))
		g.rod(p+Vector3(-.04,h*.5,s*width*.313),p+Vector3(-.661,h*.49+.156,s*width*.313),.043,IRON)
		var a:=p+Vector3(-.649,h*.51+.141,s*width*.313)
		g.drum(a,.175,.128,IRON,17,.084)
		light.drum(a+Vector3.DOWN*.069,.142,.017,GLINT,14)
	g.box(p+Vector3(0.,.5*h+.065,.0),Vector3(.369,.159,width+.256),SNOW)
	caption("МАСТЕРСКАЯ" if shop else "И Н Е Й",p+Vector3.LEFT*.186,.359 if shop else .621,-PI*.5,Color("#ffeacf"),100.,true)
	if not shop:
		clock_at=Vector3(west-.19,ceiling+1.052,mid)
		g.tube(clock_at+Vector3.RIGHT*.093,clock_at-Vector3.RIGHT*.106,.48,.48,IRON,34)
		g.tube(clock_at-Vector3.RIGHT*.111,clock_at-Vector3.RIGHT*.141,.443,.443,BRASS,36)
		light.tube(clock_at-Vector3.RIGHT*.146,clock_at-Vector3.RIGHT*.152,.418,.418,Color("#fff1c6"),36)
		for j in 12:
			var rot:=Basis(Vector3.RIGHT,j*PI/6.)
			g.box(clock_at+rot*Vector3(-.156,.356,0.),Vector3(.012,.065,.023),IRON,rot)
		for i in 2:
			var hand:=G.new()
			hand.box(Vector3(0.,.092+.048*i,.0),Vector3(.018,.248+.111*i,.048-.022*i),RUBBER)
			hands.append(G.instance(shell,hand.finish(),clock_at+Vector3.LEFT*(.179+.013*i)))
		var label:=Vector3(west-.152,1.84,2.142)
		wood.box(label,Vector3(.094,.66,.477),BEAM)
		g.box(label+Vector3.LEFT*.05,Vector3(.038,.591,.454),TRIM)
		caption("01",label+Vector3.LEFT*.077,.191,-PI*.5,IRON,24.)
	for i in 3:
		var x:=west+(i+.5)*(east-west)/3.
		fixture(Vector3(x,ceiling-.685,mid),.595,.282,i==0)
	if not shop:fixture(Vector3(east-1.153,2.643,south-2.139),.85,.252)

func occupied(p:Vector3) -> bool:
	return absf(p.x-door_x)<.565 and p.z>door_z-2.95 and p.z<door_z+1.285 and p.y<2.61

func inside(p:Vector3) -> bool:
	return p.x>west-.06 and p.x<east and p.z>north and p.z<south and p.y<ceiling+.084

func toggle(run,rear:bool=false) -> void:
	var id:="rear" if rear else door_id
	var opened:bool=doors.get(id,false)
	var pos:Vector3=Course.Plan.local(run.d.player) if shop else run.d.player
	if (_at_rear(pos) if rear else (occupied(pos) or crossing)):
		run.notify("Отойдите от направляющей двери")
		return
	doors[id]=not opened
	run.sound.emit("close" if opened else "door")

func adjust(dt:float,p:Vector3,dark:float,grid:bool,hour:float,npc:bool) -> void:
	crossing=npc
	var opening:bool=doors.get(door_id,false) or crossing
	var next:=move_toward(slide,1. if opening else 0.,dt*1.82)
	var target:=door_z-1.752*smoothstep(0.,1.,next)
	if not occupied(p) or (opening and (p.z>door_leaf.position.z or p.z<target-1.21)):
		slide=next
	# Полотно движется вместе с коллизией. В проёме нельзя закрыть дверь.
	door_leaf.position.z=door_z-1.752*smoothstep(0.,1.,slide)
	if not shop:_adjust_rear(dt,p)
	var offset:=move_toward(shutter,1. if grid else 0.,dt*.715)
	if not is_equal_approx(offset,shutter) or dt==0.:
		shutter=offset
		for row in shutters:
			row[0].rotation.y=-row[1]*smoothstep(0.,1.,shutter)*3.081
	for i in hands.size():
		var hh:=hour if grid else 8.+7./60.
		hands[i].rotation.x=hh*TAU*(1. if i else (1./12.))
	power(shutter,dark)

func _at_rear(p:Vector3) -> bool:
	var a:=p-Course.Plan.BACK
	return absf(a.x)<.54 and a.z> -3. and a.z<1.294 and p.y<2.61

func _rear() -> void:
	var p:=Course.Plan.BACK
	rear_slide=1. if doors.get("rear",false) else 0.
	for s in [-1,1]:
		wood.box(p+Vector3(-.14,.0,s*.862),Vector3(.228,2.658,.103),TRIM)
		g.box(p+Vector3(-.117,.066,s*.91),Vector3(.19,2.531,.052),BEAM)
	wood.box(p+Vector3(.189,1.524,.0),Vector3(1.122,.186,2.313),TEAL,Basis(Vector3.BACK,-.106))
	g.box(p+Vector3(.19,1.654,.0),Vector3(1.146,.092,2.366),SNOW,Basis(Vector3.BACK,-.106))
	g.box(p+Vector3(.0,1.33,-.886),Vector3(.123,.092,3.719),IRON)
	g.box(p+Vector3(-.306,1.563,.0),Vector3(.051,.318,2.398),TEAL)
	caption("ВО ДВОР    •    МАСТЕРСКАЯ",p+Vector3(-.34,1.554,.0),.14,-PI*.5,TRIM,11.,true)
	g.box(p+Vector3(.339,1.38,.0),Vector3(.361,.105,.271),BRASS)
	light.box(p+Vector3(.339,1.298,.0),Vector3(.236,.137,.222),GLINT)
	bulb(p+Vector3(.379,1.023,.0),1.973,3.471,Color("#ffc78f"),true)
	yard_door=use(shell,"rear",p,Vector3(.107,2.486,1.722),1|8)
	var leaf:=G.new()
	leaf.box(Vector3.ZERO,Vector3(.074,2.527,1.702),MOSS)
	for j in 10:leaf.box(Vector3(.0,.0,(j-4.5)*.167),Vector3(.082,2.451,.164),TEAL.darkened(.082*(j%3)))
	for s in [-1,1]:
		for t in [-1,1]:
			leaf.box(Vector3(.0,1.154*t,.0),Vector3(.123,.154,1.721),BEAM)
			leaf.box(Vector3(.0,.0,.79*t),Vector3(.121,2.519,.109),BEAM)
		leaf.box(Vector3(.0,.124,.0),Vector3(.118,.728,1.044),WALL)
		leaf.box(Vector3(.0,.124,.0),Vector3(.126,.651,.972),Color("#8d9996"))
		leaf.box(Vector3(.0,.124,.0),Vector3(.14,.686,.043),MOSS)
		leaf.box(Vector3(.0,.124,.0),Vector3(.144,.043,.982),MOSS)
		leaf.box(Vector3(.0,.789,.0),Vector3(.133,.264,1.222),BEAM)
		leaf.box(Vector3(.0,-.114,.645),Vector3(.161,.393,.071),IRON)
		leaf.tube(Vector3(.082*s,-.257,.645),Vector3(.163*s,-.257,.645),.02,.022,BRASS)
		leaf.tube(Vector3(.082*s,.071,.645),Vector3(.163*s,.071,.645),.02,.022,BRASS)
		leaf.tube(Vector3(.16*s,.093,.645),Vector3(.16*s,-.279,.645),.024,.024,GOLD)
		G.caption(yard_door,"ВОКЗАЛ" if s>0 else "ВО ДВОР",Vector3(.076*s,.79,.0),.132,PI*.5*s,TRIM,true)
	leaf.node(yard_door,surface("wood"))
	yard_door.name="Дворовая дверь"

func _adjust_rear(dt:float,p:Vector3) -> void:
	var opened:bool=doors.get("rear",false)
	var target:=move_toward(rear_slide,1. if opened else .0,dt*1.82)
	var z:=Course.Plan.BACK.z-1.752*smoothstep(.0,1.,target)
	if not _at_rear(p) or (opened and (p.z>yard_door.position.z or p.z<z-1.209)):
		rear_slide=target
		yard_door.position.z=z

