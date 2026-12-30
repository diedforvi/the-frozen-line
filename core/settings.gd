extends RefCounted
const PATH="user://preferences.cfg"
var save_path:String=PATH
const INPUT={
	"north":["Вперёд",KEY_W], "south":["Назад",KEY_S], "west":["Влево",KEY_A], "east":["Вправо",KEY_D],
	"sprint":["Бег",KEY_SHIFT],"jump":["Прыжок",KEY_SPACE],"interact":["Действие",KEY_E],
	"primary":["Работа инструментом",-1],"secondary":["Второй режим",-2], "pack":["Инвентарь",KEY_TAB],
	"store":["Магазин",KEY_B],"map":["Карта",KEY_M],"tech":["Техника",KEY_V],"factory":["Строительство",KEY_G],
	"transfer":["Перенос груза",KEY_R],"winch":["Лебёдка",KEY_Q],"hint":["Подсказки",KEY_H],"light":["Фонарь",KEY_F],
	"save":["Быстрое сохранение",KEY_F5],"menu":["Пауза",KEY_ESCAPE]
}
var keys:Dictionary={}
var opts:Dictionary={"quality":1,"snow":true,"fullscreen":false,"sensitivity":.18,
	"music":.48,"sound":.76,"ambient":.64,"inverse":false,"fov":76.,"fps":false,"vsync":false,
	"motion":true,"scale":.92,"autosave":true,"hints":true}

func load_options() -> void:
	var cfg:=ConfigFile.new()
	cfg.load(save_path)
	for k in opts: opts[k]=cfg.get_value("game",k,opts[k])
	for action in INPUT: bind(action,cfg.get_value("keys",action,INPUT[action][1]))

func save_options() -> void:
	var cfg:=ConfigFile.new()
	for k in opts: cfg.set_value("game",k,opts[k])
	for k in keys: cfg.set_value("keys",k,keys[k])
	cfg.save(save_path)

func defaults() -> void:
	for action in INPUT: bind(action,INPUT[action][1])

func bind(action:String,code:int) -> void:
	keys[action]=code
	if not InputMap.has_action(action): InputMap.add_action(action)
	InputMap.action_erase_events(action)
	if code<0:
		var ev:=InputEventMouseButton.new()
		ev.button_index=-code as MouseButton
		InputMap.action_add_event(action,ev)
	else:
		var ev:=InputEventKey.new()
		ev.physical_keycode=code as Key
		InputMap.action_add_event(action,ev)

func assign(action:String,code:int) -> void:
	if not keys.has(action) or code==0: return
	var old:int=keys[action]
	for k in keys:
		if keys[k]==code and k!=action: bind(k,old)
	bind(action,code)
	save_options()

func label(action:String) -> String:
	var key:int=keys.get(action,0)
	match key:
		-1: return "ЛКМ"
		-2: return "ПКМ"
		-3: return "СКМ"
		KEY_SPACE: return "Пробел"
		KEY_ESCAPE: return "Esc"
		KEY_ENTER: return "Ввод"
		KEY_CTRL: return "Ctrl"
		KEY_SHIFT: return "Shift"
		KEY_TAB: return "Tab"
	if key<0: return "Мышь %d" % -key
	return OS.get_keycode_string(key)

func apply(view:Viewport) -> void:
	var level:int=opts.quality
	view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	view.scaling_3d_scale=opts.scale
	if DisplayServer.get_name()!="headless":
		var full=DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if full!=opts.fullscreen: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opts.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opts.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0 if opts.vsync else 120

