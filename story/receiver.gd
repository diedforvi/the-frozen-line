extends "res://story/reels/stage.gd"
## Две площадки и одна линия. Дежурная за своим настоящим столом,
## дальний аппарат использует те же размеры и детали, что в салоне.
const Car=preload("res://train/car.gd")
const Phone=preload("res://story/telephone.gd")
const Arms=preload("res://story/switchboard/forearms.gd")
const Actor=preload("res://story/switchboard/performer.gd")
const House=preload("res://station/building.gd")
const Desk=preload("res://station/rooms.gd")
const Office=preload("res://station/kit.gd")
const DARK=Color("#261f20")
const WOOL=Color("#424049")
const SIZE=Vector3(16.394,.05,1.076)
const DIODE=Vector3(.153,.087,.134)
var lens:Camera3D
var table:Node3D
var hall:Node3D
var prop:Phone
var hands:Arms
var timbre:OmniLight3D
var room:=Desk.new()
var girl:Actor
var console:Node3D
var mic:Node3D
var cue:MeshInstance3D
var passenger:Node3D
const YAW:=1.284
const TILT:=.884
# Указательный палец ниже раструба, манжета не задевает нижнюю чашку.
const HOLD_Y:=.012
const SHOULDER:=Vector3(-.609,.143,.708)
const REST:=Basis(Vector3.UP,YAW)*Basis(Vector3.BACK,TILT)

func install(camera:Camera3D)->void:
	lens=camera
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.current=true
	lens.near=.012
	lens.far=56.
	light_room(Color("#9fb8d5"),.43,Color("#8db4d8"),.99)
	lens.environment=environment
	table=G.pivot(self)
	var coach:=Car.new()
	table.add_child(coach)
	coach.setup(31,4,{"open":true,"loot":true,"powered":false},true)
	prop=Phone.new()
	table.add_child(prop)
	prop.install(true)
	hands=Arms.new()
	prop.add_child(hands)
	hands.enabled(1,false)
	hands.toy.hide()
	hands.light(.43,.0)
	for i in 4:
		G.omni(table,Vector3(.0,3.027,3.-i*2.83),Color("#edae69"),1.26,3.58)
	G.omni(table,Vector3(1.05,2.6,-5.95),Color("#b0deff"),.82,2.94)
	timbre=G.omni(table,Vector3(.617,2.838,-6.59),AMBER,.53,1.91)
	_traveller()
	_office()

## В кадр со стороны прохода попадают край шапки и плечо. Центр левого
## уха совпадает с краем верхней чашки. Эта точка дышит вместе с трубкой.
func _traveller()->void:
	passenger=G.pivot(prop)
	var skin:=G.new()
	var coat:=G.new()
	var jersey:=G.new()
	var fur:=G.new()
	var dusk:=Color("#343940")
	var stitch:=Color("#485362")
	var melange:=Color("#485c69")
	var skin_tone:=Color("#bc7e5d")
	var moss:=Color("#263b42")
	skin.loft([[-.118,.028,.043,-.043],[-.103,.054,.072,-.037],[-.073,.07,.092,-.021],
		[-.047,.078,.099,-.012],[-.006,.082,.107,-.003],[.034,.083,.101,.006],
		[.07,.08,.096,.008],[.105,.056,.073,.009]],skin_tone,32,.0,.93)
	skin.round_part(Vector3(-.081,.0,.0),Vector3(.013,.032,.019),skin_tone,18,11,Basis(R,-.187))
	skin.join(passenger,G.SKIN)
	fur.loft([[-.092,.039,.037,.045],[-.071,.068,.074,.025],[-.035,.081,.087,.026],
		[.012,.084,.093,.017],[.053,.085,.097,.012]],Color("#433e37"),31,.001)
	for i in 41:
		var az:float=TAU*(.708+i*.0071)
		var d:=Vector3(sin(az),.0,cos(az))
		var p:=Vector3(d.x*.08,-.013,d.z*.09+.022)
		fur.cord([p+U*.032,p,p+Vector3(.007,-.021-.012*sin(2.417*i),-.004)],.00078,Color("#625849"),6)
	fur.join(passenger,G.HAIR)
	jersey.loft([[.019,.088,.109,.008],[.041,.092,.111,.008],[.079,.091,.11,.015],
		[.114,.08,.098,.017],[.14,.056,.067,.028],[.155,.017,.024,.036]],dusk,36,.002)
	jersey.loft([[.008,.089,.111,.008],[.014,.096,.116,.008],[.052,.097,.115,.008],[.058,.09,.109,.008]],dusk,40,.0006)
	for i in 90:
		var a:=TAU*i/90.
		var v:=Vector3(.096*sin(a),.0,.116*cos(a)+.008)
		jersey.rod(v+U*.016,v+U*.051,.00132,stitch)
	jersey.loft([[-.212,.124,.134,.021],[-.156,.128,.145,.009],[-.138,.118,.139,-.004],
		[-.12,.119,.133,-.006],[-.112,.109,.135,-.007],[-.081,.103,.119,-.005],
		[-.067,.084,.096,.002]],moss,32,.006)
	jersey.join(passenger,G.SCARF)
	coat.loft([[-.57,.241,.177,.081],[-.354,.245,.178,.066],[-.278,.26,.177,.056],
		[-.225,.249,.169,.054],[-.186,.214,.142,.054],[-.163,.165,.135,.041]],Color("#245364"),34,.005)
	coat.loft([[-.214,.161,.147,.036],[-.185,.161,.152,.036],[-.145,.147,.139,.043],
		[-.112,.137,.134,.045],[-.102,.125,.129,.045],[-.127,.106,.12,.038]],LEAD,30,.0032)
	coat.loft([[-.132,.144,.139,.044],[-.124,.142,.138,.044],[-.12,.137,.135,.044]],melange,30,.003)
	coat.join(passenger,G.CLOTH)

