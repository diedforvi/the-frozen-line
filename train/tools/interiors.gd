extends "res://train/tools/fixtures.gd"
## Детали ближнего плана. Стены и проходы остаются общей сеткой, макеты бланков,
## крепёж, карнизы, надписи и личные вещи собираются в одну дополнительную.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const SEAL:=0x8c2935
const BLUEPRINT:=0x234463
const INDIGO:=0x364572
const VELLUM:=0xf3e7c9
const COPPER:=0xbb6f3b
const DARK_BRASS:=0x836044
const SKY:=0x76a8b7
const AZURE:=0x2d6877
const THREAD:=0xebce97
const OCHRE:=0xe6a143
const TURQUOISE:=0x6daaa0
const SAGE:=0x609279
const LEMON:=0xffd251
const FERN:=0x467248
const DARK_FERN:=0x305b42
const METAL:=0x4a5b63
const CERAMIC:=0xf4edda
const FRAME:=0x48342f
const CARD:=0xedcf9c
const STILL:=0x534032
const SKYLINE:=0x68a1b3

func build(kind:int)->ArrayMesh:
	indoor=true
	_details(kind)
	_carpentry(kind)
	_floor_inlay(kind)
	_fixtures(kind)
	_archives(kind)
	return mesh()

func _details(_kind:int):
	pass

func wall(s:float)->Basis:
	return Basis(Y,-s*PI/2.)

func on_table(s:float,tilt:=.0)->Basis:
	return Basis(Y,-s*PI/2.+tilt)*Basis(X,-PI/2.)

# Местная система надписи. X вправо, Y вверх, Z от поверхности к читателю.
func print_at(c:Vector3,b:Basis,text:String,h:float,ink:int,w:=0.):
	letters(c,text,h,ink,0.,w,b)

func patch(c:Vector3,b:Basis,w:float,h:float,tint:int):
	face(c,b.x*(w*.5),b.y*(h*.5),b.z,tint)

func rule(c:Vector3,b:Basis,a:Vector2,d:Vector2,thickness:float,tint:int):
	var from:=c+b.x*a.x+b.y*a.y
	var to:=c+b.x*d.x+b.y*d.y
	if from.distance_squared_to(to)<.00000001:return
	face((from+to)*.5,(from-to)*.5,(from-to).normalized().cross(b.z)*(thickness*.5),b.z,tint)

func corners(c:Vector3,b:Basis,w:float,h:float,diam:float,tint:int):
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			cyl(c+b.x*w*.5*s+b.y*h*.5*t,b.z,.5*diam,.45*diam,tint,6)

# Вторая шкала поверх циферблатов fixtures.dial. Основание совпадает с осью прибора.
func calibration(c:Vector3,b:Basis,r:float,units:String,maximum:int):
	var p:=c+b.z*.062
	ring(c+b.z*.052,b.z,.899*r,.073*r,.014,BRONZE,24)
	for i in 25:
		var phase:=2.215-i*(4.43/24.)
		var d:=b.y.rotated(b.z,phase)
		var tint:=RED if i>=21 else INK
		var mark:=p+d*r*.729
		var end:=p+d*r*(.61 if i%6==0 else .668)
		face((mark+end)*.5,(mark-end)*.5,d.cross(b.z)*r*.014,b.z,tint)
		if i%6==0:
			print_at(p+d*r*.462,b,str(roundi(maximum*i/24.)),r*.099,tint,r*.23)
	print_at(p-b.y*r*.49,b,units,.109*r,INK,.48*r)
	cyl(c+b.z*.086,b.z,r*.063,.005,GOLD,8)

func plate(c:Vector3,b:Basis,w:float,h:float,title:String,tint:=PINE,ink:=PAPER,frame:=BRASS):
	patch(c,b,w,h,frame)
	patch(c+b.z*.0015,b,w-.016,h-.014,tint)
	print_at(c+b.z*.003,b,title,h*.472,ink,w-.044)
	if h>.088:
		corners(c+b.z*.003,b,w-.029,h-.029,.009,BRONZE)

