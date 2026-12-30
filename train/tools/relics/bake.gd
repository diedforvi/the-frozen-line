extends SceneTree

const Catalog = preload("res://core/catalog.gd")
const Painter = preload("res://train/tools/tech/render.gd")
const First = preload("res://train/tools/relics/first.gd")
const Second = preload("res://train/tools/relics/second.gd")
const Third = preload("res://train/tools/relics/third.gd")
const Fourth = preload("res://train/tools/relics/fourth.gd")
const PATH := "res://ui/relics/"
const TEST := "/tmp/fg_relics/"
const NAMES := [
	"punch","ticket","letter","watch","tea","chess","whistle","fox",
	"sonde","herbarium","pen","snowflake","thermometer","record","bridge","lantern",
	"negative","compass","film","locomotive","postmark","malachite","torch","map",
	"pennant","diary","token","key","blueprint","atlas","brooch","ledger"
]
const SOURCES := [First,Second,Third,Fourth]

func _initialize():
	var args := OS.get_cmdline_user_args()
	var preview := args.has("--preview")
	var location := TEST if preview else PATH
	if preview:
		args.remove_at(args.find("--preview"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(location))
	if NAMES.size() != Catalog.RELICS.size():
		printerr("Количество предметов не совпало с каталогом")
		quit(1)
		return
	for token in args:
		if not token.is_valid_int() or int(token)<0 or int(token)>=NAMES.size() or str(int(token))!=token:
			printerr("Неизвестный номер ",token)
			quit(1)
			return
	var count := 0
	for i in NAMES.size():
		if not args.is_empty() and not args.has(str(i)):
			continue
		var shape = SOURCES[i >> 3].new()
		if not shape.has_method(NAMES[i]):
			printerr("Не найдена модель ",NAMES[i])
			quit(1)
			return
		var start := Time.get_ticks_usec()
		shape.call(NAMES[i])
		var result := Painter.new().draw(shape,preview,420)
		var error := result.save_png(location+str(i)+".png")
		if error != OK or result.is_empty():
			printerr("Не удалось собрать миниатюру ", i)
			quit(2)
			return
		count += 1
		print(i, " ", Catalog.RELICS[i]," ", result.get_size(), " • %d мс" % ((Time.get_ticks_usec()-start)*0.001))
	print("Собрано предметов ",count)
	quit()
