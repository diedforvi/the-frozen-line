extends "res://train/tools/interiors.gd"
## Почтовый вагон прямо перед остановкой. На левой половине приём писем и
## незаконченная накладная, напротив готовая к взвешиванию малая посылка.
const H:=1.748
const NAMES:=[
	["ДЕПО","ПОРТ","МАЯК","ОЗЕРО","БЕРЕГ","ЗАРЕЧЬЕ","ИНЕЙ","СЕВЕР","МОСТ"],
	["ШКОЛА","ЗАВОД","ПОЧТА","АРХИВ","СТАНЦИЯ","ГОРОД","КРАЙ","УТЁС","СКЛАД"]]

func _details(_kind:int):
	_sort()
	_scale()
	_papers()
	_typewriter()
	_counter()

func _sort():
	for s:float in [-1,1]:
		var b:=wall(s)
		var nr:=0 if s<0. else 1
		var board:=Vector3(.992*s,3.221,-.451)
		for edge:float in [-1,1]:
			var plate_c:=board+Z*edge*1.282
			plate(plate_c,b,.783,.132,"ПРИЁМ" if edge*s<0. else "ОТПРАВКА",PINE,BRASS,BRONZE)
			var lace:=board+Z*edge*.732
			for i in 3:
				patch(lace+Y*(.037*i-.037),b,.186-.041*i,.012,BRASS)
		for i in 9:
			var z:=-2.0175+.391*i
			var q:=Vector3(1.029*s,H+.096,z)
			for j in 4:
				var p:=q+Y*.312*j
				if j==2:
					box(p,Vector3(.019,.079,.351),BRONZE,.005)
					plate(p+b.z*.011,b,.34,.072,NAMES[nr][i],PINE if s<0. else NAVY,WHITE)
				elif j==0:
					patch(p,b,.132,.034,BRONZE)
					patch(p+b.z*.001,b,.107,.026,PAPER)
					print_at(p+b.z*.002,b,"%02d"%(1+nr*9+i),.018,INK,.094)
				else:
					patch(p,b,.378,.012,BRONZE)
					for side:float in [-1,1]:
						patch(p+Z*.161*side+b.z*.001,b,.016,.029,BRASS)
				var stack:=Vector3(1.19*s,H+.116+j*.312,z-.0095)
				var thick:=.056+.028*((j+i*7)%5)
				if (i+j*2+int(s))%5==0:
					if (i+j)%3==0: continue
					# Телеграммы и папки стоят корешками к проходу.
					for k in 6:
						var h:=.151+(.042+.024*sin(k*2.15+i))
						var file:=stack+Vector3(.0,h*.5+.002,-.119+k*.039)
						var color:int=[SADDLE,INDIGO,SEAL,AZURE,HIDE,LINEN][(i+j+k)%6]
						box(file,Vector3(.206,h,.036),color)
						patch(file+b.z*.104,b,.028,.049,CLOTH)
						for d:float in [-1,1]:
							patch(file+b.z*.104+Y*d*h*.312,b,.035,.008,GOLD)
					continue
				for section in 5:
					var f:=(section+1)*thick/6.
					var edge:=stack+b.z*.1148+Y*f
					# Видимые торцы бумаг внутри перевязанных пачек.
					for side:float in [-1,1]:
						patch(edge+b.x*.077*side,b,.132,.0018,PAPER if section%2 else BRONZE)
				if (i+j*3)%4==0:
					var tag:=stack+b.z*.116+Y*thick*.56+Z*.079
					patch(tag,b,.091,.042,VELLUM)
					for k in 3:
						patch(tag+b.z*.001+Y*(k-1)*.008,b,.056+.007*k,.002,INDIGO)
				if (i-j)%3==0:
					letter(stack+Y*(thick+.013),on_table(s,.049*sin(i+j+1)),.249,(i+j)%2==0)
				elif (i+j)%5==0:
					var tel:=stack+Y*(thick+.047)
					cyl(tel,Z,.032,.277,VELLUM,10)
					cyl(tel,Z,.034,.024,RED,10)
			# Латунные накладки на открытых рёбрах.
			for j in 3:
				var tab:=q+.312*Y*(j+1)-Z*.196
				patch(tab,b,.026,.097,DARK_BRASS)
				patch(tab+b.z*.001,b,.015,.039,GOLD)
	# Счётчик принятых пачек и несколько писем на сортировочном столе.
	var p:=Vector3(.877,H-.015,.832)
	var frame:=wall(1.)
	box(p+Y*.071,Vector3(.191,.142,.352),PINE,.016)
	patch(p+Y*.074+frame.z*.097,frame,.297,.099,INK)
	for i in 4:
		var q:=p+Y*.074+frame.z*.099+frame.x*(-.103+.069*i)
		patch(q,frame,.058,.081,CLOTH if i!=3 else SEAL)
		print_at(q+frame.z*.001,frame,["0","1","8","7"][i],.047,WALNUT if i!=3 else PAPER)
		patch(q+frame.z*.002,frame,.058,.002,INK)
	cyl(p+Y*.157,Y,.036,.034,BRASS,12)
	cyl(p+Y*.181,Y,.028,.019,RED,12)
	for i in 3:
		letter(Vector3(.828,H-.012+.008*i,-.277+.093*i),on_table(1.,.139+.11*i),.241,i%2==0)
	letter(Vector3(-.821,H+.004,.541),on_table(-1.,-.134),.231,false)
	letter(Vector3(-.828,H+.004,-.819),on_table(-1.,.213),.276)

