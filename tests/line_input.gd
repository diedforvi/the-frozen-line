extends RefCounted
## Длинные заезды вызывают команды тех же кнопок, что и игрок. Здесь
## известны решения. Удобство и попадание мышью проверяет отдельный тест.
static func press(scene,action:String,down:=true)->void:
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=down
	scene._input(e)

static func solve(tree,scene)->String:
	var q=scene.dispatch
	if scene.ui.page=="":
		press(scene,"dispatch")
		await tree.process_frame
	if q.mode=="call":scene.menu_command("line_start")
	if scene.ui.page!="line" or q.mode not in ["solve","contact"]:return "Связь не открыла работу %s · %s"%[scene.ui.page,q.mode]
	var n:int=q.task
	for i in range(16):
		if q.mode not in ["solve","contact"]:break
		if q.task!=n:return "Работа перескочила на соседний участок"
		var fault:=await one(tree,scene)
		if fault!="":return fault
	if q.mode=="gates":return ""
	if q.mode!="result":return "Нет связи после проверки · "+q.mode
	scene.menu_command("line_close")
	await tree.process_frame
	return "" if scene.ui.page=="" else "Не удалось вернуться к добыче"

static func one(tree,scene)->String:
	var q=scene.dispatch
	var k:String=q.kind()
	var b:Dictionary=q.model
	var moves:=[]
	var choices:=[]
	match k:
		"clock":choices=[2]
		"tracing","bolts","kettle","horn":
			for i in absi(b.x):moves.append(-signi(b.x))
			for i in absi(b.y):moves.append(-2*signi(b.y))
		"telegraph":choices=[-1,0,1,1,0,1]
		"manifest":choices=[1,7]
		"feed":choices=[1 if "right" in OS.get_cmdline_user_args() else 0]
		"beam":choices=[6]
		"reverse":choices=[2]
		"knock":choices=[-1,0,0,0]
		"jack":choices=[2]
		"join":
			if b.a>=0:choices.append(b.a)
			choices.append_array([0,2])
		"years":choices=[0]
		"edge":choices=[4]
		"rewind":choices=[3]
	for value in choices:scene.menu_command("line_pick",value)
	for value in moves:scene.menu_command("line_move",value)
	await tree.process_frame
	scene.menu_command("line_next")
	await tree.process_frame
	return "" if q.kind()!=k else "Нет перехода %s · %s"%[k,q.message]

static func gates(tree,scene)->String:
	var q=scene.dispatch
	if scene.ui.page=="":
		press(scene,"dispatch")
		await tree.process_frame
	if scene.ui.page!="line":return "Не открылся ключ"
	if q.mode=="call":scene.menu_command("line_gate")
	if q.mode!="gates":return "Не видны два привода · "+q.mode
	if not q.state().call_done:
		scene.menu_command("line_rescue")
		var error:=await solve(tree,scene)
		if error!="":return error
	press(scene,"interact")
	for i in range(120):
		if q.mode!="gates":break
		await tree.process_frame
	press(scene,"interact",false)
	if not q.state().doors or q.mode!="rescued":return "Не открылись ворота"
	scene.menu_command("line_close")
	await tree.process_frame
	return "" if scene.ui.page=="" else "Не удалось выйти из связи"

static func epilogue(tree,scene)->String:
	var q=scene.dispatch
	for i in range(8):
		if scene.ui.page!="line":break
		if q.mode!="last":return "Нет последней плёнки"
		var fault:=await one(tree,scene)
		if fault!="":return fault
	return "" if scene.ui.page=="victory" else "Нет титров"