func nib(c:Vector3,b:Basis,ink:=INDIGO):
	# Цанговое перо, позолоченный зажим и скобка.
	cyl(c,b.x,.0066,.151,ink,10)
	for t:float in [-.058,.012,.063]:
		cyl(c+b.x*t,b.x,.0072,.004,BRASS,10)
	cyl(c-b.x*.084,-b.x,.0067,.021,BRASS,8,.001)
	cyl(c+b.x*.038,b.x,.0083,.041,INK,10)
	rod(c+b.z*.009+b.x*.021,c+b.z*.009+b.x*.051,.002,BRASS,6)

func wax_seal(c:Vector3,b:Basis,r:float):
	cyl(c,b.z,r,.004,SEAL,14)
	ring(c+b.z*.002,b.z,r*.82,r*.09,.002,0xb3412d,14)
	for i in 4:
		var dir:=b.y.rotated(b.z,i*PI*.5)
		tri(c+b.z*.003+dir*r*.551,c+b.z*.003+b.x.rotated(b.z,i*PI*.5)*r*.159,
			c+b.z*.003-b.x.rotated(b.z,i*PI*.5)*r*.159,b.z,0xdb7751)

func letter(c:Vector3,b:Basis,w:=.22,front:=true,color:=VELLUM):
	var h:=w*.625
	box(c-b.z*.001,Vector3(w,h,.004),color,.001,b)
	var p:=c+b.z*.0017
	if not front:
		for s:float in [-1,1]:
			rule(p,b,Vector2(.493*w*s,.481*h),Vector2(.0,-.183*h),.002,BRONZE)
			rule(p,b,Vector2(.496*w*s,-.477*h),Vector2(.132*w*s,.0),.0014,BRONZE)
		wax_seal(p-b.y*h*.181,b,w*.073)
		return
	for i in 12:
		for s:float in [-1,1]:
			var x:=w*(.079*i-.436)
			rule(p,b,Vector2(x,h*s*.419),Vector2(x+w*.048,h*s*.481),.003,INDIGO if i%2 else RED)
	var stamp:=p+b.x*w*.353+b.y*h*.258
	patch(stamp,b,w*.137,h*.223,AZURE)
	patch(stamp+b.z*.001,b,w*.106,h*.181,SKY)
	tri(stamp+b.z*.0015-b.x*.011-b.y*.009,stamp+b.z*.0015+b.y*.007,stamp+b.z*.0015+b.x*.009-b.y*.009,b.z,CLOTH)
	ring(stamp+b.z*.002-b.x*w*.089-b.y*h*.046,b.z,w*.085,.0016,.001,INDIGO,16)
	for i in 4:
		var width:=w*(.41+.056*sin(i*1.173))
		patch(p+b.x*w*.137+b.y*h*(.061-i*.104),b,width,.0025,INDIGO)
	for i in 3:
		patch(p-b.x*w*.259+b.y*h*(.339-.071*i),b,.047-.006*i,.002,SEAL)

func gridded_form(c:Vector3,b:Basis,title:String,rows:Array,cargo:=false):
	# Лист лежит на папке с зажимом. Последняя строка и графа подписи прерваны.
	box(c-b.z*.008,Vector3(.269,.363,.016),SADDLE,.006,b)
	box(c+b.z*.003,Vector3(.243,.336,.006),VELLUM,.002,b)
	var p:=c+b.z*.0066
	for i in 2:
		patch(p+b.x*(.112-i*.224),b,.0016,.301,INDIGO)
		patch(p+b.y*(.15-i*.30),b,.224,.0016,INDIGO)
	box(p+b.y*.165+b.z*.003,Vector3(.062,.019,.008),BRONZE,.002,b)
	print_at(p+b.y*.126,b,title,.014,BLUEPRINT,.195)
	print_at(p+b.y*.103,b,"ИНЕЙ  —  ЗАРЕЧЬЕ",.0086,SEAL,.177)
	for i in 7:
		patch(p+b.y*(.083-.024*i),b,.222,.0012,INDIGO)
		if i<rows.size():
			print_at(p+b.y*(.069-.024*i)-b.x*.022,b,rows[i],.009,BLUEPRINT,.158)
			print_at(p+b.y*(.069-.024*i)+b.x*.081,b,"%02d"%(1+2*i),.009,BLUEPRINT,.039)
	patch(p+b.x*.057+b.y*.011,b,.0012,.144,INDIGO)
	for i in 3:
		patch(p-b.x*.034-b.y*(.079+.026*i),b,.142,.0012,SEAL)
	if cargo:
		var seal:=p+b.x*.066-b.y*.102+b.z*.0006
		ring(seal,b.z,.034,.002,.001,SEAL,24)
		ring(seal,b.z,.027,.001,.001,SEAL,24)
		print_at(seal+b.z*.001,b*Basis(Z,.352),"СМ",.012,SEAL,.033)
	# Карандашом начато последнее слово.
	for i in 16:
		var pt:=Vector2(-.087+i*.0037,-.102+.004*sin(i*1.938)+.007*cos(i*.641))
		var next:=Vector2(-.087+(i+1)*.0037,-.102+.004*sin((i+1)*1.938)+.007*cos((i+1)*.641))
		rule(p+b.z*.0008,b,pt,next,.0017,INDIGO)
	nib(p+b.z*.009+b.x*.104-b.y*.022,b*Basis(Z,-1.167))

