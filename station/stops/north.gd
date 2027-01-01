extends "res://station/stops/yard.gd"
## Северная. Два подхода в обход лавинного щита сходятся под крышей
## фотопоста. Между щитом и залом остаётся действующая вышка участка.
const OXIDE=Color("#9a422e")
const EMBER=Color("#ed6837")
const PINE=Color("#254742")
const SAGE=Color("#56857c")
const FOG=Color("#adbec4")
const PORCELAIN=Color("#f1e8cd")
const SLATE=Color("#35484c")
const STAND=Vector3(18.14,.115,-11.2)
const SINK=deg_to_rad(4.)
const LEFT=Vector3.LEFT
const UP=Vector3.UP
const TEA=Vector3(25.6,.922,5.9)
var camera:MeshInstance3D
var slat:MeshInstance3D
var printout:MeshInstance3D
var antenna:MeshInstance3D
var sleeve:Node3D
var steam:MultiMeshInstance3D

func mount(parent:Node3D,key:String,make_model:=false)->void:
	var cached:=not make_model and (Kit.library.has(key) or not Modules.drawing and Kit.ready(key))
	super.mount(parent,key,make_model)
	# У облаков общие материал и форма, положение зависит от часов
	# конкретной смены. Новому двору нужен собственный буфер поз.
	if cached:steam.multimesh=_clouds(steam.multimesh.mesh)

func build()->void:
	crew("tamara",[
		[Vector3(16.87,.0,-3.22),1.58,"watch",10.6],
		[Vector3(20.8,.0,-3.66),.27,"write",4.6],
		[Vector3(23.61,.062,-4.59),-.58,"read",7.8],
		[Vector3(21.54,.0,-3.82),1.6,"idle",1.3]],[
		[Vector3(24.23,.062,-2.62),-1.96,"watch",8.6],
		[Vector3(22.83,.062,-3.19),1.44,"wave",3.9],
		[Vector3(16.87,.0,-3.22),1.92,"watch",7.7]])
	crew("radio",[[Vector3(18.34,.0,5.08),-2.67,"work",7.6],
		[Vector3(18.34,.0,5.08),1.03,"watch",3.5]])
	crew("tech",[[Vector3(18.76,.0,6.65),-.13,"pull",6.4],
		[Vector3(20.53,.0,6.9),.84,"measure",3.8]])
	crew("chef",[[Vector3(24.77,.0,6.52),-1.18,"work",5.2],
		[Vector3(24.61,.0,8.496),1.85,"carry",.12],
		[Vector3(22.85,.0,8.85),2.27,"carry",6.7],
		[Vector3(24.61,.0,8.496),.0,"watch",.21]])
	crew("observer",[[Vector3(21.64,.0,9.52),-2.96,"watch",3.4],
		[Vector3(21.64,.0,9.52),-.84,"drink",2.3],
		[Vector3(19.24,.0,10.06),2.9,"write",6.1]])
	_signs()
	_house()
	_radome()
	_darkroom()
	_tripod()
	_meteo()
	_samovar()
	_paths()

func animate(t:float,s:Dictionary)->void:
	# Левая и задняя опоры остаются на целых досках. Под правой
	# образуется зазор 73 мм, ему и соответствует крен на снимке.
	var roll:=.0 if s.done else SINK
	var pitch:=-atan(tan(roll)*.524/.89)
	camera.basis=Basis(Vector3.BACK,-roll)*Basis(Vector3.RIGHT,pitch)
	camera.position=STAND+(Basis.IDENTITY.z-camera.basis.z)*.55
	slat.basis=Basis(Vector3.RIGHT,-atan(2.*.524*sin(roll)/1.14))
	slat.position=STAND+Vector3(.524+.493*roll,.0,.8)
	printout.visible=s.returned
	var gust:=smoothstep(-.25,.78,sin(t*.92)+.47*sin(t*2.35))
	antenna.rotation.y=.27 if s.done else .27+.61*sin(t*.4)
	sleeve.rotation.y=.22*sin(1.76*t)+gust*.12*cos(3.2*t)
	sleeve.rotation.z=-.49+.46*gust+.065*sin(t*3.)
	var end:=sleeve
	for i in 4:
		end=end.get_child(0)
		end.rotation.z=-.109*(1.-gust)+.106*sin(6.7*t-i*1.7)
		end.rotation.y=.084*sin(8.*t-i*1.2)
	for j in 18:
		var age:=fposmod(t*.82+j*.38196,1.)
		var p:=Vector3(.23,.48,-.38) if j<9 else Vector3(-.2,.131,.047)
		p+=Vector3(age*age*(.186+gust*.56),.48*age,.024*sin(j+3.*t))
		var size:=.03+.25*age
		steam.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p))
		steam.multimesh.set_instance_color(j,Color(1.,.96,.89,.41*(1.-age)))

