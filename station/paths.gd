extends "res://station/builder.gd"
## Сеть протоптанных троп предназначена для чтения с уровня глаз.
## Поленницы, козлы и фонари вынесены за середину проходов.
const OLIVE=Color("#545746")
const IVORY=Color("#eee1be")
const Plan=Course.Plan
const PACKED=preload("res://station/packed.gdshader")
const NARROW=Color("#71828a")
const TREAD=Color("#9daab3")
const GOLDEN=Color("#ffe3a2")
const PINE=Color("#344d44")
const NUT=Color("#684133")
const PLOUGH=Color("#974329")
const CABIN=Color("#70513e")
const FROST=Color("#dce8f3")
const FALL=Color("#a8b8c5")
const ROOFS=Color("#3c4642")
var tread=G.new()
var edge=G.new()
var trees:=[]
var deck:=[]
var old_state:=-1
var yard_fixtures:=[]
var yard_lights:=[]
var on:MeshInstance3D
var red:MeshInstance3D
var pendulum:Node3D
var flag_level:=0.
var flags:=[]
var course
var outside:=[]
var clock:=.0
static var dust:ShaderMaterial

func install(parent:Node3D,local) -> void:
	course=local
	flag_level=1. if course.state.yard else .0
	if Kit.ready("yard"):
		shell=Kit.restore("yard",parent,self)
		tick(0.,0.)
		return
	start(parent,"Двор и тропа обходчика")
	rng.seed=341689
	_routes()
	_drifts()
	_front()
	_junction()
	_yard()
	_path()
	_woods()
	finish()
	if not dust:
		dust=ShaderMaterial.new()
		dust.shader=PACKED
	var traces=tread.node(shell,dust,false)
	traces.visibility_range_end=73.
	var banks=edge.node(shell,null,true)
	banks.visibility_range_end=93.
	Kit.record("yard",shell,self,LINKS+["yard_fixtures","yard_lights","on","red","pendulum","trees","deck","outside","flags"])
	tick(0.,0.)

func _routes() -> void:
	# Фасад, разворот к мастерской и выход через зал.
	_trail([[8.83,6.01],[10.61,4.52],[11.078,2.1],[12.324,.846]],2.04)
	_trail([[10.71,4.82],[11.75,6.407],[11.87,8.064],[13.96,9.52],[18.62,9.33],[22.313,7.77],[24.77,4.14],[24.918,.338],[24.264,-2.682],[26.01,-6.69]],2.047)
	_trail([[11.48,2.31],[11.07,.711],[11.171,-3.611],[11.884,-6.773],[15.42,-7.172],[18.477,-7.183],[20.265,-6.72],[22.132,-4.906],[24.293,-3.962],[25.973,-6.631]],2.415)
	_trail([[20.146,-1.408],[21.523,-1.42],[24.463,-2.638],[26.033,-6.633]],1.953)
	# За двором две другие дороги. К огонькам дома и на дальний пост.
	_trail([[24.499,-2.896],[26.219,-1.352],[29.848,.425],[31.386,2.254],[31.617,5.28],[32.464,6.467],[33.643,7.183]],2.18)
	_trail([[23.768,5.801],[27.291,6.284],[29.848,6.304],[32.451,6.816]],1.523)
	_trail([[11.89,-6.68],[11.692,-8.51],[12.192,-10.9],[14.877,-12.52],[18.193,-13.511],[20.631,-15.474],[22.85,-19.364],[23.143,-22.883],[25.31,-25.899],[27.117,-28.138],[28.727,-30.12],[29.829,-30.12]],1.932)
	_trail([[21.779,-5.367],[21.535,-7.885],[21.218,-10.24],[21.116,-13.424],[20.019,-16.08],[18.91,-18.589],[16.519,-19.118],[14.163,-20.71],[14.02,-22.252],[15.977,-22.244]],1.845)
	_trail([[14.41,-22.421],[13.18,-21.74],[11.63,-20.354],[8.704,-19.331]],1.741)
	_trail([[15.853,-24.053],[16.198,-27.471],[19.17,-28.493],[22.47,-27.075],[25.598,-26.44]],1.196)
	_trail([[28.893,-5.058],[31.99,-5.26],[34.393,-8.823],[34.24,-12.46],[32.076,-15.561],[31.799,-19.648],[31.04,-23.326],[30.543,-26.414],[28.2,-28.583]],1.419)

func _pt(v:Array) -> Vector3:
	return Vector3(v[0],.011,v[1])

