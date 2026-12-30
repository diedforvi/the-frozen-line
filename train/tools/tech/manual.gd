extends "res://train/tools/tech/forms.gd"

func bag():
	pose(-27,16,-4)
	var hide := 0xb54b23
	var cloth := 0xe8752d
	# Рюкзак с навесными карманами, скаткой и двухцветной снежинкой.
	soft(Vector3(0,0,-0.23),Vector3(1.19,1.42,0.46),SLATE,0.158)
	soft(O,Vector3(1.176,1.452,0.722),hide,0.207)
	soft(Vector3(0,0.423,0.108),Vector3(1.219,0.602,0.723),cloth,0.143)
	soft(Vector3(0,0.169,0.43),Vector3(1.006,0.081,0.087),0x6a2d21,0.034)
	soft(Vector3(0,-0.291,0.347),Vector3(0.998,0.728,0.316),0xcd5421,0.119)
	soft(Vector3(0,-0.273,0.405),Vector3(0.963,0.611,0.257),cloth,0.095)
	for s: float in [-1,1]:
		var x := 0.608*s
		soft(Vector3(x,-0.262,0.014),Vector3(0.319,0.704,0.55),hide,0.087)
		soft(Vector3(x,-0.021,0.021),Vector3(0.348,0.251,0.594),0xf18831,0.081)
		soft(Vector3(0.366*s,0.4,0.461),Vector3(0.104,0.596,0.071),0x582e26,0.022)
		soft(Vector3(0.366*s,0.227,0.5),Vector3(0.198,0.216,0.073),SUN,0.024)
		soft(Vector3(0.366*s,0.232,0.528),Vector3(0.106,0.092,0.042),hide,0.012)
		soft(Vector3(0.366*s,-0.29,0.519),Vector3(0.047,0.498,0.037),0xa54520,0.018)
		drum(Vector3(0.362*s,-0.443,0.543),Z,0.027,0.015,HONEY,0.007,10)
		soft(Vector3(x,-0.343,0.31),Vector3(0.094,0.416,0.044),DARK,0.011)
		soft(Vector3(x,-0.183,0.324),Vector3(0.118,0.108,0.05),SUN,0.012)
	var badge := Vector3(0,-0.267,0.538)
	drum(badge,Z,0.289,0.058,ALMOND,0.015)
	drum(badge+Z*0.026,Z,0.25,0.063,MARINE,0.015)
	mark(badge+Z*0.062,"ice",0.229,BRIGHT)
	hose([Vector3(-0.233,0.699,-0.189),Vector3(-0.206,1.066,-0.218),Vector3(-0.114,1.152,-0.221),
		Vector3(0.14,1.146,-0.221),Vector3(0.213,1.058,-0.216),Vector3(0.24,0.709,-0.177)],0.053,DARK)
	var roll := Vector3(0,0.843,0.11)
	drum(roll,X,0.22,1.347,LAGOON,0.055)
	for s: float in [-1,1]:
		drum(roll+X*0.677*s,X,0.176,0.023,MARINE,0.009)
		drum(roll+X*0.686*s,X,0.119,0.027,LAGOON,0.011)
		drum(roll+X*0.701*s,X,0.071,0.014,MARINE,0.006)
		drum(roll+X*0.372*s,X,0.234,0.132,0x623328,0.011)
		soft(roll+Vector3(s*0.372,0.0,0.218),Vector3(0.129,0.11,0.037),CU,0.015)

func tempo():
	pose(19,12,-14)
	drum(O,Z,0.811,0.396,IRON,0.103,48)
	drum(Z*0.132,Z,0.796,0.27,MARINE,0.093,48)
	drum(Z*0.242,Z,0.736,0.162,NICKEL,0.048,48)
	drum(Z*0.293,Z,0.682,0.115,DARK,0.033,48)
	drum(Z*0.337,Z,0.62,0.057,ALMOND,0.027,48)
	arc(Z*0.36,Z,0.565,0.038,VERMILION,0.03,1.654,17)
	for i in 20:
		var b := Basis(Z,TAU*i/20.)
		box(Z*0.375+b.y*0.491,Vector3(0.042 if i%5 else 0.073,0.079 if i%5 else 0.164,0.021),NAVY,0.008,b)
	var pointer := Basis(Z,-0.864)
	soft(Z*0.408+pointer.y*0.142,Vector3(0.091,0.701,0.066),CHERRY,0.024,pointer)
	soft(Z*0.396+X*0.158,Vector3(0.42,0.094,0.061),DARK,0.021)
	drum(Z*0.434,Z,0.116,0.099,SUN,0.018)
	drum(Z*0.489,Z,0.065,0.037,CHERRY,0.017)
	arc(Y*0.987-Z*0.063,Z,0.269,0.061,STEEL2,-0.824,PI+0.824,30)
	drum(Y*0.806,Y,0.105,0.156,DARK)
	drum(Y*0.925,Y,0.192,0.172,SUN,0.041)
	for i in 14:
		var p := Y*0.921+Z.rotated(Y,TAU*i/14.)*0.191
		cyl(p,Y,0.011,0.103,HONEY,6)
	for s: float in [-1,1]:
		var v := Y.rotated(Z,0.771*s)
		drum(v*0.804,v,0.101,0.156,IRON)
		drum(v*0.913,v,0.141,0.153,VERMILION if s<0 else STEEL2,0.035)

