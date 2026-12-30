extends RefCounted
## Местные оси мастерской. Её сруб, точило, порог, зоны взаимодействия
## и маршрут Тимура всегда переезжают и поворачиваются как единое целое.
const PIVOT:=Vector3(17.22,0.,-10.61)
const YARD:=Vector3(27.7,0.,-9.3)
const TURN:=Basis(Vector3(.4226182617,.0,-.906307787),Vector3.UP,Vector3(.906307787,.0,.4226182617))
const SHOP:=Transform3D(TURN,YARD-TURN*PIVOT)
const GATE:=Vector3(14.012,1.203,-11.006)
const BENCH:=Vector3(17.37,1.17,-12.97)
const BACK:=Vector3(20.116,1.295,-1.408)
const FRONT:=Vector3(12.402,1.241,.85)
const LANE:=Vector3(19.77,0.,-7.128)
const SQUARE:=Vector3(24.227,.0,-2.548)
const HUT:=Vector3(36.815,0.,9.093)
const BUTTON:=HUT+Basis(Vector3(.976331,.0,.216278),Vector3.UP,Vector3(-.216278,.0,.976331))*Vector3(-4.966,1.242,1.005)
const SHADE:=Vector3(16.202,1.135,-22.24)
const YARD_BOX:=Vector3(32.4,1.162,2.1)
const TOWER:=Vector3(29.829,1.408,-30.12)
const NODE_WH:=SHOP*GATE
const NODE_RELAY:=SHOP*BENCH
const OVEN:=SHOP*Vector3(18.941,5.996,-9.197)

static func local(p:Vector3) -> Vector3:
	return TURN.transposed()*(p-YARD)+PIVOT

static func at(x:float,y:float,z:float) -> Vector3:
	return SHOP*Vector3(x,y,z)

