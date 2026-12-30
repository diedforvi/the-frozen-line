extends RefCounted
## Атлас собственной хвои. Каждая лапа имеет вид сверху и силуэт сбоку.
## Внутри выреза сохраняются просветы, а снег образует общие шапки на
## нескольких побегах. Генератор нужен при подготовке ресурса, вне игры.
const SIDE:=384
const CELLS:=4
const BORDER:=12
const WILLOW:=12
const BARK:=13
const BIRCH:=14
const BRUSH:=15
const GREENS:=[Color("163c35"),Color("335847"),Color("2d4d40"),Color("456451")]
var rng:=RandomNumberGenerator.new()
var sample:=FastNoiseLite.new()
var paper:=PackedColorArray()
var blanket:=PackedFloat32Array()
var tile:=0
var broad:=false
var profile:=false
var snow:=0.
var green:=Color()

func make() -> Image:
	var atlas:=Image.create(SIDE*CELLS,SIDE*CELLS,false,Image.FORMAT_RGBA8)
	sample.seed=906378
	sample.frequency=.176
	sample.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	sample.fractal_octaves=3
	paper.resize(SIDE*SIDE)
	blanket.resize(SIDE*SIDE)
	for id in 16:
		tile=id
		rng.seed=895612+id*233
		paper.fill(Color.TRANSPARENT)
		blanket.fill(0.)
		match id:
			BARK,BIRCH: _bark(id==BIRCH)
			WILLOW: _twig()
			BRUSH: _brush()
			_:
				broad=bool(id%2)
				profile=id>=6
				snow=[.16,.592,1.][int((id%6)/2)]
				green=GREENS[(id*5+2)%4]
				_needle_pad()
				_dust()
		var ox:=(id%4)*SIDE
		var oy:=int(id/4)*SIDE
		for j in SIDE:
			for i in SIDE:
				atlas.set_pixel(ox+i,oy+j,paper[j*SIDE+i])
	atlas.fix_alpha_edges()
	return atlas

func _ink(a:Vector2,b:Vector2,r:float,s:float,tone:Color) -> void:
	var p:=a*SIDE
	var q:=b*SIDE
	var d:=q-p
	var inv:=1./maxf(.001,d.length_squared())
	var bound:=maxf(r,s)+.47
	var low:=maxi(BORDER,floori(minf(p.y,q.y)-bound))
	var high:=mini(SIDE-BORDER,ceili(maxf(p.y,q.y)+bound))
	var left:=maxi(BORDER,floori(minf(p.x,q.x)-bound))
	var right:=mini(SIDE-BORDER,ceili(maxf(p.x,q.x)+bound))
	for y in range(low,high+1):
		var dy:=float(y)-p.y
		var yy:=y*SIDE
		for x in range(left,right+1):
			var dx:=float(x)-p.x
			var u:=clampf((dx*d.x+dy*d.y)*inv,0.,1.)
			var w:=lerpf(r,s,u)
			var ex:=dx-u*d.x
			var ey:=dy-u*d.y
			var l:=ex*ex+ey*ey
			if l>(w+.47)*(w+.47):continue
			var strength:=clampf(w+.47-sqrt(l),0.,1.)
			var old:=paper[yy+x]
			if old.a==0.:
				paper[yy+x]=Color(tone,strength)
			else:
				var next:=old.lerp(tone,strength)
				next.a=maxf(strength,old.a)
				paper[yy+x]=next

func _clot(p:Vector2,radius:float,spread:float=1.) -> void:
	var q:=p*SIDE
	var r:=radius*SIDE
	var rx:=r*spread
	var ry:=r*(.653 if profile else .886)
	var start:=maxi(BORDER,floori(q.x-rx))
	var end:=mini(SIDE-BORDER,ceili(q.x+rx))
	var near:=maxi(BORDER,floori(q.y-ry))
	var far:=mini(SIDE-BORDER,ceili(q.y+ry))
	for y in range(near,far+1):
		var v:=(y-q.y)/ry
		var off:=y*SIDE
		for x in range(start,end+1):
			var u:=(x-q.x)/rx
			var d:=1.-u*u-v*v
			if d<0.:continue
			var h:=sqrt(d)*r
			var prev:=blanket[off+x]
			var edge:=maxf(0.,2.74-absf(prev-h))
			blanket[off+x]=maxf(prev,h)+edge*edge*.091

