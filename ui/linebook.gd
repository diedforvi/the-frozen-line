extends "res://ui/depot.gd"
const Tech=preload("res://core/rail_tech.gd")
const EXTRAS=Tech.EXTRAS
const Parts=preload("res://core/projects.gd")
const HUBS=[
	[["bag","boots","swift"],["tempo","hold","jump"],["width","power","winch"]],
	[["melt","yield","geyser"],["tank","auto"],["cargo","speed","pilot"]],
	[["line","transfer","dispatch"],["robot","drill","relay"]],
	[["steel","filter"],["sonar","cutter"],["survey","post"]],
	[["field_lamp","field_magnet","field_prism"],["field_step","field_gloves","field_aim"],["field_bag","field_sharp","field_frost"]],
	[["swift_range","swift_sort","swift_extra"],["swift","swift_speed","swift_early"],["swift_grab","swift_lift","swift_dock"]],
	[["hook_reach","hook_magnet","hook_hammer"],["winch","hook_speed","hook_sling"],["hook_brake","hook_step","hook_suspend"]],
	[["heat_drive","heat_nozzle","heat_boost"],["geyser","heat_reserve","heat_idle"],["heat_salt","heat_pipes","heat_grid"]],
	[["relay_link","relay_pack","relay_team"],["relay","relay_seek","relay_shuttle"],["relay_return","relay_roof","relay_skip"]],
	[["pilot_brake","pilot_scan","pilot_blade"],["pilot","pilot_cruise","pilot_roof"],["pilot_track","pilot_lamp","pilot_snow"]],
	[["line_span","line_remote","line_hub"],["dispatch","line_pulse","line_furnace"],["line_buffer","line_pump","line_vault"]]
]
const GROUP_LABEL=["Снаряжение","Производство","Автоматика","Кристаллы","В пути","Стриж","Якорь","Гейзер","Эстафета","Проводник","Север"]
const GROUP_ORDER=[0,4,1,2,3,5,6,7,8,9,10]
const INDEX_PAGE=11
const SWIFT_PAGE=12
const CONTROL_PAGE=13
var last_sheet:=0
var tech_groups:Dictionary={}
var nav_nodes:Dictionary={}
var link_from:=-1
var network_page:=0
const AURORA=[Color("#58fce3"),Color("#c9ff91"),Color("#ffdd6d"),Color("#ef8ee9"),Color("#c291ff"),Color("#8ee0bb")]
var picked:="bag"
var drawing:Dictionary={}

# Ветку первого инструмента показываем до его покупки. В общем плане он
# служит точкой отсчёта и не входит в число самостоятельных улучшений.
const START_PAGE=14
const FIRST="scraper"
const INTRO=[FIRST,"bag","boots","tempo","swift"]
const Atlas=preload("res://ui/atlas.gd")
var atlas:=Atlas.new()
var directory:=false
var route_guide:={}
var board:=Rect2()
var purchases:=false
var report_open:=false
var recommendation:={}
var picks:=[]
var route_index:=0
var list_offset:=0
var _former_page:=0
var _former_pick:="bag"
var _last_session:Dictionary={}
var _cash_candidates:=[]

func _is_start()->bool:
	return 1 not in run.d.tools

func _first_focus() -> void:
	report_open=false
	recommendation=S.Notes.review(run,prefs)
	directory=false
	purchases=false
	report_open=false
	atlas.release()
	if _is_start():
		_pin_tech(FIRST)
		return
	if is_same(_last_session,run.d) and _former_pick!=FIRST and _former_page<HUBS.size() and _former_page>=0:
		group=_former_page
		_pin_tech(_former_pick)
	else:
		_branch_to(0)

func _level(key:String) -> int:
	if key==FIRST:return int(not _is_start())
	return run.tier(key)

func _limit(key:String) -> int:
	if key in Parts.DB: return Parts.limit(key)
	if key in C.UPGRADES: return C.UPGRADES[key][3].size()
	return 1

func _full(key:String) -> bool:
	return _level(key)>=_limit(key)

func _short_price(key:String) -> int:
	return C.TOOLS[1][1] if key==FIRST else run.quote(key)

func _show_price(key:String) -> String:
	return "%d крист." % _short_price(key) if key in EXTRAS else C.money(_short_price(key))

func _gate(key:String) -> bool:
	return key!=FIRST and key not in EXTRAS and not run.requirements_met(key) and _level(key)==0

func _can_pay(key:String) -> bool:
	if _gate(key) or _full(key): return false
	var credit:float=run.d.crystals if key in EXTRAS else run.d.money+.0001
	return credit>=_short_price(key)

func _category(key:String) -> int:
	if key==FIRST:return START_PAGE
	if tech_groups.is_empty():
		for j in range(HUBS.size()):
			for row in HUBS[j]:
				for name_text in row:
					if not tech_groups.has(name_text): tech_groups[name_text]=j
	return tech_groups.get(key,0)

func _pin_tech(key:String) -> void:
	picked=key
	if key not in _members(group):
		group=_category(key)
	last_sheet=group
	directory=false
	purchases=false
	report_open=false
	atlas.release()
	_former_page=group
	_former_pick=key
	_last_session=run.d
	buttons.clear()

func _members(k:int) -> Array:
	if k==START_PAGE:return INTRO
	var a:=[]
	if k>=0 and k<HUBS.size():
		for row in HUBS[k]: a.append_array(row)
	return a

func _count(k:int) -> Vector2i:
	var tally:=Vector2i.ZERO
	for key in _members(k):
		if k>=5 and k!=START_PAGE and key in Tech.RARE: continue
		tally.x+=_level(key)
		tally.y+=_limit(key)
	return tally

func _head_for(key:String) -> int:
	return Parts.BRANCH.find(key)+5

func _branch_to(k:int) -> void:
	directory=false
	purchases=false
	report_open=false
	atlas.release()
	if k==INDEX_PAGE:
		if group!=INDEX_PAGE:atlas.reset()
		group=k
	elif k==START_PAGE:
		_pin_tech(FIRST)
	elif k>=0 and k<HUBS.size():
		group=k
		var preferred:String=HUBS[k][0][0] if k<5 else Parts.BRANCH[k-5]
		var options:=_members(k)
		if k<5 or _full(preferred):
			for affordable in [true,false]:
				var found:=false
				for key in options:
					if _full(key) or _gate(key) or (affordable and not _can_pay(key)):continue
					preferred=key
					found=true
					break
				if found:break
		_pin_tech(preferred)
	else:
		group=k
	buttons.clear()

func _deps(key:String) -> Dictionary:
	if key in Tech.RARE:return Tech.RARE[key][2]
	if key in Parts.DB:return Parts.DB[key][3]
	return {}

func _masked(key:String) -> bool:
	if key not in Parts.SECRET or _level(key)>0: return false
	for tag in _deps(key):
		if _level(tag)>=_deps(key)[tag]: return false
	return true

func _label(key:String) -> String:
	if key==FIRST:return "Скребок"
	return Parts.DB[key][0] if key in Parts.DB else Tech.LABEL[key]

func _node_name(key:String) -> String:
	if key==FIRST:return C.TOOLS[1][0]
	if key in Parts.DB: return Parts.DB[key][1]
	if key in Tech.RARE:return Tech.RARE[key][0]
	if key in EXTRAS:return EXTRAS[key][0]
	return C.UPGRADES[key][0]

func _featured(key:String) -> bool:
	return key in Tech.RARE or key in Parts.FEATURED

func _trace(key:String) -> void:
	if route_guide.has(key):return
	route_guide[key]=true
	if key!=FIRST and key not in EXTRAS and _deps(key).is_empty():route_guide[FIRST]=true
	for dep in _deps(key):_trace(dep)

func _nav_key(code:int) -> bool:
	if report_open:
		if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
			route_index=posmod(route_index+(-1 if code in [KEY_LEFT,KEY_UP] else 1),maxi(1,picks.size()))
		elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and route_index<picks.size():_pin_tech(picks[route_index][0])
		return true
	if purchases and code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
		list_offset=clampi(list_offset+(-1 if code in [KEY_LEFT,KEY_UP] else 1),0,maxi(0,_cash_candidates.size()-6))
		return true
	if code==KEY_HOME:
		if group==INDEX_PAGE and is_equal_approx(atlas.zoom,1.):_return_branch()
		else:
			_branch_to(INDEX_PAGE)
			atlas.reset()
		return true
	if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
		var j:=GROUP_ORDER.find(group if group!=INDEX_PAGE else last_sheet)
		if j<0:j=-1 if code==KEY_PAGEDOWN else 0
		_branch_to(GROUP_ORDER[posmod(j+(1 if code==KEY_PAGEDOWN else -1),GROUP_ORDER.size())])
		return true
	if code in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT]:
		_atlas_zoom(board.get_center(),1.28 if code in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD] else 1./1.28)
		return true
	if code==KEY_SPACE and picked in Tech.RARE and (group<5 or group==START_PAGE):
		_branch_to(_head_for(picked))
		return true
	if group==INDEX_PAGE and code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_pin_tech(picked)
		return true
	if directory or purchases:return true
	if not nav_nodes.has(picked) or group in [SWIFT_PAGE,CONTROL_PAGE]: return false
	if not code in [KEY_UP,KEY_LEFT,KEY_RIGHT,KEY_DOWN]:return false
	var dir:Vector2={KEY_UP:Vector2.UP,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_DOWN:Vector2.DOWN}[code]
	var best:=INF
	var focus:=picked
	for tag in nav_nodes:
		var step:Vector2=nav_nodes[tag]-nav_nodes[picked]
		if step.dot(dir)<12.:continue
		var cost:=step.length()+absf(dir.cross(step))*2.5
		if cost<best:
			best=cost
			focus=tag
	if group==INDEX_PAGE:
		picked=focus
		atlas.reveal(board,nav_nodes[picked])
	else:_pin_tech(focus)
	return true