func _scale():
	# Стрелочные весы с полой чашей и гирями.
	var b:=Basis(Y,-.959)
	var p:=Vector3(.971,1.526,3.798)
	box(p+Y*.031,Vector3(.549,.062,.409),PINE,.016,b)
	box(p+Y*.069,Vector3(.523,.021,.386),BRASS,.009,b)
	box(p+Y*.093,Vector3(.506,.037,.36),TEAL,.011,b)
	for s:float in [-1,1]:
		for t:float in [-1,1]:
			cyl(p+b.x*.207*s+b.z*.141*t+Y*.116,Y,.012,.017,BRONZE,6)
		var arm:=p+b.x*.09*s-b.z*.046
		rod(arm+Y*.091,arm+Y*.48,.029,DARK_BRASS,10)
		cyl(arm+Y*.116,Y,.046,.078,GOLD,12,.028)
		cyl(arm+Y*.422,Y,.024,.099,CHROME,12)
		cyl(arm+Y*.47,Y,.043,.039,BRONZE,12)
	var head:=p+Y*.283+b.z*.04
	cyl(head,b.z,.189,.149,PINE,32)
	cyl(head+b.z*.086,b.z,.184,.051,BRONZE,32)
	cyl(head+b.z*.111,b.z,.168,.019,WHITE,32)
	ring(head+b.z*.121,b.z,.171,.011,.013,GOLD,32)
	var faceplate:=head+b.z*.123
	for i in 41:
		var dir:=Y.rotated(b.z,1.997-i*.09985)
		var major:=i%5==0
		rod(faceplate+dir*.148,faceplate+dir*(.128 if major else .139),.0025 if major else .0012,SEAL if i>34 else BLUEPRINT,5)
		if major:
			print_at(faceplate+dir*.101,b,str(i/5),.0165,BLUEPRINT)
	print_at(faceplate-Y*.072,b,"КГ",.021,BLUEPRINT)
	print_at(faceplate-Y*.114,b,"ПОЧТА",.018,SEAL)
	cyl(faceplate+b.z*.006,b.z,.016,.013,BRASS,14)
	cyl(faceplate+b.z*.014,b.z,.009,.007,INK,8)
	var needle:=Y.rotated(b.z,1.17)
	rod(faceplate+b.z*.004-needle*.044,faceplate+b.z*.004+needle*.142,.004,RED,6)
	var tray:=p+Y*.493-b.z*.047
	cyl(tray,Y,.139,.034,STEEL,16,.224)
	cyl(tray+Y*.022,Y,.231,.019,BRONZE,24)
	ring(tray+Y*.046,Y,.234,.011,.036,BRASS,24)
	var packet:=tray+Y*.078
	box(packet,Vector3(.269,.09,.171),CARD,.008,b)
	box(packet,Vector3(.013,.094,.176),SEAL,.0,b)
	box(packet,Vector3(.273,.094,.012),SEAL,.0,b)
	var ticket:=packet+b.z*.087+b.x*.064
	patch(ticket,b,.094,.052,PAPER)
	print_at(ticket+b.z*.0015,b,"А • 44",.018,INDIGO,.076)
	var base:=Vector3(1.239,1.539,4.087)
	box(base,Vector3(.139,.031,.311),WALNUT,.006)
	for i in 3:
		var weight:=base+Z*(.093-i*.094)+Y*.016
		var r:=.03+i*.005
		cyl(weight+Y*r,Y,r,r*2.,BRONZE,12)
		cyl(weight+Y*r*2.18,Y,r*.51,r*.35,BRASS,10)
		cyl(weight+Y*r*2.5,Y,r*.75,r*.34,GOLD,10)

