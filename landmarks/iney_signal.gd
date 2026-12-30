extends "res://landmarks/iney_stock.gd"
## Станционный семафор. Несущая мачта и шарниры не заменяются при ремонте.
## Контакт в шкафу и доступ к нему принадлежат району станции, см. iney.gd.

const PAINT := Color("bd3727")
const ENAMEL := Color("eee3cb")
const PIVOT := Vector3(-.097,4.918,.128)
const TILT := -.552
const RED := Color("ff341e")
const GREEN := Color("46fc88")
const STOP := 0.
const PASS := -.921
const TRAVEL := 1.36
var arm: MeshInstance3D
var fork: Node3D
var link: MeshInstance3D
var lampset: Array[Node3D] = []
var opened := false
var elevation := 0.

func install(site: Node3D) -> void:
	var parts:=recall(site,"signal")
	if not parts.is_empty():
		fork=parts[0]
		arm=fork.get_node("Крыло")
		link=fork.get_node("Тяга")
		lampset.assign(parts.slice(1))
	else:
		start(site,"Пост сигнала 01")
		_mast()
		_optics(site)
		_drive()
		finish()
		remember("signal",[fork]+lampset)
	set_level(0.)

func _mast() -> void:
	# Высокий бетонный башмак и разъёмная чугунная опора с рёбрами жёсткости.
	g.box(Vector3(0,.097,0),Vector3(.614,.331,.592),STONE)
	g.box(Vector3(0,.289,0),Vector3(.526,.057,.511),IRON)
	g.drum(Vector3(0,.565,0),.184,.524,IRON,14,.119)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			g.drum(Vector3(s*.207,.338,t*.202),.03,.044,GREY,6)
		g.rod(Vector3(s*.214,.338,0),Vector3(s*.107,.68,0),.055,IRON)
		g.rod(Vector3(0,.338,s*.213),Vector3(0,.68,s*.11),.056,IRON)
	g.drum(Vector3(0,2.964,0),.106,4.45,ENAMEL,14,.077)
	for j in 4:
		var y := 1.07+j*.927
		var r := .105-j*.006
		g.drum(Vector3(0,y,0),r+.004,.338,IRON,14,r+.002)
	for y in [.794,1.816,2.821,3.717,4.781,5.067]:
		g.drum(Vector3(0,y,0),.125,.069,GREY,14)
		g.drum(Vector3(0,y+.031,0),.129,.017,IRON,14)
	g.drum(Vector3(0,5.193,0),.142,.177,IRON,14,.052)
	g.ellipsoid(Vector3(0,5.294,0),Vector3(.078,.094,.078),GOLD)
	g.drum(Vector3(0,5.201,0),.154,.17,SNOW,14,.054)
	# Служебная лесенка и нижний шкив. Участок между лесенкой и
	# мастерской остаётся проходимым до и после поворота крыла.
	for s: int in [-1,1]:
		g.box(Vector3(.392,2.473,s*.162),Vector3(.044,4.921,.038),IRON)
		for y in [.82,2.12,3.34,4.53]:
			g.rod(Vector3(.02,y,s*.048),Vector3(.393,y,s*.162),.039,IRON)
	for i in 16:
		var a:=Vector3(.388,.351+i*.291,-.161)
		g.tube(a,a+Vector3.BACK*.322,.017,.017,GREY,7)
	var angle := -.986
	var rot:=Basis(Vector3.UP,angle)
	var board:=Vector3.UP*2.047
	g.box(board+rot.z*.154,Vector3(.431,.371,.078),IRON,rot)
	g.box(board+rot.z*.195,Vector3(.385,.336,.026),ENAMEL,rot)
	caption("01",board+rot.z*.213+Vector3.UP*.009,.207,angle,IRON)
	for y in [.902,1.427]:
		g.box(Vector3(0,y,-.374),Vector3(.126,.095,.746),GREY)
	g.tube(Vector3(.084,.723,-.543),Vector3(.084,.261,-.543),.032,.032,IRON)
	g.tube(Vector3(.084,.261,-.543),Vector3(.084,.261,-.014),.032,.032,IRON)
	g.drum(Vector3(.084,.266,-.543),.048,.081,BRASS,8)
	solid(Vector3(.081,2.51,0),Vector3(.636,5.04,.497))