func hold():
	pose(-28,13,16)
	# Перчатка на рукоятке с фиксатором непрерывного хода.
	var shaft := Vector3(0.109,0,0)
	drum(shaft,Y,0.281,1.71,DARK,0.072,24)
	for y: float in [-0.74,0.602]:
		drum(shaft+Y*y,Y,0.329,0.118,STEEL2,0.037)
	drum(shaft+Y*0.811,Y,0.342,0.261,MARINE,0.056)
	drum(shaft+Y*0.967,Y,0.218,0.086,GLOW_A,0.038)
	soft(shaft+Vector3(0.107,0.737,0.171),Vector3(0.592,0.329,0.327),LAGOON,0.083)
	soft(shaft+Vector3(0.291,0.535,0.016),Vector3(0.191,0.387,0.242),GLOW_T,0.066,Basis(Z,-.219))
	orb(Vector3(-0.18,-0.12,-0.049),Vector3(0.589,0.63,0.419),0xda691c,Basis(Z,-.281))
	soft(Vector3(-.25,-.53,.042),Vector3(.986,.409,.761),SLATE,0.141,Basis(Z,.369))
	soft(Vector3(-.333,-.693,.043),Vector3(1.031,.137,.802),MARINE,0.062,Basis(Z,.369))
	for i in 4:
		var p := Vector3(.088-i*.042,.38-i*.21,.348)
		var b := Basis(Z,.069)
		soft(p,Vector3(.691-i*.039,.209,.312),ORANGE if i!=3 else 0xf38620,.101,b)
		soft(p+Vector3(.274-i*.021,.017,.024),Vector3(.222,.211,.285),DARK,.091,b*Basis(Y,.237))
	var thumb := Vector3(-.36,.259,.462)
	orb(thumb,Vector3(.216,.389,.193),ORANGE,Basis(Z,-.539))
	orb(thumb+Vector3(.172,.264,.039),Vector3(.192,.225,.171),SLATE,Basis(Z,-.626))
	var label := Vector3(-.414,-.478,.434)
	soft(label,Vector3(.477,.237,.051),DARK,.022,Basis(Z,.367))
	for side: float in [-1,1]:
		arc(label+Z*.032+X.rotated(Z,.367)*.079*side,Z,.084,.024,GLOW_A,0,TAU,18)

func width():
	pose(-20,17,5)
	soft(Vector3(0,-.196,0),Vector3(1.955,.765,.356),SLATE,.072)
	soft(Vector3(0,-.194,.153),Vector3(2.011,.653,.181),LAGOON,.057)
	box(Vector3(0,-.548,.26),Vector3(2.051,.174,.095),NICKEL,.045)
	box(Vector3(0,-.629,.31),Vector3(2.059,.047,.061),IRON,.017)
	soft(Vector3(0,.558,-.062),Vector3(1.107,.203,.198),DARK,.069)
	for s: float in [-1,1]:
		beam(Vector3(s*.667,.137,-.047),Vector3(s*.473,.589,-.062),.151,.132,STEEL2,.032)
		drum(Vector3(s*.518,.563,-.062),X,.128,.098,SUN)
		box(Vector3(s*.933,-.199,.263),Vector3(.098,.605,.083),MARINE,.031)
		var p := Vector3(s*.501,-.184,.259)
		var b := Basis(Z,0. if s>0 else PI)
		mark(p,"arrow",.374,DARK,b)
		mark(p+Z*.024,"arrow",.326,HONEY,b)
		bolt(Vector3(s*.828,-.525,.323),Z,.043)
		bolt(Vector3(s*.23,-.525,.323),Z,.043)
	soft(Vector3(0,-.154,.254),Vector3(.155,.618,.117),MARINE,.036)
	for x in 7:
		drum(Vector3(.096*(x-3),.56,-.064),X,.109,.043,SLATE,.014,16)