func _trail(points:Array,width:float) -> void:
	var a:=Vector3.ZERO
	var aa:=Vector3.ZERO
	var b:=Vector3.ZERO
	var bb:=Vector3.ZERO
	var distance:=0.
	var step:=0
	var last:=Vector3.ZERO
	var n:=0
	var slices:=[]
	for i in points.size()-1:
		var x:=_pt(points[i])
		var z:=_pt(points[i+1])
		var count:=ceili(x.distance_to(z)/.489)
		for j in count:
			slices.append(x.cubic_interpolate(z,_pt(points[maxi(i-1,0)]),_pt(points[mini(points.size()-1,i+2)]),float(j)/count))
	slices.append(_pt(points.back()))
	for p in slices:
		var direction:Vector3=(slices[mini(n+1,slices.size()-1)]-slices[maxi(n-1,0)]).normalized()
		var lateral:=direction.cross(Vector3.UP)
		var l:Vector3=p+lateral*width*rng.randf_range(.466,.583)
		var r:Vector3=p-lateral*width*rng.randf_range(.456,.557)
		if n>0:
			_strip(a,l,last,p)
			_strip(r,b,p,last)
			distance+=last.distance_to(p)
		if distance>.606:
			var s:=1. if step%2==0 else -1.
			var turn:=Basis(Vector3.UP,atan2(-direction.x,-direction.z)+rng.randf_range(-.107,.11)+s*.082)
			_print(p+lateral*(s*.132+.124)+Vector3.UP*.004,turn)
			if width>1.82 and rng.randf()<.697:
				_print(p-lateral*(.416+s*.117)+Vector3.UP*.005,turn*Basis(Vector3.UP,PI+rng.randf_range(-.167,.167)))
			distance-=rng.randf_range(.52,.718)
			step+=1
		a=l
		b=r
		last=p
		n+=1

func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
	# Порядок обхода задан наружной линией. Цвет кодирует расстояние до середины.
	var start:int=tread.verts.size()
	for pos in [a,b,c,d]:
		tread.verts.append(pos)
		tread.norms.append(Vector3.UP)
		tread.paint.append(Color(1. if tread.verts.size()-start<=2 else 0.,.0,.0))
	tread.tris.append_array(PackedInt32Array([start,start+3,start+1,start,start+2,start+3]))

func _print(p:Vector3,rot:Basis) -> void:
	for row in [[.072,.083,.086],[-.062,.116,.147]]:
		var v:Vector3=p+rot.z*row[0]
		var count:=9
		var idx:int=tread.verts.size()
		for j in count+1:
			var theta:=TAU*j/count
			var pos:Vector3=v+rot*Vector3(row[1]*.726*cos(theta),.0,row[2]*.745*sin(theta))
			tread.verts.append(pos if j<count else v)
			tread.norms.append(Vector3.UP)
			tread.paint.append(Color(1. if j<count else .0,1.,.0))
		for j in count:tread.tris.append_array(PackedInt32Array([idx+count,idx+j,idx+(j+1)%count]))

func _drift(center:Vector3,w:float,h:float,depth:float,heading:float=.0,hard:bool=false) -> void:
	var count:=18
	var start:int=edge.verts.size()
	var rot:=Basis(Vector3.UP,heading)
	var phase:=rng.randf_range(-1.,1.)
	for k in 6:
		var arc:=k*.301
		var t:=sin(arc)
		for j in count:
			var a:=TAU*j/count
			var n:=Vector3(cos(a)*cos(arc),t,sin(a)*cos(arc))
			var rough:=1.+.117*sin(3.*a+phase)+.059*cos(4.*a+phase*2.)
			var off:=rot*(n*Vector3(w*rough,h*(1.+.069*cos(a*3.)),depth*rough))
			var normal:Vector3=rot*((n/Vector3(w,h,depth)).normalized())
			var point:=center+off-Vector3.UP*.084
			# Обрезаем насыпь у фундамента, чтобы снег не проходил через пол.
			if point.x>12.48 and point.x<20. and point.z> -4.85 and point.z<5.03:
				if center.x>=19.96:point.x=20.
				elif center.z< -4.8:point.z=-4.85
				else:point.z=5.03
			edge.verts.append(point)
			edge.norms.append(normal)
			edge.paint.append(FALL.lerp(SNOW,smoothstep(.0,.694,t)))
	if hard:solid(center+Vector3.UP*(h*.3),Vector3(w*1.215,h*1.217,depth*1.225),rot)
	for k in 5:
		for j in count:
			var a:=start+k*count+j
			var b:=start+k*count+(j+1)%count
			edge.tris.append_array(PackedInt32Array([a,b,b+count,a,b+count,a+count]))
	for j in range(1,count-1):edge.tris.append_array(PackedInt32Array([start+count*5,start+count*5+j,start+count*5+j+1]))