func _return_branch() -> void:
	directory=false
	if group==SWIFT_PAGE:_branch_to(5)
	elif group==CONTROL_PAGE:_branch_to(10)
	else:
		group=last_sheet
		_pin_tech(_former_pick)

func _atlas_zoom(pt:Vector2,factor:float) -> void:
	if group in [CONTROL_PAGE,SWIFT_PAGE] or directory:return
	if group!=INDEX_PAGE:
		_branch_to(INDEX_PAGE)
		if factor>1.:
			atlas.zoom=1.95
			atlas.centre(_atlas_space(),picked)
	else:
		atlas.scale_at(board,pt,factor)
	buttons.clear()

func _map_event(e:InputEvent) -> bool:
	if report_open:return false
	if purchases:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			list_offset=clampi(list_offset+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1),0,maxi(0,_cash_candidates.size()-6))
			return true
		return false
	if group in [SWIFT_PAGE,CONTROL_PAGE] or directory:return false
	if e is InputEventMouseMotion and atlas.held:
		atlas.move_pointer(board,e.position)
		return true
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and board.has_point(e.position):
			if e.pressed:_atlas_zoom(e.position,pow(1.28,(1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.)*maxf(e.factor,.125)))
			return true
		if group==INDEX_PAGE and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
			if e.pressed and board.has_point(e.position):
				atlas.press(e.position)
				return true
			if not e.pressed and atlas.held:
				atlas.move_pointer(board,e.position)
				if not atlas.waiting and e.button_index==MOUSE_BUTTON_LEFT and board.has_point(e.position):
					for i in range(buttons.size()-1,-1,-1):
						var b=buttons[i]
						if b[0].has_point(e.position) and b[1] in ["overview_node","group","branch"]:
							call("_action",b[1],b[2])
							break
				atlas.release()
				return true
	return false



func _aurora_col(t:float) -> Color:
	var i:=fposmod(t,1.)*float(AURORA.size())
	return AURORA[floori(i)].lerp(AURORA[(floori(i)+1)%AURORA.size()],fposmod(i,1.))

func _arc_border(c:Vector2,width:float,radius:float=16.) -> void:
	var a:=PackedVector2Array()
	var cols:=PackedColorArray()
	var glow:=PackedColorArray()
	var t0:=clock*.061
	# Все цвета присутствуют в одном кадре. Смещение медленное и не мигает.
	for corner in range(4):
		var origin_corner:Vector2=c+Vector2(1.,1.).rotated(corner*PI*.5)*(width*.5-radius)
		for j in 17:
			var p:=origin_corner+Vector2.RIGHT.rotated((j/16.+corner)*PI*.5)*radius
			var tone:=_aurora_col((p-c).angle()/TAU+t0)
			a.append(p)
			cols.append(tone)
			glow.append(Color(tone,.14))
	a.append(a[0])
	cols.append(cols[0])
	glow.append(glow[0])
	draw_polyline_colors(a,glow,10.,true)
	draw_polyline_colors(a,cols,3.35,true)

func _tracks(pts:Array,tone:Color=LINE,lit:bool=false) -> void:
	var path:=PackedVector2Array(pts)
	draw_polyline(path,DARK,10.,true)
	draw_polyline(path,tone,5.,true)
	draw_polyline(path,INK,2.1,true)
	if lit: draw_polyline(path,Color(tone,.12),13.,true)

func _junction(p:Vector2,lit:bool=false) -> void:
	draw_circle(p,7.,DARK,true,-1.,true)
	draw_circle(p,5.,LIGHT if lit else DIM,false,2.,true)

func _pict(key:String,area:Rect2,solid:bool=true) -> void:
	if key==FIRST:
		tile("tools",1,area)
		return
	if not drawing.has(key):
		var path:="res://ui/tech/"+key+".png"
		if ResourceLoader.exists(path): drawing[key]=load(path)
	if drawing.has(key):
		texture_fit(drawing[key],area,Color.WHITE if solid else Color("#b5cbc5e8"),true)
		return
	var short_key:String={"bag":"pack","tempo":"clock","hold":"mouse","boots":"next","winch":"pin","melt":"water","power":"tools","swift":"factory"}.get(key,"other")
	if key in ["swift","robot","drill","relay","line","melt","auto","tank"]:
		tile("factory",{"swift":4,"robot":3,"drill":5,"relay":5,"line":2,"melt":0,"auto":4,"tank":1}[key],area)
	elif key in ["cargo","speed","geyser"]: tile("vehicles",{"cargo":2,"speed":1,"geyser":4}[key],area)
	elif key in ["hold","width","jump","power","steel","sonar","cutter"]: tile("tools",{"hold":5,"width":2,"jump":3,"power":4,"steel":1,"sonar":8,"cutter":9}[key],area)
	else:
		var factor:=area.size.x/32.
		draw_set_transform(area.get_center(),0.,Vector2.ONE*factor)
		icon(short_key,Vector2.ZERO,AMBER if solid else SUB)
		draw_set_transform(Vector2.ZERO)

func _atlas_space()->Rect2:
	return Rect2(36.,169.,size.x-72.,size.y-244.)

func _refresh_board()->void:
	var whole:bool=group==INDEX_PAGE
	board=_atlas_space() if whole else Rect2(39.,184.,size.x-557.,size.y-270.)
	nav_nodes.clear()
	route_guide.clear()
	_trace(picked)
	_cash_candidates.clear()
	atlas.build(HUBS)
	for key in atlas.loc:
		if _can_pay(key):_cash_candidates.append(key)
	if group==INDEX_PAGE:atlas.fit(board)

func _sheet_caption(k:int)->String:
	if k==START_PAGE:return "Первые рейсы"
	if k==INDEX_PAGE:return "Вся схема"
	if k==SWIFT_PAGE:return "Лётное звено"
	if k==CONTROL_PAGE:return "Диспетчерская"
	return GROUP_LABEL[k]

func _improve()->void:
	_refresh_board()
	lx=center.x-658.
	ly=center.y-408.
	bx=lx+14.
	by=ly+149.
	hero=Rect2()
	hover_note=""
	panel(0.,0.,size.x,size.y,Color("#0b1717ff"),0)
	draw_texture_rect(big_glow,Rect2(-210.,-48.,size.x*.94,size.y),false,Color(1.,1.,1.,.34))
	_punched()
	if group==INDEX_PAGE:
		_overview()
	elif group in [SWIFT_PAGE,CONTROL_PAGE]:
		var y:=maxf(184.,center.y-244.)
		if group==SWIFT_PAGE:_drone_office(bx,y)
		else:_dispatch_office(bx,y)
	else:
		_diagram()
		_tech_info(Rect2(size.x-482.,113.,443.,size.y-153.))
	_book_header()
	if group==INDEX_PAGE and notes.is_empty():_overview_footer()
	if directory:_show_directory()
	if purchases:_shop_list()
	if report_open:_show_advice()

func _punched()->void:
	# Деления сетки дают ориентир при перетаскивании карты.
	var stamp:Vector2=atlas.shift.posmod(32.) if group==INDEX_PAGE else Vector2.ZERO
	for i in range(ceili(size.x/32.)):
		var x:=stamp.x+32.*i
		for j in range(5,ceili(size.y/32.)):
			var y:=stamp.y+32.*j
			draw_rect(Rect2(x,y,1.8,1.8),Color("#a7f3d91a"))

