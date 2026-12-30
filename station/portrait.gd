extends RefCounted
## Голова, ворот, шапки и очки. Высота глаз отсчитывается от шеи.
const T=preload("res://station/tailor.gd")
const G=preload("res://world/geometry.gd")
const IRIS=Color("#354b42")
const PALE=Color("#ddd2b9")
const INK=Color("#221d1d")
const BRASS=Color("#b68a50")
const RUST=Color("#812e28")
const GREY=Color("#464440")
const LINT=Color("#ccb89a")
const WOOL=Color("#393531")
const FOREST=Color("#274b40")
var skin:=Color("#ce8a67")
var shade:=Color("#925d4c")
var lips:=Color("#994b3c")
var brows:=Color("#533124")
var hair:=Color("#623b2b")
var timur:=false
var face:MeshInstance3D
var gaze:Node3D
var eyes:=[]
var pupils:=[]
var motion:Node3D
var smile:Node3D
var rng:=RandomNumberGenerator.new()

func make(parent:Node3D,mechanic:bool) -> void:
	timur=mechanic
	rng.seed=4581 if timur else 2891
	var d:=T.new()
	if timur:
		skin=Color("#b77554")
		shade=Color("#884c3a")
		lips=Color("#733829")
		brows=Color("#35241f")
		hair=Color("#3e3029")
	d.round_part(Vector3(0.,-.022,.011),Vector3(.053,.102,.056),shade,16,8)
	# Слегка приплюснутая впереди форма щёк и лба.
	d.loft([[-.011,.016,.028,-.033],[-.006,.037,.053,-.031],[.007,.054,.068,-.022],
		[.035,.069,.078,-.01],[.065,.077,.089,-.001],[.084,.081,.088,.002],
		[.099,.081,.084,.005],[.118,.082,.088,.004],[.149,.082,.089,.009],
		[.179,.073,.077,.011],[.207,.056,.061,.012],[.221,.015,.022,.005]],skin,32,.0,.861)
	# Переносье с невысоким кончиком. Румянец на морозе.
	d.loft([[.046,.009,.006,-.089],[.051,.016,.012,-.093],[.057,.015,.019,-.094],
		[.064,.012,.017,-.094],[.087,.01,.011,-.085],[.111,.012,.009,-.078],
		[.12,.008,.003,-.079]],skin.lerp(lips,.151),18)
	for s in [-1,1]:
		var rot:=Basis(Vector3.UP,-s*.29)
		d.round_part(Vector3(s*.078,.066,.005),Vector3(.014,.032,.018),skin.lerp(lips,.16),13,7)
		d.round_part(Vector3(s*.086,.067,.002),Vector3(.008,.019,.011),shade,11,6)
		d.round_part(Vector3(s*.051,.063,-.060),Vector3(.021,.017,.007),skin.lerp(lips,.12),14,7,Basis(Vector3.UP,-s*.64))
		d.round_part(Vector3(s*.011,.052,-.096),Vector3(.008,.005,.008),skin.lerp(lips,.12),11,6)
		d.round_part(Vector3(s*.0088,.0483,-.098),Vector3(.004,.0019,.0042),shade.darkened(.11),9,5)
		# Веко, линия брови и отдельный подвижный зрачок.
		var a:=Vector3(s*.033,.089,-.077)
		d.round_part(a+Vector3(.0,.002,.001),Vector3(.021,.0116,.0065),shade.lerp(skin,.41),14,8,rot)
		d.round_part(a+Vector3(.0,.01,.0007),Vector3(.021,.0071,.0065),skin,14,7,rot)
		var b:=a+Vector3(.0,.019,-.0046)
		d.cord([b+Vector3(-.017*s,.001,-.002),b+Vector3(-.006*s,.005,-.0015),b+Vector3(.007*s,.006,.003),
			b+Vector3(.015*s,.005,.006),b+Vector3(.022*s,.0,.01)],.0037 if timur else .00286,brows)
		var white:=T.new()
		white.round_part(Vector3.ZERO,Vector3(.0158,.0068,.0048),Color("#ece1c8"),16,7)
		white.half_ring(Vector3(.0,.0,-.0009),Vector2(.0162,.0072),.11,PI-.17,.00166,brows,12)
		var eye:=white.build(parent,a+Vector3(0.,.0004,-.0043),13.)
		eye.basis=rot
		eyes.append(eye)
		var eye_d:=T.new()
		eye_d.round_part(Vector3(0.,0.,-.0034),Vector3(.0066,.0064,.0025),brows if timur else IRIS,12,7)
		eye_d.round_part(Vector3(.0,.0,-.0052),Vector3(.0033,.0036,.0012),INK,10,5)
		eye_d.round_part(Vector3(.0016,.0023,-.0063),Vector3.ONE*.0013,PALE,8,4)
		pupils.append(eye_d.build(eye,Vector3.ZERO,12.))
	var lower:=T.new()
	lower.round_part(Vector3(.0,-.0027,.0),Vector3(.017,.0048,.0032),lips,15,7)
	lower.half_ring(Vector3(.0,.006,-.0016),Vector2(.022,.0074),-PI+.14,PI-.28,.0016,lips.darkened(.5),15)
	d.round_part(Vector3(-.008,.032,-.089),Vector3(.0112,.0039,.0038),lips,12,6,Basis(Vector3.BACK,.08))
	d.round_part(Vector3(.008,.032,-.089),Vector3(.0112,.0039,.0038),lips,12,6,Basis(Vector3.BACK,-.08))
	smile=lower.build(parent,Vector3(.0,.029,-.089),15.)
	if timur:_beard(d)
	else:_locks(d)
	face=d.build(parent,Vector3.ZERO,35.)
	# Небольшие различия и в профиль, и в фас.
	if timur:
		parent.scale=Vector3(1.09,1.055,1.097)
		_fur(parent)
	else:
		parent.scale=Vector3(1.053,1.034,1.057)
		_peaked(parent)

