extends "res://train/tools/tech/plant.gd"
## Детали навесного оборудования. Преобразования в локальных осях корпуса.
const SEA:=0x009d9b
const MINT:=0x54f0bd
const FIRE:=0xee4221
const BLAZE:=0xe1251e
const MAGENTA:=0xbf42e8
const VIOLET:=0x602fa0
const LEAF:=0x6daa3b
const LEATHER:=0x804127
const STORM:=0x123450
const COLD:=0xe3f6f7
const COAL:=0x161b2e
const ACID:=E | 0x7ffc47

func disc(c:Vector3,b:Basis,r:float,h:float,col:int):
	drum(c,b.z,r,h,col,minf(r*.18,h*.31),24)

func jewel(c:Vector3,b:Basis,r:float,col:int):
	drum(c,b.z,r*1.14,r*.74,DARK,r*.18,20)
	orb(c+b.z*r*.34,Vector3(r,r,r*.44),col,b,18)
	orb(c+b*Vector3(-.292,.31,.725)*r,Vector3(.229,.213,.076)*r,GLOW_I,b,14)

func stripes(c:Vector3,w:float,h:float,b:=I,count:=5,col:=SUN):
	soft(c,Vector3(w,h,.031),col,.014,b)
	var step:=(w-h*.53)/count
	for j in count:
		var p:=c+b*Vector3(step*(j-count*.5+.5),0,.017)
		var k:=h*.22
		var d:=.219*step
		contour(p,[-d-k,-.496*h,d-k,-.496*h,d+k,.496*h,-d+k,.496*h],.009,DARK,b)

func pin(c:Vector3,b:Basis,r:float,col:int):
	drum(c,b.z,r,.49*r,SLATE,.101*r,24)
	drum(c+b.z*.192*r,b.z,.827*r,.39*r,col,.084*r,20)
	bolt(c+b.z*.438*r,b.z,.41*r,NICKEL)

func facebot(c:Vector3,b:Basis,r:float,col:=GLOW_D):
	soft(c,Vector3(1.0,.533,.202)*r,DARK,.163*r,b)
	for s:float in [-1,1]:
		soft(c+b*Vector3(s*.207,.014,.111)*r,Vector3(.121,.237,.066)*r,col,.033*r,b)
		soft(c+b*Vector3(s*.371,-.109,.101)*r,Vector3(.087,.033,.026)*r,OCEAN,.012*r,b)

func hub(c:Vector3,b:Basis,r:float,col:int,glow:int,blades:=7):
	drum(c,b.z,r,r*.33,col,r*.09,36)
	drum(c+b.z*.143*r,b.z,r*.899,.157*r,DARK,.061*r,36)
	arc(c+b.z*.199*r,b.z,r*.833,.042*r,glow,0,TAU,36)
	for j in blades:
		var a:=b*Basis(Z,j*TAU/blades)
		var p:=c+a*Vector3(.033,.466,.249)*r
		soft(p,Vector3(.242,.558,.116)*r,col,.045*r,a*Basis(Z,.593)*Basis(Y,.142))
	drum(c+b.z*.278*r,b.z,.281*r,.151*r,IRON,.048*r,24)
	drum(c+b.z*.35*r,b.z,.186*r,.121*r,glow,.049*r,20)

func waves(c:Vector3,b:Basis,r:float,tone:int,count:=2):
	for j in count:
		var path:=[]
		for k in 17:
			path.append(c+b*X.rotated(Z,.924+1.294*k/16.)*r*(1.+j*.557))
		hose(path,minf(.057,r*.141),tone)

func dash(c:Vector3,b:Basis,r:float,col:int):
	contour(c,[-.479*r,.744*r,.053*r,.744*r,.668*r,0,.053*r,-.744*r,
		-.479*r,-.744*r,.112*r,0],.339*r,col,b)

func vent(c:Vector3,b:Basis,w:float,h:float,number:int,col:=IRON):
	soft(c,Vector3(w,h,.083),DARK,.041,b)
	for j in number:
		var p:=c+b*Vector3(.0,h*.813*((j+.5)/number-.5),.041)
		soft(p,Vector3(w*.821,h*.48/number,.061),col,.018,b)

func steam(c:Vector3,b:Basis,r:float):
	hose([c,c+b*Vector3(.02,.096,.0)*r,c+b*Vector3(-.027,.182,.0)*r,c+b*Vector3(.084,.283,.0)*r],.068*r,0xacebfe)
	for j in 3:
		var p:=c+b*Vector3(.066*cos(j*2.7),.243+.131*j,-.015*j)*r
		orb(p,Vector3.ONE*r*(.145-.014*j),0xb6ebff if j==0 else COLD,b,14)
