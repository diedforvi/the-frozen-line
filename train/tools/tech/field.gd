extends "res://train/tools/tech/parts.gd"

func field_bag():
	pose(-29,27,-4)
	# Съёмный карман с клапаном, запасными стяжками и аптечным крестом.
	soft(O,Vector3(1.151,1.176,.636),LEATHER,.121)
	soft(Z*.181-Y*.137,Vector3(1.148,.814,.566),0xc66027,.099)
	soft(Y*.264,Vector3(1.243,.62,.712),ORANGE,.124)
	soft(Y*.146+Z*.304,Vector3(1.211,.396,.461),0xf89a39,.091)
	for s:float in [-1,1]:
		var p:=Vector3(.391*s,-.067,.0)
		soft(p,Vector3(.143,1.199,.744),STORM,.044)
		soft(p+Z*.486,Vector3(.133,.939,.153),STORM,.044)
		soft(p+Z*.587,Vector3(.229,.296,.073),SUN,.037)
		soft(p+Z*.616,Vector3(.136,.194,.071),LEATHER,.026)
		arc(Vector3(.387*s,.699,.0),Z,.149,.044,NICKEL)
	var f:=Vector3(.0,-.249,.476)
	drum(f,Z,.194,.063,SEA)
	soft(f+Z*.037,Vector3(.251,.083,.061),COLD,.024)
	soft(f+Z*.037,Vector3(.083,.247,.061),COLD,.024)
	soft(Vector3(-.581,-.219,.0),Vector3(.257,.651,.541),RUST,.064)
	soft(Vector3(.631,-.23,.0),Vector3(.227,.684,.476),RUST,.067)
	drum(Vector3(.661,.281,.0),Y,.13,.433,SEA)
	drum(Vector3(.661,.487,.0),Y,.106,.136,NICKEL)

func field_aim():
	pose(-27,18,-16)
	# Выносной излучатель. Луч прерывается в центре разметки выемки.
	var c:=Vector3(.364,-.076,.046)
	soft(c,Vector3(.994,.629,.671),SLATE,.091)
	soft(c+Y*.339,Vector3(.847,.156,.619),ORANGE,.046)
	soft(c+Z*.293,Vector3(.836,.511,.237),DARK,.057)
	vent(c+Z*.434,I,.571,.413,3,STEEL2)
	drum(c-X*.521,X,.273,.384,IRON)
	drum(c-X*.667,X,.32,.161,FIRE)
	drum(c-X*.773,X,.214,.133,GLOW_T)
	var hit:=Vector3(-.929,.0,.0)
	rod(c-X*.757,hit,.033,GLOW_T,12)
	arc(hit,Z,.43,.046,VERMILION,0,TAU,32)
	arc(hit+Z*.037,Z,.429,.023,GLOW_T)
	for i in 4:
		var b:=Basis(Z,i*TAU/4.)
		soft(hit+b.y*.423,Vector3(.09,.36,.076),CHERRY,.026,b)
		soft(hit+b.z*.041+b.y*.423,Vector3(.041,.343,.066),GLOW_T,.021,b)
	orb(hit,Vector3.ONE*.083,GLOW_B)

func field_step():
	pose(-31,13,9)
	# Рант ботинка, стальная передняя кошка и восемь складных зубьев.
	var foot:=Vector3(-.074,-.173,.0)
	soft(foot,Vector3(1.634,.559,.781),STORM,.183)
	soft(foot+Vector3(.376,.421,.0),Vector3(.861,1.047,.823),0x226798,.143)
	soft(foot+Vector3(.376,.846,.0),Vector3(.934,.284,.87),COLD,.089)
	soft(foot+Vector3(-.624,-.044,.0),Vector3(.537,.507,.819),NICKEL,.127)
	soft(foot+Vector3(-.096,.155,.0),Vector3(.26,.567,.862),ORANGE,.061,Basis(Z,-.423))
	soft(foot+Vector3(.406,.434,.0),Vector3(.907,.167,.859),ORANGE,.036)
	for j in 3:
		soft(foot+Vector3(-.069,.366+.139*j,.0),Vector3(.137,.076,.611),SLATE,.031)
	var band:=foot-Y*.309
	soft(band,Vector3(1.742,.236,.862),DARK,.06)
	soft(band-Y*.081,Vector3(1.803,.137,.951),SUN,.037)
	for s:float in [-1,1]:
		for i in 4:
			var p:=band+Vector3(-.713+i*.473,-.143,.362*s)
			cyl(p-Y*.132,-Y,.114,.286,NICKEL,5,.008)
			bolt(p+Y*.071+Z*.11*s,Z*s,.049,IRON)
	mark(foot+Vector3(.393,.099,.441),"ice",.241,FROST)