func _book_header() -> void:
	var right_edge:=size.x-41.
	var x:=41.
	var y:=38.
	panel(0.,0.,size.x,81.,INK,0)
	emblem(Vector2(x+20.,y+1.),23.,AMBER)
	x+=76.
	for tab in STRIP.tools:
		var w:=length(tab[0],20,heavy)+36.
		var r:=Rect2(x,10.,w,56.)
		var h:=clickable(r,"tab",tab[1])
		if h:slab(r,OVER,10)
		middle(x,y+8.,w,tab[0],20,BRASS if page==tab[1] else (PAPER if h else SUB),heavy)
		if page==tab[1]:panel(x+15.,76.,w-30.,4.,AMBER,2)
		x+=w+9.
	small_icon(Rect2(right_edge-46.,y-22.,46.,46.),"close","back",null,true,CONTROL)
	if Rect2(right_edge-46.,y-22.,46.,46.).has_point(mouse):
		hint_rect=Rect2(right_edge-46.,y-22.,46.,46.)
		hover_note="Закрыть депо   ·   "+prefs.label("store")
	var money:=S.Ledger.rub(run.d.money,false)
	var n:=minf(length(money,22,heavy)+6.,210.)
	x=right_edge-81.-n
	var wallet:=Rect2(x-8.,y-23.,n+16.,46.)
	if clickable(wallet,"cashbook"):
		slab(wallet,OVER,8)
		hint_rect=wallet
		hover_note="Операции по счёту"
	right(x,y+9.,n,money,22,AMBER,heavy)
	var amount:=str(run.d.crystals)
	x-=minf(108.,length(amount,19,heavy)+37.)
	txt(x,y+8.,amount,19,PAPER,heavy,81.)
	icon("crystal",Vector2(x-22.,y),BRASS)
	x-=62.
	for service in [["dispatch","Диспетчерская",CONTROL_PAGE,"dispatch"],["swift","Лётное звено",SWIFT_PAGE,"drone_menu"]]:
		if not run.enabled(service[0]):continue
		var nm:String=service[1]
		var w:=length(nm,16,heavy)+56.
		var rect:=Rect2(x-w,15.,w,46.)
		var h:=clickable(rect,service[3])
		slab(rect,OVER if h or group==service[2] else PANEL,10,LINE)
		_pict(service[0],Rect2(x-w+7.,22.,32.,32.))
		txt(x-w+44.,44.,nm,16,PAPER if h else SILVER,heavy,w-53.)
		x-=w+10.
	rule(0.,80.,size.x,LINE)
	if group==INDEX_PAGE:
		panel(0.,81.,size.x,84.,DARK,0)
		panel(0.,size.y-66.,size.x,66.,DARK,0)
		panel(0.,164.,27.,size.y-230.,DARK,0)
		panel(size.x-27.,164.,27.,size.y-230.,DARK,0)
	var tx:=41.
	var ty:=111.
	var text:=_sheet_caption(group)
	var width:=length(text,26,title)+66.
	var button:=Rect2(tx-7.,ty-7.,width,55.)
	var over:=clickable(button,"directory")
	if over or directory:slab(button,OVER,9)
	txt(tx+4.,ty+30.,text,26,PAPER,title)
	_path(Vector2(button.end.x-31.,ty+21.),[[-7,-3],[0,4],[7,-3]],AMBER,2.4)
	if over:hint_rect=button;hover_note="Все направления   ·   PgUp  /  PgDn"
	tx=button.end.x+16.
	var last:=board.end.x if group not in [CONTROL_PAGE,SWIFT_PAGE] else right_edge
	if group==INDEX_PAGE:
		var total:=Vector2i.ZERO
		for i in GROUP_ORDER:total+=_count(i)
		txt(tx,ty+28.,"%d узлов    /    %d из %d ступеней"%[atlas.loc.size()-1,total.x,total.y],17,SUB,heavy)
		btn(last-242.,ty-3.,242.,48.,"К ветке «%s»"%_sheet_caption(last_sheet),"return_branch",null,"",17)
		var xx:=last-466.
		btn(xx,ty-3.,45.,48.,"−","scale_atlas",1./1.36,"muted" if atlas.zoom<=1. else "",24)
		btn(xx+50.,ty-3.,90.,48.,"%d%%"%roundi(atlas.zoom*100.),"fit_atlas",null,"",17)
		btn(xx+145.,ty-3.,45.,48.,"+","scale_atlas",1.36,"muted" if atlas.zoom>=3.55 else "",22)
	elif group in [CONTROL_PAGE,SWIFT_PAGE]:
		btn(last-245.,ty-3.,245.,49.,"Вернуться к проекту","return_branch")
	else:
		var map_button:=Rect2(last-176.,ty-4.,176.,48.)
		var hot:=clickable(map_button,"branch",INDEX_PAGE)
		slab(map_button,OVER if hot else PANEL,10,LINE)
		icon("map",map_button.position+Vector2(29,24),BRASS)
		txt(last-125.,ty+26.,"Вся схема",18,PAPER,heavy)
		if hot:hint_rect=map_button;hover_note="86 узлов   ·   Home"
		var left_edge:=last-191.
		if not _cash_candidates.is_empty():left_edge=last-422.
		elif group>=5 and group<HUBS.size():left_edge=last-438.
		if not recommendation.is_empty() and left_edge-tx>=117.:
			var span:=minf(158.,left_edge-tx)
			btn(left_edge-span,ty-4.,span,48.,"По рейсам","review_trips",null,"",17)
			left_edge-=span+14.
		if not _cash_candidates.is_empty():
			var n_ready:="Можно купить    %d"%_cash_candidates.size()
			btn(last-407.,ty-4.,215.,48.,n_ready,"affordable",null,"selected",17)
		elif group>=5 and group<HUBS.size():
			btn(last-423.,ty-4.,231.,48.,"К основному проекту","group_back",Parts.BRANCH[group-5],"quiet",16)
		elif group<HUBS.size() and left_edge-tx>=74.:
			var total:=_count(group)
			txt(tx,ty+28.,"%d / %d"%( [total.x,total.y] ),18,SUB,heavy)

func _show_directory()->void:
	buttons.clear()
	hover_note=""
	clickable(Rect2(Vector2.ZERO,size),"directory")
	panel(0.,0.,size.x,size.y,Color("#061311aa"),0)
	var x:=37.
	var y:=100.
	var w:=757.
	var h:=611.
	var body_rect:=Rect2(x,y,w,h)
	slab(body_rect,PANEL,16,LINE)
	clickable(body_rect,"noop")
	small_icon(Rect2(x+w-64.,y+14.,44.,44.),"close","directory")
	txt(x+26.,y+48.,"Направления",25,PAPER,title)
	var options:=GROUP_ORDER.duplicate()
	options.insert(0,START_PAGE if _is_start() else INDEX_PAGE)
	for n in options.size():
		var i:int=options[n]
		var k:float=n%6
		var dx:=x+21.+floorf(n/6.)*364.
		var dy:=y+77.+k*82.
		var r:=Rect2(dx,dy,351.,76.)
		var h0:=clickable(r,"group" if i<5 else "branch",i)
		var selected_row:=i==group
		slab(r,OVER if h0 else (SELECTED if selected_row else INK),10,BRASS if selected_row else Color.TRANSPARENT)
		var name_text:=_sheet_caption(i)
		if i<5 or i in [START_PAGE,INDEX_PAGE]:icon(["pack","water","factory","crystal","tools"][i] if i<5 else "map",r.position+Vector2(34.,39.),BRASS)
		else:_pict(Parts.BRANCH[i-5],Rect2(dx+9.,dy+10.,54.,54.))
		txt(dx+72.,dy+31.,name_text,18,PAPER,heavy,258.)
		var caption:="Колесо меняет масштаб"
		if i==START_PAGE:caption="Скребок и первый дрон"
		elif i!=INDEX_PAGE:
			var counts:=_count(i)
			var n0:=0
			for key in _members(i):
				if _can_pay(key):n0+=1
			caption="%d / %d"%[counts.x,counts.y]
			if n0>0:caption+="    ·    Покупок сейчас  %d"%n0
			elif i>=5 and not _full(Parts.BRANCH[i-5]):caption="План развития устройства"
			elif counts.x==counts.y:caption="Все ступени собраны"
		txt(dx+72.,dy+57.,caption,16,BRASS if selected_row else SUB,body,266.)
	txt(x+24.,y+h-18.,"PgUp   /   PgDn     Листать ветки",15,SUB,heavy)
	if _is_start():clickable(Rect2(x+493.,y+h-42.,238.,38.),"branch",INDEX_PAGE)
	right(x+387.,y+h-18.,344.,"Home     Вся схема",15,BRASS,heavy)

func _follow_cash()->void:
	purchases=not purchases and not _cash_candidates.is_empty()
	directory=false
	list_offset=0
	buttons.clear()
	atlas.release()


func _station_name(key:String)->String:
	if _masked(key):return "Скрытый путь"
	if key==FIRST:return "«Кромка»"
	return _label(key)

func _route_caption(key:String)->String:
	if _masked(key):return "Чертёж скрыт"
	if key in Parts.TOGGLES and _full(key) and not run.enabled(key):return "Выключено"
	if _full(key):return "Ур. %d из %d"%[_level(key),_limit(key)] if _limit(key)>1 else "Есть"
	var rank:="Ур. %d   ·   "%_level(key) if _level(key)>0 else ""
	return rank+_show_price(key)

func _way_tones(key:String)->Color:
	if _can_pay(key):return AMBER
	if _level(key)>0:return LIGHT
	if _gate(key):return BOUNDARY
	return SUB

