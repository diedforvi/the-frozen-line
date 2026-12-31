extends "res://train/tools/tech/forms.gd"
## Детали предметов Северной магистрали. Размеры в условных единицах.
const LACQUER := 0x9d2933
const WINE := 0x611d31
const PORCELAIN := 0xfff8e6
const JADE2 := 0x157c7b
const DEEP_TEAL := 0x114254
const BLUE_VELVET := 0x243771
const GOLDEN := M | 0xe7a344
const GOLD_LIGHT := M | 0xffdc83
const PATINA := M | 0x95623c
const RED_OAK := 0x964528
const HAZEL := 0x67302c
const PARCHMENT := 0xf3d294
const TARNISH := M | 0x477779
const LENS := 0x4caace
const STEAM := 0xe3ffff
const Type = preload("res://train/tools/relics/lettering.gd")

func stamp(c: Vector3, text: String, h: float, col: int, max_width: float, orientation := I, wide := false):
	var run := Type.typeset(text,wide)
	if run.is_empty():
		return
	var bbox := Rect2(run[0],Vector2.ZERO)
	for p in run:
		bbox = bbox.expand(p)
	var scale_y := h/maxf(bbox.size.y,.0001)
	var scale_x := minf(scale_y,max_width/maxf(bbox.size.x,.0001))
	var transformed := PackedVector3Array()
	var center := bbox.get_center()
	for p in run:
		transformed.append(c+orientation*Vector3((p.x-center.x)*scale_x,(p.y-center.y)*scale_y,0))
	var sheet := _paint(col)
	for i in range(0,run.size(),4):
		sheet.quad(transformed[i],transformed[i+1],transformed[i+2],transformed[i+3],orientation.z)

func foil(c: Vector3,w: float,h: float,col: int,b:=I):
	face(c,b.x*w*.5,b.y*h*.5,b.z,col)

func line2(c: Vector3,from: Vector2,to: Vector2,width: float,col: int,b:=I):
	var delta := to-from
	var p := (to+from)*.5
	foil(c+b*Vector3(p.x,p.y,0),delta.length()+width*.42,width,col,b*Basis(Z,delta.angle()))

func border(c: Vector3,w: float,h: float,width: float,col: int,b:=I):
	for a:float in [-1,1]:
		foil(c+b.x*(w-width)*.5*a,width,h,col,b)
		foil(c+b.y*(h-width)*.5*a,w,width,col,b)

func relief(c: Vector3,xy: Array,scale: float,col: int,b:=I,depth:=.009):
	var v := []
	for value:float in xy:
		v.append(value*scale)
	contour(c,v,depth,col,b)

func star(c: Vector3,r: float,col: int,b:=I,count:=8):
	for j in count:
		var theta:=TAU*j/count
		var point:=c+b*Y.rotated(Z,theta)*(r if j%2==0 else .715*r)
		var u:=c+b*Y.rotated(Z,theta-PI/count)*r*.371
		var v:=c+b*Y.rotated(Z,theta+PI/count)*r*.371
		tri(point,c,u,b.z,col)
		tri(point,c,v,b.z,col)

func crest(c:Vector3,r:float,outer:=GOLD_LIGHT,base:=DEEP_TEAL,b:=I):
	for a:float in [-1,1]:
		for j in 3:
			var width:=r*(1.34-j*.26)
			foil(c+b*Vector3(a*(r*.871+width*.5),(.407-.401*j)*r,0),width,.201*r,outer,b)
	drum(c+b.z*.012,b.z,r,.023,outer,.011,24)
	drum(c+b.z*.023,b.z,r*.897,.017,base,.006,24)
	star(c+b.z*.034,r*.794,outer,b)

func radial(c: Vector3,r: float,count:int,col: int,thick: float,len: float,b:=I):
	for i in count:
		var bt:=b*Basis(Z,TAU*i/count)
		foil(c+bt.y*(r-len*.5),thick,len,col,bt)

func link_chain(path: Array,r: float,col: int):
	var pts := PackedVector3Array(path)
	for i in pts.size():
		var axis := (pts[mini(i+1,pts.size()-1)]-pts[maxi(0,i-1)]).normalized()
		var outside := axis.cross(Z).normalized()
		var normal := Z.rotated(axis,.679 if i%2 else -.451)
		arc(pts[i]+outside*.003,normal,r,r*.307,col,0,TAU,15)

func lathe(c: Vector3,axis: Vector3,profile:Array,col:int,count:=28):
	var a:=axis.normalized()
	var u:=(X if absf(a.x)<.96 else Y).slide(a).normalized()
	for i in count:
		var p:=u.rotated(a,TAU*i/count)
		var q:=u.rotated(a,TAU*(i+1)/count)
		for j in range(0,profile.size()-2,2):
			var y0:float=profile[j]
			var r0:float=profile[j+1]
			var y1:float=profile[j+2]
			var r1:float=profile[j+3]
			var np:=(p*(y1-y0)+a*(r0-r1)).normalized()
			var nq:=(q*(y1-y0)+a*(r0-r1)).normalized()
			_patch(c+a*y0+p*r0,c+a*y1+p*r1,c+a*y1+q*r1,c+a*y0+q*r0,np,np,nq,nq,col)

