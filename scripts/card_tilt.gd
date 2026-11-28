extends RefCounted

# Project a plane rotating about both horizontal and vertical axes.
static func pose(center: Vector2, pointer_x: float, hovered: bool, resting_angle := 0.0, time := 0.0, seed := 0.0, pointer_y := 0.0) -> Transform2D:
	var phase := time*0.85+seed*1.73
	var yaw := sin(phase)*0.19
	var pitch := cos(phase*0.87)*0.17
	if hovered:
		yaw += clampf(pointer_x,-0.5,0.5)*0.38
		pitch -= clampf(pointer_y,-0.5,0.5)*0.3
	var plane := Transform2D(Vector2(cos(yaw),sin(pitch)*sin(yaw)),Vector2(0,cos(pitch)),Vector2.ZERO)
	var roll := sin(phase*0.63)*0.012
	var orbit := Vector2(sin(phase)*0.8,cos(phase*0.87)*1.1)
	return Transform2D(resting_angle+roll,center+orbit)*plane