func _carpentry(kind:int):
	var saloon:=kind in [L.DINER,L.PASSENGER]
	for a:float in [-1,1]:
		var b:=wall(a)
		for spec in L.windows(kind):
			var z:float=spec[0]
			var width:float=spec[1]
			var foot:=Vector3(1.315*a,2.079,z)
			# Защёлка и вентиляционная планка.
			box(foot,Vector3(.028,.062,.157),BRONZE,.006)
			cyl(foot+b.z*.016,b.z,.026,.023,GOLD,8)
			box(foot+b.z*.045+Y*.017,Vector3(.026,.043,.115),WALNUT,.008)
			for s:float in [-1,1]:
				cyl(foot+b.z*.016+Z*.056*s,b.z,.008,.014,CHROME,6)
				if not saloon:
					var f:=Vector3(a*1.329,2.068,z+s*(width*.5-.041))
					patch(f,b,.149,.061,BRONZE)
					patch(f-Z*s*.056+Y*.041,b,.036,.134,BRONZE)
					for dx:float in [-.019,.05]:
						cyl(f+b.z*.004+Z*dx,b.z,.009,.009,GOLD,6)
					cyl(f+b.z*.004-Z*s*.056+Y*.089,b.z,.009,.009,GOLD,6)
			if not saloon:
				var lintel:=Vector3(a*1.293,3.126,z)
				for s:float in [-1,1]:
					box(lintel+Z*(width*.383*s),Vector3(.086,.042,.044),STEEL)
				cyl(lintel,Z,.016,width*.893,BRASS,8)
		if kind!=L.TANK:
			var far:=Vector3(a*1.351,3.219,-6.451)
			patch(far,b,.432,.083,PINE)
			print_at(far+b.z*.002,b,"ВЫХОД",.043,BRASS,.386)

func _floor_inlay(kind:int):
	var z0:=4.231 if kind==L.TANK else -9.186
	var saloon:=kind in [L.MAIL,L.PASSENGER,L.LUGGAGE,L.DINER]
	var floor:=Basis(X,-PI/2.)
	var linen:=0xd29b5d if saloon else 0xd39b32
	for i in floori((9.185-z0)/.492):
		var z:=z0+.334+i*.492
		for s:float in [-1,1]:
			var p:=Vector3(.292*s,.918,z)
			if saloon:
				patch(p,floor*Basis(Z,PI/4.),.023,.023,linen)
				patch(p-X*.052*s,floor,.043,.008,linen)
				if i%2==0:
					patch(p-X*.14*s,floor*Basis(Z,PI/4.),.036,.036,linen)
					patch(p-X*.14*s,floor*Basis(Z,PI/4.),.019,.019,SADDLE)
				patch(p-X*.06*s+Z*.246,floor,.137,.004,BRONZE)
			elif i%3==0:
				patch(p,floor*Basis(Z,.516*s),.041,.103,YELLOW)
	var grate:=Vector3(.905,.922,5.8)
	for s:float in [-1,1]:
		box(grate+Z*s*.698,Vector3(.922,.008,.033),BRONZE)
		for x:float in [-.371,.0,.371]:
			cyl(grate+Z*.698*s+X*x+Y*.006,Y,.009,.009,SILVER,6)

