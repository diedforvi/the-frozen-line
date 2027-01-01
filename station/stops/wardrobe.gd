extends RefCounted
## Мерки в долях взрослого роста, полуширина в плечах, крой,
## основная ткань, отделка и шарф. Модели Инея остаются неизменными.
const T=preload("res://station/tailor.gd")
const R=preload("res://station/resident.gd")
const COATS:={
	"lida":[.974,.203,"почта","536345","362b25","bf4640"],
	"stoker":[1.048,.243,"кожух","685041","392f29","d8a64d"],
	"egor":[1.031,.235,"мастер","34574d","825133","d9a453"],
	"sawyer":[1.075,.244,"кожух","92452b","453129","d8c386"],
	"cook":[.958,.221,"фартук","834b44","e8d8ae","387664"],
	"stacker1":[1.044,.225,"жилет","4e555c","b56332","99372d"],
	"stacker2":[1.007,.242,"мастер","a47838","673727","425e54"],
	"trucker":[1.087,.226,"бушлат","384854","242e34","b75c33"],

	"sonya":[.989,.193,"касса","28534f","173e3b","cf7a48"],
	"raya":[.947,.214,"касса","693f51","382a31","d6c68b"],
	"anton":[1.036,.233,"бушлат","4f5355","343335","a43d27"],
	"porter":[1.012,.224,"касса","425667","253948","c69b42"],
	"granny":[.917,.205,"пальто","633f52","433039","b8b695"],
	"boy":[.709,.184,"пуховик","b25935","5a382f","eed26c"],
	"vendor":[.966,.212,"пуховик","4c6959","34413c","dc7541"],
	"cleaner":[1.029,.208,"жилет","6d5741","b28837","403332"],

	"grisha":[1.039,.221,"мастер","844739","445b51","b7b890"],
	"welder":[.976,.219,"кожух","9a744e","584735","263e44"],
	"trolley":[1.073,.228,"бушлат","345452","293738","d68830"],

	"asya":[1.008,.206,"смена","606d6b","333d40","c04333"],
	"marat":[1.056,.241,"смена","3e494e","242a2c","c48243"],
	"miner1":[1.024,.247,"смена","433c35","293037","7a5543"],
	"miner2":[1.058,.214,"смена","50453e","2e2e2d","696352"],
	"keeper":[.943,.223,"пальто","596454","393631","dc8451"],
	"crane":[1.013,.231,"жилет","334749","ca7d36","ac4030"],
	"foreman":[1.069,.245,"бушлат","584e42","403029","d3b261"],

	"tamara":[1.001,.202,"пуховик","943e37","4c3030","e4b258"],
	"radio":[1.044,.217,"смена","486464","313f3d","997252"],
	"tech":[1.094,.222,"кожух","665e45","38392b","c45032"],
	"chef":[1.009,.238,"фартук","536351","d3c09d","d67735"],
	"observer":[.973,.199,"пуховик","39716f","27433f","d4c195"],

	"zoya":[.977,.204,"медицина","d2d6c5","2b6053","9e3632"],
	"rescue1":[1.019,.222,"спасатель","354956","bf4f2e","d6cdb1"],
	"rescue2":[1.061,.239,"спасатель","304756","b54a29","5e3328"],
	"electric":[1.052,.217,"смена","786a46","3d3a31","444f50"],
	"seamstress":[.948,.205,"пальто","874c47","58332d","d1b27b"],
	"driver":[1.096,.244,"бушлат","4a5542","2d322a","966637"],

	"arkady":[1.061,.231,"бушлат","33454e","1f3135","de9e45"],
	"helper":[1.026,.218,"кожух","674833","494038","b33c31"],
	"boatman":[1.045,.244,"бушлат","95652c","383e39","2d454a"],
	"dock1":[1.068,.235,"жилет","364541","bd6d36","c6ab77"],
	"dock2":[1.009,.234,"смена","606d59","293331","ac482e"],
}
const GOLD=Color("#d2a968")
const LIGHT=Color("#e9ddbe")
const DARK=Color("#2b2626")
const RUSSET=Color("#783e2d")
const THREAD=Color("#b39976")
const FEMALE=["lida","cook","sonya","raya","granny","vendor","welder","asya","keeper","tamara","observer","zoya","seamstress"]
static var stock:={}
static var boots:={}
var id:String
var style:String
var wide:float
var wool:Color
var trim:Color
var scarf:Color