func _drifts() -> void:
	for r in [[14.34,5.32,2.25,.443,.719],[18.419,5.04,2.67,.66,1.421],
		[13.824,-5.02,1.53,.511,.961],[18.485,-5.036,2.67,.38,.841],
		[15.07,-9.489,1.91,.54,.902],[18.04,-9.89,2.58,.741,.948],
		[20.046,3.8,.798,.676,1.664],[20.15,1.228,.641,.441,1.137],
		[29.361,-6.29,1.84,.49,.465],[32.894,-8.713,.719,.542,1.316],
		[34.79,4.367,1.641,.671,1.195],[29.406,4.181,1.533,.41,.741],
		[19.35,-21.71,1.477,.418,1.126],[31.98,-28.343,1.735,.815,.96],
		[28.34,-32.198,.843,.474,.972],[14.32,-13.882,.76,.481,.56]]:
		_drift(Vector3(r[0],0.,r[1]),r[2],r[3],r[4],rng.randf_range(-.14,.11))
	# Снег у стен не препятствует проходу. Сад и дальние насыпи
	# выше сапога с собственными коллизиями ограничивают поляну.
	for r in [[20.331,14.73,3.866,1.112,3.791],[28.39,14.37,2.714,.874,3.981],
		[13.449,-16.737,1.43,.843,2.251],[22.928,-11.351,1.061,.723,2.913],
		[25.316,-16.925,2.267,.973,2.6],[27.995,-19.253,2.416,1.381,2.718],
		[36.296,-16.088,2.91,1.117,3.656],[35.212,-26.005,2.477,1.526,3.47],
		[38.337,-1.423,2.775,1.491,3.951],[23.145,-31.454,3.773,.838,1.986]]:
		_drift(Vector3(r[0],0.,r[1]),r[2],r[3],r[4],rng.randf_range(-.35,.35),true)
	for k in 27:
		var p:=Vector3(rng.randf_range(14.,42.),0.,rng.randf_range(-41.56,-37.72))
		if k<10:p=Vector3(rng.randf_range(40.74,43.214),0.,rng.randf_range(-38.03,20.746))
		elif k<18:p.z=rng.randf_range(19.561,25.79)
		_drift(p,rng.randf_range(2.,5.),rng.randf_range(1.01,2.75),rng.randf_range(2.4,4.98),rng.randf_range(-PI,PI),true)

func _boardwalk(a:Vector3,b:Vector3,width:float) -> void:
	var dir:=(b-a).normalized()
	var rot:=Basis(Vector3.UP,atan2(dir.x,dir.z))
	var span:=a.distance_to(b)
	var count:=ceili(span/.226)
	var step:=span/count
	for j in count:
		var q:=a+dir*(j+.5)*step+Vector3.UP*.021
		var size:=Vector3(width+rng.randf_range(-.034,.033),rng.randf_range(.046,.052),step-.009)
		var dye:=NUT.lerp(CHEST,rng.randf_range(.28,.831))
		wood.box(q,size,dye,rot)
		for s:int in [-1,1]:
			var edge_point:=q+rot.x*(width*.417*s)
			g.drum(edge_point+Vector3.UP*.027,.012,.007,IRON,7)
			if rng.randf()<.45:
				g.box(edge_point+rot.x*.054*s+Vector3.UP*.026,Vector3(.158,.014,step-.01),FROST,rot)
	for s:int in [-1,1]:
		var p:Vector3=(a+b)*.5+rot.x*(s*width*.517)
		wood.box(p,Vector3(.066,.107,span),BEAM,rot)
	solid((a+b)*.5+Vector3.UP*.012,Vector3(width,.068,span),rot)

func _fence(a:Vector3,b:Vector3,rickety:bool=false) -> void:
	var dir:=b-a
	var rot:=Basis(Vector3.UP,atan2(dir.x,dir.z))
	var count:=ceili(dir.length()/2.15)
	var step:=dir.length()/count
	for j in count+1:
		var p:=a+dir.normalized()*step*j+Vector3.UP*.608
		wood.box(p,Vector3(.146,1.223,.146),NUT,rot)
		g.box(p+Vector3.UP*.569,Vector3(.183,.082,.186),IRON,rot)
		g.ellipsoid(p+Vector3.UP*.636,Vector3(.119,.054,.121),SNOW,7,4)
		if j==count:continue
		var q:=p+rot.z*step*.5
		for h in [-.232,.328]:
			var r:=rot*Basis(Vector3.RIGHT,rng.randf_range(-.055,.052) if rickety else .0)
			wood.box(q+Vector3.UP*h,Vector3(.081,.143,step-.081),CHEST.darkened(rng.randf_range(.163,.412)),r)
			if h>.0:g.box(q+Vector3.UP*(h+.093),Vector3(.1,.058,step-.124),FROST,r)
		if not rickety:
			for k in 6:
				var stud:=q+rot.z*step*((k+.5)/6.-.5)-rot.x*.058
				wood.box(stud,Vector3(.046,.868,.113),NUT.lightened(.1),rot)
		else:wood.rod(p+Vector3.UP*.331+rot.x*.049,p+rot.z*step-Vector3.UP*.244+rot.x*.049,.072,NUT,.134)
	solid((a+b)*.5+Vector3.UP*.571,Vector3(.164,1.152,dir.length()+.087),rot)