func _fixtures(kind:int):
	var start:=4.231 if kind==L.TANK else -9.186
	var saloon:=kind in [L.MAIL,L.PASSENGER,L.LUGGAGE,L.DINER]
	var length:=9.185-start
	for s:float in [-1,1]:
		var conduit:=Vector3(.713*s,3.404,start+length*.5)
		cyl(conduit,Z,.015,length-.072,BRONZE if saloon else GUN,8)
		for i in floori(length/1.351):
			var p:=conduit+Z*(-length*.5+.485+i*1.351)
			box(p+Y*.021,Vector3(.067,.064,.023),BRONZE if saloon else SILVER,.004)
			cyl(p-Y*.011,Y,.012,.012,STEEL,6)
	for i in 7:
		var z:=-8.332+i*2.784
		if z<start+.28:continue
		for s:float in [-1,1]:
			var seat:=Vector3(s*.475,3.398,z)
			box(seat,Vector3(.128,.026,.149),DARK_BRASS if saloon else STEEL)
			cyl(seat-Y*.016,Y,.027,.012,BRASS if saloon else SILVER,8)
			box(Vector3(s*1.124,3.393,z),Vector3(.212,.029,.119),STEEL if not saloon else MAHOGANY)
			for t:float in [-1,1]:
				cyl(Vector3(s*1.124+t*.071,3.378,z),Y,.014,.017,BRASS,6)
		var c:=Vector3(0,3.307,z)
		if saloon:
			ring(c+Y*.077,Y,.224,.018,.016,BRASS,24)
			for j in 8:
				var d:=X.rotated(Y,j*PI/4.)
				rod(c+d*.219+Y*.079,c+d*.188-Y*.069,.005,BRONZE,5)
		else:
			for s:float in [-1,1]:
				box(c+X*.396*s-Y*.009,Vector3(.048,.094,.192),STEEL,.008)
				box(c+X*.427*s-Y*.002,Vector3(.026,.081,.099),INK)

func _archives(kind:int):
	var d:=L.direction(kind)
	var side:=Vector3(-1.368,2.348,8.48*d)
	# Доска для отметок о последнем рейсе за створками архива.
	var b:=wall(-1.)
	box(side,Vector3(.043,.863,.969),OAK,.011)
	patch(side+X*.026,b,.901,.791,CANVAS)
	var titles:=["ПИСЬМО","ОТКРЫТКА","СХЕМА","БИРКА","РЕЦЕПТ","ЗАМЕРЫ","ЗАКАЗ","ЖУРНАЛ"]
	var words:=["С МАЯКА","ЗИМА","МОСТА","18 / А","КОРИЦА","РЕКА","ДЕПО","07 • 12"]
	var paper:=side+X*.03+Z*.194+Y*.025
	var paper_axes:=b*Basis(Z,.086)
	patch(paper,paper_axes,.355,.49,PAPER)
	print_at(paper+X*.002+paper_axes.y*.184,paper_axes,titles[kind],.038,SEAL,.267)
	print_at(paper+X*.002+paper_axes.y*.109,paper_axes,words[kind],.024,INDIGO,.247)
	for i in 7:
		var w:=.209+.047*sin(i*2.314)
		patch(paper+X*.002+paper_axes.y*(.046-.031*i)-paper_axes.x*.019,paper_axes,w,.006,INDIGO)
	cyl(paper+X*.012+paper_axes.y*.228,X,.016,.018,RED,8)
	letter(side+X*.036-Z*.169-Y*.157,b*Basis(Z,-.229),.371)
	cyl(side+X*.054-Z*.166-Y*.073,X,.016,.018,TEAL,8)
	var photo:=side+X*.035-Z*.193+Y*.159
	var frame:=b*Basis(Z,-.072)
	patch(photo,frame,.317,.234,VELLUM)
	patch(photo+X*.001,frame,.291,.191,SKYLINE)
	var mid:=photo+X*.003
	for i in 3:
		var p:=mid+frame.x*(.072*i-.072)+frame.z*.0008*i
		tri(p-frame.x*.068-frame.y*.073,p+frame.y*(.067-.026*i),p+frame.x*.083-frame.y*.073,X,AZURE)
	patch(mid+frame.z*.004-frame.y*.068,frame,.281,.032,CLOTH)
	cyl(mid+X*.013+Y*.101,X,.014,.018,BRASS,8)
