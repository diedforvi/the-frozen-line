extends Node3D
## Два собеседника. Координаты отсчитываются от подбородка,
## положительный Z направлен к зрителю. Веки, взгляд, губы и брови
## движутся независимо, голова поворачивается вокруг основания черепа.
const G=preload("res://story/reels/props.gd")
const Z=Vector3.BACK
const R=Vector3.RIGHT
const U=Vector3.UP
const SKIN=Color("#d49a7e")
const LIP=Color("#a95f54")
const BEARD=Color("#76706a")
const WOOL=Color("#363b3e")
const PROFILE=[
	[-.003,.009,.071,.047],[.002,.028,.083,.01],[.012,.045,.089,-.018],
	[.024,.056,.087,-.034],[.038,.064,.089,-.047],[.061,.069,.086,-.072],
	[.083,.073,.082,-.095],[.095,.075,.08,-.102],[.109,.076,.084,-.107],
	[.127,.074,.082,-.106],[.15,.073,.078,-.1],[.168,.069,.069,-.091],
	[.185,.06,.054,-.076],[.198,.044,.035,-.054],[.206,.024,.014,-.033],
	[.209,.008,-.002,-.018]]
var elder:=false
var young:=false
var lids:Array[Node3D]=[]
var brows:Array[Node3D]=[]
var pupils:Array[Node3D]=[]
var mouth:Node3D
var lip:Node3D
var skin:=SKIN
var hair:=BEARD

func sculpt(boris:bool,daughter:=false) -> void:
	elder=boris
	young=daughter
	skin=Color("#c68d70") if elder else Color("#dcaa8e")
	hair=BEARD if elder else Color("#5b5048")
	if young:
		hair=Color("#753f26")
		skin=Color("#e8ae91")
	_face()
	_expression()
	_hair()

func _profile(y:float) -> Vector3:
	var i:=0
	while i<PROFILE.size()-2 and y>PROFILE[i+1][0]:
		i+=1
	var p:=PackedVector3Array()
	for j in range(i-1,i+3):
		var a:Array=PROFILE[clampi(j,0,PROFILE.size()-1)]
		p.append(Vector3(a[1],a[2],a[3]))
	var t:=inverse_lerp(float(PROFILE[i][0]),float(PROFILE[i+1][0]),y)
	return p[1].cubic_interpolate(p[2],p[0],p[3],t)

func _fall(x:float,y:float) -> float:
	return exp(-x*x-y*y)

func _shape(x:float,y:float) -> float:
	var a:=absf(x)
	var cheek:=_fall((a-.042)/.021,(y-.078)/.016)
	var socket:=_fall((a-.033)/.018,(y-.096)/.011)
	var arch:=_fall((a-.029)/.024,(y-.111)/.009)
	var bridge:=_fall(a/.0105,(y-.082)/.029)
	var point:=_fall(a/.0119,(y-.068)/.0102)
	var nostril:=_fall((a-.012)/.0058,(y-.063)/.0059)
	var fold:=_fall((a-.021+(y-.055)*.46)/.0035,(y-.05)/.016)
	var chin:=_fall((a-.005)/.02,(y-.014)/.009)
	var hollow:=_fall((a-.015)/.022,(y-.026)/.006)
	var lip_ridge:=_fall(a/.021,(y-.04)/.005)
	return (.006*cheek-.005*socket+.003*arch+.016*bridge+.013*point
		+.009*nostril-(.003 if elder else (.0002 if young else .0013))*fold+.002*chin
		-.0019*hollow+.002*lip_ridge)

func _z(x:float,y:float) -> float:
	var p:=_profile(y)
	var width:=p.x*(1.042 if elder else .995)
	return (p.y+p.z)*.5+(p.y-p.z)*.5*pow(maxf(0.,1.-pow(absf(x/width),2.36)),.402)+_shape(x,y)