func _stack(p:Vector3,facing:float,w:float,h:float) -> void:
	var rot:=Basis(Vector3.UP,facing)
	var count:=floori(w/.239)
	for j in floori(h/.212):
		for k in count:
			var q:Vector3=p+rot.z*(k-(count-1)*.5)*.24+Vector3.UP*(j*.208+.131)
			var r:=rng.randf_range(.106,.133)
			var end:=q-rot.x*rng.randf_range(.31,.466)
			wood.tube(q+rot.x*.339,end,r,r*.973,WALL.darkened(rng.randf_range(.13,.41)),9)
			wood.tube(end,end-rot.x*.008,r*.83,r*.82,CHEST.lightened(rng.randf_range(.09,.31)),9)
			wood.tube(end-rot.x*.007,end-rot.x*.011,r*.47,r*.422,CHEST,8)
	for s:int in [-1,1]:
		var post:=p+rot.z*s*w*.5
		wood.rod(post,post+Vector3.UP*(h+.1),.124,BEAM)
	wood.box(p+Vector3.UP*(h+.109),Vector3(1.165,.092,w+.176),WALL,rot*Basis(Vector3.BACK,.065))
	g.box(p+Vector3.UP*(h+.193),Vector3(1.218,.122,w+.225),SNOW,rot*Basis(Vector3.BACK,.065))
	solid(p+Vector3.UP*h*.5,Vector3(.807,h+.187,w+.091),rot)

func _lightpost(p:Vector3,yaw:float=.0,working:bool=true,short:bool=false) -> Vector3:
	var h:=2.912 if not short else 1.228
	var rot:=Basis(Vector3.UP,yaw)
	wood.box(p+Vector3.UP*h*.5,Vector3(.134,h,.134),NUT,rot)
	g.box(p+Vector3.UP*.266,Vector3(.192,.556,.188),TEAL,rot)
	solid(p+Vector3.UP*h*.5,Vector3(.185,h,.186))
	for level in [.107,.492,h-.275,h-.067]:
		g.box(p+Vector3.UP*level,Vector3(.204,.041,.197),BRASS,rot)
	var a:=p+Vector3.UP*h
	g.box(a,Vector3(.192,.121,.189),TEAL,rot)
	g.box(a+Vector3.UP*.081,Vector3(.212,.062,.201),SNOW,rot)
	var arm:=.67 if not short else .257
	g.rod(a-rot.x*arm-Vector3.UP*.107,a+rot.x*.14-Vector3.UP*.107,.076,IRON)
	g.rod(a-rot.x*arm*.766-Vector3.UP*.141,a-Vector3.UP*.435,.044,BRASS)
	var q:=a+rot*Vector3(-arm+.052,-.393,.0)
	var glass_size:=Vector3(.185,.282,.187)
	g.box(q,glass_size,Color("#93876d"),rot)
	var glow=G.new()
	glow.box(q,glass_size+Vector3.ONE*.014,Color("#ffdd94"),rot)
	for s:int in [-1,1]:
		g.box(q+Vector3.UP*.144*s,Vector3(.262,.031,.264),IRON,rot)
		for t in [-1,1]:
			g.box(q+rot*Vector3(.101*s,.0,.104*t),Vector3(.021,.307,.022),BRASS,rot)
	g.drum(q+Vector3.UP*.177,.196,.083,TEAL,8,.068)
	g.drum(q+Vector3.UP*.209,.164,.071,SNOW,8,.081)
	var cover=glow.node(shell,G.material(true),false)
	cover.visibility_range_end=66.
	var lamp:=bulb(q,1.824 if short else 2.722,3.664 if short else 5.103,Color("#ffcb85"),true)
	yard_fixtures.append([lamp,cover,working,lamp.light_energy])
	return a

func _board(label_text:String,at:Vector3,yaw:float,w:float,h:float,background:Color=TEAL,scale:float=.42) -> void:
	var rot:=Basis(Vector3.UP,yaw)
	wood.box(at,Vector3(w+.054,h+.046,.091),BEAM,rot)
	g.box(at+rot.z*.048,Vector3(w,h,.031),background,rot)
	g.box(at+Vector3.UP*(h*.5+.039),Vector3(w+.095,.063,.149),SNOW,rot)
	for s:int in [-1,1]:
		g.box(at+rot*Vector3(.0,(h*.5-.035)*s,.065),Vector3(w-.062,.009,.006),GOLD,rot)
		g.tube(at+rot.x*(w*.5-.069)*s+rot.z*.067,at+rot.x*(w*.5-.069)*s+rot.z*.077,.017,.017,BRASS,7)
	caption(label_text,at+rot.z*.074,h*scale,yaw,TRIM,32.,true)

func _front() -> void:
	# Узкий перрон и багажный настил обрамляют вход, но не занимают
	# резерв под технику и не меняют длину первой ходки с рюкзаком.
	_boardwalk(Vector3(11.727,.0,-3.872),Vector3(11.727,.0,4.413),1.265)
	_boardwalk(Vector3(13.962,0.,-7.068),Vector3(19.764,.0,-7.068),1.616)
	_boardwalk(Vector3(20.215,.0,-1.408),Vector3(22.638,.0,-1.408),1.614)
	_boardwalk(Vector3(24.698,.0,-3.792),Vector3(25.832,.0,-6.266),1.585)
	# На закруглении тупика висит связка старых маршрутных табличек.
	_lightpost(Vector3(12.732,.0,-5.373),.31)
	_board("МАСТЕРСКАЯ",Vector3(12.465,1.965,-5.598),-PI*.48,2.017,.394,MOSS,.368)
	_board("←     БАШНЯ",Vector3(12.478,1.48,-5.802),-PI*.48,1.684,.366,FASCIA,.374)
	_lightpost(Vector3(15.952,0.,8.492),-.449)
	_fence(Vector3(15.49,.0,7.752),Vector3(20.066,.0,7.74))
	_stack(Vector3(19.321,.0,6.73),PI*.5,2.871,1.31)
	_drift(Vector3(17.717,.0,7.586),2.518,.582,.641)
	# Транспортный ящик на салазках. Виден со стороны плавильни.
	_sled(Vector3(23.623,0.,10.081),-.87)