func fit(body:R,who:String)->void:
	id=who
	var spec:Array=COATS[id]
	body.length=spec[0]
	body.pelvis.scale=Vector3.ONE*body.length
	body.shoulder=spec[1]
	wide=body.shoulder-.024
	style=spec[2]
	wool=Color(spec[3])
	trim=Color(spec[4])
	scarf=Color(spec[5])
	if not stock.has(id):
		stock[id]=[_coat(),_arm(false),_arm(true)]
	# Кисти и сапоги родного скелета остаются на своих суставах.
	_replace(body.bust,stock[id][0])
	for limb in body.arm:
		limb[0].position.x=body.shoulder*limb[3]
		_replace(limb[0],stock[id][1])
		_replace(limb[1],stock[id][2])
	if body.mechanic:
		var waterproof:=style in ["смена","спасатель","жилет","мастер"]
		if not boots.has(waterproof):boots[waterproof]=_shin(waterproof)
		for leg in body.leg:_replace(leg[1],boots[waterproof])

static func _replace(parent:Node3D,mesh:Mesh)->void:
	var used:=false
	for child in parent.get_children():
		if child is MeshInstance3D:
			if not used:
				child.mesh=mesh
				child.visibility_range_end=55.
				used=true
			else:child.hide()

static func _shin(waterproof:bool)->Mesh:
	var d:=T.new()
	var cloth:=Color("#3a4141")
	var leather:=Color("#332924")
	d.round_part(Vector3(.0,-.019,-.002),Vector3(.082,.083,.095),cloth,14,9)
	d.loft([[-.316,.062,.07,.017],[-.219,.074,.084,.013],[-.16,.077,.089,.016],
		[-.081,.084,.09,.015],[-.019,.083,.091,.0]],cloth,14,.004,.91)
	if waterproof:
		# Нашивка огибает согнутое колено.
		d.round_part(Vector3(.0,-.025,-.054),Vector3(.069,.075,.05),Color("#343637"),14,8)
		for y in [-.049,-.028,-.007]:
			d.rod(Vector3(-.039,y,-.101),Vector3(.039,y,-.101),.006,leather)
	d.loft([[-.392,.069,.077,.019],[-.338,.073,.081,.02],[-.27,.077,.084,.022],
		[-.173,.085,.097,.016]],leather,15,.003,.92)
	d.loft([[-.216,.084,.097,.017],[-.165,.089,.098,.016]],DARK,16,.001,.908)
	d.loft([[-.203,.087,.099,.017],[-.183,.089,.101,.017]],LIGHT if waterproof else THREAD,16,.001,.91)
	return d.finish(T.cloth())

func _arm(lower:bool)->Mesh:
	var d:=T.new()
	var uniform:=style in ["медицина","смена","спасатель","жилет"]
	if lower:
		d.round_part(Vector3.ZERO,Vector3(.077,.067,.077),wool.darkened(.06),10,6)
		d.loft([[-.249,.055,.061],[-.21,.074,.073],[-.155,.07,.081],
			[-.129,.076,.085],[-.041,.079,.084],[.006,.074,.078]],wool,14,.0032)
		d.loft([[-.246,.061,.067],[-.192,.076,.081]],trim.darkened(.16),14,.002)
		d.loft([[-.211,.076,.081],[-.2,.077,.082]],LIGHT if uniform else THREAD,14,.001)
	else:
		d.loft([[-.358,.045,.051,.011],[-.319,.074,.086,.013],[-.285,.072,.082,.014],
			[-.234,.082,.093,.017],[-.187,.076,.086,.009],[-.116,.086,.099],
			[-.047,.091,.102],[.016,.081,.075],[.052,.053,.048],[.068,.026,.027]],wool,15,.0035)
		if uniform or style in ["касса","пуховик"]:
			d.loft([[-.173,.086,.102],[-.113,.092,.108]],trim,15,.001)
			d.loft([[-.158,.089,.107],[-.132,.092,.11]],LIGHT if uniform else GOLD,15)
		else:
			d.loft([[-.196,.08,.092,.008],[-.185,.08,.093,.008]],trim.darkened(.125),15)
	return d.finish(T.cloth())

