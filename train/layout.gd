extends RefCounted

enum {MAIL, PASSENGER, FREIGHT, LUGGAGE, DINER, TANK, WORKSHOP, ENGINE}
const DOOR := Vector3(1.53, 2.12, 5.8)
const HANDLE := Vector3(1.621, 1.88, 5.8)
const GAP := 1.52
const LEAF := 1.586
const PANEL := 7.18
const BOARD := Vector3(1.389, 2.29, 6.85)
const BREAKER := BOARD + Vector3(-0.253, -0.056, 0.0)
const IGNITION := Vector3(0.04, 1.97, -7.86)
const PROJECTOR:=Vector3(0.,3.557,-9.62)
const HEADLIGHTS:=[PROJECTOR,Vector3(-1.132,1.758,-9.551),Vector3(1.132,1.758,-9.551)]
const WHEEL_RADIUS:=.383
const BOGIE_AXIS:=6.408
const WINDOW_BOTTOM := 2.051
const WINDOW_TOP := 3.109
const GLASS_X := 1.466
const WINDOW_SEAL := .0445
const EMBLEM := Vector3(1.56,2.552,8.665)
const EMBLEM_RADIUS := .514*.705
const EMBLEM_FRONT := .0865

## Пары (центр Z, ширина проёма) отсортированы от головы до входа.
static func windows(kind:int)->Array:
	match kind:
		MAIL: return [[-5.805,1.03],[-4.334,1.03],[-2.862,1.03],[1.97,1.03],[3.442,1.03]]
		PASSENGER, DINER:
			return [[-5.89,1.22],[-4.32,1.22],[-2.75,1.22],[-1.18,1.22],[0.39,1.22],[1.96,1.22],[3.53,1.22]]
		FREIGHT: return [[-5.86,.84],[3.595,.86]]
		LUGGAGE: return [[-5.67,1.32],[-3.72,1.32],[2.034,1.05],[3.491,1.05]]
		WORKSHOP: return [[-5.45,1.26],[-3.369,1.27],[.565,1.108],[2.049,1.108],[3.51,1.108]]
		ENGINE: return [[-7.889,1.857],[-6.094,1.01],[3.404,1.341]]
	return []

## Локальный объём ближайшего к двери окна на +X от стекла до наружной
## обвязки. По Y и Z — полный проём. У цистерны берём неподвижную эмблему.
static func window_bounds(kind:int)->AABB:
	if kind==TANK:
		var r:=EMBLEM_RADIUS
		return AABB(EMBLEM-Vector3(.0365,r,r),Vector3(.0365+EMBLEM_FRONT,2.*r,2.*r))
	var pane:Array=windows(kind).back()
	var width:float=pane[1]
	var outside:=1.583 if kind in [MAIL,FREIGHT,WORKSHOP] else 1.564
	return AABB(Vector3(GLASS_X,WINDOW_BOTTOM,pane[0]-width*.5),
			Vector3(outside-GLASS_X,WINDOW_TOP-WINDOW_BOTTOM,width))

## Центр на лицевой поверхности для прицела и подсказок.
static func window_target(kind:int)->Vector3:
	var bounds:=window_bounds(kind)
	var p:=bounds.get_center()
	p.x=bounds.end.x
	return p
# Ноль агрегата совмещён с осью двигателя, циферблата или вала.
# Массив вентиляторов в машинном отделении использует собственные оси в UV2.
const MACHINES := [
	Vector3(1.194,2.833,4.478), Vector3(0,3.187,4.322),
	Vector3(.802,2.735,4.466), Vector3(-.842,2.345,3.137),
	Vector3(-.801,2.015,-2.548), Vector3(.141,2.58,4.291),
	Vector3(-.93,1.898,-2.856), Vector3.ZERO
]
const MACHINE_NAMES := ["Вентилятор сортировки", "Потолочный вентилятор", "Тельфер",
	"Весы для багажа", "Электрокофемолка", "Манометр", "Токарный станок", "Охлаждение двигателя"]
const MACHINE_SPEEDS := [6.4, 2.85, 1.97, -1.72, 4.25, -2.63, 3.96, 4.86]

static func machine_axes(kind: int) -> Basis:
	match kind:
		MAIL, FREIGHT: return Basis(Vector3.UP,-PI*.5)
		PASSENGER: return Basis(Vector3.RIGHT,PI*.5)
		LUGGAGE, DINER: return Basis(Vector3.UP,PI*.5)
	return Basis.IDENTITY
const SIGNS := ["ПОЧТА", "ПАССАЖИРСКИЙ", "ГРУЗОВОЙ", "БАГАЖ",
	"РЕСТОРАН", "ЦИСТЕРНА", "МАСТЕРСКАЯ", "ПОЛЯРНАЯ СТРЕЛА"]
const PICKS := [
	Vector3(-0.88, 1.91, 3.22),
	Vector3(0.83, 1.545, -1.32),
	Vector3(-0.75, 1.745, -3.49),
	Vector3(0.931, 1.525, 2.448),
	Vector3(-0.77, 1.84, 0.54),
	Vector3(-0.79, 1.88, 5.94),
	Vector3(0.88, 1.96, -2.91),
	Vector3(-0.84, 1.94, -4.70),
]
const COLORS := [
	[0xdf422c, 0x9b2b26, 0xffe6ac],
	[0x20778a, 0x164155, 0xf2e5be],
	[0x99533d, 0x583438, 0xe9a33f],
	[0xd78b31, 0x544445, 0xffe7b5],
	[0x952f42, 0x541e32, 0xf9cd73],
	[0xe9dfbd, 0x236769, 0x237877],
	[0x3e6683, 0x1e3854, 0xfdb450],
	[0x14586a, 0x132e43, 0xffbb60]
]
const ALTERNATES := [
	[0xb83229, 0x7d1f24, 0xffeabe],
	[0x337365, 0x153b39, 0xeee7c1],
	[0x587475, 0x364950, 0xe4c078],
	[0x935043, 0x492f34, 0xffdb9c],
	[0x344c6d, 0x172b46, 0xf9ce83],
	[0x87aca9, 0x245364, 0x184353],
	[0x995935, 0x623938, 0xf5c766],
	[0xb12e24, 0x58212a, 0xffd978]
]

static func direction(kind: int) -> float:
	return 1.0 if kind == ENGINE or kind == TANK else -1.0

static func latch(kind: int) -> Vector3:
	var z := direction(kind)
	return Vector3(z * 0.26, 1.95, (PANEL - 0.13) * z)

static func bonus(kind: int) -> Vector3:
	return Vector3(-0.22, 1.73, 8.51 * direction(kind))