func _dust() -> void:
	var cool:=Color("63788c")
	var bright:=Color("f2f6f7")
	for y in range(BORDER,SIDE-BORDER+1):
		for x in range(BORDER,SIDE-BORDER+1):
			var i:=y*SIDE+x
			var peak:=blanket[i]
			if peak<=0.:continue
			var speck:=sample.get_noise_2d(x,y)
			var rough:=sample.get_noise_2d(x*4.77,y*4.77)
			var h:=peak+2.6*speck+1.55*rough
			if h<=.28: continue
			var gx:=(blanket[i-1]-blanket[i+1])*.341
			var gy:=(blanket[i-SIDE]-blanket[i+SIDE])*.341
			var n:=Vector3(gx,gy,.93).normalized()
			var lit:=n.dot(Vector3(-.278,-.479,.832))
			var vol:=smoothstep(.0,19.,h)
			var value:=clampf(.22+lit*.494+.211*vol+speck*.136+rough*.124,0.,1.)
			if profile:value=clampf(value+.065-.14*maxf(0.,n.y),0.,1.)
			var tone:=cool.lerp(bright,value)
			var mix_in:=smoothstep(.28,2.38,h)
			var old:=paper[i]
			paper[i]=old.lerp(tone,mix_in) if old.a>.01 else Color(tone,mix_in)

func _spray(a:Vector2,d:Vector2,scale:float,red:float) -> void:
	var cross:=d.orthogonal()
	var tone:=green.lerp(Color("638267"),red*.573)
	var end:=a+d*scale
	_ink(a,end,1.226,.548,tone.darkened(.324))
	for k in 14:
		var ratio:=float(k)/14.
		var size:=scale*rng.randf_range(.143,.351)*(.911+.329*sin(3.14*ratio))
		var sign:float=1. if k%2 else -1.
		var b:=a.lerp(end,ratio)
		var c:=b+(d*(.464+.533*ratio)+cross*sign*(1.-ratio*.397))*size
		_ink(b,c,rng.randf_range(.782,1.22),rng.randf_range(.267,.588),
			tone.lightened(rng.randf_range(-.219,.14)))

func _twiglet(a:Vector2,b:Vector2,arc:float,load_amount:float) -> void:
	var length:=a.distance_to(b)
	var last:=a
	var drift:=rng.randf_range(.012,.036)
	var viable:=rng.randf()
	var snow_scale:=rng.randf_range(.737,1.276)
	var n:=clampi(int(length*49.),5,23)
	var green_depth:=rng.randf_range(.053,.629)
	for i in range(1,n+1):
		var t:=float(i)/n
		var bend:=sin(PI*t)*arc
		var pt:=a.lerp(b,t)+Vector2(-bend*.187,bend)
		var axis:=(pt-last).normalized()
		var side:=axis.orthogonal()
		_ink(last,pt,2.21-1.355*t,1.781-1.291*t,green.darkened(.361))
		for s:int in [-1,1]:
			var arc2:=rng.randf_range(.518,1.095)*(1.-.553*t)
			var direction:=(axis+side*(arc2*s)).normalized()
			var start:=pt.lerp(last,rng.randf_range(.01,.631))
			var span:=rng.randf_range(.034,.091)*(1.-.416*t)
			_spray(start,direction,span,green_depth*(.256+.818*t))
		# В снежной шапке остаются живые концы лап.
		if t<.881 and viable<load_amount+.179*sin(t*7.+length*5.):
			var f:=(1.-t*.493)*(.73+.569*load_amount)*snow_scale
			var q:=pt+Vector2(0.,-drift if profile else -.006)
			_clot(q,rng.randf_range(.018,.049)*f,rng.randf_range(.831,1.138))
			if i%2==0:
				_clot(q+side*rng.randf_range(-.039,.039),rng.randf_range(.012,.027)*f)
		last=pt

func _axis(t:float) -> Vector2:
	var x:=.015+t*.914
	var y:=.493+.019*sin(t*6.+tile*1.713)+.012*sin(t*17.+3.81*tile)
	if profile:
		y+=.116*t+.055*sin(PI*t)-.166
	return Vector2(x,y)