func field_lamp():
	pose(-26,31,-7)
	var c:=Vector3(.0,-.146,.0)
	ring(c,Y,.808,.121,.297,SLATE,34)
	for s:float in [-1,1]:
		ring(c+Y*.107*s,Y,.813,.034,.054,ORANGE,34)
		soft(c+X*.768*s,Vector3(.186,.373,.319),STORM,.036)
		soft(c+X*.836*s,Vector3(.147,.174,.241),STEEL2,.032)
	# Верхняя эластичная лента над шапкой.
	for i in 23:
		var a:=PI*i/23.
		var d:=PI*(i+1)/23.
		var p:=Vector3(.0,.554*sin(a),.73*cos(a))
		var q:=Vector3(.0,.554*sin(d),.73*cos(d))
		var n:=Y.rotated(X,PI*.5-(a+d)*.5)
		_paint(STORM).quad(c+p-X*.094,c+p+X*.094,c+q+X*.094,c+q-X*.094,n)
		_paint(SLATE).quad(c+p-X*.094,c+p+X*.094,c+q+X*.094,c+q-X*.094,-n)
		rod(c+p+X*.077,c+q+X*.077,.026,ORANGE)
		rod(c+p-X*.077,c+q-X*.077,.026,ORANGE)
	var shell:=c+Z*.791
	soft(shell,Vector3(.924,.571,.473),SEA,.111)
	drum(shell+Z*.231,Z,.334,.229,DARK,.056)
	arc(shell+Z*.327,Z,.284,.047,SUN)
	jewel(shell+Z*.326,I,.22,GLOW_B)
	for s:float in [-1,1]:
		soft(shell+Vector3(s*.36,.0,.241),Vector3(.124,.297,.071),COLD,.03)
		for j in 2:
			var b:=Basis(Z,s*(.42+.259*j))
			soft(shell+b*Vector3(.0,.447,.444),Vector3(.047,.176,.059),GLOW_B,.023,b)

func field_sharp():
	pose(-29,21,-4)
	var base:=Vector3(.0,-.606,.0)
	soft(base,Vector3(1.359,.241,1.04),STORM,.073)
	soft(base+Y*.116,Vector3(1.239,.148,.927),ORANGE,.039)
	var c:=Vector3(-.133,.107,.0)
	drum(c,Z,.592,.331,STEEL2,.051,42)
	drum(c,Z,.496,.376,IRON,.029,36)
	drum(c,Z,.397,.407,SLATE,.019,32)
	for s:float in [-1,1]:
		var stem:=c+Z*.239*s
		soft(stem-Y*.237,Vector3(.256,.717,.131),SEA,.044)
		drum(stem+Z*.049*s,Z,.211,.111,SUN)
		bolt(stem+Z*.121*s,Z*s,.101,IRON)
	soft(Vector3(.549,-.221,.0),Vector3(.143,.641,.386),IRON,.031)
	soft(Vector3(.597,.097,.0),Vector3(.493,.109,.52),DARK,.041)
	var blade:=Vector3(.691,.403,.016)
	var b:=Basis(Z,.224)
	soft(blade,Vector3(.536,.12,.366),NICKEL,.031,b)
	soft(blade+b.x*.28,Vector3(.271,.159,.217),RUST,.047,b)
	for j in 3:
		var q:=Basis(Z,.341-j*.521)
		soft(c+Vector3(.491,.286,.061)+q.y*.266,Vector3(.037,.323,.039),GLOW_B,.014,q)
	mark(Vector3(.414,.781,.117),"spark",.166,GLOW_I)

func field_gloves():
	pose(-13,19,4)
	for s:float in [-1,1]:
		var c:=Vector3(.373*s,.004,-.163*s)
		var b:=Basis(Z,-.329*s)*Basis(Y,-.174*s)
		soft(c,Vector3(.683,.711,.392),ORANGE,.14,b)
		soft(c-b.y*.419,Vector3(.659,.379,.433),LEATHER,.092,b)
		soft(c-b.y*.457,Vector3(.733,.179,.49),SEA,.063,b)
		soft(c-b.y*.616,Vector3(.686,.176,.471),COLD,.076,b)
		soft(c+b*Vector3(.0,.009,.169),Vector3(.529,.401,.101),0xbd5826,.043,b)
		for j in 4:
			var p:=c+b*Vector3((j-1.5)*.167,.413+.067*sin(j*1.17),-.011)
			soft(p,Vector3(.169,.519,.299),ORANGE,.074,b)
			soft(p+b.y*.139,Vector3(.174,.267,.306),SLATE,.077,b)
		var thumb:=c+b*Vector3(.347*s,.025,.059)
		var b2:=b*Basis(Z,-s*.663)
		soft(thumb,Vector3(.239,.561,.271),ORANGE,.101,b2)
		soft(thumb+b2.y*.166,Vector3(.244,.246,.276),SLATE,.091,b2)
		mark(c+b.z*.224,"ice",.163,COLD,b)
		bolt(c+b*Vector3(.127*s,-.464,.251),b.z,.066,SUN)

