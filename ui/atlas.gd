extends RefCounted
## Единое полотно. У каждого узла одно место, независимо от того, сколько
## соседних проектов его используют. Размеры заданы в координатах холста.
const EXTENT=Vector2(1344.,660.)
const COLUMNS=[[5,0,6,4],[7,1,9,3],[10,2,8]]
const HANDS=[
	{"bag":[374,69],"boots":[374,128],"jump":[594,69],"power":[594,128],"tempo":[405,186],"hold":[484,186],"width":[563,186],"scraper":[484,96]},
	{"melt":[374,69],"speed":[484,125],"cargo":[594,69],"tank":[405,186],"auto":[484,186],"yield":[563,186]},
	{"line":[374,73],"transfer":[374,163],"robot":[594,73],"drill":[594,163]}]
var pages:={}
var loc:={}
var labels:={}
var zoom:=1.
var shift:=Vector2.ZERO
var held:=false
var waiting:=false
var start:=Vector2.ZERO
var origin:=Vector2.ZERO

func build(hubs:Array) -> void:
	if not loc.is_empty():return
	for line in COLUMNS.size():
		var top:=220.*line
		for col in COLUMNS[line].size():
			var k:int=COLUMNS[line][col]
			labels[k]=Vector2([18.,352.,671.,1020.][col],top+22.)
			if col==1:
				for key in HANDS[line]:
					loc[key]=Vector2(HANDS[line][key][0],top+HANDS[line][key][1])
					pages[key]=14 if key=="scraper" else k
				continue
			var rows:Array=hubs[k]
			for r in rows.size():
				var a:Array=rows[r]
				for index in a.size():
					var key:String=a[index]
					var px:float=0.
					if col==3:px=[1051.,1162.,1277.][index] if a.size()==3 else [1085.,1241.][index]
					elif col==0:
						px=[203.,124.,45.][index] if r!=1 else [287.,203.,124.][index]
					else:
						px=[765.,844.,923.][index] if r!=1 else [681.,765.,844.][index]
					loc[key]=Vector2(px,top+67.+59.*r)
					pages[key]=k

func reset() -> void:
	zoom=1.
	shift=Vector2.ZERO
	release()

func factor(area:Rect2)->float:
	return minf(area.size.x/EXTENT.x,area.size.y/EXTENT.y)*zoom

func pos(area:Rect2,p:Vector2)->Vector2:
	return area.get_center()+(p-EXTENT*.5)*factor(area)+shift

func fit(area:Rect2) -> void:
	# На широком экране по краям остаются поля. Считаем смещение
	# от размера самой схемы, иначе крайние узлы «убегают» из-под мыши.
	var extent:Vector2=EXTENT*(factor(area)/zoom)*(zoom-1.)*.5
	extent+=Vector2.ONE*minf(38.,(zoom-1.)*62.)
	shift=shift.clamp(-extent,extent)

func centre(area:Rect2,key:String)->void:
	if loc.has(key):shift=(EXTENT*.5-loc[key])*factor(area)
	fit(area)

func reveal(area:Rect2,p:Vector2)->void:
	shift+=p.clamp(area.position+Vector2(50.,50.),area.end-Vector2(50.,50.))-p
	fit(area)

func scale_at(area:Rect2,point:Vector2,multiplier:float)->void:
	var relative:=point-area.get_center()
	var next:=clampf(zoom*multiplier,1.,3.55)
	shift=relative-(relative-shift)*(next/zoom)
	zoom=next
	fit(area)

func press(p:Vector2)->void:
	held=true
	waiting=false
	start=p
	origin=shift

func move_pointer(area:Rect2,p:Vector2)->void:
	if start.distance_squared_to(p)>25.:waiting=true
	if waiting:
		shift=origin+p-start
		fit(area)

func release()->void:
	held=false
	waiting=false

