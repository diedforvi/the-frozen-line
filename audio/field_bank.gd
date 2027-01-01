extends Resource
## Короткие записи для работы на линии. Их один раз готовит стенд
## tests/field_listen.gd. В игре нет генерации звука в момент контакта.
const TOOLS:=["toy","scrape","scoop","pick","clamp","jack","drill","jet","sonic","rotor"]
const FILE:="res://audio/foley/field_work.res"
@export var voices:Dictionary[String,AudioStreamWAV]={}

static func take(key:String,index:int)->String:
	return key if index==0 else "%s_%d"%[key,index]
