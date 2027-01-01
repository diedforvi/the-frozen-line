extends RefCounted
## Одна выкройка для вырезанного из коры судна, росписи опоры и фотографии.
## У модели корма со стороны −Z, у рисунка бумага лежит в плоскости YZ.
const G=preload("res://world/geometry.gd")
const CABIN:=Color("#ecd393")
const TAR:=Color("#2b3432")
const RED:=Color("#c14a2a")
const WOOD:=Color("#a76a39")

static func model(g:G,origin:Vector3,k:float,pencil:bool=false,yaw:float=0.)->void:
	var old:=g.offset
	var turn:=g.basis
	g.place(origin,yaw)
	# Шпангоуты. Оба борта сходятся к острому форштевню.
	var last:=[]
	for row in [[-.34,.06,.122],[-.275,.093,.115],[-.13,.108,.107],[.122,.101,.108],[.262,.073,.122],[.37,.003,.164]]:
		var z:float=row[0]
		var r:float=row[1]
		var h:float=row[2]
		var section:=[
			Vector3(r,h,z)*k,Vector3(r*.964,h-.024,z)*k,
			Vector3(r*.69,h-.082,z-z*.047)*k,Vector3(.0,.004,z*.795)*k,
			Vector3(-r*.69,h-.082,z-z*.047)*k,Vector3(-r*.964,h-.024,z)*k,
			Vector3(-r,h,z)*k]
		if not last.is_empty():
			for j in 7:
				var n:=(j+1)%7
				g.quad(last[j],section[j],section[n],last[n],[CABIN,WOOD,TAR,TAR,WOOD,CABIN,CABIN][j])
		else:
			for j in range(1,6):g.tri(section[0],section[j],section[j+1],WOOD)
		last=section
	g.box(Vector3(.0,.159,-.008)*k,Vector3(.151,.104,.481)*k,WOOD)
	g.box(Vector3(.0,.175,-.008)*k,Vector3(.156,.063,.479)*k,CABIN)
	g.box(Vector3(.0,.212,-.008)*k,Vector3(.18,.016,.507)*k,TAR)
	g.box(Vector3(.0,.249,.133)*k,Vector3(.126,.067,.117)*k,CABIN)
	g.box(Vector3(.0,.289,.133)*k,Vector3(.157,.013,.149)*k,RED)
	for s:int in [-1,1]:
		for i in 6:
			g.box(Vector3(.079*s,.174,-.196+.075*i)*k,Vector3(.005,.033,.039)*k,TAR)
		g.box(Vector3(.064*s,.259,.133)*k,Vector3(.004,.024,.094)*k,TAR)
		g.box(Vector3(.0,.259,.133+.059*s)*k,Vector3(.102,.024,.004)*k,TAR)
	for i in 2:
		var p:=Vector3(.0,.219,.029-i*.137)*k
		g.drum(p,.038*k,.048*k,WOOD,9)
		if pencil and i==1:
			var end:=p+Vector3(.013,.154,-.017)*k
			g.tube(p,end,.021*k,.021*k,Color("#efaa26"),6)
			g.tube(end,end+Vector3.UP*.036*k,.021*k,.006*k,CABIN,6)
			g.tube(end+Vector3.UP*.036*k,end+Vector3.UP*.046*k,.006*k,.0,TAR,6)
		else:
			g.drum(p+Vector3.UP*.083*k,.027*k,.156*k,RED,10)
			g.drum(p+Vector3.UP*.121*k,.0278*k,.021*k,CABIN,10)
			g.drum(p+Vector3.UP*.156*k,.032*k,.023*k,TAR,10)
	var mast:=Vector3(.0,.32,.255)*k
	g.tube(Vector3(.0,.112,.255)*k,mast,.008*k,.006*k,TAR,6)
	g.tri(mast,mast+Vector3(.0,-.055,.0)*k,mast+Vector3(-.021,-.025,-.087)*k,RED)
	g.place(old)
	g.basis=turn

static func drawing(g:G,p:Vector3,width:float,photo:bool=false)->void:
	var dark:=Color("#3a342d") if photo else Color("#452c22")
	var ink:=Color("#d9c8a9") if photo else Color("#f8e6ab")
	var paint:=Color("#b09a78") if photo else Color("#cf4721")
	var keel:=[Vector3(0.,.0,-.48),Vector3(0.,-.115,-.41),
		Vector3(0.,-.128,.319),Vector3(0.,.039,.49)]
	g.quad(p+keel[0]*width,p+keel[1]*width,p+keel[2]*width,p+keel[3]*width,paint)
	for j in 4:
		g.rod(p+keel[j]*width,p+keel[(j+1)%4]*width,.012*width,dark)
	var cab:=p+Vector3(-.008,.076,-.023)*width
	g.box(cab,Vector3(.007,.14,.622)*width,ink)
	for j in 6:
		g.box(cab+Vector3(-.006,.006,-.251+.101*j)*width,Vector3(.009,.058,.052)*width,dark)
	g.box(cab+Vector3(-.005,.071,.0)*width,Vector3(.018,.021,.682)*width,dark)
	for j in 2:
		var funnel:=p+Vector3(.0,.229,-.17+.197*j)*width
		g.box(funnel,Vector3(.011,.162,.083)*width,paint)
		g.box(funnel+Vector3(-.001,.045,.0)*width,Vector3(.014,.025,.085)*width,ink)
		g.box(funnel+Vector3(.0,.086,.0)*width,Vector3(.013,.021,.109)*width,dark)
	var top:=p+Vector3(.0,.286,.241)*width
	g.rod(cab+Vector3(.0,.065,.264)*width,top,.011*width,dark)
	g.tri(top,top+Vector3(.0,-.068,.0)*width,top+Vector3(.0,-.043,-.119)*width,paint)
	for j in 12:
		var start:=p+Vector3(.0,-.175+.02*(j%2),-.48+.08*j)*width
		g.rod(start,start+Vector3(0.,.02 if j%2==0 else -.02,.08)*width,.013*width,ink)