func _coat()->Mesh:
	var d:=T.new()
	var base:=wool
	var hem:=-.146
	if style in ["пальто","касса","бушлат","фартук"]:hem=-.204
	var flare:=maxf(wide+.024,.219)
	if style in ["спасатель","жилет"]:base=trim
	if style=="пуховик":
		for i in 6:
			var y:=hem+i*.11
			var w:=wide+.019-.013*sin(i*1.14)-(.021 if i==5 else 0.)
			if i<2:
				d.loft([[y,flare-.009,.169,-.012],[y+.021,flare+.006,.185,-.011],
					[y+.075,flare+.007,.184,-.011],[y+.11,flare-.009,.169,-.012]],base,17,.002,.861)
			else:
				d.loft([[y,w-.015,.142],[y+.021,w+.003,.172],[y+.075,w+.009,.176],
					[y+.11,w-.008,.151]],base,17,.002,.861)
	else:
		d.loft([[hem,flare-.003,.177,-.018],[hem+.024,flare,.178,-.018],
			[-.007,flare,.168,-.009],[.069,wide+.016,.154,.006],
			[.147,wide+.003,.143,.008],[.201,wide-.005,.142],[.259,wide+.009,.162],
			[.346,wide+.015,.165,-.005],[.426,wide+.023,.151],[.478,wide+.018,.129,.006],
			[.514,.139,.111,.011],[.534,.096,.1,.016]],base,21,.0038,.821)
	d.loft([[hem-.003,flare-.003,.177,-.018],[hem+.005,flare+.004,.183,-.018],
		[hem+.027,flare+.005,.182,-.018]],trim.darkened(.15),18,.002,.821)
	if style in ["смена","спасатель","медицина","жилет"]:
		for y in [.146,.35]:
			var w:=wide+(.012 if y<.2 else .022)
			var r:=.154 if y<.2 else .175
			d.loft([[y-.017,w,r],[y+.018,w,r]],LIGHT,22,.0012,.78)
		if style in ["медицина","спасатель"]:
			_emblem(d,Vector3(.0,.267,.165),1.)
			_emblem(d,Vector3(.096,.275,-.161),-.59)
	if style in ["касса","бушлат","пальто","кожух"]:
		# Два ряда пуговиц, отвороты из более плотной ткани.
		for s in [-1,1]:
			d.rod(Vector3(.121*s,.472,-.104),Vector3(.035*s,.24,-.168),.064,trim,.026)
			for k in 4:
				var p:=Vector3(.049*s,-.073+k*.096,[-.181,-.161,-.142,-.154][k])
				d.tube(p,p+Vector3.FORWARD*.013,.014,.013,DARK if style=="пальто" else GOLD,9)
				d.tube(p+Vector3.FORWARD*.014,p+Vector3.FORWARD*.016,.007,.007,trim,8)
	else:
		var seam:=[Vector3(0.,hem+.014,-.198),Vector3(0.,-.007,-.178),Vector3(0.,.071,-.154),Vector3(0.,.145,-.143),
			Vector3(0.,.215,-.155),Vector3(0.,.341,-.173),Vector3(0.,.441,-.155),Vector3(0.,.481,-.131)]
		if style=="пуховик":
			for k in seam.size():seam[k].z=-.18
		for i in range(1,seam.size()):
			d.rod(seam[i-1],seam[i],.023,trim.darkened(.21),.009)
			d.rod(seam[i-1]+Vector3.FORWARD*.005,seam[i]+Vector3.FORWARD*.005,.004,THREAD)
		d.box(seam[5]+Vector3(.0,-.015,-.009),Vector3(.009,.041,.007),GOLD)
	for s in [-1,1]:
		var rot:=Basis(Vector3.UP,-s*.328)
		var center:=Vector3(s*(wide-.064),.029,-.141 if style!="пуховик" else -.171)
		d.box(center,Vector3(.109,.13,.04),base.darkened(.147),rot)
		d.box(center+rot*Vector3(0.,.045,-.019),Vector3(.117,.037,.018),trim.darkened(.045),rot)
		d.round_part(center+rot*Vector3(0.,.041,-.031),Vector3(.008,.009,.005),GOLD,7,4)
		if style in ["касса","бушлат","смена","мастер","почта"]:
			var top:=Vector3(s*(wide-.038),.496,.0)
			d.box(top,Vector3(.113,.023,.067),trim,Basis(Vector3.BACK,-s*.13))
			for j in 2:
				d.box(top+Vector3(s*j*.022,.008,.0),Vector3(.01,.012,.068),GOLD)
	if style=="касса":
		d.box(Vector3(.094,.364,-.157),Vector3(.104,.052,.025),GOLD,Basis(Vector3.UP,-.31))
		d.box(Vector3(.09,.364,-.167),Vector3(.092,.04,.016),LIGHT,Basis(Vector3.UP,-.31))
		for k in 2:d.box(Vector3(.082,.356+.012*k,-.18),Vector3(.061,.004,.004),DARK,Basis(Vector3.UP,-.31))
	if style in ["почта","медицина","пальто"]:
		_bag(d)
	if style in ["фартук","мастер"]:
		d.box(Vector3(0.,.043,-.183),Vector3(.296,.46,.017),trim,Basis(Vector3.RIGHT,.106))
		d.box(Vector3(0.,.281,-.179),Vector3(.223,.217,.022),trim)
		for s in [-1,1]:
			d.rod(Vector3(s*.091,.37,-.179),Vector3(s*.134,.491,-.093),.028,trim)
			d.box(Vector3(.066*s,.043,-.199),Vector3(.123,.127,.016),trim.darkened(.114),Basis(Vector3.RIGHT,.106))
		if style=="мастер":
			for j in 3:
				var tip:=Vector3(-.096+.039*j,.111,-.189)
				d.tube(tip,tip+Vector3.UP*(.108-j*.015),.013,.009,[RUSSET,THREAD,DARK][j],8)
			d.tube(Vector3(.045,.15,-.189),Vector3(.112,.127,-.189),.01,.01,THREAD)
		else:
			for k in 3:d.box(Vector3(.0,-.141+.011*k,-.214+.001*k),Vector3(.29,.006,.003),scarf)
	_collar(d)
	return d.finish(T.cloth())