func _diagram()->void:
	var rows:Array=INTRO if group==START_PAGE else HUBS[group]
	var side:=board.size.x
	var h:=board.size.y
	var dx:=board.position.x
	var dy:=board.position.y
	var pos:Dictionary={}
	if group==START_PAGE:
		pos={FIRST:Vector2(.146,.453),"bag":Vector2(.475,.135),"boots":Vector2(.475,.454),
			"tempo":Vector2(.475,.779),"swift":Vector2(.819,.294)}
	elif group==0:
		pos={"bag":Vector2(.12,.124),"boots":Vector2(.12,.456),"swift":Vector2(.372,.29),
			"jump":Vector2(.611,.124),"power":Vector2(.611,.456),"winch":Vector2(.864,.29),
			"tempo":Vector2(.182,.799),"width":Vector2(.498,.799),"hold":Vector2(.812,.799)}
	elif group==1:
		pos={"melt":Vector2(.16,.131),"speed":Vector2(.16,.454),"cargo":Vector2(.16,.78),
			"geyser":Vector2(.486,.253),"pilot":Vector2(.486,.618),"tank":Vector2(.815,.131),
			"yield":Vector2(.815,.454),"auto":Vector2(.815,.78)}
	elif group==2:
		pos={"line":Vector2(.12,.218),"transfer":Vector2(.12,.656),"dispatch":Vector2(.37,.431),
			"robot":Vector2(.61,.218),"drill":Vector2(.61,.656),"relay":Vector2(.861,.431)}
	else:
		for j in rows.size():
			var a:Array=rows[j]
			for k in a.size():
				var cx:float=[.17,.50,.83][k] if a.size()==3 else [.292,.711][k]
				pos[a[k]]=Vector2(cx,.131+j*.322)
	for key in pos:
		pos[key]=board.position+pos[key]*board.size
	nav_nodes=pos
	if group==START_PAGE:
		_start_paths(pos)
	elif group<=3:
		if group in [0,1]:
			var vertical:=group==1
			var sep_start:=Vector2(dx+side*.652,dy+.10*h) if vertical else Vector2(dx+side*.087,dy+h*.662)
			var sep_end:=Vector2(dx+side*.652,dy+.882*h) if vertical else Vector2(dx+side*.904,dy+h*.662)
			draw_dashed_line(sep_start,sep_end,LINE,1.,6.)
		for key in pos:
			if key in Tech.RARE:_fork(pos,key)
	else:
		_branch_tracks(pos)
	for key in pos:
		_station_icon(key,pos[key])
	if group==START_PAGE:
		var note_x:=dx+side*.682
		var note_y:=dy+h*.651
		var cap:=side*.292
		_arc_border(Vector2(note_x+12.,note_y+2.),20.,6.)
		txt(note_x+34.,note_y+8.,"Особый проект",17,PAPER,heavy,cap-39.)
		lines(note_x,note_y+44.,"Дрон отнесёт лёд на плавильню, пока вы расчищаете вагон.",cap-11.,17,SUB,24.)
	_footer()

func _footer()->void:
	if not notes.is_empty():return
	var tx:=board.position.x+4.
	var y:=size.y-46.
	rule(tx,y-31.,board.size.x-6.,Color("#43625c60"))
	for pair in [["ok","Есть",LIGHT],["coin","Можно купить",AMBER],["lock","Закрыто",SUB]]:
		icon(pair[0],Vector2(tx+11.,y),pair[2])
		txt(tx+32.,y+6.,pair[1],16,SUB,heavy)
		tx+=length(pair[1],16,heavy)+66.
	if group!=START_PAGE:
		_arc_border(Vector2(tx+9.,y),19.,6.)
		txt(tx+34.,y+6.,"Особый проект",16,SUB,heavy)
	right(board.end.x-212.,y+6.,212.,"←  ↑  ↓  →    Выбор",15,DIM,heavy)

func _start_paths(pos:Dictionary)->void:
	var p:Vector2=pos[FIRST]
	for key in ["bag","boots","tempo"]:
		_link(p,pos[key],_full(FIRST),route_guide.has(key))
	_fork(pos,"swift")

func _fork(pos:Dictionary,key:String)->void:
	for dep in _deps(key):
		if not pos.has(dep):continue
		var lit:bool=_level(dep)>=_deps(key)[dep]
		var active:bool=route_guide.has(key) or picked==dep
		var a:Vector2=pos[dep]
		var b:Vector2=pos[key]
		_link(a,b,lit,active)

func _link(start:Vector2,finish:Vector2,owned:bool,chosen:bool,waypoints:Array=[])->void:
	var curve:Array=[start]
	var v:=finish-start
	var d:=Vector2(signf(v.x),signf(v.y))
	var focus:=start.lerp(finish,.5)
	if not waypoints.is_empty():curve.append_array(waypoints)
	elif absf(v.y)>8. and absf(v.x)>60.:
		var turn:=Vector2(focus.x,start.y)
		var second:=Vector2(focus.x,finish.y)
		var inset:=minf(absf(v.y)*.25,22.)
		curve.append_array([turn-Vector2(inset*d.x,0.),turn+Vector2(0.,inset*d.y),
			second-Vector2(0.,inset*d.y),second+Vector2(inset*d.x,0.)])
	curve.append(finish)
	var stroke:=LIGHT if owned else (BRASS if chosen else RAIL)
	var pts:=PackedVector2Array(curve)
	if chosen:draw_polyline(pts,Color(stroke,.135),13.,true)
	draw_polyline(pts,DARK,9.,true)
	draw_polyline(pts,stroke,6.3 if owned or chosen else 4.5,true)
	draw_polyline(pts,INK,2.6 if owned or chosen else 1.8,true)
	if waypoints.is_empty() and not is_zero_approx(v.x):
		var marker:=finish-Vector2(signf(v.x)*71.,0.)
		var p:=PackedVector2Array([marker-Vector2(signf(v.x)*7.,6.),marker,marker-Vector2(signf(v.x)*7.,-6.)])
		draw_polyline(p,stroke,2.7,true)

func _branch_tracks(pos:Dictionary)->void:
	var links:=[]
	var pitch:=board.size.x*.33
	var rise:=board.size.y*.322
	for key in pos:
		for dep in _deps(key):
			if pos.has(dep):
				links.append([dep,key,_level(dep)>=_deps(key)[dep],route_guide.has(key) or dep==picked])
	for phase in [false,true]:
		for pair in links:
			if pair[3]!=phase:continue
			var a:Vector2=pos[pair[0]]
			var b:Vector2=pos[pair[1]]
			var waypoints:=[]
			if absf(b.x-a.x)<1.:
				var dx:float=1. if a.x>board.get_center().x-.1 else -1.
				var mid:=a.x+pitch*.415*dx
				var sy:=signf(b.y-a.y)
				waypoints=[Vector2(mid-dx*19.,a.y),Vector2(mid,a.y+sy*19.),Vector2(mid,b.y-sy*19.),Vector2(mid-dx*19.,b.y)]
			elif absf(b.x-a.x)>pitch*1.1:
				var sx:=signf(b.x-a.x)
				var dy:=signf(b.y-a.y) if a.y!=b.y else -1.
				var y:=a.y+(rise*.608 if dy>0. else -rise*.36)
				var m:=a.x+pitch*.47*sx
				var n:=b.x-pitch*.47*sx
				waypoints=[Vector2(m-16.*sx,a.y),Vector2(m,a.y+16.*dy),Vector2(m,y-16.*dy),Vector2(m+16.*sx,y),
					Vector2(n-16.*sx,y),Vector2(n,y),Vector2(n,b.y)]
			_link(a,b,pair[2],pair[3],waypoints)

