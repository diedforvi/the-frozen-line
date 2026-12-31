extends RefCounted
## Поиск точек по фактическому полю, включая тонкую кромку после удара,
## пока старый коллайдер ещё ждёт замены. Здесь нет изменений поля.
const Field=preload("res://ice/field.gd")
const WORD=Field.WORD

static func _slice(start:int,stop:int,base:int) -> int:
	return (1<<clampi(stop+1-base,0,WORD))-(1<<clampi(start-base,0,WORD))

static func _closest(bits:int,wish:int) -> int:
	if (bits>>wish)&1:return wish
	var bottom:=bits&((1<<wish)-1)
	var top:=bits^bottom
	var left:=floori(log(bottom)*Field.LOG2) if bottom else -128
	if bottom and not (bottom&(1<<left)):left+=1 if bottom>(1<<left) else -1
	var right:=roundi(log(top&-top)*Field.LOG2) if top else 128
	return left if wish-left<=right-wish else right

## У строки поля два 48-битных слова. Не перебираем лёд по одному вокселю.
## Порядок обхода начинается от плоскости прицела. В пустом секторе проверяем
## ещё и отделившиеся крупинки, у которых меньше половины заполнения.
static func _nearest(field:Field,anchor:Vector3,wish:Vector3,lo:Vector3,hi:Vector3) -> Vector3:
	var root:=anchor+field.origin
	var low:=Vector3i(((lo-root)*Field.INVERSE).ceil()).max(Vector3i.ONE)
	var high:=Vector3i(((hi-root)*Field.INVERSE).floor()).min(field.dimensions-Vector3i.ONE*2)
	if high.x<low.x or high.y<low.y or high.z<low.z:return Vector3.INF
	var target:=(wish-root)*Field.INVERSE
	var pivot:=Vector3i(target.round()).clamp(low,high)
	var low_bits:=_slice(low.x,high.x,0)
	var high_bits:=_slice(low.x,high.x,WORD)
	var x0:=clampi(pivot.x,0,WORD-1)
	var x1:=clampi(pivot.x-WORD,0,WORD-1)
	var words:=field.signs
	var best:=INF
	var found:=Vector3i.ZERO
	var stride:=field.dimensions.y*2
	var depth:=maxi(pivot.z-low.z,high.z-pivot.z)*2+1
	var height:=maxi(pivot.y-low.y,high.y-pivot.y)*2+1
	for spread in depth:
		var step:=(spread+1)>>1
		var z:=pivot.z+(step if spread&1 else -step)
		if z<low.z or z>high.z:continue
		var dz:=(z-target.z)*(z-target.z)
		if dz>=best:continue
		for layer in height:
			step=(layer+1)>>1
			var y:=pivot.y+(step if layer&1 else -step)
			if y<low.y or y>high.y:continue
			var score:=dz+(y-target.y)*(y-target.y)
			if score>=best:continue
			var row:=z*stride+y*2
			var a:=words[row]&low_bits
			var b:=words[row+1]&high_bits
			if (a|b)==0:continue
			var x:=_closest(a,x0) if a else -128
			if b:
				var right:=WORD+_closest(b,x1)
				if absf(right-target.x)<absf(x-target.x):x=right
			score+=(x-target.x)*(x-target.x)
			if score>=best:continue
			found=Vector3i(x,y,z)
			best=score
			if found==pivot:return root+Vector3(found)*Field.STEP
	if not is_finite(best):
		for cell:Vector3i in field.loose.values():
			if cell.clamp(low,high)!=cell:continue
			var score:=target.distance_squared_to(Vector3(cell))
			if score<best:
				best=score
				found=cell
	return root+Vector3(found)*Field.STEP if is_finite(best) else Vector3.INF

