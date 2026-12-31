extends RefCounted

## Правый борт +X, ход вперёд −Z. Начало системы — центр пятна стоянки на снегу.
enum {SLED, SKI, TOW, LYNX, BOREAL, VORTEX}
const EYE := [
	Vector3(0, 1.572, 0.958), Vector3(0, 1.436, 0.288), Vector3(0, 1.436, -0.886),
	Vector3(0.081, 1.942, -0.711), Vector3(0.111, 2.116, -1.094), Vector3(0.098, 2.197, -1.108)
]
const BODY_SIZE := [
	Vector3(1.235, 1.323, 2.496), Vector3(1.272, 1.371, 2.864), Vector3(1.418, 1.405, 5.273),
	Vector3(2.40, 2.674, 4.344), Vector3(2.40, 2.942, 5.114), Vector3(2.40, 2.944, 5.182)
]
const COLORS := [
	[0x268681, 0x184b57, 0xffdc90], [0xfa5936, 0xbc2a25, 0xffedbd],
	[0x1d8a95, 0x1d465f, 0xffce68], [0xeb802d, 0x9d4335, 0xffdf8f],
	[0xf4b433, 0x183f57, 0xfff0cc], [0x1d8a97, 0x0d435e, 0xffb637]
]
const NAMES := ["САНИ", "СТРИЖ", "СТРИЖ • Т", "РЫСЬ", "БОРЕЙ", "ВИХРЬ"]
const ORIGIN_BIN := [
	Vector3(0, 0.311, -0.182), Vector3(0, 0.762, 0.998), Vector3(0, 0.362, 1.512),
	Vector3(0.07, 0.996, 1.118), Vector3(-0.385, 1.104, 1.227), Vector3(0.048, 1.156, 1.217)
]
const BIN := [
	Vector3(0.953, 0.596, 1.373), Vector3(0.531, 0.281, 0.496), Vector3(1.126, 0.731, 1.633),
	Vector3(1.697, 0.651, 1.512), Vector3(1.096, 0.953, 1.729), Vector3(1.614, 0.979, 1.947)
]
# От оси X до гусеницы, центр Z, прямой участок, радиус, ширина, число траков.
const TRACKS := [
	[], [0.0, 0.492, 1.089, 0.173, 0.446, 34], [0.0, -0.682, 1.089, 0.173, 0.446, 34],
	[0.843, 0.0, 2.943, 0.327, 0.594, 54], [0.844, 0.024, 3.493, 0.396, 0.628, 63], []
]
const MOUNT := [
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO,
	Vector3(-0.932, 1.21, -0.426), Vector3(-0.98, 1.38, 0.189), Vector3(-0.927, 1.443, 0.216)
]
const STOWED := [
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO,
	Vector3(-1.041, 1.252, -1.23), Vector3(-0.747, 2.514, 1.226), Vector3(0, 2.668, 0.95)
]
const OFFSET_TOW := -1.174

## Габариты по осям мира при развороте. По ним двое механиков могут
## безопасно разъехаться, даже если на стоянке машина развёрнута наискось.
static func footprint(v:Dictionary) -> Vector3:
	var size:Vector3 = BODY_SIZE[v.kind]
	var s := absf(sin(v.rot))
	var c := absf(cos(v.rot))
	return Vector3(size.x*c+size.z*s,size.y,size.z*c+size.x*s)

static func grip(id: int, side: float) -> Vector3:
	var delta: Vector3
	if id == SLED:
		delta = Vector3(0.294 * side, -0.361, -0.506)
	elif id < LYNX:
		delta = Vector3(0.307 * side, -0.318, -0.546)
	else:
		delta = Vector3(0.288 * side, -0.322, -0.514)
	return EYE[id] + delta

static func meter(id: int) -> Vector3:
	return EYE[id] + Vector3(0, -0.329 if id < LYNX else -0.294, -0.795)
