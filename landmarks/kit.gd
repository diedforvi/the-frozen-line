extends RefCounted
## Модели создаются один раз и переиспользуются всеми секциями маршрута.
const Station = preload("res://landmarks/station.gd")
const Industry = preload("res://landmarks/industry.gd")
const Wilds = preload("res://landmarks/wilds.gd")

const TYPES := {
	"trolley": Station, "parcels": Station, "fence": Station, "water_tower": Station, "semaphore": Station,
	"pithead": Industry, "ore_cart": Industry, "gondola": Industry, "portal": Industry, "vent": Industry,
	"relay": Industry, "wind_cone": Industry, "chevron": Industry, "joint": Industry, "gauge": Industry,
	"logs": Wilds, "woodshed": Wilds, "barrier": Wilds, "warning": Wilds, "cascade": Wilds,
	"ravine": Wilds, "hut": Wilds, "boat": Wilds, "fishing": Wilds, "pressure_ridge": Wilds, "beacon": Wilds
}
static var _cache: Dictionary = {}

static func obtain(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var builder = TYPES[id].new()
		builder.call(id)
		_cache[id] = builder.finish()
	return _cache[id]
