## Fixed off-path corners on the loaded architectural platforms.
## Coordinates in Stop space (+Y up) measured against the actual packed yard.
extends RefCounted
const FLOOR:={
	1:[[&"MittensByRail",&"drying_mittens",Vector3(20.44,.482,-7.95),PI]],
	3:[[&"WorkshopBrush",&"brush_rack",Vector3(19.32,.096,-7.50),PI]],
	5:[[&"TeaUnderEaves",&"tea_break",Vector3(25.30,.064,-10.0),PI*.5]],
	6:[[&"MittensUnderShelf",&"drying_mittens",Vector3(24.49,.031,-7.19),PI*.5]]
}
## Only existing members of the background shift; nobody from H.CONTACTS.
## The actual gesture is played only during the free stationary watch/idle phase.
const PEOPLE:={
	0:{"stoker":&"tuck_collar"},
	3:{"trolley":&"look_down"},
	5:{"observer":&"look_down"},
	6:{"electric":&"straighten_cuff"},
	7:{"helper":&"tuck_collar", "dock1":&"look_down"}
}