func _station_icon(key:String,p:Vector2)->void:
	var chosen:=picked==key
	var link:=route_guide.has(key)
	var special:=_featured(key)
	var locked:=_gate(key)
	var ready:=_can_pay(key)
	var done:=_full(key)
	var saved:=_level(key)>0
	var base:float=116. if key==FIRST else (100. if special or group==START_PAGE else 91.)
	var r:=Rect2(p-Vector2.ONE*base*.5,Vector2.ONE*base)
	var area:=Rect2(p-Vector2(94.,base*.5+9.),Vector2(188.,base+73.))
	var over:=clickable(area,"tech_node",key)
	var tone:=_way_tones(key)
	var backdrop:=CONTROL if not locked else LOCKED
	if chosen:backdrop=SELECTED if not saved else Color("#285843")
	elif over:backdrop=OVER
	if chosen or ready:
		var aura:Color=LIGHT if saved and not ready else AMBER
		draw_texture_rect(big_glow,r.grow(65.),false,Color(aura,.94 if chosen else .58))
	slab(r,backdrop,20,Color.TRANSPARENT if special else (tone if not chosen else AMBER),2)
	if special:_arc_border(p,base+1.,20.)
	if chosen or over:
		var hi:=AMBER if chosen else DIM
		for i in [-1,1]:
			for j in [-1,1]:
				var c:=p+Vector2(i,j)*(base*.5+8.)
				draw_polyline(PackedVector2Array([c-Vector2(0.,j*14.),c,c-Vector2(i*14.,0.)]),hi,2.35,true)
	if _masked(key):
		middle(p.x-33.,p.y+12.,66.,"?",35,SUB,title)
	else:_pict(key,r.grow(-8.),not locked or special or chosen)
	if locked or saved or ready:
		var dot:=Vector2(r.end.x-5.,r.position.y+7.)
		draw_circle(dot,17.,DARK,true,-1.,true)
		if locked:icon("lock",dot,SUB)
		elif ready:icon("coin",dot,AMBER)
		else:icon("ok",dot,LIGHT)
	var strong:=chosen or link or not locked or special
	var label:=_station_name(key)
	var step:=r.end.y+32.
	middle(p.x-101.,step,202.,label,20 if chosen else 19,PAPER if strong else SUB,heavy)
	var cost:=_route_caption(key)
	middle(p.x-104.,step+26.,208.,cost,17,AMBER if ready else (LIGHT if done else (SILVER if chosen else SUB)),heavy)
	if over and not _masked(key) and key not in Tech.RARE and not chosen:
		var bonus:=_mini_benefit(key)
		if bonus!="":
			hover_note=bonus
			hint_rect=area
	if special and key in Tech.RARE and (group<5 or group==START_PAGE):
		var arrow:=Rect2(p+Vector2(61.,-20.),Vector2(40.,40.))
		small_icon(arrow,"next","branch",_head_for(key),true,PANEL)
		if arrow.has_point(mouse):
			hover_note="Ветка «"+_label(key)+"»"
			hint_rect=arrow

func _mini_benefit(key:String)->String:
	if key==FIRST:return C.TOOLS[1][5]
	if key in EXTRAS or key in Tech.RARE or _full(key):return ""
	return _show_upgrade_value(key)+"    →    "+_show_upgrade_value(key,1)



func _show_upgrade_value(key:String,delta:int=0) -> String:
	if key in Parts.DB:
		var code:String=Parts.DB[key][5]
		if code=="":return "Включено" if _level(key)+delta>0 else "Нет"
		var amount:float=run.amount(key,delta)
		if key=="line_hub":return str(int(amount))+(" выход" if amount==1 else " выхода")
		return decimal(amount)+(code if code=="×" else " "+code)
	if key in ["hold","auto"]: return "Включено" if _level(key)+delta>0 else "Нет"
	var unit_code:String=C.UPGRADES[key][4]
	var val:float=run.value(key,delta)
	return decimal(val)+(unit_code if unit_code=="×" else " "+unit_code)

func _tech_info(r:Rect2)->void:
	var key:=picked
	var masked:=_masked(key)
	var first:=key==FIRST
	var rare:=key in Tech.RARE
	var crystal:=key in EXTRAS
	var part:=key in Parts.DB
	var bought:=_full(key)
	var level:=_level(key)
	var limit:=_limit(key)
	var x:=r.position.x+29.
	var y:=r.position.y
	var w:=r.size.x-58.
	var y2:=r.end.y
	var h:=r.size.y
	var top:="ПЕРВЫЙ ИНСТРУМЕНТ" if first else ("ОСОБЫЙ ПРОЕКТ" if _featured(key) else "УЛУЧШЕНИЕ")
	if masked:top="СКРЫТАЯ ВЕТКА"
	if crystal:top="ЗА КРИСТАЛЛЫ"
	var stamp:="Ур. %d / %d"%[level,limit]
	if limit==1:stamp="Есть" if level else ("Закрыто" if _gate(key) else "")
	slab(r,PANEL,20,LINE)
	rule(x,y+68.,w,LINE)
	if _featured(key):_arc_border(Vector2(x+10.,y+37.),18.,5.)
	txt(x+(30. if _featured(key) else 0.),y+42.,top,15,BRASS,heavy,w-114.)
	right(x+w-116.,y+43.,116.,stamp,17,LIGHT if level>0 else SUB,heavy)
	var art_h:=clampf(h-569.,143.,243.)
	var face:=Vector2(r.get_center().x,y+72.+art_h*.5)
	var radial:=Rect2(face-Vector2(190.,art_h*.74),Vector2(415.,art_h*1.6))
	draw_texture_rect(big_glow,radial,false,Color(1.,1.,1.,.93))
	var m:=art_h*.446
	for j in 35:
		var v:=Vector2.RIGHT.rotated(-PI*.95+float(j)*PI/38.)
		for s in [-1,1]:
			var n:=Vector2(v.x*s,v.y)
			draw_line(face+n*(m+17.),face+n*(m+17.+(9. if j%5==0 else 4.)),Color("#a7f3d93b"),1.2,true)
	if masked:
		draw_circle(face,58.,DARK,true,-1.,true)
		middle(x,face.y+18.,w,"?",49,BRASS,title)
	else:
		var area:=Rect2(face-Vector2(148.,art_h*.45),Vector2(296.,art_h*.90))
		_pict(key,area,true)
	var ty:=y+art_h+108.
	txt(x,ty,"Неизвестный модуль" if masked else _node_name(key),24,PAPER,title,w)
	var body_text:=""
	if masked:body_text="Откройте хотя бы одно из указанных улучшений до нужного уровня. Тогда на схеме появится чертёж."
	elif first:body_text="Снимайте широкую полосу у двери. Второй режим (%s) прорезает вертикальный шов."%prefs.label("secondary")
	elif rare:body_text=Tech.RARE[key][3]
	elif crystal:body_text=EXTRAS[key][2]
	elif part:body_text=Parts.DB[key][6]
	else:body_text=Tech.TIPS[key]
	var next_y:=lines(x,ty+36.,body_text,w,18,SILVER,24.)
	var stat:=y2-318.
	if rare or crystal:stat+=14.
	var clamp_y:=maxf(stat,next_y+7.)
	if first:
		var old:Vector3=game.player.miner.head(0,0,false)
		var fresh:Vector3=game.player.miner.head(1,0,false)
		_growth(x,clamp_y,w,"Ширина скола на бирюзовом льду",decimal(old.z*2.)+" м",decimal(fresh.z*2.)+" м")
		btn(x,clamp_y+86.,w,44.,"Сравнить с лопаткой","inspect",1,"",16)
	elif rare:
		_requirements(key,x,clamp_y,w)
		var idx:=_head_for(key)
		var section:=_count(idx)
		if group==idx:
			btn(x,y2-213.,w,46.,"К основному проекту","group_back",key,"",17)
		else:
			btn(x,y2-213.,w,46.,"Ветка «%s»     %d / %d    →"%[_label(key),section.x,section.y],"branch",idx,"focus" if bought else "",17)
	elif crystal:
		icon("crystal",Vector2(x+11.,clamp_y+19.),BRASS)
		txt(x+35.,clamp_y+25.,"Где искать кристаллы",17,BRASS,heavy)
		lines(x,clamp_y+61.,"Осматривайте вагоны, освобождайте их ото льда и включайте маяки вдоль пути.",w,17,SUB,23.)
	else:
		var title_text:String=C.UPGRADES[key][1] if not part else ("После установки" if limit==1 else "Действие модуля")
		if bought:title_text="Текущее значение" if limit>1 else "Модуль"
		var current:String=_show_upgrade_value(key)
		if key in Parts.TOGGLES and bought:current="Работает" if run.enabled(key) else "Выключен"
		if not masked:_growth(x,clamp_y-8.,w,title_text,current,_show_upgrade_value(key,1) if not bought else "")
		if not _deps(key).is_empty():_requirements(key,x,y2-242.,w)
		elif not _gate(key):
			if limit>1:
				var span:float=(w+6.)/limit
				for i in limit:
					panel(x+i*span,y2-199.,span-6.,7.,LIGHT if i<level else (AMBER if i==level else LINE),3)
			elif _full(key):txt(x,y2-186.,"Дополнительных ступеней нет",16,SUB)
		else:
			txt(x,y2-191.,"Откроется после первого инструмента",16,SUB,heavy,w)
	_checkout(key,x,y2-147.,w)

func _growth(x:float,y:float,w:float,heading:String,old:String,fresh:String)->void:
	txt(x,y+18.,heading,17,SUB,heavy,w)
	txt(x,y+59.,old,24,PAPER,heavy,w*.46)
	if not fresh.is_empty():
		icon("arrow",Vector2(x+w*.5,y+50.),BRASS)
		right(x+w*.54,y+59.,w*.46,fresh,24,BRASS,heavy)

func _requirements(key:String,x:float,y:float,w:float)->void:
	for child in _deps(key):
		var step:int=_deps(key)[child]
		var ok:=_level(child)>=step
		var r:=Rect2(x-3.,y,w+6.,37.)
		var h:=clickable(r,"tech_node",child)
		if h:slab(r,OVER,7)
		icon("ok" if ok else ("coin" if _can_pay(child) else "lock"),r.position+Vector2(16.,19.),LIGHT if ok else (AMBER if _can_pay(child) else DIM))
		var more:="  ·  ур. %d"%step if _limit(child)>1 else ""
		txt(x+34.,y+25.,_node_name(child)+more,17,LIGHT if ok else SILVER,heavy,w-62.)
		icon("next",r.position+Vector2(w-11.,18.),BRASS if h else DIM)
		y+=41.

