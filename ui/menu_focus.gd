extends RefCounted
## Фокус у рисованных кнопок. Все координаты берём из тех же областей,
## которые зарегистрированы для мыши. Храним смысл кнопки между отрисовками.
const MENUS:=["title","routes","confirm","victory","pause","settings","help"]
const BOOKS:=["line","map","archive","orders","casebook","station_book","docket"]
const ARROWS:={KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT}
var visible:=false
var remembered:Dictionary={}

func page_changed(page:String)->void:
	if page=="":
		remembered.clear()
	if page not in MENUS and page not in BOOKS:
		visible=false

func _identity(button:Array)->Array:
	var argument:Variant=button[2]
	if button[1]=="slide":argument=argument.key
	elif button[1]=="case_seek":argument=null
	return [button[1],argument]

func remember(page:String,button:Array)->void:
	if page not in MENUS and page not in BOOKS:return
	# Положение различает, например, вкладку Управление и одноимённый
	# переход внизу страницы настроек. При смене размера остаётся действие.
	remembered[page]=[_identity(button),button[0].get_center()]

func index(ui)->int:
	if ui.buttons.is_empty():return -1
	var stored:Array=remembered.get(ui.page,[])
	if not stored.is_empty():
		var nearest:=-1
		var distance:=INF
		for i in ui.buttons.size():
			var button:Array=ui.buttons[i]
			if _identity(button)!=stored[0]:continue
			var delta:float=button[0].get_center().distance_squared_to(stored[1])
			if delta<distance:
				nearest=i
				distance=delta
		if nearest>=0:return nearest
	var preferred:String={"pause":"back","confirm":"back","settings":"cfg_tab","routes":"load_route",
		"line":"line_close","help":"help_page","map":"station_tab","archive":"group"}.get(ui.page,"")
	for i in ui.buttons.size():
		if ui.buttons[i][1]==preferred:return i
	return 0

func toggle(ui,event:InputEvent)->bool:
	if ui.page not in BOOKS or not event is InputEventKey or not event.pressed:return false
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return false
	var code:int=event.physical_keycode if event.physical_keycode else event.keycode
	if code!=KEY_F6 or (not event.shift_pressed and KEY_F6 in ui.prefs.keys.values()):return false
	# В книгах Tab по умолчанию открывает рюкзак, а стрелки листают карту.
	# Повторное нажатие F6 возвращает исходное управление.
	if not event.echo:
		visible=not visible
		ui.queue_redraw()
	return true

func handle(ui,event:InputEvent)->bool:
	if not (event is InputEventKey and event.pressed):return false
	var code:int=event.physical_keycode if event.physical_keycode else event.keycode
	var simple:bool=ui.page in MENUS
	if not simple and ui.page not in BOOKS:return false
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return false
	if not simple and not visible:return false
	var activate:=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if code!=KEY_TAB and not activate and not ARROWS.has(code):return false
	var current:=index(ui)
	if current<0:return true
	var button:Array=ui.buttons[current]
	if activate:
		if event.echo:return true
		visible=true
		remember(ui.page,button)
		if button[1]=="case_seek":
			ui._film_toggle()
		elif button[1]!="slide":
			ui._action(button[1],button[2])
			ui.buttons.clear()
	elif code==KEY_TAB:
		if visible or event.shift_pressed:
			current=posmod(current+(-1 if event.shift_pressed else 1),ui.buttons.size())
		visible=true
		remember(ui.page,ui.buttons[current])
	elif button[1]=="case_seek" and code in [KEY_LEFT,KEY_RIGHT]:
		ui.film_running=false
		ui.film_time=clampf(ui.film_time+(-.25 if code==KEY_LEFT else .25),0.,8.)
	elif button[1]=="slide" and code in [KEY_LEFT,KEY_RIGHT]:
		var data:Dictionary=button[2]
		var step:float=data.step*(-1. if code==KEY_LEFT else 1.)
		var value:float=ui.prefs.opts[data.key]
		ui.prefs.opts[data.key]=clampf(snappedf(value+step,data.step),data.lo,data.hi)
		ui.game.configure()
		visible=true
		remember(ui.page,button)
	else:
		current=_in_direction(ui.buttons,current,ARROWS[code])
		visible=true
		remember(ui.page,ui.buttons[current])
	ui.queue_redraw()
	return true

func _in_direction(buttons:Array,current:int,direction:Vector2)->int:
	var origin:Vector2=buttons[current][0].get_center()
	var nearest:=current
	var best:=INF
	for i in buttons.size():
		var offset:Vector2=buttons[i][0].get_center()-origin
		var forward:=offset.dot(direction)
		if forward<1.:continue
		var sideways:=absf(offset.cross(direction))
		var score:=forward+3.*sideways
		if score<best:
			best=score
			nearest=i
	return nearest

func draw(ui)->void:
	var hint:=""
	if ui.page=="title":
		hint="Tab   Выбор     ·     Ввод   Открыть"
	elif ui.page in ["settings","pause","confirm","routes","help"]:
		hint="Tab   Выбор     ·     ← →   Значение     ·     Ввод   Открыть" if ui.page=="settings" and ui.settings_tab==0 else "Tab   Выбор     ·     Ввод   Открыть"
	elif ui.page in BOOKS:
		var switch_key:="Shift + F6" if KEY_F6 in ui.prefs.keys.values() else "F6"
		hint=switch_key+"   К кнопкам" if not visible else "Tab   Выбор     ·     Ввод   Открыть     ·     "+switch_key+"   Назад к листанию"
	if hint!="" and ui.notes.is_empty():
		var y:float=ui.size.y-32. if ui.page=="title" else ui.size.y-8.
		ui.middle(ui.center.x-300.,y,600.,hint,15,ui.SUB,ui.heavy)
	if not visible:return
	var current:=index(ui)
	if current<0:return
	var r:Rect2=ui.buttons[current][0]
	ui.slab(r.grow(3.),Color.TRANSPARENT,8,ui.INK,5)
	ui.slab(r.grow(3.),Color.TRANSPARENT,8,ui.AMBER,3)
