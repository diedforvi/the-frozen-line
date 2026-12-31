extends Node3D
## Верхняя часть фигуры. Плечи и предплечья собираются от суставов.
const G=preload("res://story/reels/props.gd")
const Portrait=preload("res://story/reels/portrait.gd")
const COAT=Color("#354b56")
const KNIT=Color("#82433c")
const SCARF=Color("#b09777")
const R=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
var head:Portrait
var elder:=false
var fabric:=COAT

func sculpt(boris:bool) -> void:
	elder=boris
	fabric=COAT if elder else KNIT
	var b:=G.new()
	var neck:=G.new()
	neck.loft([[.36,.091,.073,.042],[.42,.061,.064,.053],
		[.466,.056,.055,.068],[.56,.055,.057,.085]],Color("#b47e64"),20)
	neck.join(self,G.SKIN)
	b.loft([[-.092,.236,.153],[-.015,.227,.157,.025],
		[.067,.215,.157,.024],[.137,.212,.158,.024],[.26,.209,.154,.029],
		[.33,.233,.136,.021],[.383,.215,.112,.027],[.407,.179,.093,.027],
		[.437,.067,.064,.046]],fabric,40,.0068,.84)
	if elder:
		var scarf:=G.new()
		scarf.loft([[.227,.038,.071,.112,-.009],[.291,.057,.086,.099,-.022],
			[.375,.097,.092,.087],[.447,.101,.097,.054],[.49,.083,.073,.043]],SCARF,28,.006)
		scarf.loft([[.33,.092,.076,.106],[.359,.115,.114,.069],
			[.372,.122,.119,.071],[.389,.126,.122,.07],[.398,.119,.117,.072],
			[.405,.121,.121,.073],[.416,.125,.119,.071],[.429,.123,.114,.071],
			[.436,.115,.11,.07],[.449,.117,.108,.066],[.465,.111,.099,.063],
			[.479,.097,.093,.058],[.488,.087,.078,.054]],
			SCARF.darkened(.081),36,.0042)
		for j in scarf.verts.size():
			var p:=scarf.verts[j]
			var wave:=.018*sin(p.x*19.+p.y*25.)-.001*pow(p.z*10.,2.)-.006
			scarf.verts[j].y+=wave
			scarf.verts[j].z+=.004*sin(p.x*31.+p.y*37.)
			if (p.y>.403 and p.y<.415) or (p.y>.359 and p.y<.374):
				scarf.paint[j]=SCARF.darkened(.38)
		scarf.join(self,G.SCARF)
		b.loft([[.368,.164,.123,.022],[.395,.169,.101,.003],
			[.449,.14,.088,-.005],[.471,.141,.086,-.012]],fabric,24,.003)
		var fastener:=G.new()
		for s in [-1.,1.]:
			var a:=Vector3(s*.008,.225,.207)
			var m:=Vector3(s*.119,.365,.168)
			var c:=Vector3(s*.168,.441,.047)
			var n:=Vector3(s*.135,.461,-.064)
			var f:=Vector3(s*.16,.271,.14)
			var g:=Vector3(s*.199,.38,.081)
			b.tri(a,f,m,fabric)
			b.quad(m,f,g,c,fabric.lightened(.056))
			b.tri(c,g,n,fabric)
			b.cord([n,c,m,a],.0104,fabric.lightened(.13),12)
			b.cord([m,f,a],.0042,fabric.darkened(.27),9)
			b.cord([n+U*.004,c+U*.006,m+U*.004,a+U*.003],.0018,fabric.lightened(.34),7)
			b.rod(Vector3(s*.013,.247,.199),Vector3(s*.013,-.064,.19),.021,fabric.darkened(.085),.02)
			b.rod(Vector3(s*.06,.23,.186),Vector3(s*.17,.25,.13),.017,fabric.darkened(.171))
			for j in 35:
				fastener.box(Vector3(s*.003,.22-j*.007,.207),Vector3(.0055,.004,.006),G.BRASS)
			fastener.disc(Vector3(s*.118,.24,.17),.007,.008,G.BRASS)
		fastener.slab(Vector3(0.,.225,.211),Vector3(.011,.026,.004),.003,G.BRASS)
		fastener.join(self,G.STEEL)
	else:
		b.loft([[.408,.101,.078,.045],[.424,.1,.08,.048],
			[.45,.074,.071,.061],[.467,.068,.066,.062]],KNIT.darkened(.2),24,.0035)
		for j in 17:
			var x:=(j-8)*.018
			var z:=.183-.025*pow(absf(x)/.145,2.)
			b.cord([Vector3(x,-.06,z),Vector3(x,.21,z+.002),Vector3(x,.309,z-.011),
				Vector3(x,.389,z-.049)],.0026,KNIT.lightened(.046))
	b.join(self,G.CLOTH)
	head=Portrait.new()
	add_child(head)
	head.sculpt(elder)

func act(time:float,heading:Vector3,eyes:Vector2,speech:float,distress:float) -> void:
	# Поворот относительно верхнего позвонка, не кончика подбородка.
	head.basis=Basis.from_euler(heading)
	head.position=Vector3(0.,.547,.067)+U*.0022*sin(time*1.633)+head.basis*Vector3(0.,-.052,.029)
	head.act(time,eyes,speech,distress)

func sleeve(shoulder:Vector3,elbow:Vector3,wrist:Vector3) -> void:
	var b:=G.new()
	var l:=shoulder.distance_to(elbow)
	b.offset=shoulder
	b.basis=Basis(Quaternion(U,(elbow-shoulder).normalized()))
	b.loft([[-.08,.015,.022],[-.06,.062,.07],[-.036,.084,.093],
		[.03,.095,.102],[.096,.084,.091],[l*.67,.073,.079],
		[l*.89,.077,.084],[l,.068,.079],[l+.043,.057,.061],
		[l+.058,.035,.042]],fabric,23,.006)
	l=elbow.distance_to(wrist)
	b.offset=elbow
	b.basis=Basis(Quaternion(U,(wrist-elbow).normalized()))
	b.loft([[-.05,.036,.041],[-.036,.06,.062],[0.,.072,.075],
		[l*.188,.073,.076],[l*.294,.06,.065],[l*.34,.068,.069],
		[l*.44,.069,.069],[l*.723,.062,.063],[l-.044,.052,.054],
		[l-.032,.056,.056],[l-.026,.046,.048]],fabric,22,.0051)
	b.loft([[l-.052,.056,.06],[l-.047,.057,.06],[l-.014,.045,.042],
		[l-.008,.043,.041]],fabric.darkened(.15),22,.0024)
	b.join(self,G.CLOTH)