func _office()->void:
	hall=G.pivot(self)
	House.new().install(hall,false,{"door":{},"grid":true})
	if Office.ready("desk"):room.shell=Office.restore("desk",hall,room)
	else:room._assemble(hall)
	girl=Actor.new()
	hall.add_child(girl)
	girl.make("vera")
	G.omni(hall,Vector3(15.91,2.34,1.67),Color("#ffd49c"),.746,2.7)
	G.omni(hall,Vector3(17.16,1.881,1.2),Color("#ffb354"),.72,2.81)
	G.omni(hall,Vector3(15.04,1.765,.254),Color("#afe1ff"),1.81,3.24)
	var headset:=G.new()
	var brass:=G.new()
	for side in [-1,1]:
		var att:=Vector3(.101*side,.089,.0)
		var rot:=Basis(Vector3.UP,side*PI*.5)
		headset.disc(att,.052,.044,DARK,22,rot)
		headset.disc(att+rot.z*.024,.041,.018,WOOL,20,rot)
		brass.loop(att+rot.z*.035,.036,.003,G.BRASS,rot)
		brass.disc(att+rot.z*.034,.024,.004,G.IRON,18,rot)
		brass.rod(att+rot.z*.037,att+Vector3(.038*side,.0,.087),.008,G.BRASS)
	headset.cord([Vector3(-.14,.086,.084),Vector3(-.077,.129,.135),Vector3(.0,.14,.141),Vector3(.077,.129,.135),Vector3(.14,.086,.084)],.011,WOOL)
	headset.join(girl.person.head,G.CLOTH)
	brass.join(girl.person.head,G.STEEL)
	console=G.pivot(hall,Vector3(15.976,1.07,1.519),G.SIDE)
	var station:=G.new()
	station.slab(Vector3(0.,.079,.0),Vector3(.457,.173,.244),.018,G.BLUE,Basis.IDENTITY,.008)
	for j in 4:
		var q:=Vector3(.092*j-.139,.111,.125)
		station.disc(q,.025,.02,G.BRASS)
		station.disc(q+Z*.012,.016,.018,G.IRON)
		station.loop(q+Z*.014,.028,.002,G.BRASS)
	station.cord([Vector3(-.14,.111,.148),Vector3(-.14,.073,.192),Vector3(-.055,.052,.215),Vector3(.002,.067,.175),Vector3(.047,.11,.135)],.008,CARMINE)
	station.slab(Vector3(.0,.2,.0),Vector3(.371,.105,.165),.021,G.IRON,Basis.IDENTITY,.006)
	station.join(console,G.STEEL)
	G.type(console,"И Н Е Й     /     0 3 2",Vector3(.0,.201,.085),.295,.025,LINEN,Basis.IDENTITY,1,true)
	var pilot:=G.new()
	pilot.round_part(DIODE,Vector3.ONE*.022,G.HONEY,16)
	cue=pilot.join(console,G.LIT)
	mic=G.pivot(hall)
	var part:=G.new()
	part.slab(Vector3.ZERO,Vector3(.068,.132,.052),.026,DARK,Basis.IDENTITY,.009)
	for i in 5:part.box(Vector3(.0,.013*i-.026,-.028),Vector3(.046,.005,.006),G.BRASS)
	part.tube(Vector3(.0,-.165,.0),Vector3(.0,-.051,.0),.021,.021,WOOL,20)
	for j in 10:part.disc(Vector3(.0,-.151+.009*j,.0),.0225,.0029,G.IRON,19,Basis(Vector3.RIGHT,PI*.5))
	part.join(mic,G.PAINT)
	for n in 9:
		var tree:=G.new()
		var base:=Vector3(21.3+1.1*(n%3),.0,-5.7+1.76*n)
		for j in 6:
			tree.drum(base+U*(1.9+j*1.03),1.2-.17*j,2.5,Color("#234448"),10,.03)
			tree.drum(base+U*(2.15+j*1.03),1.109-.162*j,2.32,Color("#acc9d5"),10,.01)
		tree.join(hall,G.PAINT,false)
	hall.hide()

