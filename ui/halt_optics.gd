extends RefCounted
## Левое поле карточки. Рисуем только положения из сохранения, управление
## и проверка ответа остаются в местном деле.
const Plate=preload("res://ui/halt_optics_plate.gd")
static var _plate:Plate

static func draw(u,edge:float,key:String,s:Dictionary)->void:
	if key not in ["winch","cradle","photo","photos","panorama","lens","buoys"]:return
	if not _plate:_plate=Plate.new()
	_plate.show(u,Vector2(edge*.5,u.size.y*.5).round(),key,s)