func _beard(d) -> void:
	d.loft([[-.036,.022,.016,-.038],[-.029,.046,.048,-.033],[-.011,.067,.067,-.026],
		[.01,.076,.085,-.013],[.017,.074,.083,-.012],[.024,.072,.077,-.009]],hair,26,.004,.88)
	for s in [-1,1]:
		d.round_part(Vector3(s*.061,.028,-.026),Vector3(.021,.051,.056),hair,15,9,Basis(Vector3.BACK,-s*.315))
		d.cord([Vector3(s*.002,.042,-.094),Vector3(s*.017,.041,-.093),Vector3(s*.029,.032,-.09),Vector3(s*.045,.015,-.076)],.008,hair)
		for j in 17:
			var a:=j*.081
			var p:=Vector3(s*(.012+.061*sin(a)),-.009+.064*sin(a),-.091*cos(a)-.003)
			d.tube(p,p+Vector3(-.009*s,-rng.randf_range(.017,.038),.002),.007,.002,hair.lerp(GREY,rng.randf()*.51),7)
		d.round_part(Vector3(s*.072,.104,.017),Vector3(.022,.048,.061),hair,12,7)
	d.round_part(Vector3(0.,.095,.055),Vector3(.085,.069,.064),hair,15,9)

func _locks(d) -> void:
	d.round_part(Vector3(.0,.09,.062),Vector3(.095,.116,.067),hair,16,9)
	for s in [-1,1]:
		d.round_part(Vector3(s*.074,.094,.016),Vector3(.027,.073,.072),hair,13,9)
		d.round_part(Vector3(s*.068,.137,-.042),Vector3(.019,.059,.022),hair,12,7,Basis(Vector3.BACK,s*.401))
		for j in 6:
			var z:float=-.043+.016*j
			var p:=Vector3(.077*s,.139,z)
			d.cord([p,p+Vector3(.007*s,-.045,.0),p+Vector3(.004*s,-.074,.008),
				p+Vector3(-.009*s,-.107,.018)],.006,hair.lightened(rng.randf_range(0.,.093)))
		d.round_part(Vector3(s*.084,.031,-.01),Vector3(.003,.011,.003),BRASS,8,5)
		# Тонкая оправа, дужки огибают виски.
		var a:=Vector3(s*.034,.088,-.0934)
		d.half_ring(a,Vector2(.0265,.0199),0.,TAU,.0019,BRASS,19,.17*s)
		d.cord([a+Vector3(s*.0261,.004,.0045),a+Vector3(s*.039,.004,.0164),
			Vector3(.079*s,.088,.008)],.0024,WOOL,6)
	d.half_ring(Vector3(.0,.086,-.097),Vector2(.008,.004),0.,PI,.0017,BRASS,8)
	for j in 5:
		var rot:=Basis(Vector3.BACK,-.55+j*.021)
		d.round_part(Vector3(-.038-j*.005,.151-.005*j,-.072+.005*j),Vector3(.036,.012,.015),hair.lightened(j*.017),11,7,rot)
	# Собранные на затылке волосы, шарф прячет основание пряди.
	d.round_part(Vector3(.0,.005,.105),Vector3(.076,.056,.058),hair,14,8)
	d.round_part(Vector3(.0,.036,.118),Vector3(.04,.023,.04),RUST,11,6)