func _face() -> void:
	var b:=G.new()
	var rows:=79
	var cols:=76
	for j in rows:
		var y:=lerpf(-.003,.209,float(j)/(rows-1))
		var p:=_profile(y)
		var width:=p.x*(1.042 if elder else .995)
		for i in cols:
			if i>cols/2:
				var peer:=(j+1)*cols-i
				var sample:=b.verts[peer]
				b._put(Vector3(-sample.x,sample.y,sample.z),R,b.paint[peer])
				continue
			var a:=TAU*i/cols
			var x:=width*signf(sin(a))*pow(absf(sin(a)),.849)
			var z:float=(p.y+p.z)*.5+(p.y-p.z)*.5*signf(cos(a))*pow(absf(cos(a)),.804)
			var tone:=skin
			if cos(a)>0.:
				var dx:=absf(x)
				z+=_shape(x,y)
				tone=skin.lerp(Color("#b26959"),clampf(.42*_fall((dx-.046)/.023,(y-.072)/.013)
					+.52*_fall(dx/.016,(y-.066)/.018),0.,1.))
				tone=tone.lerp(Color("#836152"),.42*_fall((dx-.031)/.022,(y-.09)/.009))
				var stubble:=1.-smoothstep(.021,.055,y-dx*.29)
				if not young:tone=tone.lerp(hair,.24*stubble)
			b._put(Vector3(x,y,z),R,tone)
		if j>0:b._bridge((j-1)*cols,j*cols,cols)
	for j in rows:
		for i in cols/2+1:
			var across:=b.verts[j*cols+(i+1)%cols]-b.verts[j*cols+posmod(i-1,cols)]
			var along:=b.verts[mini(j+1,rows-1)*cols+i]-b.verts[maxi(j-1,0)*cols+i]
			var normal:=across.cross(along).normalized()
			b.norms[j*cols+i]=normal
			if i>0 and i<cols/2:b.norms[(j+1)*cols-i]=Vector3(-normal.x,normal.y,normal.z)
	for side in [-1.,1.]:
		var rot:=Basis(U,-.47*side)*Basis(Z,-.18*side)
		b.round_part(Vector3(.075*side,.083,.005),Vector3(.012,.029,.018),
			skin.darkened(.07),16,10,rot)
		b.round_part(Vector3(.078*side,.084,.01),Vector3(.006,.018,.014),
			skin.darkened(.2),16,10,rot)
		b.round_part(Vector3(.076*side,.062,.007),Vector3(.008,.009,.008),skin,14,9)
		var nostril:=Vector3(.0109*side,.0615,_z(.0109,.0615))
		b.round_part(nostril,Vector3(.00321,.00151,.002),Color("#673f38"),14,8,Basis(Z,.325*side))
		for k in (0 if young else 2):
			var line:=[]
			for i in 12:
				var x:float=side*(.018+i*.00282)
				var y:=.088-.0026*k-.00295*sin(PI*i/11.)+.001*i/11.
				line.append(Vector3(x,y,_z(x,y)+.00013))
			b.fiber(line,.00067 if elder else .00038,skin.darkened(.174))
		if elder:
			var wrinkle:=[]
			for i in 9:
				var x:float=side*(.017+i*.00189)
				var y:=.061-i*.0038
				wrinkle.append(Vector3(x,y,_z(x,y)))
			b.fiber(wrinkle,.00053,skin.darkened(.182))
	for j in (3 if elder else (0 if young else 2)):
		var line:=[]
		for i in 25:
			var x:float=(i-12)*(.0033-j*.00058)
			var y:=.128+j*.0057+.00117*sin(i*.27+j*1.19)+.00082*cos(i*.37+j*.53)+.00041*sin(i*1.3-j*.9)
			line.append(Vector3(x,y,_z(x,y)))
		b.fiber(line,.00054 if elder else .00039,skin.darkened(.102))
	b.join(self,G.SKIN)

