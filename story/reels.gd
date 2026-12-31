extends Node3D
## Лестничная площадка и квартира. Нормированное время приходит от
## монтажной шкалы. Это позволяет перемотать даже короткий блик на стене.
const Stage=preload("res://story/reels/stage.gd")
const Stairs=preload("res://story/reels/stairs.gd")
const Shelves=preload("res://story/reels/shelves.gd")
const Past=preload("res://story/reels/past.gd")
const News=preload("res://story/reels/news.gd")
const Kitchen=preload("res://story/reels/kitchen.gd")
const ROOMS:={"stairs":0,"cabinet":1,"projector":2,"wall":2,"boxes":1,"news":3,
	"note":4,"dial":4,"wire":4,"quiet":4}
var _camera:Camera3D
var _sets:Array[Stage]=[]
var _active:Stage
var _shot:=""
var _moment:=-1.
var _moving:=false

func install(camera:Camera3D) -> void:
	_shot=""
	_camera=camera
	_camera.current=true
	_camera.keep_aspect=Camera3D.KEEP_HEIGHT
	_camera.near=.013
	_camera.far=52.
	if not _sets.is_empty():
		return
	for script in [Stairs,Shelves,Past,News,Kitchen]:
		var place:Stage=script.new()
		add_child(place)
		place.hide()
		place.setup()
		_sets.append(place)

func sample(shot:String,u:float,motion:bool) -> void:
	if not ROOMS.has(shot) or _sets.is_empty():
		return
	var moment:=clampf(u,0.,1.)
	# Ожидание ввода в телефон и пауза. При повторном запросе той же
	# позы не пересобираем список освещения и не трогаем кинескоп.
	if _shot==shot and _moment==moment and _moving==motion:
		return
	_shot=shot
	_moment=moment
	_moving=motion
	var room:Stage=_sets[ROOMS[shot]]
	if room!=_active:
		if _active:
			_active.suspend()
		_active=room
		room.show()
	room.pose(shot,moment,motion)
	_camera.environment=room.environment
	_camera.fov=room.field
	_camera.look_at_from_position(room.to_global(room.eye),room.to_global(room.subject),Vector3.UP)