func _peaked(parent:Node3D) -> void:
	var d:=T.new()
	d.loft([[.127,.096,.107,.006],[.136,.101,.116,.006],[.17,.102,.119,.006],
		[.173,.11,.121,.005],[.196,.129,.143,-.001],[.211,.126,.142,-.001],[.226,.099,.111,.0],[.236,.008,.011,.0]],RUST,26,.0017)
	d.loft([[.124,.098,.112,.006],[.133,.102,.117,.006],[.166,.107,.121,.006]],
		WOOL,28,.001)
	d.loft([[.162,.109,.123,.006],[.167,.109,.124,.006]],BRASS,28)
	d.round_part(Vector3(.0,.132,-.094),Vector3(.103,.0092,.072),INK,24,7,Basis(Vector3.RIGHT,-.151))
	for s in [-1,1]:
		var p:=Vector3(.082*s,.146,-.068)
		d.tube(p,p+Vector3(.005*s,.0,-.006),.008,.008,BRASS,9)
		d.cord([p,Vector3(s*.042,.141,-.106),Vector3(.0,.141,-.116)],.0029,BRASS)
		d.cord([Vector3(s*.012,.187,-.14),Vector3(s*.038,.192,-.133),Vector3(s*.052,.198,-.124)],.0029,BRASS)
	var emblem:=Vector3(0.,.191,-.138)
	d.round_part(emblem,Vector3(.018,.019,.005),BRASS,15,8)
	d.round_part(emblem+Vector3.FORWARD*.004,Vector3(.013,.014,.004),RUST,12,7)
	d.box(emblem+Vector3.FORWARD*.008,Vector3(.012,.012,.003),PALE,Basis(Vector3.BACK,.785))
	d.build(parent,Vector3.ZERO,46.)

func _fur(parent:Node3D) -> void:
	var d:=T.new()
	d.loft([[.123,.094,.108],[.142,.108,.122],[.174,.109,.12],[.206,.105,.113,.002],
		[.226,.09,.098,.006],[.247,.064,.074,.012],[.26,.026,.027,.014]],FOREST,26,.002)
	for s in [-1,1]:
		var p:=Vector3(.087*s,.103,.015)
		d.round_part(p,Vector3(.032,.086,.084),WOOL,14,9)
		for j in 12:
			var a:=PI*j/11.
			var q:=p+Vector3(s*.002,-.081*sin(a),.067*cos(a))
			d.round_part(q,Vector3(.02,.021,.018),LINT.darkened(rng.randf_range(.2,.37)),8,5)
		d.cord([Vector3(.103*s,.079,-.027),Vector3(.107*s,.131,-.027),
			Vector3(.08*s,.186,-.094),Vector3(.065*s,.188,-.099)],.014,INK)
		var a:=Vector3(s*.047,.177,-.117)
		var rot:=Basis(Vector3.UP,-s*.289)
		for pair in [[.046,0.,INK],[.041,.009,BRASS],[.034,.015,Color("#4f6966")]]:
			var q:Vector3=a+rot*Vector3(0.,0.,-pair[1])
			d.tube(q,q+rot*Vector3.FORWARD*.014,pair[0],pair[0],pair[2],18)
		d.half_ring(a+rot*Vector3(0.,.0,-.03),Vector2(.028,.026),.544,1.5,.0023,Color("#b1c2ba"),9,s*.29)
	d.tube(Vector3(-.035,.177,-.118),Vector3(.035,.177,-.118),.011,.012,INK,8)
	d.build(parent,Vector3.ZERO,46.)

func tick(t:float,focus:Vector2,speaking:bool) -> void:
	var phase:=fposmod(t*1.214+(.0 if timur else 2.4),5.24)
	var openness:=clampf(absf(phase-.091)/.078,.045,1.)
	for m in eyes:m.scale.y=openness
	for p in pupils:
		p.position.x=clampf(focus.x*-.0081,-.005,.005)+sin(t*3.)*.0006
		p.position.y=clampf(focus.y*.007,-.0025,.0025)
	smile.position.y=.029-(.001+.0018*absf(sin(t*11.))) if speaking else .029