func _bag(d:T)->void:
	var left:=Color("#633826") if id=="lida" else trim
	var strap:=[Vector3(-.187,.057,-.102),Vector3(-.126,.138,-.144),
		Vector3(.006,.278,-.18),Vector3(.094,.391,-.156),Vector3(.14,.462,-.115),
		Vector3(.141,.511,-.043),Vector3(.141,.513,.032),
		Vector3(.116,.47,.12),Vector3(-.037,.28,.174),Vector3(-.18,.081,.136)]
	for i in range(1,strap.size()):d.rod(strap[i-1],strap[i],.036,left,.012)
	var p:=Vector3(-wide-.024,-.056,.022)
	d.box(p,Vector3(.087,.241,.287),left.darkened(.106))
	d.box(p+Vector3(-.019,.064,.0),Vector3(.087,.128,.296),left)
	for s in [-1,1]:
		var buckle:=p+Vector3(-.065,.017,.089*s)
		d.box(buckle,Vector3(.015,.097,.03),DARK)
		d.box(buckle,Vector3(.018,.021,.037),GOLD)

static func _emblem(d:T,center:Vector3,w:float)->void:
	var s:=absf(w)
	d.box(center,Vector3(.165,.13,.027)*s,Color("#284842"))
	for side in [Vector3(.101,.033,.011),Vector3(.033,.101,.011)]:
		d.box(center+Vector3.BACK*.015*w,side*s,LIGHT)

func _collar(d:T)->void:
	if style in ["кожух","пуховик","смена","медицина"]:
		var fleece:=Color("#c1ab84") if style=="кожух" else trim
		d.loft([[.466,.145,.12,.048],[.514,.179,.146,.069],[.608,.152,.108,.073],
			[.648,.112,.09,.078]],trim,19,.005)
		for i in 19:
			var a:float=lerpf(-2.01,2.01,i/18.)
			var p:=Vector3(sin(a)*.147,.563+.063*cos(a),.068+.118*cos(a))
			d.round_part(p,Vector3(.033,.046,.039),fleece.darkened(.078*(1.+sin(13.*a))),7,4)
	d.loft([[.438,.101,.083,-.049],[.473,.115,.129,-.042],[.517,.134,.139,-.016],
		[.548,.122,.121,.002],[.582,.128,.124,.001],[.61,.111,.103,.0]],scarf,19,.0026,.908)
	for i in 3:
		var y:=.496+.03*i
		d.loft([[y,.13-.006*i,.142-i*.008,-.021],[y+.009,.131-.006*i,.145-i*.008,-.02]],
			scarf.lightened(.109) if i!=1 else scarf.darkened(.179),17,.002)
	if style in ["почта","касса","пальто","пуховик"] or id=="arkady":
		var color:=scarf.darkened(.18)
		for j in 8:
			var p:=Vector3(-.071-.007*j,.449-.022*j,-.177+.003*j)
			d.box(p,Vector3(.068,.032,.021),scarf if j%3!=1 else color,Basis(Vector3.BACK,-.287))
		for j in 5:
			var a:=Vector3(-.151+.013*j,.289,-.157)
			d.tube(a,a+Vector3(-.016,-.058+.016*(j%2),.013),.0025,.0025,color,5)