func power():
	pose(-23,17,-23)
	# Импульсный блок с силовым поршнем.
	soft(O,Vector3(1.043,1.077,.913),VERMILION,.142)
	soft(Vector3(0,-.533,0),Vector3(1.078,.194,.978),SLATE,.071)
	soft(Vector3(0,.558,0),Vector3(1.118,.166,.997),IRON,.054)
	drum(Y*.732,Y,.397,.311,NICKEL,.044)
	soft(Vector3(0,.92,0),Vector3(1.083,.198,.961),SLATE,.047)
	soft(Vector3(0,.987,0),Vector3(1.054,.116,.92),ORANGE,.039)
	drum(-Y*.707,Y,.306,.287,IRON,.03)
	drum(-Y*.836,Y,.352,.142,STEEL2,.048)
	drum(-Y*.981,Y,.211,.273,NICKEL,.026)
	for a: float in [-1,1]:
		drum(Vector3(a*.52,-.003,.045),Y,.128,1.06,CHERRY,.047)
		for y: float in [-.419,.409]:
			drum(Vector3(a*.52,y,.046),Y,.143,.092,SUN)
		for i in 4:
			box(Vector3(a*.517,.246-i*.153,.156),Vector3(.212,.078,.073),DARK,.014)
			box(Vector3(a*.543,.246-i*.153,.192),Vector3(.104,.043,.039),GLOW_B,.011)
		bolt(Vector3(a*.407,.568,.505),Z,.041)
		bolt(Vector3(a*.407,-.545,.501),Z,.041)
	var emblem := Vector3(0,.003,.441)
	soft(emblem,Vector3(.781,.839,.102),CHERRY,.05)
	mark(emblem+Z*.055,"zap",.437,DARK)
	mark(emblem+Z*.087,"zap",.379,GLOW_B)

func boots():
	pose(-39,24,-7)
	var sole := Vector3(.0,-.25,.126)
	var arch: Array = []
	for i in 37:
		var t := TAU*i/36.
		arch.append(Vector3(.53*sin(t)*(1.+.119*cos(t)),-.41+.203*pow(maxf(cos(t),0.),4.),1.202*cos(t)))
	hose(arch,.072,SUN,12)
	for i in 9:
		var z := -.86+i*.218
		var half := .518*sqrt(1.0-z*z/1.398)
		rod(Vector3(-half,-.393,z),Vector3(half,-.393,z),.029,0x985032)
	soft(sole,Vector3(.817,.198,1.523),DARK,.068)
	for j in 6:
		soft(Vector3(0,-.331,-.486+j*.237),Vector3(.855,.121,.149),SLATE,.043)
	soft(Vector3(0,-.069,.137),Vector3(.789,.341,1.451),0xb8461e,.118)
	soft(Vector3(0,.018,.51),Vector3(.784,.325,.786),ORANGE,.144)
	soft(Vector3(0,.293,-.191),Vector3(.918,.959,.912),0xd8571c,.184)
	soft(Vector3(0,.761,-.179),Vector3(1.021,.239,.969),ALMOND,.116)
	soft(Vector3(0,.874,-.178),Vector3(.716,.117,.733),DARK,.052)
	soft(Vector3(0,.365,.238),Vector3(.477,.752,.189),0x7d3123,.079,Basis(X,-.195))
	for j in 3:
		var y := .24+j*.167
		var z := .324-j*.028
		for a: float in [-1,1]:
			bolt(Vector3(a*.235,y,z),Z,.052,HONEY)
			rod(Vector3(a*.214,y-.036,z+.041),Vector3(-a*.208,y+.074,z+.036),.035,FROST,10)
	soft(Vector3(0,.026,.562),Vector3(.846,.342,.143),MARINE,.061)
	for a: float in [-1,1]:
		soft(Vector3(a*.431,-.09,.153),Vector3(.103,.273,.802),LAGOON,.044)
		bolt(Vector3(a*.486,-.039,.319),X*a,.071)

func jump():
	pose(-32,15,7)
	soft(Vector3(0,-.604,0),Vector3(1.42,.156,1.106),IRON,.048)
	soft(Vector3(0,-.535,0),Vector3(1.307,.137,1.019),SLATE,.043)
	for s: float in [-1,1]:
		for j in 3:
			cyl(Vector3(s*.563,-.754,(j-1)*.429),-Y,.114,.253,NICKEL,5,.018)
		var c := Vector3(.351*s,-.149,0)
		drum(c,Y,.173,.714,DARK,.021,20)
		var helix: Array = []
		for j in 97:
			helix.append(c+Vector3(.248*cos(j*TAU/24),.605*j/96.-.304,.248*sin(j*TAU/24)))
		hose(helix,.059,SUN)
		for y: float in [-.319,.308]:
			drum(c+Y*y,Y,.285,.097,STEEL2,.026,20)
	soft(Vector3(0,.216,0),Vector3(1.366,.188,1.123),MARINE,.056)
	soft(Vector3(0,.328,0),Vector3(1.447,.146,1.184),LAGOON,.058)
	soft(Vector3(0,.403,.12),Vector3(.908,.289,.932),DARK,.124)
	soft(Vector3(0,.669,-.151),Vector3(.828,.633,.606),SLATE,.159)
	for a: float in [-1,1]:
		soft(Vector3(.48*a,.559,.01),Vector3(.154,.42,.494),LAGOON,.066,Basis(Z,.157*a))
		bolt(Vector3(.486*a,.515,.272),Z,.077,HONEY)
	for j in 2:
		contour(Vector3(0,.646+j*.201,.191-j*.017),[-.286,-.046,0,.097,.286,-.046,.286,-.186,0,-.035,-.286,-.186],.046,
			GLOW_B if j==1 else ORANGE)