func _checkout(key:String,x:float,y:float,w:float)->void:
	var ready:=_can_pay(key)
	var rare:=key in Tech.RARE
	var crystal:=key in EXTRAS
	var locked:=_gate(key)
	rule(x,y,w,LINE)
	if _full(key):
		icon("ok",Vector2(x+12.,y+38.),LIGHT)
		txt(x+35.,y+44.,"Установлено" if _limit(key)==1 else "Все ступени собраны",18,LIGHT,heavy)
		y+=66.
		if key=="swift":
			btn(x,y,w*.46,55.,"Пауза" if run.d.swift.active else "Запустить","swift_toggle",null,"",17)
			btn(x+w*.49,y,w*.51,55.,"Настроить","drone_menu",null,"focus",17)
		elif key=="relay":btn(x,y,w,55.,"Выбрать робота","tab","network","focus")
		elif key=="winch":btn(x,y,w,55.,prefs.label("winch")+"   Зацепиться за лёд","back",null,"focus")
		elif key=="geyser":btn(x,y,w,55.,"Открыть гараж","tab","vehicles","focus")
		elif key=="pilot":btn(x,y,w,55.,"Выбрать маршрут" if run.d.riding>=0 else "Открыть гараж","tab","map" if run.d.riding>=0 else "vehicles","focus")
		elif key=="dispatch":btn(x,y,w,55.,"Пункт управления","dispatch",null,"focus")
		elif key in Parts.TOGGLES:btn(x,y,w,55.,"Приостановить" if run.enabled(key) else "Включить модуль","switch_part",key,"" if run.enabled(key) else "focus")
		elif group==5:btn(x,y,w,55.,"Настроить звено","drone_menu",null,"focus")
		elif not _cash_candidates.is_empty():btn(x,y,w,55.,"К следующей покупке","affordable",null,"")
		else:btn(x,y,w,55.,"Все направления","directory")
		return
	if _masked(key):
		txt(x,y+47.,"Откройте чертёж, чтобы узнать цену",17,SUB,heavy,w)
		_to_prerequisite(key,x,y+65.,w)
		return
	var price:=_short_price(key)
	txt(x,y+46.,_show_price(key),24,BRASS if crystal else AMBER,title,w*.47)
	var detail:="Хватает" if ready else ""
	if not ready and not locked:detail="Ещё "+(str(price-run.d.crystals)+" крист." if crystal else C.money(ceilf(price-run.d.money)))
	right(x+w*.49,y+44.,w*.51,detail,18,LIGHT if ready else SILVER,heavy)
	var first:=key==FIRST
	var verb:="Собрать" if rare else ("Установить" if crystal else "Улучшить")
	if first:verb="Купить и взять"
	if not ready:verb="Копите кристаллы" if crystal else "Мало средств"
	var act:="equip" if first else ("buy_kit" if rare or crystal else ("invest" if key in Parts.DB else "level"))
	_wish_button(x+w-127.,y+66.,127.,55.,"tools" if first else "upgrades",1 if first else key)
	if locked:_to_prerequisite(key,x,y+66.,w-140.)
	else:btn(x,y+66.,w-140.,55.,verb,act,1 if first else key,"amber" if ready else "muted",18)

func _to_prerequisite(key:String,x:float,y:float,w:float)->void:
	var next:=_missing(key)
	if next==FIRST:btn(x,y,w,55.,"К скребку","tech_node",FIRST,"",17)
	else:btn(x,y,w,55.,"Сначала  ·  "+_label(next),"tech_node",next,"",17)

func _missing(key:String)->String:
	if _is_start():return FIRST
	for req in _deps(key):
		if _level(req)<_deps(key)[req]:
			if _gate(req):return _missing(req)
			return req
	return key


func _overview()->void:
	var s:=atlas.factor(board)

	for key in atlas.loc:
		nav_nodes[key]=atlas.pos(board,atlas.loc[key])
	for i in [1,2]:
		var a:=atlas.pos(board,Vector2(12.,i*220.-3.))
		draw_dashed_line(a,a+Vector2(1320.*s,0.),LINE,1.,8.)
	var preview:=picked
	for key in nav_nodes:
		var p:Vector2=nav_nodes[key]
		if not atlas.waiting and board.has_point(mouse) and mouse.distance_to(p)<24.*s:
			preview=key
			break
	route_guide.clear()
	_trace(preview)
	for on in [false,true]:
		for child in atlas.loc:
			var required:=_deps(child)
			if child in C.UPGRADES and group==INDEX_PAGE:required={FIRST:1}
			elif child=="field_lamp":required={FIRST:1}
			for parent in required:
				var chosen:bool=route_guide.has(child) and route_guide.has(parent)
				if chosen!=on:continue
				# Дальние связи видны по выбору, чтобы пересекающиеся пути
				# не перечёркивали остальные ветки.
				var a:Vector2=nav_nodes[parent]
				var b:Vector2=nav_nodes[child]
				if a.distance_to(b)>195.*s and not chosen:continue
				var ok:bool=_level(parent)>=required[parent]
				var col:=LIGHT if ok else (BRASS if on else RAIL)
				var path:=PackedVector2Array([a])
				if absf(b.y-a.y)>16.*s and absf(b.x-a.x)>24.*s:
					var mx:=lerpf(a.x,b.x,.50)
					# Обход подписей и соседних направлений при длинных связях.
					if absf(a.x-b.x)>340.*s:
						var rail_y:float=atlas.pos(board,Vector2(0.,floorf(atlas.loc[parent].y/220.)*220.+216.)).y
						var sx:=signf(b.x-a.x)*33.*s
						path.append_array(PackedVector2Array([a+Vector2(sx,0.),Vector2(a.x+sx,rail_y),Vector2(b.x-sx,rail_y),b-Vector2(sx,0.)]))
					else:
						path.append(Vector2(mx,a.y))
						path.append(Vector2(mx,b.y))
				path.append(b)
				if on:draw_polyline(path,Color(col,.16),maxf(8.,6.*s),true)
				draw_polyline(path,col,maxf(1.7,(3.4 if on else 1.65)*s),true)
	for k in atlas.labels:
		var p:Vector2=atlas.pos(board,atlas.labels[k])
		if not board.grow(180.).has_point(p):continue
		var text:=_sheet_caption(k)
		var heading_size:=roundi(clampf(17.*s,16.,24.))
		var w:=maxf(182.,length(text,heading_size,heavy)+87.)
		var area:=Rect2(p-Vector2(5.,17.),Vector2(w,33.)).intersection(board)
		var over:=clickable(area,"branch" if k>=5 else "group",k) if area.has_area() else false
		var colour:Color=BRASS if over else (PAPER if atlas.pages[preview]==k else SUB)
		var tip:=_count(k)
		txt(p.x,p.y+5.,text,heading_size,colour,heavy)
		txt(p.x+length(text,heading_size,heavy)+16.,p.y+4.,"%d / %d"%[tip.x,tip.y],16,LIGHT if tip.x>0 else DIM,heavy)
	for key in nav_nodes:
		var p:Vector2=nav_nodes[key]
		if not board.grow(160.).has_point(p):continue
		var dim:=minf(43.*s,86.)
		var box:=Rect2(p-Vector2.ONE*dim*.5,Vector2.ONE*dim)
		var area:=box.grow(4.).intersection(board)
		var h:=false
		if area.has_area():
			h=clickable(area,"overview_node",[atlas.pages[key],key])
		var col:=_way_tones(key)
		var chosen:=route_guide.has(key)
		var bg:Color=SELECTED if h or chosen else (PANEL if not _gate(key) else INK)
		slab(box,bg,roundi(minf(dim*.25,16.)),PAPER if h or chosen else col,2 if chosen or not _gate(key) else 1)
		if _masked(key):
			middle(p.x-dim*.48,p.y+dim*.165,dim*.96,"?",roundi(dim*.48),BRASS,title)
		else:_pict(key,box.grow(-dim*.121),not _gate(key) or _featured(key) or h)
		if _featured(key):_arc_border(p,dim+1.,minf(dim*.248,16.))
		if _level(key)>0 or _can_pay(key):
			var tag:=Vector2(box.end.x-3.,box.position.y+2.)
			draw_circle(tag,6.7,DARK,true,-1.,true)
			draw_circle(tag,4.7,col,true,-1.,true)
		if h and not atlas.waiting:
			hint_rect=area
			hover_note=(_node_name(key)+"    ·    "+_route_caption(key)) if not _masked(key) else "Скрытый путь"
		if s>=2.12:
			var text:=_station_name(key)
			var cy:=box.end.y+2.
			var w:=minf(length(text,18,heavy)+18.,s*74.)
			panel(p.x-w*.5,cy,w,24.,INK,5)
			middle(p.x-w*.5+4.,cy+18.,w-8.,text,17,SILVER,heavy)
			if s>=2.62:
				var amount:=_route_caption(key)
				var cw:=length(amount,16,heavy)+16.
				panel(p.x-cw*.5,cy+23.,cw,21.,INK,5)
				middle(p.x-cw*.5,cy+39.,cw,amount,16,LIGHT if _full(key) else BRASS,heavy)
	var mark:=atlas.pos(board,Vector2(1011.,470.))
	if board.grow(400.).has_point(mark):
		var w:=310.*s
		var h:=159.*s
		var f:=Rect2(mark,Vector2(w,h))
		slab(f,INK,12,LINE)
		var tx:=mark.x+19.
		txt(tx,mark.y+35.,"На схеме",17,PAPER,heavy)
		for j in 3:
			var txt_y:=mark.y+65.+28.*j
			if j==2:_arc_border(Vector2(tx+9.,txt_y-5.),16.,4.5)
			else:draw_circle(Vector2(tx+9.,txt_y-5.),6.,AMBER if j==0 else LIGHT,true,-1.,true)
			txt(tx+36.,txt_y,["Хватает на покупку","Уже установлено","Особый проект"][j],16,SUB,heavy,w-65.)