func _signs()->void:
	# Галерея над путём закрывает часть вида прямо по центру.
	# Указатели закреплены на щите, название читается поверх людей.
	var p:=Vector3(13.92,2.38,1.42)
	for side in [-1,1]:
		var a:=p+Vector3(.0,-.54*side,.0)
		var b:=a+Vector3(.0,.0,2.37*side)
		g.box(a,Vector3(.137,.46,4.74),PINE)
		g.box(a+UP*.19,Vector3(.15,.021,4.74),BRASS)
		g.box(a-UP*.19,Vector3(.15,.021,4.74),BRASS)
		g.tri(b+UP*.23,b-UP*.23,b+Vector3(.0,.0,.42*side),PINE)
		for s in [-1,1]:
			g.rod(b+Vector3(-.074,.12*s,-.14*side),b+Vector3(-.074,.0,.07*side),.042,GOLD)
		caption("ФОТОПОСТ" if side<0 else "МЕТЕОДВОР",a+Vector3(-.074,.0,.182),.267,-PI*.5,PORCELAIN,34.,true)
		g.rod(a+Vector3(.03,0.,1.7*side),a+Vector3(.76,.0,1.7*side),.088,IRON)
	g.box(p+Vector3(.0,.831,.0),Vector3(.26,.12,4.78),SNOW)
	p=Vector3(21.221,3.373,-6.31)
	wood.box(p,Vector3(.19,1.062,7.88),PINE)
	for s in [-1,1]:
		g.box(p+UP*s*.437,Vector3(.213,.043,7.65),GOLD)
		g.box(p+Vector3(.34,-.03,3.249*s),Vector3(.668,.161,.182),IRON)
		var star:=p+Vector3(-.12,.0,3.262*s)
		for k in 8:
			var a:=k*PI*.25
			var d:=Vector3(.0,cos(a),sin(a))
			var tip:=star+d*(.348 if k%2==0 else .183)
			for e in [-1,1]:
				var edge:=star+d.rotated(Vector3.RIGHT,e*PI/8.)*.078
				g.tri(star,tip,edge,GOLD if k%2==0 else EMBER)
	g.box(p+UP*.56,Vector3(.32,.102,7.94),SNOW)
	caption("СЕВЕРНАЯ",p+LEFT*.117,.719,-PI*.5,PORCELAIN,85.,true)

func _house()->void:
	# Низкая крыша крыльца опирается на стойки по концам, из-под неё
	# одновременно видны вышка и площадка для утренних наблюдений.
	var hall:=Vector3(29.48,2.04,-4.96)
	var dims:=Vector3(6.56,4.32,11.44)
	wood.box(hall,dims,BEAM)
	solid(hall,dims)
	shelter(Vector3(23.88,1.68,-4.96),Vector3(4.79,3.69,11.33))
	solid(Vector3(23.98,-.055,-4.96),Vector3(4.44,.234,11.33))
	for j in 46:
		var p:=Vector3(23.98,.013,-10.51+.247*j)
		wood.box(p,Vector3(4.44,.098,.242),CHEST.darkened(rng.randf_range(.04,.31)))
	for j in 22:
		var p:=Vector3(29.48,.062+j*.194,-4.96)
		var tint:=OXIDE.darkened(.044*(j%3))
		wood.box(p,Vector3(6.651,.186,11.527),tint)
	for z in [-10.625,.705]:
		for x in [26.13,32.83]:
			wood.box(Vector3(x,2.085,z),Vector3(.234,4.31,.232),TRIM)
		var peak:=Vector3(28.514,5.8,z)
		wood.tri(Vector3(26.12,4.16,z),Vector3(32.83,4.16,z),peak,OXIDE)
		wood.rod(Vector3(26.12,4.13,z),Vector3(32.83,4.13,z),.136,TRIM)
		for x in [27.2,29.9]:
			wood.rod(Vector3(x,4.13,z),peak,.093,TRIM)
	for row in [[21.44,3.62,26.58,4.2],[25.74,3.93,28.514,5.8],[28.514,5.8,33.34,3.91]]:
		var v:=Vector3(row[2]-row[0],row[3]-row[1],0.)
		var turn:=Basis(Vector3.BACK,atan2(v.y,v.x))
		var p:=Vector3(.5*(row[0]+row[2]),.5*(row[1]+row[3]),-4.96)
		wood.box(p,Vector3(v.length()+.07,.2,12.67),PINE,turn)
		g.box(p+turn.y*.174,Vector3(v.length()+.14,.182,12.73),SNOW,turn)
		solid(p,Vector3(v.length(),.27,12.67),turn)
		for j in 10:
			wood.box(p-turn.y*.142+Vector3.BACK*(j-4.5)*1.346,Vector3(v.length(),.123,.131),BEAM,turn)
	for z in [-10.39,.47]:
		var p:=Vector3(21.97,1.743,z)
		wood.box(p,Vector3(.217,3.569,.23),PINE)
		solid(p,Vector3(.22,3.57,.23))
		g.box(Vector3(21.97,.18,z),Vector3(.329,.42,.313),SLATE)
		wood.rod(p+UP*.82,p+Vector3(.89,1.756,.0),.113,TRIM)
		wood.rod(p+UP*.82,p+Vector3(.0,1.62,-.91*signf(z)),.113,TRIM)
		for h in [1.32,1.53]:
			g.box(Vector3(21.97,h,z),Vector3(.238,.124,.253),EMBER)
	wood.box(Vector3(21.97,3.33,-4.96),Vector3(.267,.27,12.39),WALL)
	for z in [-9.47,-6.99,-1.23]:
		_window(Vector3(26.091,1.986,z))
	for z in [-8.32,-1.67]:
		fixture(Vector3(24.259,2.724,z),1.149,.319,true)
	bulb(Vector3(22.14,2.62,-4.86),2.24,6.2)
	# Вытяжная труба и скат, обращённый к метеодвору.
	var pipe:=Vector3(30.57,5.69,-1.53)
	g.drum(pipe,.268,4.52,SLATE,16)
	for j in 3:g.drum(pipe+UP*(1.9-j*.42),.273,.234,OXIDE,16)
	g.drum(pipe+UP*2.19,.47,.12,IRON,16)
	g.drum(pipe+UP*2.28,.49,.11,SNOW,16,.22)
	_service_door(Vector3(26.091,.066,-4.328))
	_barometer(Vector3(26.06,2.669,-2.943))
	_ski_pair(Vector3(25.83,.083,-5.72))