func _expression() -> void:
	for s in [-1.,1.]:
		var y:=.096
		var point:=Vector3(s*.0325,y,_z(.0325,y)+.00042)
		var base:=G.pivot(self,point,Basis(U,s*.37)*Basis(Z,s*.033))
		var lid:=G.pivot(base)
		lids.append(lid)
		var b:=G.new()
		b.round_part(Vector3(0.,0.,.0009),Vector3(.0146,.00564,.0032),Color("#af9f8e"),24,12)
		for sign_y in [-1.,1.]:
			var line:=[]
			var arc:=[]
			for i in 16:
				var t:=PI*i/15.
				var p:=Vector3(.0158*cos(t),sign_y*.005*sin(t),.0005+.0024*sin(t))
				line.append(p)
				arc.append(p+Vector3(0.,sign_y*.0014,-.00042))
			b.cord(arc,.00153,skin.darkened(.13),7)
			b.cord(line,.00087 if sign_y>0. else .00051,Color("#71453a"))
		b.join(lid,G.SKIN,false)
		var pupil:=G.pivot(lid,Vector3(0.,0.,.004))
		pupils.append(pupil)
		b=G.new()
		b.disc(Vector3.ZERO,.0053,.00043,Color("#283035"))
		b.disc(Z*.00027,.00462,.00039,Color("#577074") if elder else Color("#665339"))
		b.disc(Z*.00054,.00331,.00035,Color("#101820"))
		b.join(pupil,G.PAINT,false)
		b=G.new()
		b.round_part(Vector3(-.00164,.00145,.0011),Vector3.ONE*.00074,Color("#fff5db"))
		b.join(pupil,G.LIT,false)
		var brow:=G.pivot(self,Vector3(s*.032,.112,0.))
		brows.append(brow)
		b=G.new()
		for k in 4:
			var line:=[]
			for i in 11:
				var x:float=(.012+i*.00424+.0021*k)*s
				var h:=.113+(.0041 if elder else .0026)*sin(PI*i/10.)-.006*i/10.
				var dy:=h-.112+.000974*k+.00071*sin(i+k)
				line.append(Vector3(x-s*.032,dy,_z(x,h)+.00129))
			for i in 10:
				var tint:=hair.darkened(.253-.051*k)
				var w:=.00167 if elder else .0012
				b.tube(line[i],line[i+1],w*(1.-absf(i*.103-.391)),
					w*(1.-absf(i*.103-.286)),tint,7,false)
		b.join(brow,G.CLOTH,false)
	var upper:=G.new()
	upper.round_part(Vector3(0.,.041,.0906),Vector3(.021,.003,.00353),LIP,24,12)
	for s in [-1.,1.]:
		upper.round_part(Vector3(.008*s,.042,.0904),Vector3(.012,.0026,.0023),
			LIP.lightened(.05),20,8,Basis(Z,-.121*s))
	upper.join(self,G.SKIN,false)
	mouth=G.pivot(self,Vector3(0.,.039,.0896))
	var gap:=G.new()
	gap.round_part(Vector3.ZERO,Vector3(.0214,.00137,.0028),Color("#402a29"),24,10)
	gap.join(mouth,G.SKIN,false)
	lip=G.pivot(self,Vector3(0.,.036,.0896))
	var lower:=G.new()
	lower.round_part(Vector3.ZERO,Vector3(.0189,.00291,.0036),LIP.lightened(.071),24,9)
	lower.join(lip,G.SKIN,false)
	if elder:
		var whiskers:=G.new()
		for s in [-1.,1.]:
			for j in 17:
				var t:=float(j)/16.
				var x:float=(.001+t*.024)*s
				var y:=.056-.0052*t-.002*t*t
				var p:=Vector3(x,y,_z(x,y)+.0003)
				var q:=Vector3(x+s*(.003+.006*t),y-.014-.002*t,_z(x,y-.009)+.003)
				var tint:=hair.lightened(.04+.145*absf(sin(j*.94)))
				whiskers.tube(p.lerp(q,.41)+Z*.003,q,.0026,.00051,tint)
				whiskers.tube(p,p.lerp(q,.42)+Z*.003,.0015,.00262,tint)
		whiskers.join(self,G.CLOTH)
	elif young:
		var smile:=G.new()
		for s in [-1.,1.]:
			var line:=[]
			for i in 9:
				var p:=i/8.
				line.append(Vector3((.011+p*.013)*s,.0388+p*p*.005,.0915-p*.002))
			smile.cord(line,.00119,Color("#9a514a"))
		smile.join(self,G.SKIN,false)
	else:
		var wire:=G.new()
		var tone:=Color("#887160")
		for s in [-1.,1.]:
			var c:=Vector3(.034*s,.095,.0864)
			var rims:=Basis(U,.17*s)*Basis(R,-.036)
			for i in 64:
				var a:=TAU*i/64.
				var b:=TAU*(i+1)/64.
				wire.tube(c+rims*Vector3(.027*cos(a),.0195*sin(a),0.),
					c+rims*Vector3(.027*cos(b),.0195*sin(b),0.),.00127,.00127,tone,7,false)
			wire.cord([Vector3(s*.0605,.10,.082),Vector3(s*.068,.10,.078),
				Vector3(s*.079,.104,.0),Vector3(s*.081,.094,-.018)],.00176,tone)
			G.veil(self,c+Z*.0007,.039,.028,Color(.73,.88,.94,.13),rims,2)
		wire.cord([Vector3(-.009,.101,.087),Vector3(0.,.105,.091),Vector3(.009,.101,.087)],.0013,tone)
		wire.join(self,G.STEEL,false)

func _lock(a:float,t:float,outer:float) -> Vector3:
	var h:float=(.097+.056*cos(a)+(.022 if elder else (.001 if young else .017))
		-.02*pow(absf(sin(a)),1.6)+.0027*sin(5.*a)+.0018*cos(9.*a))
	h=lerpf(.092,h,smoothstep(.03,.82,cos(a))) if cos(a)>.0 else lerpf(.091,h,-cos(a))
	var y:float=lerpf(h,.209,t)
	var p:=_profile(y)
	var d:=.0049+.009*sin(t*PI*.72)*(.81+.24*cos(a))
	var x:=signf(sin(a))*pow(absf(sin(a)),.849)*(p.x*(1.042 if elder else 1.)+d+outer)
	var z:float=(p.y+p.z)*.5+((p.y-p.z)*.5+d+outer)*signf(cos(a))*pow(absf(cos(a)),.804)
	return Vector3(x-.009*t*t,y+t*(d+outer),z)

