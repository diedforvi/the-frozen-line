extends "res://train/tools/interiors.gd"
## Экспедиционный груз к метеостанции. Бочки идут на поддонах,
## стяжки удерживают ящики, бирки на соседних местах относятся к одной партии.
const WEBBING:=0xbc5f25
const PARCHMENT:=0xe4c286
const LAMP_RED:=0xab4130
const STENCIL:=0x452a29

func _details(_kind:int):
	for s:float in [-1,1]:
		var outward:=wall(s)
		for j in 6:
			var p:=Vector3(.935*s,.912,-5.61+1.767*j)
			if j==1 and s<0.:
				plate(Vector3(-.446,1.286,-3.858),outward,.427,.126,"АРХИВ  •  07",GUN)
				continue
			if (j+int(s))%3==0:
				for i in 2:
					_drum(p+Z*(-.402+.817*i),outward,i)
				continue
			var h:=.796+j%2*.234
			var handle:=p+outward.z*.438+Y*(h-.179)-Z*.349
			for r:float in [-1,1]:
				box(handle+Z*r*.144,Vector3(.021,.132,.066),GUN,.005)
				cyl(handle+Z*r*.144+outward.z*.023,outward.z,.014,.028,BRONZE,6)
			pipe([handle-Z*.144,handle-Z*.141-Y*.067+outward.z*.052,
				handle+Z*.141-Y*.067+outward.z*.052,handle+Z*.144],.012,STEEL,6)
			_corners(p+outward.z*.427+Y*h*.5,h,1.542)
			var low:=p+outward.z*.439+Y*.213+Z*.327
			print_at(low,outward,"СМ  %03d"%(17+j+(6 if s>0 else 0)),.097,STENCIL,.528)
			var high:=p+Y*(h+.364)+outward.z*.396
			for t:float in [-1,1]:
				_corners(high+Z*.389*t,.716,.721)
			_sling(p-Z*.062,s,h)
			var mark:=high+Z*.293+Y*.106
			var title:String=["РЕЛЕ","ГРУНТ","КАБЕЛЬ","ЛИНЗЫ","МАЧТА","ОПТИКА"][j]
			var tag:=outward*Basis(Z,.023*cos(j))
			patch(mark,tag,.414,.157,PARCHMENT)
			patch(mark+outward.z*.001,tag,.399,.139,SEAL if j==5 else PINE)
			print_at(mark+outward.z*.003,tag,title,.064,PAPER,.343)
			for r:float in [-1,1]:
				var at:=high-Z*(.489+.071*r)-Y*.101
				patch(at,outward,.024,.126,STENCIL)
				tri(at+Y*.104,at+Y*.051+Z*.048,at+Y*.051-Z*.048,outward.z,STENCIL)
				patch(at-Y*.066,outward,.091,.012,STENCIL)
			if j==5 and s<0.:
				_lamp(p+Z*(-.509)+Y*(h+.724))
				var no:=high-Z*.228-Y*.032+outward.z*.025
				gridded_form(no,outward*Basis(Z,-.067),"ОПИСЬ  7 Б",["ЛИНЗЫ","ТРУБА","РЕЙКА","ШТАТИВ"],true)
				cyl(no+Y*.177+outward.z*.006,outward.z,.014,.015,RED,6)
		for i in 5:
			var hub:=Vector3(.789*s,3.129,-5.71+i*2.428)
			box(hub+Y*.118,Vector3(.055,.122,.077),GUN,.008)
			for side:float in [-1,1]:
				cyl(hub+Y*.13+X*side*.03,X,.026,.027,BRONZE,6)
	# Полиспаст за бочками. Два ряда звеньев чередуют оси в каждой петле.
	_chain(Vector3(-.789,3.048,1.574))

func _corners(c:Vector3,h:float,w:float):
	var s:=signf(c.x)
	for a:float in [-1,1]:
		for b:float in [-1,1]:
			var p:=c+Y*a*(.5*h-.057)+Z*b*(.5*w-.058)
			patch(p,wall(s),.114,.084,STEEL)
			cyl(p-X*s*.006,X,.017,.021,SILVER,6)