func _junction() -> void:
	_fence(Vector3(14.436,.0,-8.697),Vector3(18.779,.0,-8.713),true)
	_stack(Vector3(16.089,.0,-9.438),PI*.5,2.757,1.641)
	_lightpost(Vector3(19.273,.0,-8.655),1.41)
	_board("ДВОР   →",Vector3(19.138,1.831,-8.613),-1.339,1.361,.359,TEAL)
	# Развилка за поленницей. Тропа огибает мастерскую с двух сторон.
	_lightpost(Vector3(22.976,0.,-8.061),.461,false)
	_lightpost(Vector3(21.619,0.,-.032),-2.167,false)
	_fence(Vector3(22.108,.0,1.125),Vector3(22.174,.0,5.024),true)
	_drift(Vector3(21.932,0.,2.177),1.09,.482,1.557)
	_stack(Vector3(23.627,0.,-9.14),.381,2.441,1.704)

func _sled(p:Vector3,yaw:float) -> void:
	var rot:=Basis(Vector3.UP,yaw)
	for k in 6:
		wood.box(p+rot*Vector3(.0,.288,(k-2.5)*.216),Vector3(.884,.091,.199),CHEST.darkened(rng.randf_range(.032,.21)),rot)
	for s:int in [-1,1]:
		var a:=p+rot.x*s*.367
		wood.box(a+Vector3.UP*.163,Vector3(.082,.277,1.446),NUT,rot)
		g.box(a+Vector3.UP*.044,Vector3(.099,.047,1.597),IRON,rot)
		for j in 9:
			var start:=PI*.5*j/9.
			var end:=PI*.5*(j+1)/9.
			var v:=a+Vector3.UP*.351-rot.z*.771
			g.rod(v+rot*Vector3(.0,-cos(start)*.315,-sin(start)*.315),v+rot*Vector3(.0,-cos(end)*.315,-sin(end)*.315),.09,IRON,.038)
		wood.box(a+Vector3.UP*.462,Vector3(.069,.191,1.273),PLOUGH,rot)
	wood.box(p+rot*Vector3(.0,.357,-1.092),Vector3(.859,.066,.071),BRASS,rot)
	# С колеи сняты две буксы и цепь намотана на ось.
	for j in 2:
		var q:=p+rot*Vector3(.0,.574,(j-.5)*.487)
		g.tube(q-rot.x*.313,q+rot.x*.313,.212,.212,TEAL,12)
		for s:int in [-1,1]:
			var end:=q+rot.x*.335*s
			g.tube(end-rot.x*.031,end+rot.x*.031,.253,.254,IRON,17)
			g.tube(end-rot.x*.048,end+rot.x*.048,.134,.134,BRASS,12)
			g.tube(end-rot.x*.052,end+rot.x*.052,.082,.082,RUBBER,10)
		g.ellipsoid(q+Vector3.UP*.211,Vector3(.408,.113,.296),FROST,9,4)
	solid(p+Vector3.UP*.422,Vector3(.908,.892,1.44),rot)

func _yard() -> void:
	# Высокий старый фонарь отмечает середину двора. Нить вдоль
	# кромки двора уходит к жилому крыльцу с выключателем.
	var a:=_lightpost(Vector3(29.062,.0,-3.266),-.342)
	var b:=_lightpost(Vector3(32.345,.0,-.331),.423,false)
	var d:=_lightpost(Vector3(29.435,.0,4.027),-.035,false)
	_limits(a,b,true)
	_limits(b,d,true)
	_limits(d,Vector3(33.385,2.921,5.576),true)
	_limits(Vector3(30.58,3.349,-5.195),a,false)
	_fence(Vector3(33.582,0.,-.461),Vector3(35.664,0.,1.08),true)
	_fence(Vector3(35.664,0.,1.08),Vector3(35.944,0.,3.842))
	_fence(Vector3(25.599,0.,8.226),Vector3(30.103,0.,8.223))
	_fence(Vector3(30.103,0.,8.223),Vector3(30.163,0.,10.93),true)
	_stack(Vector3(30.856,.0,10.43),PI,2.638,1.544)
	_board("ОТПРАВЛЕНИЯ",Vector3(32.141,1.913,-.317),-1.812,1.984,.384,MOSS,.337)
	# Умывальник и корыто у дровницы.
	var vat:=Vector3(28.668,.374,7.665)
	wood.drum(vat,.293,.693,WALL,16,.339)
	for i in 16:
		var rot:=Basis(Vector3.UP,i*TAU/16.)
		wood.box(vat+rot.z*.311,Vector3(.119,.69,.026),CHEST.darkened(rng.randf_range(.146,.375)),rot*Basis(Vector3.RIGHT,.067))
	for hh in [-.232,.189,.315]:g.drum(vat+Vector3.UP*hh,.334+hh*.078,.045,IRON,18)
	g.drum(vat+Vector3.UP*.342,.317,.029,FROST,20)
	solid(vat,Vector3(.626,.748,.632))
	_cottage()
	# Вдоль торца мастерской стоят тиски на козлах и склад рельсов.
	_sled(Vector3(30.282,.0,-4.439),-.08)
	_drift(Vector3(29.213,.0,-4.972),1.447,.461,.478,.133)
	_fence(Vector3(31.869,.0,-6.966),Vector3(33.133,.0,-10.751),true)