func _overview_footer()->void:
	var y:=size.y-30.
	panel(0.,size.y-66.,size.x,66.,DARK,0)
	txt(44.,y+4.,"Потяните схему мышью",17,SUB,heavy)
	icon("mouse",Vector2(313.,y-2.),BRASS)
	txt(338.,y+4.,"Колесо   ·   Масштаб",17,SUB,heavy)
	txt(601.,y+4.,"Home   ·   Вся схема",17,SUB,heavy)
	if recommendation.is_empty():
		right(size.x-507.,y+4.,466.,"Выберите узел, чтобы открыть его ветку",17,BRASS,heavy)
	else:
		btn(size.x-403.,y-25.,356.,44.,"Что улучшить по моим рейсам","review_trips",null,"selected",17)


func _drone_office(x:float,y:float) -> void:
	var leader:Dictionary=run.d.swift
	var team=game.logistics.swarm
	var units:Array=team.units()
	var stats:={"ready":"На позиции","return":"Летит обратно","to_station":"Доставляет","blocked":"Ждёт приёмник"}
	panel(x,y,737.,552.,INK,12)
	txt(x+25.,y+44.,"Лётное звено",23,PAPER,title)
	right(x+397.,y+42.,315.,"%d из %d готовы к вылету" % [team.available(),units.size()],17,LIGHT if leader.active else SUB,heavy)
	for k in range(3):
		var top:=y+68.+k*129.
		panel(x+22.,top,693.,116.,PANEL if k<units.size() else DARK,9)
		_pict("swift",Rect2(x+34.,top+10.,117.,96.),k<units.size())
		txt(x+162.,top+39.,"Стриж   0%d"%(k+1),18,PAPER if k<units.size() else SUB,heavy)
		if k<units.size():
			var a:Dictionary=units[k]
			var kg:=S.weight(a.stock)
			txt(x+162.,top+73.,stats.get(a.phase,"На стоянке") if leader.active or kg>0. else "На паузе",17,BRASS)
			txt(x+377.,top+39.,C.mass(kg)+"    /    "+C.mass(team.capacity()),16,PAPER,heavy,306.)
			bar(x+377.,top+51.,308.,kg/team.capacity(),BRASS)
			var trips:int=a.trips
			var total:float=a.total
			if k==0:
				for helper in leader.get("wing",[]):
					trips-=helper.trips
					total-=helper.total
			var dest:String="Рейсов %d   ·   %s"%[trips,C.mass(total)]
			if kg>0. and a.delivery!=-1:dest="К машине" if a.delivery<0 else "На станцию № %d"%a.delivery
			txt(x+377.,top+90.,dest,16,SILVER)
		else:
			txt(x+162.,top+75.,"Нужен уровень %d"%k,16,DIM)
			btn(x+476.,top+35.,209.,46.,"Открыть чертёж","tech_node","swift_extra","",16)
	btn(x+22.,y+474.,334.,53.,"Приостановить" if leader.active else "Возобновить","swift_toggle",null,"" if leader.active else "focus")
	btn(x+370.,y+474.,345.,53.,"Улучшить звено","branch",5,"focus")
	x+=755.
	panel(x,y,535.,552.,PANEL,12)
	x+=24.
	txt(x,y+43.,"Задание на вылет",22,PAPER,title)
	txt(x,y+85.,"Радиус %d м   ·   Скорость %.1f м/с"%[team.range_m(),(12.5+run.d.levels.robot*3.25)*run.amount("swift_speed")],17,BRASS,heavy)
	rule(x,y+110.,487.,LINE)
	txt(x,y+145.,"При заполнении рюкзака",17,PAPER,heavy)
	for k in range(3):
		var val:float=[.5,.7,1.][k]
		var open:bool=run.enabled("swift_early")
		var current:float=leader.get("threshold",.7) if open else 1.
		btn(x+166.*k,y+160.,154.,47.,"%d %%"%roundi(val*100.),"threshold" if open else "tech_node",val if open else "swift_early","selected" if is_equal_approx(current,val) else ("" if open else "muted"))
	for k in range(2):
		var key:String=["swift_grab","swift_dock"][k]
		var opt:String=["vehicle","mobile"][k]
		var enabled:bool=run.enabled(key)
		var on:bool=enabled and leader.get(opt,true)
		var top:=y+242.+k*69.
		txt(x,top+29.,["Забирать из кузова","Доставка в машины"][k],17,SILVER,heavy)
		btn(x+304.,top,182.,44.,("Включено" if on else "Выключено") if enabled else "К чертежу","swift_setting" if enabled else "tech_node",opt if enabled else key,"selected" if on else "",16)
	rule(x,y+391.,487.,LINE)
	txt(x,y+429.,"Пункт назначения",16,SUB)
	right(x+182.,y+430.,304.,"Автовыбор" if leader.chosen==-1 else "Станция № %d"%leader.chosen,18,PAPER,heavy)
	btn(x,y+474.,487.,53.,"Выбрать приёмник","tab","network","focus")

func _dispatch_office(x:float,y:float) -> void:
	panel(x,y,533.,552.,PANEL,12)
	txt(x+23.,y+44.,"Диспетчерская",22,PAPER,title)
	var kg:=0.
	var blocked:=0
	var net=game.logistics.net
	net.index()
	for s in run.d.stations:
		kg+=S.weight(s.stock)
		if s.active and (s.phase in ["blocked","await_capacity"] or (s.kind<2 and not net.can_receive(s)) or (s.kind==2 and S.weight(s.stock)>.000001 and not net.can_receive(net.addresses.get(s.to,{})))):blocked+=1
	right(x+253.,y+43.,253.,C.mass(kg)+"    ·    Ждут %d"%blocked,16,AMBER if blocked else BRASS,heavy)
	for k in range(6):
		var n:=0
		var m:=0
		for s in run.d.stations:
			if s.kind!=k:continue
			n+=1
			if s.active:m+=1
		var yy:=y+79.+k*62.
		txt(x+23.,yy+27.,SHORTS.factory[k],17,PAPER,heavy)
		right(x+204.,yy+27.,77.,"%d / %d"%[m,n],16,BRASS)
		btn(x+303.,yy,100.,43.,"Пуск","batch",[k,true],"" if m<n else "muted",16)
		btn(x+411.,yy,100.,43.,"Стоп","batch",[k,false],"" if m>0 else "muted",16)
	if run.enabled("line_vault"):
		txt(x+23.,y+458.,"Цистерна    %s / 20 000 л"%decimal(run.d.network_litres,0),15,SILVER,heavy,282.)
		right(x+308.,y+458.,202.,"Доплата   "+C.money(run.d.network_contracts*2500.),15,AMBER,heavy)
	btn(x+23.,y+477.,487.,51.,"Управлять по отдельности","tab","network","focus")
	x+=551.
	panel(x,y,739.,552.,INK,12)
	txt(x+25.,y+44.,"Прокладка конвейера",22,PAPER,title)
	if not run.enabled("line_remote"):
		lines(x+25.,y+124.,"Соберите модуль дистанционной прокладки. Вы сможете соединять контейнеры с приёмниками из любой точки маршрута.",535.,19,SILVER,28.)
		btn(x+25.,y+245.,310.,48.,"Открыть чертёж","tech_node","line_remote","focus")
		return
	var entries:=[]
	for s in run.d.stations:
		if (s.kind==1 or (link_from>=0 and s.kind==0)) and s.id!=link_from: entries.append(s)
	txt(x+25.,y+87.,"Выберите источник" if link_from<0 else "Из № %d    →    Выберите приёмник"%link_from,17,BRASS,heavy)
	right(x+536.,y+87.,178.,C.money(C.BUILD[2][1]),18,AMBER,heavy)
	if entries.is_empty():txt(x+25.,y+148.,"Сначала постройте контейнер и приёмник",17,SUB)
	network_page=clampi(network_page,0,maxi(0,entries.size()-6))
	for i in range(network_page,mini(network_page+6,entries.size())):
		var s:Dictionary=entries[i]
		var yy:=y+110.+(i-network_page)*57.
		var desc:String="№ %d    %s    ·    вагон %03d    ·    %s"%[s.id,SHORTS.factory[s.kind],C.index_at(s.pos.z)+1,C.mass(S.weight(s.stock))]
		var issue:String=""
		if link_from>=0:
			issue=net.jump_valid(link_from,s.id,false)
			if issue=="" and run.d.money<C.BUILD[2][1]:issue="Нужно ещё "+C.money(ceilf(C.BUILD[2][1]-run.d.money))
			var origin:Dictionary=net.addresses.get(link_from,{})
			if origin.is_empty():issue="Смените источник"
			desc="№ %d    %s    ·    вагон %03d    ·    "%[s.id,SHORTS.factory[s.kind],C.index_at(s.pos.z)+1]
			if issue=="":desc+="%.1f м    →    Проложить"%origin.pos.distance_to(s.pos)
			else:desc+=issue
		else:
			var used:int=net.branches.get(s.id,[]).size()
			desc+="    ·    Выходы %d из %d"%[used,int(run.amount("line_hub"))]
			if used>=run.amount("line_hub"):issue="Все выходы заняты"
		btn(x+25.,yy,689.,48.,desc,"remote_link",s.id,"" if issue=="" else "muted",16)
	btn(x+25.,y+477.,274.,51.,"Сменить источник" if link_from>=0 else "К развитию сети","remote_link",-1,"")
	btn(x+390.,y+477.,153.,51.,"Назад","line_page",network_page-6,"" if network_page>0 else "muted",16)
	btn(x+556.,y+477.,158.,51.,"Вперёд","line_page",network_page+6,"" if entries.size()>network_page+6 else "muted",16)