func _optics(site: Node3D) -> void:
	# Обе линзы находятся под козырьками с открытым низом. Свет
	# переключается только в момент, когда тяга достигает верхнего упора.
	var normal:=Vector3(-.851,0,.525).normalized()
	var cross_axis:=normal.cross(Vector3.UP)
	var basis:=Basis(-cross_axis,Vector3.UP,normal)
	g.box(Vector3(0,4.107,0)+normal*.151,Vector3(.481,1.058,.159),RUBBER,basis)
	g.box(Vector3(0,4.107,0)+normal*.231,Vector3(.436,1.022,.032),IRON,basis)
	for j in 2:
		var tint := RED if j==0 else GREEN
		var p := Vector3(0,4.35-j*.485,0)
		g.tube(p+normal*.241,p+normal*.295,.183,.201,RUBBER,20)
		g.tube(p+normal*.295,p+normal*.309,.182,.182,GREY,20)
		g.tube(p+normal*.308,p+normal*.318,.146,.146,tint.darkened(.79),20)
		var prev_pt:=cross_axis*.205
		for i in range(1,13):
			var a:=PI*i/12.
			var pt:=(cross_axis*cos(a)+Vector3.UP*sin(a))*.205
			g.quad(p+prev_pt+normal*.263,p+pt+normal*.263,p+pt+normal*.512,p+prev_pt+normal*.512,IRON)
			if i in [5,6,7,8]:
				g.quad(p+prev_pt*1.058+normal*.264,p+pt*1.058+normal*.264,
					p+pt*1.058+normal*.516,p+prev_pt*1.058+normal*.516,SNOW)
			prev_pt=pt
		var glow:=Node3D.new()
		glow.name="Стой" if j==0 else "Путь открыт"
		shell.add_child(glow)
		lampset.append(glow)
		var lens=G.new()
		for r in 5:
			var radius:=.146-r*.03
			lens.tube(p+normal*(.318+.003*r),p+normal*(.321+.003*r),
				radius,radius,tint.lerp(Color.WHITE,.08+.089*r if r%2==0 else .03),20)
		lens.node(glow,G.material(true),false)
		site._glow(glow,p+normal*.405,tint,1.562)
		site._light(glow,p+normal*.518,tint,1.352,2.21)

func _drive() -> void:
	fork=Node3D.new()
	fork.name="Шарнир"
	shell.add_child(fork)
	fork.position=PIVOT
	fork.rotation.y=TILT
	var wing=G.new()
	wing.box(Vector3(-.91,0,0),Vector3(2.005,.34,.087),IRON)
	wing.box(Vector3(-.98,0,0),Vector3(1.796,.275,.09),PAINT)
	wing.box(Vector3(-1.59,0,0),Vector3(.306,.28,.094),ENAMEL)
	wing.box(Vector3(-.377,0,0),Vector3(.063,.282,.096),ENAMEL)
	wing.box(Vector3(.169,0,0),Vector3(.37,.131,.091),IRON)
	for i in range(2,8):
		var x := -.233*i
		wing.tube(Vector3(x,.119,-.052),Vector3(x,.119,.052),.014,.014,GREY,6)
		wing.tube(Vector3(x,-.119,-.052),Vector3(x,-.119,.052),.014,.014,GREY,6)
	for p in [Vector3.ZERO,Vector3(.328,0.,0.)]:
		var radius := .158 if p==Vector3.ZERO else .116
		wing.tube(p+Vector3.FORWARD*.063,p+Vector3.BACK*.079,radius,radius,IRON,16)
		wing.tube(p+Vector3.BACK*.079,p+Vector3.BACK*.123,radius*.66,radius*.62,BRASS,12)
		wing.tube(p+Vector3.BACK*.123,p+Vector3.BACK*.158,radius*.395,radius*.375,GREY,8)
	arm=wing.node(fork,surface("iron"))
	arm.name="Крыло"
	var bar=G.new()
	bar.drum(Vector3.UP*.5,.027,1.,GREY,8)
	link=bar.node(fork,surface("iron"))
	link.name="Тяга"
	var low:=Vector3(.301,-3.417,.109)
	var p:=PIVOT+Basis(Vector3.UP,TILT)*low
	g.box(p,Vector3(.209,.217,.196),IRON)
	g.tube(p,Vector3(.021,1.4,-.352),.047,.047,IRON,8)
	g.drum(p+Vector3.UP*.259,.063,.389,GREY,8)
	g.drum(p+Vector3.UP*.438,.069,.061,BRASS,8)

func set_level(level: float) -> void:
	elevation=level
	arm.rotation.z=lerpf(STOP,PASS,level)
	var low:=Vector3(.301,-3.417,.109)
	var end:=arm.transform*Vector3(.328,0.,.109)
	var d:=end-low
	link.transform=Transform3D(Basis(Vector3.BACK,-atan2(d.x,d.y)).scaled_local(Vector3(1.,d.length(),1.)),low)
	opened=level>=.999
	lampset[0].visible=not opened
	lampset[1].visible=opened