func _limits(a:Vector3,b:Vector3,hang:bool) -> void:
	var prior:=a
	var k:=maxi(5,roundi(a.distance_to(b)*2.277))
	for i in range(1,k+1):
		var f:=float(i)/k
		var point:=a.lerp(b,f)-Vector3.UP*.295*sin(f*PI)
		g.tube(prior,point,.014,.014,RUBBER,6)
		if hang and i%3==2:
			g.drum(point-Vector3.UP*.048,.039,.096,IRON,8)
			g.drum(point-Vector3.UP*.101,.109,.065,MOSS,12,.044)
			g.ellipsoid(point-Vector3.UP*.154,Vector3(.054,.084,.054),GREY,10,5)
			var lens:=G.new()
			lens.ellipsoid(point-Vector3.UP*.154,Vector3(.059,.089,.059),GOLDEN,10,5)
			yard_lights.append(lens.node(shell,G.material(true),false))
		prior=point

func _cottage() -> void:
	# Жилой сруб отличается от общественных зданий и пропорциями,
	# и материалом. Доступна веранда, жилой объём остаётся приватным.
	var p:=Plan.HUT
	var rot:=Basis(Vector3.UP,-.218)
	var cabin:=Transform3D(rot,p)
	var wall:=p+Vector3.UP*1.651
	solid(wall,Vector3(5.771,3.321,6.972),rot)
	g.box(p+Vector3.UP*.204,Vector3(5.954,.513,7.14),STONE,rot)
	wood.box(wall,Vector3(5.744,3.292,6.924),NUT,rot)
	for j in 16:
		var q:=wall+Vector3.UP*((j-7)*.192)
		for s:int in [-1,1]:
			var a:=q+rot.x*s*2.864
			var b:=q+rot.z*s*3.455+Vector3.UP*.088
			wood.tube(a-rot.z*3.676,a+rot.z*3.666,.119,.119,CABIN.darkened(rng.randf_range(.04,.275)),8)
			wood.tube(b-rot.x*3.184,b+rot.x*3.246,.118,.117,CHEST.darkened(rng.randf_range(.079,.257)),8)
			for side:int in [-1,1]:
				var end:=b+rot.x*side*(3.244 if side>0 else 3.183)
				wood.tube(end,end+rot.x*.011*side,.088,.09,BRASS,9)
	for s:int in [-1,1]:
		var front:=p+rot.x*2.857*s
		for i in 8:
			var h:=i*.228
			wood.box(front+Vector3.UP*(3.32+h),Vector3(.164,.231,6.905-.852*i),WALL.darkened((i%3)*.039),rot)
		# В стене два маленьких обрамлённых окна.
		for zz in [-.23,1.855]:
			var q:Vector3=front+Vector3.UP*1.855+rot.z*zz
			wood.box(q,Vector3(.347,1.681,1.507),NUT,rot)
			g.box(q+rot.x*s*.197,Vector3(.106,1.394,1.286),Color("#59574b"),rot)
			var lit:=G.new()
			lit.box(q+rot.x*s*.206,Vector3(.115,1.37,1.241),Color("#ffce88"),rot)
			yard_lights.append(lit.node(shell,G.material(true),false))
			for part in [-1,0,1]:
				wood.box(q+rot*Vector3(.267*s,.0,part*.627),Vector3(.068,1.591,.063 if part==0 else .138),TRIM,rot)
				wood.box(q+rot*Vector3(.269*s,(.139 if part==0 else .69*part),.0),Vector3(.078,.059 if part==0 else .133,1.524),TRIM,rot)
			g.box(q+rot*Vector3(.301*s,-.69,.0),Vector3(.211,.083,1.562),FROST,rot)
		var r:=rot*Basis(Vector3.RIGHT,.487*s)
		var center:=p+rot.z*2.059*s+Vector3.UP*4.043
		wood.box(center,Vector3(7.14,.296,4.837),ROOFS,r)
		g.box(center+r.y*.214,Vector3(7.184,.297,4.881),SNOW,r)
		for t in [-1,1]:
			wood.box(center+rot.x*3.569*t,Vector3(.19,.331,4.918),MOSS,r)
			g.box(center+rot.x*3.67*t,Vector3(.033,.162,4.921),TRIM,r)
		for k in 17:
			var q:=center+r.z*2.372*s+r.x*(k-8)*.416
			g.ellipsoid(q+r.y*.208,Vector3(.3,rng.randf_range(.083,.218),.294),SNOW,7,4)
			if k%3==1:glass.tube(q-Vector3.UP*.143,q-Vector3.UP*rng.randf_range(.366,.839),.047,.001,TRIM,7)
	var chimney:=cabin*Vector3(1.09,5.203,.741)
	for k in 9:g.box(chimney+Vector3.UP*(k-4)*.154,Vector3(.601,.152,.607),PLOUGH.darkened((k%3)*.114),rot)
	g.box(chimney+Vector3.UP*.696,Vector3(.684,.166,.681),IRON,rot)
	# Веранда выдвинута перед срубом и освещена отдельной лампой.
	var q:=cabin*Vector3(-3.941,.0,-1.941)
	for i in 10:wood.box(q+rot.x*(i-4.5)*.204,Vector3(.201,.161,2.529),WALL.darkened(.05*(i%3)),rot)
	solid(q,Vector3(2.051,.174,2.518),rot)
	var roof:=q+Vector3.UP*2.74
	wood.box(roof,Vector3(2.784,.14,3.072),ROOFS,rot*Basis(Vector3.BACK,.18))
	g.box(roof+Vector3.UP*.112,Vector3(2.812,.146,3.09),SNOW,rot*Basis(Vector3.BACK,.18))
	for s:int in [-1,1]:
		var post:=q+rot*Vector3(-.861,1.316,1.127*s)
		wood.box(post,Vector3(.125,2.669,.141),TRIM,rot)
		solid(post,Vector3(.143,2.633,.131),rot)
		wood.rod(post+Vector3.UP*.673,post+rot*Vector3(.624,1.373,.0),.109,MOSS)
		g.box(post-Vector3.UP*1.13,Vector3(.167,.344,.157),IRON,rot)
	var door:=q+rot*Vector3(.94,1.197,.02)
	wood.box(door,Vector3(.133,2.27,1.339),TEAL,rot)
	wood.box(door-rot.x*.093,Vector3(.096,2.144,1.103),PINE,rot)
	_board("ДОМ ОБХОДЧИКА",door+rot*Vector3(-.185,.507,.01),-PI*.5-.218,1.215,.281,WALL,.348)
	# У жильца почта крепится к своей скобе на крыльце.
	var at:=cabin*Vector3(-4.736,1.242,1.005)
	wood.box(at,Vector3(.34,.639,.712),NUT,rot)
	g.box(at-rot.x*.173,Vector3(.056,.548,.654),PLOUGH,rot)
	g.box(at-rot.x*.214+Vector3.UP*.114,Vector3(.096,.053,.545),IRON,rot)
	g.box(at-rot.x*.251+Vector3.UP*.047,Vector3(.118,.035,.561),TEAL,rot)
	g.box(at-rot.x*.13+Vector3.UP*.348,Vector3(.522,.146,.771),MOSS,rot*Basis(Vector3.BACK,.208))
	caption("СВЕТ",at+rot*Vector3(-.223,-.135,.0),.099,-PI*.5-.218,TRIM,8.,true)
	var hand:=G.new()
	hand.tube(Vector3(.0,.0,-.13),Vector3(.0,.0,.13),.017,.017,BRASS,9)
	hand.box(Vector3(.0,.0,.0),Vector3(.043,.061,.16),RUBBER)
	pendulum=G.instance(shell,hand.finish(),at-rot.x*.286)
	use(shell,"yard",at-rot.x*.181,Vector3(.421,.883,.781))
	pendulum.rotation.y=-.218
	_lightpost(Vector3(31.741,0.,7.867),1.3)
	_stack(Vector3(33.817,.0,12.841),.047,2.36,1.33)
	bulb(cabin*Vector3(-3.414,1.382,.872),2.864,4.138,Color("#ffbb79"))
	# Шерстяные варежки на шнуре и ещё тёплая лампа.
	var fan:=q+rot*Vector3(.443,2.411,-.028)
	light.ellipsoid(fan,Vector3(.098,.16,.098),GOLDEN)
	g.drum(fan+Vector3.UP*.109,.166,.091,MOSS,9,.044)
	bulb(fan-Vector3.UP*.211,1.38,3.81,Color("#ffb565"),true)