func _window(p:Vector3)->void:
	wood.box(p,Vector3(.12,1.719,1.954),TRIM)
	g.box(p+LEFT*.071,Vector3(.071,1.523,1.74),PINE)
	# Рассеянный свет в окнах. Получается тёмный угол под стенкой
	# и тёплая середина, поверх неё силуэт занавески или плёнки.
	var pane:=p+LEFT*.123
	var ink:=Color("#e99556") if p.z< -8. else Color("#ffb75a")
	for i in 2:
		var l:=pane+UP*(i-1)*.719
		var r:=l+UP*.719
		var span:=Vector3.BACK*.827
		light.quad(l-span,l+span,r+span,r-span,GLINT)
		for j in 4:
			var k:int=light.paint.size()+j-4
			light.paint[k]=(GLINT if (j>=2)==(i==0) else ink)
	var shade:=pane+LEFT*.014
	for e in [-1,1]:
		var edge:Vector3=shade+Vector3.BACK*.825*e
		g.tri(edge+UP*.718,edge+Vector3(.0,.718,-.362*e),edge-UP*.275,FASCIA if p.z<.0 else TEAL)
		g.tri(edge-UP*.715,edge+Vector3(.0,-.715,-.119*e),edge-UP*.16,FASCIA if p.z<.0 else TEAL)
	if p.z< -8. or p.z>4.:
		g.rod(shade+Vector3(.0,.061,-.784),shade+Vector3(.0,.024,.783),.008,IRON)
		for j in 5:
			var photo:=shade+Vector3(-.007,-.021-j*.008,-.53+.25*j)
			g.box(photo,Vector3(.008,.181,.143),RUBBER,Basis(Vector3.RIGHT,.045*sin(j*9.)))
			g.box(photo+UP*.079,Vector3(.016,.047,.021),CHEST)
	glass.box(p+LEFT*.138,Vector3(.024,1.432,1.655),GLINT)
	for s in [-1,1]:
		wood.box(p+Vector3(-.173,0.,s*.318),Vector3(.094,1.492,.071),PINE)
		wood.box(p+Vector3(-.143,.86*s,0.),Vector3(.253,.113,2.19),TRIM)
	wood.box(p+Vector3(-.173,.267,0.),Vector3(.094,.074,1.735),PINE)

func _service_door(p:Vector3)->void:
	wood.box(p,Vector3(.125,.107,1.61),BEAM)
	wood.box(p+UP*1.22,Vector3(.113,2.44,1.646),TRIM)
	wood.box(p+UP*1.178+LEFT*.074,Vector3(.059,2.334,1.422),PINE)
	for k in 9:
		wood.box(p+Vector3(-.109,.592,-.604+.151*k),Vector3(.013,.971,.146),SAGE.darkened(.07*(k%3)))
	g.box(p+Vector3(-.109,1.547,.0),Vector3(.026,.717,1.135),IRON)
	light.box(p+Vector3(-.125,1.547,.0),Vector3(.014,.601,.991),GOLD)
	for e in [-1,1]:
		wood.box(p+Vector3(-.149,1.547,.166*e),Vector3(.057,.683,.041),PINE)
		g.box(p+Vector3(-.108,1.185+e*.93,.655),Vector3(.081,.116,.14),IRON)
	g.box(p+Vector3(-.141,2.118,.0),Vector3(.025,.219,1.205),SLATE)
	caption("СЛУЖЕБНАЯ",p+Vector3(-.162,2.125,.0),.122,-PI*.5,PORCELAIN,9.,true)
	g.box(p+Vector3(-.139,1.151,-.607),Vector3(.031,.357,.113),BRASS)
	g.tube(p+Vector3(-.191,1.043,-.607),p+Vector3(-.191,1.253,-.607),.019,.019,GOLD)
	for y in [1.046,1.257]:
		g.tube(p+Vector3(-.191,y,-.607),p+Vector3(-.151,y,-.607),.018,.018,GOLD)
	g.box(p+Vector3(-.526,.004,.0),Vector3(.734,.024,1.548),RUBBER)
	for j in 14:
		g.box(p+Vector3(-.203-j*.047,.019,.0),Vector3(.019,.011,1.529),IRON)

func _barometer(p:Vector3)->void:
	g.tube(p,p+LEFT*.157,.456,.456,IRON,24)
	g.tube(p+LEFT*.152,p+LEFT*.179,.419,.415,BRASS,24)
	g.tube(p+LEFT*.173,p+LEFT*.189,.391,.391,PAPER,24)
	for j in 12:
		var a:=TAU*j/12.
		g.box(p+Vector3(-.194,.326*cos(a),.326*sin(a)),Vector3(.013,.072,.021),RUBBER,Basis(Vector3.RIGHT,a))
	for d in [Vector3(.0,.149,-.209),Vector3(.0,.24,.135)]:
		g.rod(p+LEFT*.212,p+LEFT*.212+d,.023,IRON)
	g.tube(p+LEFT*.197,p+LEFT*.232,.034,.033,OXIDE)
	caption("мм рт. ст.",p+Vector3(-.21,-.162,.0),.055,-PI*.5,IRON,9.)
	for j in 3:
		var a:=(j-1)*PI*.47
		caption(str(760+(j-1)*20),p+Vector3(-.21,.223*cos(a),.223*sin(a)),.067,-PI*.5,SLATE,9.)

func _ski_pair(p:Vector3)->void:
	for s in [-1,1]:
		var a:=p+Vector3(.0,.0,.072*s)
		var b:=a+Vector3(.217,1.859,.083*s)
		wood.rod(a,b,.12,BRASS,.036)
		wood.rod(b,b+Vector3(-.061,.132,.0),.12,CHEST,.042)
		g.box(a+Vector3(.043,.694,.0),Vector3(.094,.241,.124),RUBBER)