## Выстрел вдоль обшивки расширяет продольную полосу. Высотой прицела
## выбирается первый ряд. Снаружи приоритет у дальнего борта, из салона
## первым звучит борт, в который направлен раструб.
static func resonance(ice,point:Vector3,head:Vector3,eye:Vector3,reach:float,focus:bool) -> Dictionary:
	var field:Field=ice._field
	if not field or field.cleared:return {}
	var anchor:Vector3=ice.global_position
	var side:=signf(head.x) if absf(eye.x)<1.55 else -signf(eye.x)
	if side==.0:side=1.
	var roof:=point.y>3.32 or head.y>.53
	var x:=clampf(point.x,-1.1,1.1) if roof else side*2.08
	var y:=4.58 if roof else clampf(point.y,.23,3.54)
	var floor_y:=3.44 if roof else -.25
	var span:=4.85+2.01*absf(head.z)
	var step:=span*.4
	var forward:=1. if head.z>=0. else -1.
	var points:Array[Vector3]=[]
	var limit:=reach*reach
	var low_z:=maxf(anchor.z-10.,point.z-span)
	var high_z:=minf(anchor.z+10.,point.z+span)
	for offset:int in [0,1,-1,2,-2]:
		var z:float=point.z+step*offset*forward
		var low:=maxf(z-.5*step,low_z)
		var upper:=minf(z+.5*step-.0005,high_z)
		if upper<low:continue
		var sample:=_nearest(field,anchor,Vector3(x,y,z),Vector3(-7.,floor_y,low),Vector3(7.,10.4,upper))
		if not sample.is_finite() or sample.distance_squared_to(point)>limit:continue
		points.append(sample)
	if points.is_empty():return {}
	# Разрешение мастерской добавляет ещё одну отражённую волну.
	# Ищем на противоположном борту реальную точку этой же полосы.
	if focus:
		var first:=points[0]
		var mirror:=-signf(first.x)
		if mirror!=.0:
			var a:=Vector3(1.48 if mirror>0. else -7.,floor_y,low_z)
			var b:=Vector3(7. if mirror>0. else -1.48,10.4,high_z)
			var point2:=_nearest(field,anchor,Vector3(-first.x,first.y,first.z),a,b)
			if point2.is_finite() and point2.distance_squared_to(point)<=limit and not point2 in points:
				points.append(point2)
	return {"sites":points,"roof":roof,"range":high_z-low_z,"gap":step,"inside":absf(eye.x)<1.55,"side":side}

## Количество захватов определяется длиной выбранного реза. Край каждого
## захвата подстраивается под высоту снега и льда в своей секции крыши.
static func roof_cut(ice,point:Vector3,feet:Vector3,reach:float,focus:bool) -> Dictionary:
	var field:Field=ice._field
	if not field or field.cleared:return {}
	var anchor:Vector3=ice.global_position
	var forward:=signf(point.z-feet.z)
	var start:=feet.z+forward*.73
	var end:=clampf(point.z+forward*.83,anchor.z-9.84,anchor.z+9.84)
	var span:=absf(start-end)
	if span<1.1 or span>reach+.86 or forward*(end-start)<=.0:return {}
	var x:=clampf(point.x,-1.78,1.78)
	var count:=clampi(ceili(span/2.63),1,4)
	var gap:=span/count
	var points:Array[Vector3]=[]
	var tracks:Array[Vector3]=[]
	var lanes:=[x]
	if focus and absf(x)>.31:lanes.append(-x)
	for lane:float in lanes:
		for i in count:
			var z:=start+forward*gap*(i+.50)
			var a:=Vector3(lane-.48,3.91,z-gap*.49)
			var b:=Vector3(lane+.48,10.2,z+gap*.49)
			var tip:=_nearest(field,anchor,Vector3(lane,10.2,z),a,b)
			if not tip.is_finite():continue
			points.append(tip)
			tracks.append(Vector3(lane,tip.y+.03,z))
	if points.is_empty():return {}
	return {"sites":points,"tracks":tracks,"range":span,"step":gap,"start":start,"end":end,"x":x}