func _hair() -> void:
	var b:=G.new()
	var count:=64
	for j in 17:
		for i in count:
			var a:=TAU*i/count
			var p:=_lock(a,j/16.,0.)
			var norm:=(p-Vector3(0.,.122,-.015)).normalized()
			var gray:=.0 if young else .46*absf(sin(a))*pow(1.-j/16.,1.4)
			var shade:=hair.darkened(.13+.06*sin(a*7.))
			b._put(p,norm,shade.lerp(Color("#afa598"),gray))
		if j>0:b._bridge((j-1)*count,j*count,count)
	b._cap(16*count,count,Vector3(-.009,.222,-.01),1.,hair)
	for i in 66:
		var a:=TAU*i/66.
		var strand:=[]
		for j in 9:
			var t:=float(j)/8.
			var arc:=a-t*(.41+.08*sin(i*1.94))
			strand.append(_lock(arc,t*(.51+.27*sin(i*3.1)),.00068))
		b.fiber(strand,.00134+.00023*cos(1.7*i),hair.darkened(.083+.054*cos(i*4.3)),6)
	for s in [-1.,1.]:
		b.round_part(Vector3(.075*s,.108,.023),Vector3(.0074,.031,.011),hair,15,11,Basis(R,.225))
	if young:
		for s in [-1.,1.]:
			b.offset=Vector3(.07*s,.088,-.005)
			b.loft([[-.182,.016,.028,.052],[-.145,.021,.047,.051],
				[-.102,.032,.052,.014],[-.071,.029,.056],[.017,.02,.055,.014],
				[.06,.021,.061],[.096,.013,.043,-.004,-.027*s]],hair,18,.003)
			b.offset=Vector3.ZERO
			for i in 6:
				var x:float=(.062+.004*i)*s
				b.cord([Vector3(x,.147,.044),Vector3(x+.004*s,.097,.052),
					Vector3(x+.006*s,.024,.044),Vector3(x,-.033,.069),
					Vector3(x-.006*s,-.076,.105)],.0026,hair.lightened(.023*i),7)
		var cap:=G.new()
		var navy:=Color("#335675")
		cap.loft([[.138,.087,.094,-.006],[.145,.092,.102,-.007],
			[.176,.091,.109,-.011],[.213,.086,.093,-.012],
			[.245,.067,.067,-.022],[.264,.017,.024,-.023]],navy,32,.003)
		cap.loft([[.129,.085,.097,-.006],[.133,.096,.105,-.006],
			[.173,.095,.105,-.006],[.178,.09,.102,-.006]],
			navy.lightened(.101),36,.001)
		for j in 59:
			var a:=TAU*j/59.
			cap.tube(Vector3(.095*sin(a),.134,.105*cos(a)-.006),
				Vector3(.096*sin(a),.174,.105*cos(a)-.006),.0025,.0029,navy,6)
		cap.round_part(Vector3(.0,.277,-.024),Vector3.ONE*.033,navy.lightened(.14),17,10)
		cap.join(self,G.CLOTH)
	b.join(self,G.HAIR)

func act(time:float,glance:Vector2,speech:float,distress:float) -> void:
	var blink:=0.
	for when in ([.48,2.58,4.14,6.17,7.77,10.29] if elder else [.26,3.54,5.46,7.31,7.57,9.86]):
		blink=maxf(blink,1.-smoothstep(.016,.117,absf(time-when)))
	for i in 2:
		var side:=float(i*2-1)
		lids[i].scale.y=maxf(.078,(.839-.165*distress)*(1.-blink))
		pupils[i].position=Vector3(.0034*glance.x-side*.00079,.00162*glance.y,.004)
		brows[i].position.y=.112+distress*.0018+.0012*speech+.00042*sin(time*2.35+i)
		brows[i].rotation.z=-side*(.10*distress+.033*speech)
	var voiced:=absf(sin(time*12.32)+.41*sin(time*17.76+.32)+.24*sin(time*37.81))
	var gap:=.073 if young else clampf(voiced*.72*speech,0.,1.)
	mouth.scale=Vector3(.96-.219*gap,1.+2.61*gap,1.+gap*.51)
	mouth.position.y=.039-.0033*gap
	lip.position.y=.036-.0071*gap
	lip.scale.x=.99-.171*gap