func _path() -> void:
	# Старая трасса водопровода ещё видна между елями.
	var points:=[Vector3(24.644,.69,-14.921),Vector3(25.414,.69,-19.576),Vector3(26.738,.69,-23.764),Vector3(31.395,.69,-25.779),Vector3(32.467,.69,-28.397)]
	for j in points.size():
		var p:Vector3=points[j]
		g.drum(p-Vector3.UP*.305,.176,.861,STONE,8)
		g.drum(p,.233,.31,TEAL,12)
		g.drum(p+Vector3.UP*.184,.253,.107,FROST,12)
		solid(p-Vector3.UP*.212,Vector3(.456,1.,.452))
		if j==0:continue
		var b:Vector3=points[j-1]
		var side:=p-b
		wood.tube(b,p,.141,.141,OLIVE,12)
		g.rod(b+Vector3.UP*.133,p+Vector3.UP*.133,.124,SNOW,.048)
		for index in 4:
			var r:=float(index+.5)*.25
			g.tube(b+side*(r-.01),b+side*(r+.01),.156,.156,IRON,9)
		var rot:=Basis(Vector3.UP,atan2(side.x,side.z))
		solid((p+b)*.5,Vector3(.282,.329,side.length()),rot)
	_lightpost(Vector3(17.717,.0,-11.952),.071)
	_lightpost(Vector3(21.532,.0,-17.421),-.713,false,true)
	_lightpost(Vector3(22.826,.0,-24.647),-2.555,false,true)
	_lightpost(Vector3(27.994,.0,-27.085),-1.621,true,true)
	_board("ВОДОМЕР",Vector3(17.524,1.825,-11.776),-.936,1.665,.365,TEAL,.417)
	_board("   ПОЧТА",Vector3(17.605,1.364,-11.781),-.531,1.534,.322,FASCIA,.403)
	_fence(Vector3(20.815,.0,-19.649),Vector3(20.766,.0,-23.046),true)
	_fence(Vector3(19.803,.0,-25.636),Vector3(20.659,.0,-23.066),true)
	_drift(Vector3(19.936,.0,-23.553),1.237,.596,1.664)
	_stack(Vector3(16.647,.0,-17.296),-1.692,2.21,1.613)
	# На гусаке — остатки вехи с четырьмя зарубками уровня.
	var pole:=Vector3(28.43,.0,-32.167)
	for k in 13:
		var y:=k*.178+.086
		g.box(pole+Vector3.UP*y,Vector3(.107,.176,.107),PLOUGH if k%2==0 else IVORY)
		if k%3==0:wood.box(pole+Vector3.UP*y,Vector3(.139,.031,.41),WALL)
	solid(pole+Vector3.UP*1.038,Vector3(.143,2.24,.146))
	_sled(Vector3(34.85,.0,-29.706),.238)