func _try_advice()->void:
	if recommendation.is_empty():return
	report_open=not report_open
	atlas.release()
	purchases=false
	directory=false
	buttons.clear()
	route_index=0
	if not report_open:return
	picks.clear()
	var known:={}
	for goal_key in recommendation.steps:
		if _full(goal_key) or _masked(goal_key):continue
		var via:String=goal_key
		var trace:={}
		while _gate(via) and not trace.has(via):
			trace[via]=true
			if _is_start():via=FIRST;break
			var inputs:=_deps(via)
			for k in inputs:
				if _level(k)<inputs[k]:
					via=k
					break
		if _full(via) or known.has(via) or _gate(via) or _masked(via):continue
		picks.append([via,goal_key])
		known[via]=true
		if picks.size()==3:break

func _show_advice()->void:
	buttons.clear()
	hover_note=""
	clickable(Rect2(Vector2.ZERO,size),"review_trips")
	panel(0.,0.,size.x,size.y,Color("#040f0ecc"),0)
	var w:=824.
	var h:=351.+104.*picks.size()
	var x:=floorf(center.x-w*.5)
	var y:=floorf(center.y-h*.5)
	var bounds:=Rect2(x,y,w,h)
	slab(bounds,INK,18,RAIL)
	clickable(bounds,"noop")
	small_icon(Rect2(x+w-75.,y+23.,48.,48.),"close","review_trips")
	icon("clock",Vector2(x+46.,y+43.),BRASS)
	txt(x+72.,y+49.,"ПОСЛЕДНИЕ 5 МИНУТ В ПУТИ",15,BRASS,heavy)
	txt(x+34.,y+102.,recommendation.heading,29,PAPER,title,w-62.)
	txt(x+35.,y+140.,recommendation.fact,19,SILVER,heavy,w-62.)
	var yy:=y+172.
	for n in picks.size():
		var id:String=picks[n][0]
		var goal_id:String=picks[n][1]
		var rect:=Rect2(x+29.,yy,w-58.,94.)
		var hot:=clickable(rect,"tech_node",id)
		slab(rect,OVER if hot else PANEL,10,BRASS if hot or route_index==n else LINE)
		_pict(id,Rect2(rect.position+Vector2(12.,12.),Vector2(74.,70.)))
		if _featured(id):_arc_border(rect.position+Vector2(49.,47.),71.,14.)
		var px:=rect.position.x+105.
		txt(px,yy+37.,_node_name(id),20,PAPER,heavy,428.)
		var why:=_mini_benefit(id)
		if id==FIRST:why="Откроет улучшения рюкзака и снегоступов" if recommendation.key=="full" else "Откроет ветку «"+_label(goal_id)+"»"
		elif id=="pilot" and goal_id=="pilot_brake":why="Откроет тормоза для точных остановок"
		elif id!=goal_id:why="Откроет путь к узлу «"+_label(goal_id)+"»"
		elif id=="swift":why="Дрон забирает лёд из рюкзака в полёте"
		elif id=="pilot":why="Сам ведёт машину к выбранному вагону"
		elif id=="geyser":why="Плавильня едет вместе с вами"
		elif id=="pilot_brake":why="Короче тормозной путь   ·   "+why
		elif id=="pilot_scan":why="Покажет следующий скол прямо в кабине"
		elif id=="pilot_blade":why="Автопилот останавливается для расчистки"
		elif id=="auto":why="Вода продаётся без вашего визита"
		txt(px,yy+69.,why,16,SILVER,heavy,438.)
		right(rect.end.x-212.,yy+37.,160.,_show_price(id),19,AMBER,heavy)
		right(rect.end.x-212.,yy+69.,160.,"Хватает" if _can_pay(id) else "Ещё "+C.money(ceilf(_short_price(id)-run.d.money)),15,LIGHT if _can_pay(id) else SUB)
		icon("next",rect.end-Vector2(25.,47.),BRASS)
		yy+=104.
	rule(x+35.,yy+10.,w-70.)
	txt(x+35.,yy+46.,"Без покупки",18,BRASS,heavy)
	lines(x+35.,yy+79.,recommendation.free,w-70.,17,PAPER,24.)
	var tip:="Выберите строку, чтобы увидеть ветку. Деньги останутся на счёте." if not picks.is_empty() else "Для этой задачи все подходящие узлы уже открыты."
	txt(x+35.,yy+143.,tip,16,SUB,heavy,w-70.)

func _shop_list()->void:
	# Фильтр раскрывается только по запросу. Сначала незавершённые
	# условия выбранного пути, затем видимая ветка и остальные направления.
	buttons.clear()
	hover_note=""
	clickable(Rect2(Vector2.ZERO,size),"affordable")
	panel(0.,0.,size.x,size.y,Color("#061311b5"),0)
	var sorted:=[]
	for tier_order in [0,1,2]:
		for id in _cash_candidates:
			var order:=0 if route_guide.has(id) else (1 if nav_nodes.has(id) else 2)
			if tier_order==order:sorted.append(id)
	var count:=mini(6,sorted.size())
	var x:=board.get_center().x-385.
	var y:=105.
	var w:=774.
	var h:=173.+86.*count
	var bounds:=Rect2(x,y,w,h)
	slab(bounds,PANEL,17,RAIL)
	clickable(bounds,"noop")
	small_icon(Rect2(x+w-66.,y+13.,45.,45.),"close","affordable")
	txt(x+27.,y+48.,"Доступные покупки",24,PAPER,title)
	for n in count:
		var id:String=sorted[n+list_offset]
		var r:=Rect2(x+19.,y+77.+n*86.,w-38.,80.)
		var h0:=clickable(r,"tech_node",id)
		slab(r,OVER if h0 else INK,10,AMBER if picked==id else Color.TRANSPARENT)
		_pict(id,Rect2(r.position+Vector2(12.,9.),Vector2(67.,62.)))
		if _featured(id):_arc_border(r.position+Vector2(46.,40.),66.,13.)
		var px:=r.position.x+97.
		txt(px,r.position.y+33.,_node_name(id),19,PAPER,heavy,429.)
		var who:=_sheet_caption(_category(id))
		var plus:=_mini_benefit(id)
		if not plus.is_empty():who+="    ·    "+plus
		txt(px,r.position.y+61.,who,16,SUB,heavy,438.)
		right(r.end.x-190.,r.position.y+47.,138.,_show_price(id),19,AMBER,heavy)
		icon("next",r.end-Vector2(27.,40.),SUB)
	var stop:=maxi(0,sorted.size()-6)
	var bottom:=y+h-63.
	txt(x+28.,bottom+29.,"%d–%d из %d"%[list_offset+1,list_offset+count,sorted.size()],17,SUB,heavy)
	if stop>0:
		btn(x+w-327.,bottom,142.,44.,"Назад","more_cash",maxi(list_offset-6,0),"" if list_offset>0 else "muted",16)
		btn(x+w-166.,bottom,142.,44.,"Вперёд","more_cash",mini(list_offset+6,stop),"" if list_offset<stop else "muted",16)
	else:right(x+w-423.,bottom+29.,391.,"Нажмите, чтобы открыть чертёж",16,SUB,heavy)