func _sling(c:Vector3,s:float,h:float):
	# Вертикальная лента частично закрывает стык соседних граней.
	var p:=c-X*s*.449
	var corner:=p+Y*(h+.043)
	var top:=c-X*s*.386+Y*(h+.739)+Z*.048
	var dye:=WEBBING if s<0. else 0x426964
	box(p+Y*(h*.5+.013),Vector3(.012,h+.041,.06),dye)
	beam(corner-X*.004*s,top,.061,.013,dye)
	box(top+X*.368*s,Vector3(.743,.013,.064),dye)
	var take:=p+Y*.39-X*.011*s
	box(take,Vector3(.039,.145,.116),METAL,.006)
	box(take-X*.021*s,Vector3(.026,.118,.075),dye)
	for end:float in [-1,1]:
		cyl(take+Y*.054*end-X*.026*s,Z,.022,.148,SILVER,6)
		beam(take-X*.023*s+Z*.054*end-Y*.047,take-X*.071*s+Z*.054*end+Y*.123,.014,.021,STEEL)
	cyl(take-X*.071*s+Y*.123,Z,.022,.145,GOLD,8)

func _drum(c:Vector3,b:Basis,i:int):
	var layer:=c+Y*.527+b.z*.373
	patch(layer,b,.362,.27,STEEL)
	patch(layer+b.z*.002,b,.343,.25,CARD)
	print_at(layer+b.z*.004+Y*.048,b,"ВОДА" if i else "МАСЛО",.061,PINE if i else SEAL,.295)
	patch(layer+b.z*.004-Y*.019,b,.292,.007,BRONZE)
	print_at(layer+b.z*.004-Y*.067,b,"180 Л",.037,STENCIL,.263)
	for dx:float in [-.157,.157]:
		rod(layer-Z*dx,layer-Z*dx-b.z*.046,.01,GUN,6)
	for dy:float in [.019,.307,.741,1.026]:
		cyl(c+Y*(dy+.016),Y,.382,.008,BRONZE,14)
	var valve_cap:=c+Y*1.082+X*.136
	ring(valve_cap,Y,.055,.009,.012,STEEL,10)
	box(valve_cap+Y*.009,Vector3(.016,.017,.063),BRONZE)
	var ground:=c+b.z*.319+Y*.036
	for r:float in [-1,1]:
		box(ground+Z*.249*r,Vector3(.146,.069,.195),WALNUT,.013)

func _lamp(c:Vector3):
	# Переносной железнодорожный фонарь в защитной медной клетке.
	cyl(c+Y*.035,Y,.132,.066,LAMP_RED,18,.104)
	cyl(c+Y*.083,Y,.115,.039,STEEL,14)
	cyl(c+Y*.119,Y,.084,.044,BRONZE,14,.118)
	cyl(c+Y*.224,Y,.105,.177,LIGHT,16,.077)
	cyl(c+Y*.354,Y,.081,.093,STEEL,14,.053)
	cyl(c+Y*.312,Y,.137,.039,LAMP_RED,16,.079)
	cyl(c+Y*.417,Y,.091,.036,LAMP_RED,16,.039)
	ring(c+Y*.422,Z,.038,.007,.012,BRASS,10)
	for h:float in [.176,.258]:
		ring(c+Y*h,Y,.117,.009,.013,BRONZE,14)
	for j in 6:
		var arm:=X.rotated(Y,PI*j/3.)
		rod(c+arm*.122+Y*.102,c+arm*.107+Y*.315,.005,BRASS,6)
	for s:float in [-1,1]:
		pipe([c+X*.067*s+Y*.074,c+X*.142*s+Y*.13,c+X*.142*s+Y*.297,c+X*.054*s+Y*.359],.014,LAMP_RED,8)
		pipe([c+X*.143*s+Y*.29,c+X*.136*s+Y*.441,c+X*.076*s+Y*.516,c+Y*.537],.006,STEEL,6)

func _chain(p:Vector3):
	for j in 10:
		var n:=Z if j%2==0 else X
		var point:=p-Y*(.032+j*.052)
		# Два круглых торца соединены прямыми щеками.
		for s:float in [-1,1]:
			var d:=n.cross(Y)*s
			var bend:=point+Y*.013*s
			var v:=bend+d*.016
			for step in 4:
				var next:=bend+d.rotated(n,-PI*.25*(step+1))*.016
				rod(v,next,.0057,SILVER,5)
				v=next
			rod(point+d*.016+Y*.014,point+d*.016-Y*.014,.0058,SILVER,5)
	var eye:=p-Y*.523
	ring(eye,X,.038,.011,.029,GUN,10)
	var hoist:=eye-Y*.124
	for s:float in [-1,1]:
		cyl(hoist+X*.041*s,X,.126,.017,AMBER,16)
		cyl(hoist+X*.067*s,X,.039,.037,STEEL,8)
	cyl(hoist,X,.097,.083,STEEL,12)
	pipe([hoist-Y*.077,hoist-Y*.181,hoist-Y*.226+Z*.042,hoist-Y*.243+Z*.084,
		hoist-Y*.226+Z*.131,hoist-Y*.189+Z*.149],.018,BRASS,8)