func field_magnet():
	pose(-18,24,-3)
	# Индукционная рамка и отдельный золотистый предмет в центре.
	var coil:=Vector3(-.326,-.473,.057)
	arc(coil,Y,.554,.078,SLATE,0,TAU,32)
	arc(coil+Y*.063,Y,.559,.034,GLOW_A,0,TAU,32)
	var handle:=Vector3(.564,.701,-.063)
	var foot:=coil+Vector3(.351,.041,-.279)
	rod(foot,handle,.064,NICKEL)
	var v:=(handle-foot).normalized()
	drum(foot,v,.123,.27,ORANGE)
	drum(handle,v,.114,.511,DARK)
	var scanner:=handle-v*.317+Z*.221
	var b:=Basis(Z,-.216)
	soft(scanner,Vector3(.791,.589,.257),ORANGE,.073,b)
	soft(scanner+b.z*.121,Vector3(.677,.471,.106),STORM,.051,b)
	arc(scanner+b*Vector3(.0,-.09,.191),Z,.236,.026,GLOW_A,.11,PI-.11,18)
	rod(scanner+b*Vector3(.0,-.09,.187),scanner+b*Vector3(.119,.081,.187),.029,GLOW_T)
	var coin:=coil+Y*.269
	drum(coin,Z,.247,.097,GOLD,.026)
	arc(coin+Z*.046,Z,.203,.027,SUN)
	mark(coin+Z*.063,"spark",.119,GLOW_B)
	mark(coin+Vector3(-.246,.291,.06),"spark",.107,GLOW_I)
	waves(coin+Y*.083,I,.324,GLOW_A,2)

func field_frost():
	pose(-22,19,17)
	var c:=Vector3(-.186,-.346,.0)
	var blade:=[-.689,-.429,-.489,.206,.49,.206,.689,-.429]
	contour(c,blade,.19,STEEL2)
	soft(c-Y*.339,Vector3(1.311,.121,.217),FIRE,.039)
	soft(c-Y*.423,Vector3(1.427,.093,.239),GLOW_T,.031)
	soft(c+Y*.156,Vector3(1.06,.273,.329),ORANGE,.061)
	for s:float in [-1,1]:
		bolt(c+Vector3(.389*s,.143,.177),Z,.066,NICKEL)
	var b:=Basis(Z,-.266)
	var root:=c+Y*.229
	drum(root+b.y*.527,b.y,.127,1.064,IRON)
	drum(root+b.y*.827,b.y,.184,.731,SLATE,.081)
	for j in 4:
		drum(root+b.y*(.561+j*.161),b.y,.194,.073,SEA,.021)
	drum(root+b.y*1.189,b.y,.197,.129,SUN)
	mark(c+Vector3(.0,-.049,.183),"zap",.213,CHERRY)
	steam(c+X*.683,I,.877)
	steam(c-X*.591,I,.673)

func field_prism():
	pose(-23,19,-6)
	var c:=Vector3(.021,.0,.0)
	contour(c,[-.62,-.457,.011,.694,.62,-.457],.746,0x53cafa)
	var p:=c+Z*.377
	var peak:=p+Y*.694
	var base:=p-Y*.457
	var midpoint:=p+Y*.106
	tri(peak,base-X*.619,midpoint,Z,0xaffbff)
	tri(peak,base+X*.619,midpoint,Z,0x4387e6)
	tri(base-X*.619,base+X*.619,midpoint,Z,0x826bea)
	for s:float in [-1,1]:
		rod(base+X*.619*s,peak,.026,GLOW_D)
	soft(c-Y*.506,Vector3(1.387,.164,.909),STORM,.043)
	soft(c-Y*.635,Vector3(1.523,.137,.982),INDIGO,.041)
	var light:=Vector3(-.793,.193,.063)
	drum(light,X,.186,.33,IRON)
	drum(light+X*.169,X,.159,.114,SUN)
	rod(light+X*.187,p+X*.163,.039,GLOW_I)
	for j in 5:
		var tone:int=[GLOW_T,GLOW_B,ACID,GLOW_D,GLOW_C][j]
		var angle:=-.446+j*.277
		rod(p+X*.133,p+Vector3(1.099*cos(angle),1.099*sin(angle),.0),.034,tone,8)
	mark(peak+X*.064,"spark",.127,GLOW_I)
	mark(p+Vector3(-.299,-.216,.026),"spark",.091,GLOW_I)
