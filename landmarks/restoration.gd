extends RefCounted
## Местные проекты привязаны к участкам по три вагона. Позиции для карты,
## камеры и разделения мира используют общую нумерацию с нуля.

const Site = preload("res://landmarks/site.gd")
const SPOTS := [0,65,148,193,235,280,352,499]
const ANCHORS := [
	Vector3(12.727,0.,11.5), Vector3(15.96,0.,-14.637),
	Vector3.ZERO, Vector3.ZERO, Vector3(15.978,0.,-5.97),
	Vector3(18.834,0.,1.601), Vector3(12.964,5.636,0.), Vector3(18.574,0.,-11.674)
]
const LOOK := [
	Vector3(14.69,3.16,-9.61), Vector3(15.91,2.35,-1294.57),
	Vector3(.63,12.37,-2960.1), Vector3(1.77,7.77,-3860.),
	Vector3(15.88,5.879,-4705.), Vector3(17.94,5.08,-5598.42),
	Vector3(12.81,4.91,-7040.14), Vector3(18.47,7.14,-9991.674)
]
const EYE := [
	Vector3(6.46,1.87,-11.94), Vector3(8.566,1.82,-1291.418),
	Vector3(5.68,1.84,-2934.4), Vector3(5.7,1.84,-3835.13),
	Vector3(4.76,1.91,-4700.9), Vector3(8.37,1.82,-5593.61),
	Vector3(5.73,1.84,-7036.18), Vector3(8.26,1.82,-9979.5)
]

static func target(zone: int) -> Vector3:
	return LOOK[zone]

static func viewpoint(zone: int) -> Vector3:
	return EYE[zone]

static func project_at(key: int) -> int:
	for i in SPOTS.size():
		if SPOTS[i]/3==key:
			return i
	return -1

static func refresh(parent: Node3D,key: int,completed: Dictionary) -> void:
	var zone := project_at(key)
	if zone<0:
		return
	var site := parent.get_node_or_null("Восстановление") as Site
	if site==null:
		site = Site.new()
		site.name = "Восстановление"
		site.position = ANCHORS[zone]
		parent.add_child(site)
		site.setup(zone,parent)
	site.set_active(bool(completed.get(zone,false)))