func taper(path: Array,radii: Array,col: int,count:=18):
	var pts:=PackedVector3Array(path)
	var last:=PackedVector3Array()
	var u:=O
	for i in pts.size():
		var a:=(pts[mini(i+1,pts.size()-1)]-pts[maxi(0,i-1)]).normalized()
		if i==0:
			u=a.cross(X if absf(a.x)<.9 else Z)
		u=u.slide(a).normalized()
		var next:=PackedVector3Array()
		for j in count:
			next.append(u.rotated(a,TAU*j/count))
		if i:
			for j in count:
				var k:=(j+1)%count
				_patch(pts[i-1]+last[j]*radii[i-1],pts[i-1]+last[k]*radii[i-1],pts[i]+next[k]*radii[i],pts[i]+next[j]*radii[i],
					last[j],last[k],next[k],next[j],col)
		last=next

func leaf(c: Vector3,h:float,w:float,col:int,b:=I):
	var nodes:=[-.5,-.35,-.087,.26,.5]
	var radii:=[.0,.326,.5,.317,.0]
	for s:float in [-1,1]:
		for i in 4:
			var p:=c+b.y*float(nodes[i])*h
			var q:=c+b.y*float(nodes[i+1])*h
			var d0:=p+(b.x*s-b.z*.224)*float(radii[i])*w
			var d1:=q+(b.x*s-b.z*.224)*float(radii[i+1])*w
			var n:=(b.z+b.x*.224*s).normalized()
			_paint(col).quad(p,q,d1,d0,n)

func paper_notes(c: Vector3,w: float,rows: int,dy: float,col: int,b:=I):
	# Небольшие рукописные росчерки на полях.
	for j in rows:
		var x := -.5*w
		var cursor := c - b.y*dy*j
		var n := 0
		while x<w*.426:
			var length := minf(.5*w-x,.047+(.064*absf(sin(n*1.126+j*.71))))
			var z:=dy*.127*sin(n*2.636+j)
			line2(cursor,Vector2(x,z),Vector2(x+length*.61,dy*.231),dy*.096,col,b)
			line2(cursor,Vector2(x+length*.61,dy*.231),Vector2(x+length,-z),dy*.103,col,b)
			x += length + (dy*.252 if (n+j)%3==0 else .001)
			n+=1

func lake(c: Vector3,scale: float,b:=I,light:=false):
	var back:=0xb7e1e9 if not light else 0x1c4868
	var mid:=0x6492ae if not light else 0x5ca4b4
	var snow:=PORCELAIN if not light else 0x224064
	var front:=0x20435c if not light else 0xb9e8df
	foil(c,1.96*scale,.733*scale,back,b)
	drum(c+b*Vector3(.507,.159,.004)*scale,b.z,.133*scale,.004,0xffac55 if not light else 0x9eced4,.001,26)
	var base:=c+b.z*.009
	for i in 4:
		var x:= -.725+.472*i
		var h:float=[.344,.536,.373,.291][i]
		var point:=base+b*Vector3(x,h-.225,.001)*scale
		var left:=base+b*Vector3(x-.273,-.215,0)*scale
		var right:=base+b*Vector3(x+.278,-.215,0)*scale
		tri(point,left,right,b.z,mid)
		tri(point+b.z*.003,point.lerp(left,.33)+b.z*.003,point.lerp(right,.33)+b.z*.003,b.z,snow)
		tri(point+b.z*.005,point.lerp(left,.77)+b.z*.005,point+Vector3(0,0,0)-b.y*h*.58*scale+b.z*.005,b.z,front)
	foil(base+b*Vector3(0,-.239,.011)*scale,1.954*scale,.219*scale,front,b)
	for j in 6:
		var p:=base+b.z*.024+b*Vector3(.793-.31*j,-.229-.052*sin(j*3.48),.002)*scale
		foil(p,.214*scale,.024*scale,mid,b)

func gemstone(c: Vector3,r:float,h:float,palette:Array,b:=I,sides:=10):
	for i in sides:
		var a:=TAU*i/sides
		var d:=a+TAU/sides
		var theta:=(a+d)*.5
		var u:=b*Y.rotated(Z,a)
		var v:=b*Y.rotated(Z,d)
		var mid:=b*Y.rotated(Z,theta)
		var radial:=mid.normalized()
		var p:=c+u*r
		var q:=c+v*r
		var f:=c+mid*(r*.69)+b.z*(h*.711)
		var g:=c+u*r*.389+b.z*h
		var k:=c+v*r*.389+b.z*h
		var tone:int=palette[(i*5)%palette.size()]
		tri(c-b.z*h*.573,p,q,radial,tone)
		tri(p,q,f,(radial*.723+b.z*.623).normalized(),tone)
		tri(p,f,g,(u*.669+b.z*.693).normalized(),palette[(i+2)%palette.size()])
		tri(q,f,k,(v*.516+b.z*.703).normalized(),palette[(i+4)%palette.size()])
		tri(f,g,k,(radial*.174+b.z).normalized(),palette[(i+1)%palette.size()])
		tri(g,k,c+b.z*h,b.z,palette[2])