func _hand(t:float)->void:
	var catch:=smoothstep(.72,1.423,t)
	var lift:=smoothstep(1.59,1.92,t)
	var pull:=smoothstep(1.85,2.95,t)
	var breath:=.006*sin(t*3.)*pull
	var rot:=Basis(U,YAW*pull)*Basis(Z,TILT*pull)
	var q:Vector3=Phone.EAR+U*(.075*lift)+Z*.057*lift
	q=q.lerp(SHOULDER+U*breath,pull)
	passenger.basis=Basis(U,YAW-PI*.5)
	var rim:=U*.126+Basis(R,-.21).z*.072
	passenger.position=SHOULDER+U*breath+REST*rim+passenger.basis.x*.094
	prop.pose(q,rot,lift,sin(86.*t)*(1.-smoothstep(1.57,1.82,t)))
	var grasp:=smoothstep(1.381,1.572,t)
	var toward:=Vector3(-.993,.0,-.169).lerp(Vector3(-.86,-.184,.276),pull)
	var at:=hands.enter(0,q+rot.y*HOLD_Y,rot.y,toward,Vector3(-.64,-.278,.626),1.-catch)
	hands.hold(0,at,rot.y,toward,Vector3(-.52,-.367,.814)+Vector3(-.264,.185,.049)*pull,.022,1.-grasp,.48+.41*lift-.32*pull)
	var power:=.91 if pull>.96 else .54+.41*cos(t*18.2)
	prop.pulse(power)
	timbre.light_energy=.57+.023*sin(t*3.4)+power*.04

