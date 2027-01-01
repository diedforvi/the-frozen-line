extends RefCounted
const PATH="user://preferences.cfg"
var save_path:String=PATH
const INPUT={
	"north":["Вперёд",KEY_W], "south":["Назад",KEY_S], "west":["Влево",KEY_A], "east":["Вправо",KEY_D],
	"sprint":["Бег",KEY_SHIFT],"jump":["Прыжок / малый ход",KEY_SPACE],"interact":["Действие",KEY_E],
	"primary":["Работа инструментом",-1],"secondary":["Второй режим",-2], "pack":["Инвентарь",KEY_TAB],
	"store":["Депо",KEY_B],"map":["Карта",KEY_M],"tech":["Техника",KEY_V],"factory":["Строительство",KEY_G],
	"transfer":["Перенос груза",KEY_R],"winch":["Лебёдка",KEY_Q],"hint":["Подсказки",KEY_H],"light":["Фонарь",KEY_F],
	"save":["Быстрое сохранение",KEY_F5],"menu":["Пауза",KEY_ESCAPE],
	"worklog":["Журнал нарядов и дела",KEY_J],"dispatch":["Путевая связь",KEY_C]
}
const LIMITS=[60,90,120]
var keys:Dictionary={}
var opts:Dictionary={"quality":1,"snow":true,"fullscreen":false,"sensitivity":.18,
	"music":.48,"voice":.0,"caption_scale":1.,"sound":.76,"ambient":.64,"inverse":false,"fov":76.,"fps":false,"vsync":false,"limit":60,
	"motion":true,"scale":.92,"autosave":true,"hints":true,"large_hud":false}

func load_options() -> void:
	var cfg:=ConfigFile.new()
	var old:=cfg.load(save_path)==OK
	for k in opts: opts[k]=cfg.get_value("game",k,opts[k])
	if old and not cfg.has_section_key("game","voice") and opts.sound==0.:opts.voice=0.
	if typeof(opts.voice) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(opts.voice):opts.voice=.0
	opts.voice=clampf(opts.voice,0.,1.)
	if typeof(opts.caption_scale) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(opts.caption_scale):opts.caption_scale=1.
	opts.caption_scale=clampf(opts.caption_scale,1.,1.35)
	if not opts.large_hud is bool:opts.large_hud=false
	# У прежнего профиля уже действовал предел 120 кадр/с.
	if old and not cfg.has_section_key("game","limit"):opts.limit=120
	if not opts.limit is int or opts.limit not in LIMITS:opts.limit=60
	for action in INPUT:
		var code:int=cfg.get_value("keys",action,INPUT[action][1])
		# В старых настройках J уже могла управлять другим действием.
		if action in ["worklog","dispatch"] and not cfg.has_section_key("keys",action):
			for candidate in [INPUT[action][1],KEY_J,KEY_L,KEY_P,KEY_Z,KEY_I,KEY_Y,KEY_U,KEY_K,KEY_O,KEY_N,KEY_C,KEY_T,KEY_X,KEY_A,KEY_B,KEY_D,KEY_E,KEY_F,KEY_G,KEY_H,KEY_M,KEY_Q,KEY_R,KEY_S,KEY_V,KEY_W]:
				if candidate not in keys.values():
					code=candidate
					break
		bind(action,code)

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
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_KP_MULTIPLY: return "Num *"
		KEY_KP_DIVIDE: return "Num /"
		KEY_KP_SUBTRACT: return "Num −"
		KEY_KP_ADD: return "Num +"
		KEY_KP_PERIOD: return "Num ."
		KEY_KP_ENTER: return "Num Ввод"
	if key>=KEY_KP_0 and key<=KEY_KP_9:return "Num %d"%(key-KEY_KP_0)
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
	Engine.max_fps=0 if opts.vsync else opts.limit

