extends RefCounted
## Плашки печати из контуров двух шрифтов игры. Шрифты переменной толщины
## используют перекрывающиеся контуры. Для оттиска их объединяет правило
## ненулевого индекса обхода в горизонтальных полосах.
static var _faces := {}
static var _glyphs := {}

static func typeset(text: String, wide: bool) -> PackedVector2Array:
	if not _faces.has(wide):
		var face_font := FontVariation.new()
		face_font.base_font = preload("res://ui/fonts/Unbounded.ttf") if wide else preload("res://ui/fonts/Manrope.ttf")
		face_font.variation_opentype = {0x77676874:620 if wide else 766}
		_faces[wide] = face_font
	var rid: RID = _faces[wide].get_rids()[0]
	var service := TextServerManager.get_primary_interface()
	var x := 0.
	var output := PackedVector2Array()
	for i in text.length():
		var id := service.font_get_glyph_index(rid,96,text.unicode_at(i),0)
		var k := Vector2i(id,1 if wide else 0)
		if not _glyphs.has(k):
			var glyph := service.font_get_glyph_contours(rid,96,id)
			_glyphs[k] = _fill(glyph)
		var shift := Vector2(x,0.)
		for point:Vector2 in _glyphs[k]:
			output.append(point+shift)
		x += service.font_get_glyph_advance(rid,96,id).x + .79
	return output

static func _fill(glyph:Dictionary) -> PackedVector2Array:
	var pts: PackedVector3Array = glyph.points
	var paths := PackedVector4Array()
	var levels := {}
	var first := 0
	for last:int in glyph.contours:
		var curve := PackedVector2Array()
		for j in range(first,last+1):
			var k := j-1 if j>first else last
			var n := j+1 if j<last else first
			var p := Vector2(pts[j].x,-pts[j].y)
			if pts[j].z == 1:
				curve.append(p)
			else:
				var previous := Vector2(pts[k].x,-pts[k].y)
				var following := Vector2(pts[n].x,-pts[n].y)
				var a := previous if pts[k].z==1 else p.lerp(previous,.5)
				var b := following if pts[n].z==1 else p.lerp(following,.5)
				for s in 4:
					var f := float(s)/4.
					curve.append(a.lerp(p,f).lerp(p.lerp(b,f),f))
		for j in curve.size():
			var a := curve[j-1]
			var b := curve[j]
			if absf(b.y-a.y) > 0.0001:
				levels[a.y]=true
				levels[b.y]=true
				var slope := (b.x-a.x)/(b.y-a.y)
				paths.append(Vector4(slope,a.x-slope*a.y,a.y,b.y))
		first = last+1
	for i in paths.size():
		var a:=paths[i]
		for j in i:
			var b:=paths[j]
			if absf(a.x-b.x)<.001:
				continue
			var y:=(b.y-a.y)/(a.x-b.x)
			if y>minf(a.z,a.w) and y>minf(b.z,b.w) and y<maxf(a.z,a.w) and y<maxf(b.z,b.w):
				levels[y]=true
	var unique := levels.keys()
	unique.sort()
	var result := PackedVector2Array()
	for i in range(1,unique.size()):
		var low:float = unique[i-1]
		var high:float = unique[i]
		if high-low<.0005:
			continue
		var m := (low+high)*.5
		var crossings := []
		for edge in paths:
			if (edge.z-m)*(edge.w-m)<0.:
				crossings.append(Vector4(m*edge.x+edge.y,signf(edge.w-edge.z),low*edge.x+edge.y,high*edge.x+edge.y))
		crossings.sort()
		var count:=0.
		var left := Vector4()
		for edge:Vector4 in crossings:
			if count == 0:
				left=edge
			count+=edge.y
			if count == 0 and edge.x-left.x>.001:
				result.append(Vector2(left.z,low))
				result.append(Vector2(left.w,high))
				result.append(Vector2(edge.w,high))
				result.append(Vector2(edge.z,low))
	return result
