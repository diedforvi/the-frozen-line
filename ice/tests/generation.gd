extends SceneTree
## Последовательное поле работника и параллельное поле игрока совпадают
## побитно как при первом построении, так и при восстановлении из снимка.
const Field = preload("res://ice/field.gd")
const Catalog = preload("res://core/catalog.gd")
var errors := 0

func _init() -> void:
	var cars: Array = range(500) if OS.get_cmdline_user_args().has("all") else [0,1,2,4,8,36,101,149,211,255,262,267,282,296,319,351,387,430,477,493,499]
	var single := 0.
	var multi := 0.
	var reload_single := 0.
	var reload_multi := 0.
	for i: int in cars:
		var depth := Catalog.thickness(i)
		var a := Field.new()
		var b := Field.new()
		var start := Time.get_ticks_usec()
		a.setup(i,depth,{})
		single += (Time.get_ticks_usec()-start)*.001
		start = Time.get_ticks_usec()
		b.setup(i,depth,{},Callable(),true)
		multi += (Time.get_ticks_usec()-start)*.001
		_compare(a,b,"Создание",i)
		var aim := Vector3(1.6+depth,1.66,5.63)
		a.cut(aim,Vector3(1.5,.87,.89),162.)
		var state := a.snapshot()
		a = Field.new()
		b = Field.new()
		start = Time.get_ticks_usec()
		a.setup(i,depth,state)
		reload_single += (Time.get_ticks_usec()-start)*.001
		start = Time.get_ticks_usec()
		b.setup(i,depth,state,Callable(),true)
		reload_multi += (Time.get_ticks_usec()-start)*.001
		_compare(a,b,"Восстановление",i)
	print("Сравнено ",cars.size()," вагонов. Ошибок ",errors)
	print("Среднее создание %.3f → %.3f мс. Восстановление %.3f → %.3f мс" %
		[single/cars.size(),multi/cars.size(),reload_single/cars.size(),reload_multi/cars.size()])
	quit(1 if errors else 0)

func _compare(a: Field,b: Field,phase: String,i: int) -> void:
	if a.values!=b.values or a.signs!=b.signs or a.initial_kg!=b.initial_kg or a.left_kg!=b.left_kg:
		errors += 1
		push_error("%s, вагон %d" % [phase,i+1])