func _operator(t:float,answer:bool,movement:bool)->void:
	var at:=smoothstep(.05,1.06,t)
	var listen:=smoothstep(2.4,3.54,t)
	# На посту нет собеседника перед камерой. Вера проверяет
	# лампочку линии, потом вслушивается, глядя дальше микрофона.
	var near:=hall.to_local(console.to_global(DIODE))
	var across:=Vector3(14.381,1.485,.448)
	var direct:=smoothstep(1.34,1.859,t)*(1.-smoothstep(2.199,2.728,t))
	var turn:=smoothstep(1.378,1.953,t)*(1.-smoothstep(2.252,2.865,t))
	var pause:=smoothstep(2.379,3.116,t)
	var level:=.95*(1.-smoothstep(2.38,2.933,t))
	var strain:=.24+.572*pause
	var blink:=Actor.blink_at(t,2.735)+Actor.blink_at(t,4.788)
	if answer:
		# Когда лампа погасла, Вера опускает глаза к журналу
		# и вслушивается, не оборачиваясь второй раз к пульту.
		near=Desk.Course.NODES.log+Vector3.UP*.057
		direct=smoothstep(.864,1.386,t)*(1.-smoothstep(1.857,2.383,t))
		turn=smoothstep(.892,1.483,t)*(1.-smoothstep(1.907,2.546,t))
		level=smoothstep(.1,.62,t)*(1.-smoothstep(2.87,3.27,t))
		strain=.487+.352*smoothstep(.417,1.383,t)
		blink=Actor.blink_at(t,1.115)
	girl.play(t,SIZE,1.55,across,Vector3(-.157-.055*listen,.063*at,.05*at),level,true)
	var gaze:=girl.sweep(across,near,turn)
	var look:=girl.sweep(across,near,direct)
	var mood:=Vector3(.581*strain+.237*level,strain,-.417*strain)
	var tilt:=Vector3(.054*turn,(-.132 if not answer else .058)*turn,-.084*strain+.019*direct)
	girl.focus(t,gaze,level,look,mood,tilt,blink)
	girl.speak("v27" if answer else "v26",t-(.25 if answer else .04))
	var head:=to_local(girl.person.head.to_global(Vector3(0.,.068,-.099)))
	var palm:Vector3=to_local(girl.person.head.to_global(Vector3(.154,.091,.013)))
	var press:=1. if answer else smoothstep(1.66,2.654,t)
	girl.reach(1,Vector3(16.059,1.328,.875).lerp(palm,press),Vector3(.0,-1.,-.43),.39)
	var wrist:=head+Vector3(-.151,-.141+.008*sin(3.84*t),.084)
	girl.reach(0,wrist,Vector3(.22,-.92,.47),-.04)
	mic.rotation=Vector3(.0,-1.45,-.27)
	mic.position=girl.grip[0]+mic.basis.y*.111
	girl.close_on(0,mic.basis.y,22,.0,Vector3(.79,-.426,.65))
	cue.visible=t<2.74 and not answer
	var dolly:=smoothstep(0.,4.9,t) if movement else .41
	var eye0:=Vector3(15.865,1.677,.393) if not answer else Vector3(15.885,1.602,.704)
	var subject0:=head+Vector3(.0,-.026,.018) if movement else SIZE+Vector3(-.211,1.509,-.012)
	if not answer:
		frame(eye0+Vector3(.011,-.049,.174)*dolly,subject0,40.5,.23,3.13)
	else:
		frame(eye0+Vector3(-.034,.019,-.084)*dolly,subject0+Vector3(.0,.041,0.),46.7,.24,2.81)

func sample(shot:String,u:float,movement:bool)->void:
	var t:float=Sequence.TIME[shot]*u
	var cutaway:=shot=="other" and t<5.41 or shot=="silence" and t<3.51
	hall.visible=cutaway
	table.visible=not cutaway
	var move:=smoothstep(.0,1.,u) if movement else .47
	if cutaway:
		_operator(t,shot=="silence",movement)
	else:
		passenger.visible=shot=="other"
		_hand(t if shot=="bell" else t+(2.18 if shot=="pickup" else 8.29))
		match shot:
			"bell":
				var start:=Vector3(-.714,.165,1.114)
				var door:=Phone.FAR+Vector3(-.103,-.015,.189)
				frame(Phone.FAR+start+Vector3(.346,-.087,-.106)*move,door,43.,.144,2.46)
			"pickup":
				var turn:=smoothstep(.0,1.62,t) if movement else .4
				if t<2.85:
					frame(Phone.FAR+Vector3(.058,.113,.875)+Vector3(-.175,.028,.039)*turn,Phone.FAR+Vector3(-.112,.045,.212),38.,.137,2.12)
				else:
					frame(Phone.FAR+Vector3(-.214,.095,.592)+Vector3(.067,-.035,-.086)*move,Phone.FAR+Vector3(-.011,.029,.168),32.,.32,3.04)
			"other":
				var tip:=smoothstep(5.41,8.26,t) if movement else .41
				frame(Vector3(-.163,2.568,-6.147)+Vector3(.074,-.068,.038)*tip,Phone.FAR+Vector3(-.592,.146,.707),38.,.72,3.07)
			"silence":
				var away:=smoothstep(3.51,8.48,t) if movement else .5
				frame(Vector3(-.108,2.47,-5.999)+Vector3(.12,.068,.627)*away,Vector3(-.1,2.25,1.01),51.,1.5,1.45)
	lens.look_at_from_position(eye,subject,Vector3.UP)
	lens.fov=field