func _papers():
	var ledger:=Vector3(-.833,H+.017,3.898)
	gridded_form(ledger,on_table(-1.,.116),"НАКЛАДНАЯ № 07",["КОНВЕРТЫ","ПОСЫЛКИ","ТЕЛЕГРАММЫ"],true)
	var p:=Vector3(-1.177,H+.002,3.879)
	box(p+Y*.017,Vector3(.133,.034,.209),INDIGO,.007)
	box(p+Y*.032,Vector3(.12,.009,.193),BRONZE,.004)
	box(p+Y*.036,Vector3(.106,.008,.18),0x241733,.004)
	var top:=p+Y*.046
	cyl(top,Y,.048,.027,WALNUT,20)
	cyl(top+Y*.02,Y,.049,.016,BRASS,20)
	cyl(top+Y*.049,Y,.034,.044,CHESTNUT,16,.014)
	cyl(top+Y*.095,Y,.015,.051,WALNUT,16,.019)
	cyl(top+Y*.136,Y,.021,.033,MAHOGANY,18,.042)
	cyl(top+Y*.163,Y,.042,.022,MAHOGANY,18,.029)
	cyl(top+Y*.177,Y,.027,.009,BRASS,14)
	var pen:=Vector3(-1.166,H+.0,4.109)
	cyl(pen+Y*.054,Y,.061,.099,TEAL,12,.068)
	cyl(pen+Y*.105,Y,.071,.019,BRASS,16)
	cyl(pen+Y*.112,Y,.063,.012,INK,16)
	for i in 4:
		var q:=pen+Y*.092+X*(.023*i-.037)+Z*(.018 if i%2 else -.018)
		var d:=(Y+X*(i*.157-.212)+Z*(.149 if i%2 else -.093)).normalized()
		var tint:int=[SEAL,OCHRE,CHESTNUT,INDIGO][i]
		rod(q,q+d*.166,.0068,tint,6)
		cyl(q+d*.176,d,.0068,.021,BIRCH,6,.001)
		cyl(q+d*.186,d,.002,.006,INK,6,.0001)
	letter(Vector3(-.954,H+.004,4.287),on_table(-1.,.162),.273,false)
	letter(Vector3(-.925,H+.012,4.201),on_table(-1.,-.106),.244)

func _typewriter():
	var q:=Vector3(-.963,H,2.089)
	var b:=wall(-1.)
	var page:=q+Vector3(-.177,.295,0)
	var sheet:=Basis(Z,.168)*b
	print_at(page+sheet.z*.007+sheet.y*.097,sheet,"ИЗВЕЩЕНИЕ",.021,INDIGO,.234)
	for i in 4:
		var width:=.241 if i!=3 else .144
		patch(page+sheet.z*.007+sheet.y*(.061-i*.024)-sheet.x*(.12-width*.5),sheet,width,.004,INDIGO)
	var keys:=["ЙЦУКЕНГШ","ФЫВАПРОЛ","ЯЧСМИТЬБ"]
	var horizontal:=on_table(-1.)
	for i in 3:
		for j in 8:
			var p:=q+Vector3(.041+i*.046,.177,.052*j-.182)
			print_at(p,horizontal,keys[i][7-j],.013,INK)
			cyl(p-Y*.01,Y,.018,.008,BRASS,9)
	for s:float in [-1,1]:
		var cap:=q+Vector3(-.149,.187,s*.278)
		cyl(cap,Z,.046,.032,BRONZE,12)
		cyl(cap+Z*.029*s,Z,.029,.053,RUBBER,12)
		cyl(cap+Z*.057*s,Z,.014,.013,BRASS,6)
		cyl(q+Vector3(-.067,.181,s*.131),Y,.063,.029,GUN,16)
		cyl(q+Vector3(-.067,.197,s*.131),Y,.033,.016,BRONZE,12)
	rod(q+Vector3(-.103,.235,-.229),q+Vector3(-.103,.235,.229),.007,CHROME,6)
	box(q+Vector3(.187,.168,.0),Vector3(.039,.017,.302),BLACK,.004)
	plate(q+X*.224+Y*.08,b,.277,.072,"СЕВЕР • 7",INK,BRASS,DARK_BRASS)

func _counter():
	# Почтовые ярлыки на ящиках, латунные уголки и выдвижные ручки.
	for data in [[-.943,1.128,6.753,8,H,.816],[.987,-.449,3.58,5,H-.015,.712],[.939,3.027,2.487,3,1.526,.816]]:
		var s:=signf(data[0])
		var b:=wall(s)
		var width:float=data[2]/data[3]
		var top:float=data[4]
		var front:float=data[0]-s*data[5]*.5
		for i in data[3]:
			var z:float=data[1]-data[2]*.5+width*(i+.5)
			for j in 2:
				var y:=.925+(top-.963)*(.252+.495*j)
				var p:=Vector3(front-s*.04,y-.044,z)
				var code:int=i+1+j*data[3]
				print_at(p,b,"%02d"%code,.023,INK,.066)
				for edge:float in [-1,1]:
					cyl(p+Y*.091+Z*width*.151*edge+b.z*.011,b.z,.012,.019,BRONZE,6)
		for edge:float in [-1,1]:
			var end:float=data[1]+data[2]*.5*edge
			box(Vector3(front-.036*s,top-.084,end-edge*.04),Vector3(.018,.158,.085),BRONZE,.006)
			for y:float in [-.028,-.138]:
				cyl(Vector3(front-.047*s,top+y,end-edge*.04),X,.009,.014,BRASS,6)
	for i in 2:
		var z:=2.327+.688*i
		var p:=Vector3(.6715,1.638,z+.116)
		patch(p,wall(1.),.167,.106,VELLUM)
		print_at(p-X*.001,wall(1.),"И-7" if i else "СМ",.024,INDIGO,.132)
		for y:float in [-.029,.029]:
			patch(p+Y*y-X*.001,wall(1.),.103,.003,SEAL)