func _radome()->void:
	# Фасетный купол и круговой ярус остекления видны поверх крыши
	# фотопоста со стороны соседних вагонов.
	var p:=Vector3(29.72,.0,-14.634)
	var r:=3.337
	g.drum(p+UP*2.381,r,4.96,PINE,16)
	g.drum(p+UP*3.48,r+.158,.241,OXIDE,16)
	g.drum(p+UP*4.77,r+.228,.238,IRON,16)
	g.drum(p+UP*4.91,r+.251,.124,SNOW,16)
	for j in 16:
		var rot:=Basis(UP,(j+.5)*PI/8.)
		var at:=p+rot.z*(r*cos(PI/16.))
		g.box(at+UP*4.09,Vector3(1.195,.86,.089),TRIM,rot)
		light.box(at+UP*4.09,Vector3(1.069,.714,.093),GOLD if j%5!=0 else Color("#81a39d"),rot)
		g.box(at+UP*4.09,Vector3(.048,.757,.125),SLATE,rot)
		g.box(at+UP*1.65-rot.x*.637,Vector3(.108,3.54,.192),SAGE,rot)
	var drum:=CylinderShape3D.new()
	drum.radius=r
	drum.height=4.96
	var footing:=CollisionShape3D.new()
	footing.position=p+UP*2.381
	footing.shape=drum
	touch.add_child(footing)
	g.drum(p+UP*5.57,2.47,1.31,SLATE,16,3.126)
	g.drum(p+UP*5.22,2.55,.18,EMBER,20)
	p+=UP*6.86
	var dome:=SphereShape3D.new()
	dome.radius=3.163
	var ceiling:=CollisionShape3D.new()
	ceiling.position=p
	ceiling.shape=dome
	touch.add_child(ceiling)
	for j in 8:
		# Соседние ряды сдвинуты на полшага, между полотнищами
		# оставлена тонкая полоса стального каркаса.
		for i in 16:
			var a:=_facet(j,i)
			var b:=_facet(j,i+1)
			var c:=_facet(j+1,i)
			var d:=_facet(j+1,i+1)
			_panel(p,a,c,b)
			if j<7:_panel(p,b,c,d)
	light.drum(p+UP*3.34,.113,.184,Color("#ff6227"))
	g.drum(p+UP*3.189,.137,.139,IRON)
	g.rod(Vector3(29.68,6.07,-11.89),Vector3(29.68,3.29,-10.51),.45,SLATE)

func _facet(j:int,i:int)->Vector3:
	var h:=(j-1.)*PI/14.
	var a:=PI/8.*(i-.5*j)
	return Vector3(cos(h)*cos(a),sin(h),cos(h)*sin(a))*3.163