func _needle_pad() -> void:
	var last:=_axis(0.)
	for j in 17:
		var t:=(j+1.)/17.
		var p:=_axis(t)
		_ink(last,p,5.08-3.911*t,4.637-3.83*t,Color("503e30"))
		_ink(last-Vector2(0.,.004),p-Vector2(0.,.004),2.441-2.*t,2.153-1.927*t,Color("77634b"))
		last=p
	for j in 15:
		var step:=.037+j*.059
		for sign:int in [-1,1]:
			var t:=step+rng.randf_range(-.024,.027)
			if not broad and j in [0,4,11] and sign==(1 if j%2==0 else -1):continue
			var w:=sin((.164+.865*t)*PI)
			var span:=pow(maxf(w,.0),.913)*rng.randf_range(.51,.991)
			var a:=_axis(t)
			var b:=a+Vector2((.117+.081*span)*rng.randf_range(.633,1.451),span*sign*.459)
			var arc:=rng.randf_range(.026,.109)*sign
			if profile:
				# Свисающие вторичные веточки и верхние светлые побеги.
				b.y=a.y+span*(.514 if sign>0 else -.223)
				b.x=a.x+(.057+.17*span)*rng.randf_range(.445,1.361)
				arc=sign*rng.randf_range(-.036,.055)
			b.x=minf(b.x,.946)
			b.y=clampf(b.y,.076,.923)
			var load_amount:=snow*(1.008 if sign<0 or not profile else .216)
			_twiglet(a,b,arc,load_amount)
			if t<.886 and rng.randf()<snow+.13:
				var pad:=(.021+snow*.024)*rng.randf_range(.76,1.478)
				_clot(a-Vector2(0.,.023 if profile else 0.),pad,1.622)

func _twig() -> void:
	var last:=Vector2(.016,.497)
	for j in range(1,19):
		var t:=j/18.
		var pt:=Vector2(.016+t*.907,.494-.104*t+.042*sin(4.713*t))
		_ink(last,pt,7.53-6.777*t,7.115-6.619*t,Color("584437"))
		_ink(last-Vector2(0.,.011),pt-Vector2(0.,.011),2.5-t*2.,1.966-t*1.619,Color("baada0"))
		if j%4!=0:
			var dir:=Vector2(rng.randf_range(.04,.264),rng.randf_range(.089,.382)*(1. if j%2 else -1.)).limit_length(1.015-t)
			var start:=pt
			for i in 8:
				var k:=(i+1.)*.125
				var q:=pt+dir*k+Vector2(.017*sin(TAU*k+t*5.),-.025*sin(PI*k))
				_ink(start,q,2.117-1.331*k,1.811-1.265*k,Color("685244"))
				_ink(start-Vector2(0.,.005),q-Vector2(0.,.005),1.105-.437*k,.78-.351*k,Color("b8c2c3"))
				var shoot:=q+dir.rotated((.7 if i%2 else -.61))*.397
				_ink(q,shoot,1.047,.368,Color("897666"))
				_ink(shoot,shoot+dir*.194,.744,.201,Color("c4d2d7"))
				if rng.randf()<.82:
					_clot(q-Vector2(0.,.013),rng.randf_range(.008,.025),1.417)
				start=q
		if rng.randf()<.89:_clot(pt-Vector2(0.,.022),rng.randf_range(.021,.036),1.396)
		last=pt
	_dust()

func _bark(white:bool) -> void:
	for y in SIDE:
		for x in SIDE:
			var speck:=sample.get_noise_2d(x*1.47,y*1.128)
			var joint:=sample.get_noise_2d(x*.089,y*.061)
			var stripe:=sample.get_noise_2d(.537*x+joint*4.33,.142*y)
			var tone:Color
			if white:
				var crack:=sample.get_noise_2d(x*.107,y*.937+joint*1.775)
				tone=Color("dfdcd2").lerp(Color("757265"),clampf(.17*speck+.081*joint+.976*maxf(0.,crack),0.,1.))
			else:
				var fissure:=smoothstep(.034,.267,absf(stripe+.229*joint))
				var grain:=clampf(.26+joint*.47+speck*.342+stripe*.197+.234*fissure,0.,1.)
				tone=Color("372b24").lerp(Color("aa8870"),grain)
			paper[y*SIDE+x]=tone
	if white:
		for i in 94:
			var p:=Vector2(rng.randf(),rng.randf())
			_ink(p,p+Vector2(rng.randf_range(.017,.168),rng.randf_range(-.013,.009)),
				rng.randf_range(.665,3.376),.449,Color("4c453e"))

func _brush() -> void:
	for i in 113:
		var h:=rng.randf_range(.243,.923)
		var foot:=Vector2(rng.randf_range(.071,.929),.983)
		var hue:=Color("6d5341").lerp(Color("d2b37e"),rng.randf())
		var tail:=rng.randf_range(-.311,.313)
		var last:=foot
		for j in 6:
			var t:=(j+1.)/6.
			var cur:=foot+Vector2(t*t*tail,-h*t)
			_ink(last,cur,1.67-.866*t,1.441-1.19*t,hue)
			if j>=4 and i%3==0:
				_ink(cur,cur+Vector2(.013,-.034),2.832,.21,Color("af8353"))
				_clot(cur,.011)
			last=cur
	_dust()
