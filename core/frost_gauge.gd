extends RefCounted
## Линейка занятых участков из того же поля, что даёт поверхность.
## Учитываются две стороны и свод. Процент и масса берутся из интеграла,
## ширина полосы показывает протяжённость льда, а не вес.
const C=preload("res://core/catalog.gd")
const STEPS:=10
const ROOF:=4.06
const CYCLE:=[.0,.0,.0,1.05,.82,.67]
const FEED:=[.0,.0,.0,.36,1.45,3.98]
var _source:=0
var _kg:=-1.
var _mask:=[0,0,0]
var _touched:=-1
var _skipped:=-1
var _since:=-100.
var _passed:=0
var _amount:=.0
var _direction:=0

static func seconds(run,k:int)->float:
	return CYCLE[k]/run.value("speed")

static func low(run,k:int)->float:
	# Фиксированная передача. Не рулит, не включает инструмент и не
	# выбирает цель. На особо толстом льду приходится отпускать газ.
	return FEED[k]*(1.18 if run.enabled("cutter") else 1.)/seconds(run,k)

static func spans(f)->Array:
	var bits:PackedInt64Array=f.solid_words()
	var w:int=f.dimensions.x>>1
	var left_mask:=(1<<mini(w,48))-1
	var right_mask:=(1<<maxi(0,w-48))-1
	var h:int=f.dimensions.y
	var line:=clampi(ceili((ROOF-f.origin.y)/f.mesh_step),1,h-1)
	var top:=0
	var left:=0
	var right:=0
	for z in range(1,f.dimensions.z-1):
		# В сторону локомотива (−Z) номер участка увеличивается.
		var block:=1<<clampi(floori((10.-f.origin.z-z*f.mesh_step)*STEPS*.05),0,STEPS-1)
		if left&right&top&block:continue
		var base:=z*h*2
		var end:=base+(line<<1)
		if not (block&left&right):
			var a:=0
			var b:=0
			for r in range(base+2,end,2):
				a|=bits[r]
				b|=bits[r+1]
			if (a&left_mask) | (b&right_mask):left|=block
			if (a&~left_mask) | (b&~right_mask):right|=block
		if not top&block:
			for r in range(end,base+2*h,2):
				if bits[r] | bits[r+1]:
					top|=block
					break
	return [top,right,left]

func changed(i:int,amount:float)->void:
	if i<0:return
	if i!=_touched:_amount=.0
	_touched=i
	_amount+=amount

func cross(run,from:int,to:int)->void:
	if from==to:return
	var dir:=signi(to-from)
	if _direction!=dir or run.d.elapsed-_since>8.:
		_passed=0
		_skipped=-1
	_direction=dir
	if _touched==from and _amount>.0001 and run.clear_fraction(from)<1.:
		if _passed==0:_skipped=from
		_passed+=1
		run.Notes.add(run.d,"skip",float(from))
		_since=run.d.elapsed
	_touched=-1
	_amount=.0

func read(host,v:Dictionary)->Dictionary:
	var run=host.run
	var i:=C.index_at(v.pos.z)
	var k:int=v.kind
	var ice=host.route.fields.get(i)
	var clear:bool=run.clear_fraction(i)>=1.
	var ready:bool=clear or (ice!=null and ice._field!=null)
	var kg:float=.0 if clear or not ready else ice.remaining_kg()
	var segments:=[0,0,0]
	if not clear and ready:
		if ice.get_instance_id()!=_source or kg!=_kg:
			_source=ice.get_instance_id()
			_kg=kg
			_mask=spans(ice._field)
		segments=_mask.duplicate()
		if v.pos.x<0.:segments=[_mask[0],_mask[2],_mask[1]]
	var speed:float=host.speed
	var dir:=1 if cos(v.rot)>=0. else -1
	var relative:float=clampf((10.-v.pos.z-C.STEP*i)*.05,0.,1.)
	var edge:float=(1.-relative if dir*speed>=0. else relative)*20.
	var brake:float=speed*speed/(2.*maxf(1.,run.amount("pilot_brake")))
	var pace:=low(run,k)
	var status:="ready"
	var full:bool=run.intake_space(v)<.001
	if run.d.cleared==C.COUNT:status="finished"
	elif clear:status="clear"
	elif not ready:status="loading"
	elif full:status="full"
	elif absf(speed)>pace+.5:status="pass"
	elif absf(speed)>.5 and (edge<brake+absf(speed)*host.cooldown+.45 or (edge<6. and kg>ice.total_kg()*.25)):status="stop"
	elif segments[1]==0 and segments[2]==0 and segments[0]!=0:status="roof"
	elif not (segments[0]|segments[1]|segments[2]):status="loose"
	elif host.engaged:status="feed"
	var omitted:bool=_passed>0 and run.d.elapsed-_since<5. and run.clear_fraction(_skipped)<1.
	return {"index":i,"zones":segments,"pos":relative,"state":status,"kg":kg,"speed":speed,"brake":brake,
		"pass":_passed if omitted else 0,"missed":_skipped if omitted else -1,"pace":pace,
		"geared":not host.pilot.active() and Input.is_action_pressed("jump"),"load":_amount if _touched==i else .0}