func _panel(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->void:
	var m:=(a+b+c)/3.
	g.tri(p+a,p+b,p+c,SLATE)
	var center:=p+m.normalized()*.006
	g.tri(center+a.lerp(m,.023),center+b.lerp(m,.023),center+c.lerp(m,.023),
			SNOW.lerp(FOG,rng.randf_range(.0,.48)))

func _darkroom()->void:
	var p:=Vector3(24.93,.941,-7.41)
	var table:=Basis(Vector3.BACK,Vector3(.891,.454,.0).normalized(),Vector3(-.454,.891,.0).normalized())
	var at:=p+UP*.231
	_table(p,1.08,2.47,PINE)
	solid(p-UP*.441,Vector3(1.08,.987,2.47))
	wood.box(at,Vector3(2.07,.936,.069),WALL,table)
	light.box(at+table.z*.04,Vector3(1.96,.821,.016),Color("#fff6e3"),table)
	for j in 3:
		var rot:=table*Basis(Vector3.BACK,-SINK if j==2 else .0)
		var clip:=at+Vector3.BACK*(j-1)*.632+table.z*.052
		var frame:=Transform3D(rot,clip)
		g.box(clip,Vector3(.546,.67,.011),PAPER,rot)
		_photo(g,frame,.476,.488)
		g.box(clip+table.y*.346+table.z*.019,Vector3(.134,.116,.032),BRASS,table)
		g.tube(clip+table.y*.351+table.z*.021,clip+table.y*.351+table.z*.041,.023,.023,IRON,8)
		for k in j+1:
			g.box(frame*Vector3(.04*k-.021*j,-.284,.01),Vector3(.019,.046,.008),IRON,rot)
	for dz in [-.84,.84]:
		wood.rod(p+Vector3(.31,.0,dz),at+table.y*.38+Vector3.BACK*dz,.065,CHEST)
	g.box(p+Vector3(-.52,-.092,.0),Vector3(.138,.21,1.772),TEAL)
	caption("СНИМКИ  •  УТРО",p+Vector3(-.595,-.092,.0),.128,-PI*.5,PORCELAIN,12.,true)
	g.drum(p+Vector3(-.22,.075,1.1),.093,.138,IRON)
	g.drum(p+Vector3(-.22,.15,1.1),.079,.025,EMBER)
	point("photos","Сравнить снимки на просвет",at,Vector3(1.257,.804,2.231))
	# Возвращаясь к стенду, игрок видит свежую склеенную панораму.
	# Уголки прежних отпечатков всё ещё выступают из-под неё.
	var board:=Vector3(25.19,1.54,-1.512)
	wood.box(board,Vector3(.1,1.362,2.53),WALL)
	for e in [-1,1]:
		var leg:=Vector3(25.26,1.21,board.z+1.098*e)
		wood.box(leg,Vector3(.133,2.283,.132),PINE)
		wood.box(board+UP*.618*e+LEFT*.076,Vector3(.079,.117,2.561),GOLD)
		g.box(Vector3(25.26,.126,leg.z),Vector3(.83,.083,.167),IRON)
	var flat:=Basis(Vector3.BACK,UP,LEFT)
	var snap:=G.new()
	for i in 3:
		var center:=board+LEFT*.063+Vector3.BACK*(i-1)*.766
		var turn:=flat*Basis(Vector3.BACK,.056*cos(i*4.78))
		g.box(center,Vector3(.746,.71,.011),PAPER,turn)
		_photo(g,Transform3D(turn,center),.68,.37,false,i-1)
		g.tube(center+LEFT*.018+UP*.319,center+LEFT*.043+UP*.319,.034,.034,OXIDE)
		var line:String=["05.II  /  ЮЗ","06.II  /  Ю","07.II  /  СЗ"][i]
		caption(line,center+LEFT*.012-UP*.261,.061,-PI*.5,SLATE,7.)
	for e in [-1,1]:
		var clip:=board+Vector3(-.133,.347,1.076*e)
		g.box(clip,Vector3(.048,.181,.074),BRASS)
		g.box(clip+UP*.035,Vector3(.081,.022,.087),IRON)
	_photo(snap,Transform3D(flat,board+LEFT*.12),2.371,.583,true)
	printout=snap.node(shell,surface("iron"),false)
	var label:=G.caption(printout,"307 – 318",board+Vector3(-.181,-.112,-.701),.061,-PI*.5,PORCELAIN)
	label.visibility_range_end=9.
	label=G.caption(printout,"№ 353",board+Vector3(-.176,.154,.839),.047,-PI*.5,OXIDE)
	label.visibility_range_end=9.
	printout.visible=false
	caption("ПАНОРАМА",board+Vector3(-.076,.465,.0),.166,-PI*.5,TRIM,17.,true)
	point("panorama","Рассмотреть панораму",board+LEFT*.1,Vector3(.48,1.43,2.563))
	solid(board-UP*.385,Vector3(.195,2.174,2.53))

func _table(p:Vector3,dx:float,dz:float,c:Color)->void:
	wood.box(p-UP*.033,Vector3(dx,.079,dz),CHEST)
	wood.box(p-UP*.126,Vector3(dx-.063,.139,dz-.062),c)
	for i in [-1,1]:
		for j in [-1,1]:
			var v:=Vector3(i*(dx*.5-.092),.0,j*(dz*.5-.092))
			wood.box(p+v-UP*p.y*.499,Vector3(.089,p.y,.089),c)

func _photo(m:G,f:Transform3D,w:float,h:float,wide:=false,view:=0)->void:
	# Две вершины из видоискателя. У фотостола это один и тот же
	# ракурс, на стенде рядом с ним два старых боковых отпечатка.
	var ridge:=[.46,.561,.553,.751,.7,.892,.77,.703,.595,.63,.574,.799,.734,.82,.94,.756,.607,.641,.52,.587]
	m.box(f*Vector3(.0,.0,.011),Vector3(w,h,.008),FOG.lerp(PORCELAIN,.28),f.basis)
	var unit:=w/(ridge.size()-1)
	for j in ridge.size()-1:
		var x:=j*unit-.5*w
		var y:float=(ridge[posmod(j+5*view,ridge.size())]-.5)*h
		var v:float=(ridge[posmod(j+5*view+1,ridge.size())]-.5)*h
		var a:=f*Vector3(x,y,.017)
		var b:=f*Vector3(x+unit,v,.017)
		m.quad(f*Vector3(x,-.5*h,.017),f*Vector3(x+unit,-.5*h,.017),b,a,SLATE if y>v else SAGE)
		var snow:=f.basis.z*.002
		m.quad(a+snow,b+snow,b+snow-f.basis.y*.054*h,a+snow-f.basis.y*.117*h,PORCELAIN)
		m.quad(f*Vector3(x,-.5*h,.02),f*Vector3(x+unit,-.5*h,.02),
			f*Vector3(x+unit,-.29*h+v*.39,.02),f*Vector3(x,-.29*h+y*.39,.02),PINE)
	if wide:
		var base:=f*Vector3(.0,-.055,.025)
		m.box(base,Vector3(.429,.236,.009),FOG,f.basis)
		m.box(base+f.basis.y*.122,Vector3(.45,.024,.016),PORCELAIN,f.basis)
		var bore:=base+f.basis.z*.017
		m.tube(bore,bore+f.basis.z*.003,.119,.119,RUBBER,18)
		m.box(bore-f.basis.y*.063,Vector3(.239,.124,.004),RUBBER,f.basis)
		m.quad(f*Vector3(-.408,-.5*h,.028),f*Vector3(.408,-.5*h,.028),base+f.basis.x*.117,base-f.basis.x*.117,GREY)
		for e in [-1,1]:
			m.rod(bore+f.basis.z*.009-f.basis.y*.054+f.basis.x*.038*e,f*Vector3(.283*e,-.496*h,.049),.008,TRIM)
		for k in 6:
			var width:=.126+.033*k
			var y:=-.152-.025*k
			m.rod(f*Vector3(-width,y,.046),f*Vector3(width,y,.046),.008,BEAM)
		# Вкладыш у верхнего правого края.
		var paper:=f*Vector3(.839,.073,.042)
		m.box(paper,Vector3(.287,.296,.008),PORCELAIN,f.basis*Basis(Vector3.BACK,.065))
		m.box(f*Vector3(-.701,-.112,.045),Vector3(.571,.141,.009),SLATE,f.basis)
		for i in 2:
			var rail:=paper-f.basis.x*(.05+.048*i)+f.basis.z*.01
			m.rod(rail-f.basis.y*.118,rail+f.basis.y*.031,.008,PINE)
		for k in 6:
			var row:=paper+f.basis.y*(.023-.026*k)+f.basis.z*.01
			m.rod(row-f.basis.x*.109,row-f.basis.x*.039,.007,PINE)
		for i in [-1,1]:
			var edge:Vector3=paper+f.basis.y*(-.037+.032*i)+f.basis.z*.01
			m.rod(edge,edge+f.basis.x*.106,.007,PINE)
		var arrow:=paper-f.basis.y*.037+f.basis.z*.02
		m.rod(arrow-f.basis.x*.075,arrow+f.basis.x*.085,.011,OXIDE)
		for i in [-1,1]:
			m.rod(arrow+f.basis.x*.084,arrow+f.basis.x*.052+f.basis.y*.019*i,.008,OXIDE)
	else:
		var width:=w*.34
		for e in [-1,1]:m.rod(f*Vector3(-width,h*(-.252+.043*e),.023),f*Vector3(width,h*(-.252+.043*e),.023),.004,SLATE)
		for k in 4:
			var x:=width*(k/1.5-1.)
			m.rod(f*Vector3(x,-.371*h,.023),f*Vector3(x,-.163*h,.023),.005,SLATE)

func _tripod()->void:
	# Фотоплощадка. Средняя нога за аппаратом, две передние опоры
	# разведены на 1,048 м. Правая на короткой съёмной половице.
	var plank:=G.new()
	var cam:=G.new()
	var start:=STAND+Vector3(.0,-.061,.0)
	for j in range(-11,12):
		var x:=j*.262
		var tint:=CHEST.lerp(GREY,rng.randf_range(.07,.52))
		if j!=2:
			wood.box(start+Vector3.RIGHT*x,Vector3(.256,.122,4.52),tint)
		else:
			wood.box(start+Vector3(x,.0,1.53),Vector3(.256,.122,1.46),tint)
			wood.box(start+Vector3(x,.0,-1.62),Vector3(.256,.122,1.28),tint)
			plank.box(Vector3(.0,-.061,-.89),Vector3(.256,.122,1.769),tint)
			for k in [-1,1]:
				plank.drum(Vector3(.067*k,.0,-1.662),.025,.014,IRON,7)
			wood.box(start+Vector3(x,-.042,-.09),Vector3(.316,.012,1.78),RUBBER)
		for edge in [-1,1]:
			g.drum(start+Vector3(x,.061,2.117*edge),.014,.009,SLATE,6)
	solid(start,Vector3(6.,.122,4.52))
	# Латунные башмаки, замки телескопических ног и уровень.
	var pivot:=Vector3(.0,1.17,.0)
	for toe in [Vector3(-.524,.0,-.34),Vector3(.524,.0,-.34),Vector3(.0,.0,.55)]:
		# Контуры мелом упомянуты в разговоре с Тамарой. Правая
		# метка движется вместе с половицей, остальные на настиле.
		if toe.x>.0:_chalk(plank,Vector3(-.017,.003,-1.14))
		else:_chalk(g,STAND+toe+UP*.003)
		cam.drum(toe+UP*.026,.057,.055,RUBBER)
		cam.tube(toe,pivot,.023,.042,GOLD)
		cam.tube(toe.lerp(pivot,.439),pivot,.038,.045,SLATE)
		cam.tube(toe.lerp(pivot,.42),toe.lerp(pivot,.49),.046,.046,EMBER)
		cam.rod(toe.lerp(pivot,.49),UP*.532,.022,IRON)
	for i in 3:
		cam.drum(pivot+UP*(i-.5)*.043,.133-.014*i,.043,BRASS if i==1 else RUBBER)
	cam.rod(pivot+UP*.024,pivot+Vector3(.144,-.132,.311),.022,IRON)
	cam.tube(pivot+Vector3(.127,-.112,.254),pivot+Vector3(.18,-.171,.409),.031,.034,RUBBER)
	var box:=pivot+UP*.199
	cam.box(box,Vector3(.439,.237,.241),RUBBER)
	cam.box(box+UP*.089,Vector3(.446,.086,.249),SLATE)
	cam.box(box+UP*.128,Vector3(.204,.071,.168),IRON)
	cam.box(box+Vector3(.094,.0,.125),Vector3(.174,.121,.023),FOG)
	cam.box(box+Vector3(.094,.0,.129),Vector3(.155,.099,.022),PINE)
	cam.box(box+Vector3(.0,.123,.093),Vector3(.103,.058,.151),RUBBER)
	for e in [-1,1]:
		cam.drum(box+Vector3(.151*e,.156,.054),.046,.061,GREY,16)
		cam.drum(box+Vector3(.151*e,.191,.054),.032,.012,IRON,16)
		cam.box(box+Vector3(.232*e,-.014,.0),Vector3(.053,.102,.069),BRASS)
		cam.tube(box+Vector3(.234*e,-.013,.0),box+Vector3(.233*e,-.349,.073),.011,.011,OXIDE)
	cam.tube(box+Vector3(.233,-.349,.073),box+Vector3(-.233,-.349,.073),.012,.012,OXIDE)
	var lens:=box+Vector3(.0,.0,-.116)
	for k in 6:
		cam.tube(lens-Vector3.BACK*k*.052,lens-Vector3.BACK*(k+1)*.052,.106,.106,
			[RUBBER,SLATE,IRON,BRASS,RUBBER,IRON][k],20)
	cam.tube(lens-Vector3.BACK*.307,lens-Vector3.BACK*.321,.086,.086,TEAL,20)
	cam.tube(lens-Vector3.BACK*.32,lens-Vector3.BACK*.325,.057,.057,RUBBER,20)
	cam.tube(box+Vector3(-.179,-.02,.148),box+Vector3(-.038,-.02,.148),.015,.015,LIME,8)
	cam.ellipsoid(box+Vector3(-.109,-.02,.164),Vector3(.015,.011,.006),GLINT,8,4)
	slat=plank.node(shell,surface("wood"))
	camera=cam.node(shell,surface("iron"))
	solid(STAND+UP*.721,Vector3(.762,1.516,.591))
	point("tripod","Осмотреть штатив",STAND+Vector3(.0,.799,-.051),Vector3(1.412,1.654,1.277))
	for s in [-1,1]:
		var a:=STAND+Vector3(2.9*s,.0,-2.14)
		var b:=a+Vector3.BACK*3.976
		for p in [a,b]:
			wood.box(p+UP*.593,Vector3(.143,1.32,.154),PINE)
			g.box(p+UP*1.04,Vector3(.156,.166,.162),EMBER)
		for h in [.472,1.194]:
			wood.rod(a+UP*h,b+UP*h,.084,CHEST)
		solid((a+b)*.5+UP*.6,Vector3(.156,1.353,4.14))
		var stop:=a+UP*1.623
		g.rod(a+UP*1.119,stop,.049,IRON)
		light.drum(stop,.093,.198,GOLD,8)
		g.drum(stop+UP*.144,.144,.093,SLATE,8)
		g.drum(stop+UP*.199,.161,.078,SNOW,8)
	wood.box(STAND+Vector3(.0,.393,-2.153),Vector3(5.842,.438,.127),PINE)
	g.box(STAND+Vector3(.0,.637,-2.153),Vector3(5.842,.082,.182),SNOW)
	caption("ПОСТ  01",STAND+Vector3(-1.85,.405,-2.079),.19,.0,PORCELAIN,16.,true)
	for k in 4:
		var p:=STAND+Vector3(-1.958+1.31*k,.71,-2.106)
		g.rod(p-UP*.091,p+UP*.245,.045,TRIM)
		for j in 2:
			if k<3:g.rod(p+UP*(.062+j*.141),p+Vector3(1.31,.062+j*.141,.0),.022,IRON)
	solid(STAND+Vector3(.0,.305,-2.153),Vector3(5.855,.64,.14))
	bulb(STAND+Vector3(-1.93,2.11,-1.437),1.69,5.1)

func _chalk(m:G,p:Vector3)->void:
	for j in 18:
		var v:=Vector3.RIGHT.rotated(UP,j*TAU/18.)*.092
		var next:=v.rotated(UP,TAU/18.)
		m.quad(p+v*.936,p+v*1.094,p+next*1.094,p+next*.936,PORCELAIN)

func _meteo()->void:
	var mount:=Vector3(18.86,.0,5.87)
	for e in [-1,1]:
		var foot:=mount+Vector3(.614*e,.0,.0)
		g.rod(foot,mount+UP*1.21,.076,SLATE)
		g.box(foot,Vector3(.174,.153,.437),RUBBER)
	g.drum(mount+UP*1.354,.063,2.791,SLATE)
	g.drum(mount+UP*1.137,.152,.314,BRASS)
	g.rod(mount+UP*1.2,mount+UP*1.2+Vector3.BACK*.318,.041,IRON)
	g.box(mount+Vector3(-.318,.81,.0),Vector3(.476,.344,.276),TEAL)
	g.box(mount+Vector3(-.318,.81,-.15),Vector3(.391,.227,.03),IRON)
	for j in 5:g.drum(mount+Vector3(-.51+.093*j,.998,.0),.034,.059,GOLD)
	solid(mount+UP*.724,Vector3(1.217,1.483,.422))
	var spare:=G.new()
	spare.tube(LEFT*1.594,-LEFT*1.649,.033,.033,IRON)
	for j in 9:
		var arm:=Vector3(-1.47+j*.379,.0,.0)
		var dz:=Vector3.BACK*(1.16-.068*j)
		spare.tube(arm-dz,arm+dz,.023,.023,FOG,6)
		spare.box(arm,Vector3(.101,.104,.143),OXIDE)
	antenna=spare.node(shell,surface("iron"))
	antenna.position=mount+UP*2.761
	bulb(mount+Vector3(.67,2.46,.37),1.87,4.8)
	# Белая жалюзийная будка, осадкомер и рейки высоты снега.
	var hut:=Vector3(19.09,.0,11.316)
	for i in [-1,1]:
		for j in [-1,1]:
			var p:=hut+Vector3(.53*i,.886,.447*j)
			wood.box(p,Vector3(.089,1.889,.091),PORCELAIN)
			g.box(p-UP*.761,Vector3(.105,.357,.113),SLATE)
	for j in 9:
		var at:=hut+UP*(1.117+j*.081)
		for e in [-1,1]:
			wood.box(at+LEFT*.514*e,Vector3(.034,.094,.92),PORCELAIN,Basis(Vector3.BACK,-.421*e))
			wood.box(at+Vector3.BACK*.434*e,Vector3(1.046,.094,.034),PORCELAIN,Basis(Vector3.RIGHT,-.421*e))
	wood.box(hut+UP*1.813,Vector3(1.397,.127,1.217),SAGE)
	g.box(hut+UP*1.949,Vector3(1.43,.166,1.254),SNOW)
	wood.box(hut+UP*1.041,Vector3(1.313,.094,1.176),TRIM)
	solid(hut+UP*.981,Vector3(1.211,2.008,1.003))
	for p in [Vector3(16.,.0,12.1),Vector3(22.9,.0,15.2),Vector3(16.,.0,-16.13)]:
		wood.box(p+UP*1.221,Vector3(.079,2.572,.172),PORCELAIN)
		for j in 12:
			g.box(p+UP*(.11+.2*j),Vector3(.092,.092,.183 if j%5==0 else .094),OXIDE)
		solid(p+UP*1.19,Vector3(.16,2.671,.179))
	var pole:=Vector3(21.86,.0,11.748)
	g.drum(pole+UP*.25,.22,.511,IRON)
	g.drum(pole+UP*2.714,.053,5.564,TRIM)
	solid(pole+UP*2.714,Vector3(.235,5.57,.246))
	for i in 6:g.drum(pole+UP*(.782+.828*i),.063,.382,OXIDE)
	var parent:=shell
	for k in 5:
		var piece:=G.new()
		piece.tube(Vector3.ZERO,Vector3.RIGHT*.637,.443-.059*k,.443-.059*(k+1),EMBER if k%2==0 else PORCELAIN,12,false)
		var part:=piece.node(parent,surface("cloth"),false)
		part.position=pole+UP*5.294 if not k else Vector3.RIGHT*.629
		if not k:sleeve=part
		parent=part

func _samovar()->void:
	# Летняя кухня соединена с домом тёплой стеной. Повар выносит чай
	# отсюда к наблюдательнице. Стол остаётся с краю короткого маршрута.
	var hut:=Vector3(28.736,1.467,4.311)
	wood.box(hut,Vector3(4.516,3.124,7.132),PINE)
	solid(hut,Vector3(4.516,3.124,7.132))
	for j in 17:
		wood.box(hut+UP*(j-8)*.184,Vector3(4.566,.176,7.17),SAGE.darkened((j%3)*.06))
	for z in [2.05,5.903]:_window(Vector3(26.386,1.692,z))
	for z in [1.01,7.72]:
		wood.box(Vector3(23.761,1.363,z),Vector3(.158,2.77,.159),PINE)
		solid(Vector3(23.761,1.363,z),Vector3(.166,2.77,.159))
		wood.rod(Vector3(23.761,2.039,z),Vector3(24.59,2.751,z),.124,CHEST)
	var shade:=Vector3(27.27,3.108,4.353)
	var rot:=Basis(Vector3.BACK,.123)
	wood.box(shade,Vector3(8.012,.23,7.916),PINE,rot)
	g.box(shade+UP*.216,Vector3(8.138,.244,7.996),SNOW,rot)
	solid(shade,Vector3(8.012,.23,7.916),rot)
	shelter(Vector3(24.925,1.296,4.33),Vector3(3.135,2.863,7.878))
	wood.box(Vector3(23.738,2.496,4.343),Vector3(.188,.19,7.671),OXIDE)
	for z in [1.13,3.289,5.414,7.599]:
		wood.box(Vector3(24.977,2.646,z),Vector3(3.434,.142,.135),WALL,rot)
	fixture(Vector3(24.74,2.181,6.11),.568,.237,true)
	_table(TEA,.982,1.991,SAGE)
	solid(TEA-UP*.443,Vector3(.982,.965,1.991))
	var pot:=TEA+Vector3(.23,.0,-.38)
	g.drum(pot+UP*.059,.153,.102,IRON,14,.082)
	g.drum(pot+UP*.156,.082,.113,BRASS,16,.174)
	g.drum(pot+UP*.272,.174,.144,BRASS,16,.157)
	g.drum(pot+UP*.371,.166,.064,GOLD,16,.087)
	g.drum(pot+UP*.434,.057,.091,IRON,12)
	for e in [-1,1]:
		var handle:=pot+Vector3(.0,.285,.237*e)
		g.rod(handle,pot+Vector3(.0,.26,.151*e),.037,BRASS)
		g.rod(handle+UP*.059,handle-UP*.059,.041,BEAM)
	g.rod(pot+UP*.19,pot+Vector3(-.263,.187,.0),.032,BRASS)
	g.rod(pot+Vector3(-.252,.142,.0),pot+Vector3(-.252,.236,.0),.022,GOLD)
	for i in 4:
		var mug:=TEA+Vector3(-.2+.276*(i%2),.007,.047+.231*floorf(i*.5))
		g.drum(mug+UP*.054,.063,.108,PORCELAIN,10)
		g.drum(mug+UP*.111,.066,.013,TEAL,10)
		g.drum(mug+UP*.117,.056,.004,WALL,10)
		var side:=Vector3(-.17,.0,1. if i%2 else -1.)
		var handle:=mug+UP*.064+side*.059
		var prev:=handle+UP*.033
		for k in range(1,8):
			var pt:=handle+UP*.033*cos(k*PI/7.)+side*.047*sin(k*PI/7.)
			g.rod(prev,pt,.013,TEAL)
			prev=pt
	g.drum(TEA+Vector3(.0,.027,.69),.157,.034,TRIM)
	for j in 3:
		g.ellipsoid(TEA+Vector3(-.09+j*.081,.08,.72-.13*(j%2)),Vector3(.073,.051,.056),BRASS,8,4)
	_steam()
	for j in 6:
		for k in 6-j:
			var log_end:=Vector3(26.05,.109+.185*j,3.223+j*.106+k*.212)
			wood.tube(log_end,log_end+LEFT*.632,.107,.099,BEAM,7)
			wood.tube(log_end+LEFT*.631,log_end+LEFT*.645,.082,.082,GOLD,7)
	solid(Vector3(25.822,.503,3.763),Vector3(.844,1.076,1.306))

func _steam()->void:
	# Облака задаются игровым временем, пауза останавливает
	# пар из кружки и самовара. Все клубы используют одну поверхность.
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.0)])
	var texture:=GradientTexture2D.new()
	texture.gradient=gradient
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1.,.5)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=texture
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=mat
	steam=MultiMeshInstance3D.new()
	steam.multimesh=_clouds(quad)
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.position=TEA
	steam.visibility_range_end=24.
	shell.add_child(steam)

func _clouds(quad:Mesh)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=quad
	mm.instance_count=18
	return mm

func _paths()->void:
	trail([Vector3(12.12,.0,-4.597),Vector3(21.757,.0,-4.597)],1.869)
	trail([Vector3(18.21,.0,-5.552),Vector3(18.21,.0,-8.941)],1.681)
	trail([Vector3(12.08,.0,6.44),Vector3(15.16,.0,6.603),Vector3(17.382,.0,8.448),
		Vector3(21.918,.0,8.148),Vector3(23.241,.0,6.967)],1.421)
	trail([Vector3(22.079,.0,.741),Vector3(22.079,.0,7.374)],1.372)
	for p in [Vector3(34.85,.0,-4.),Vector3(35.,.0,12.6),Vector3(30.06,.0,13.871),Vector3(13.461,.0,16.912)]:
		for j in 4:
			var v:Vector3=p+Vector3(.48*sin(j*3.),-.32,j*1.215)
			g.ellipsoid(v,Vector3(1.465,rng.randf_range(.598,1.109),2.167),SNOW,9,5)