func _woods() -> void:
	var poses:=[]
	for r in [[14.566,14.427,.813],[18.91,13.314,.924],[21.815,13.717,1.212],
		[25.798,10.38,.816],[27.291,12.11,.991],[21.879,3.319,.76],
		[28.218,3.32,.527],[34.152,4.03,.72],[38.276,1.006,1.17],
		[37.88,-1.583,1.426],[36.16,-5.411,1.158],[36.68,-10.984,1.33],
		[38.209,-14.479,.945],[35.201,-17.782,.992],[36.276,-20.806,1.367],
		[35.707,-24.74,.918],[13.352,-16.861,1.052],[15.01,-15.149,.595],
		[14.795,-10.79,.596],[18.907,-10.754,.724],[22.87,-12.756,.665],
		[24.648,-16.819,.98],[26.219,-14.684,.871],[26.746,-16.522,1.071],
		[29.63,-15.719,.779],[28.333,-18.54,1.186],[29.668,-21.703,.749],
		[27.562,-22.809,.993],[20.76,-25.651,.488],[21.44,-30.469,1.136],
		[24.89,-30.711,.688],[26.521,-33.273,1.121],[30.171,-34.212,.826],
		[14.598,-29.419,.922],[16.19,-32.194,.94],[19.744,-32.762,.72]]:
		var p:=Vector3(r[0],.0,r[1])
		_plant(poses,p,r[2])
	for j in 35:
		var p:=Vector3(rng.randf_range(14.86,42.71),.0,rng.randf_range(-45.,-36.))
		if j<10:p=Vector3(rng.randf_range(40.527,44.357),0.,rng.randf_range(-31.52,18.127))
		elif j<23:p.z=rng.randf_range(16.76,26.625)
		_plant(poses,p,rng.randf_range(.8,1.26))
	preload("res://landmarks/grove.gd").batch(shell,poses,0,492)

func _plant(poses:Array,p:Vector3,factor:float) -> void:
	var sc:=Vector3(factor,factor*rng.randf_range(.946,1.173),factor)
	var rot:=Basis(Vector3.UP,rng.randf_range(.0,TAU)).scaled_local(sc)
	poses.append(Transform3D(rot,p))
	trees.append(p)
	_drift(p,factor*.96,factor*.547,factor*.915)
	if p.x<43.61:solid(p+Vector3.UP*2.821,Vector3(.371*factor,5.8,.371*factor))

func tick(dt:float,dark:float) -> void:
	var on_now:bool=course.state.get("yard",false)
	clock+=dt
	flag_level=move_toward(flag_level,1. if on_now else .0,dt*1.871)
	pendulum.rotation.x=-.612+1.23*flag_level
	var amount:=roundi(dark*36.)+int(on_now)*50
	if amount!=old_state:
		power(1. if on_now else .0,dark)
		for row in yard_fixtures:
			var active:bool=row[2] or on_now
			row[0].visible=active
			row[0].light_energy=row[3]*(.088+.967*dark)
			row[1].visible=active
		for lens in yard_lights:lens.visible=on_now
		old_state=amount

