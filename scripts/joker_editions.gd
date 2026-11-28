extends RefCounted
# Editions enhance the host Joker activation. No gameplay RNG during drawing.
# Every edition requires its host Joker to activate on this scoring action.
const DATA := [
	["STANDARD","", "87998d"],
	["BLOODSTAINED","When this Joker activates on an extension: +3.","e6454e"],
	["GOLDEN","When this Joker activates: +30% of its bonus, rounded up (max +6). Utility triggers: +6.","ffda68"],
	["PLASMA","When this Joker activates: +2 per NEW card played (max +6). Centre cards do not count.","6ce8ff"],
	["HOLOGRAPHIC","When this Joker activates after changing your scoring family: +4.","ce8fff"],
	["HAUNTED","When this Joker activates while behind in round points: +4.","a6efce"],
	["INFERNAL","When this Joker activates: +2 per NEW Fire card (max +6).","ff934f"],
	["FROZEN","When this Joker activates with exactly two new cards: +4.","bbebff"],
	["VOID","When this Joker activates with four or more new cards: +6.","ba79ff"]
]
static func roll(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(1,DATA.size()-1) if rng.randf()<0.3 else 0
static func bonus(edition: int, c: Dictionary) -> int:
	if not c.get("activated",false): return 0
	match edition:
		1: return 3 if c.extension else 0
		2: return mini(6,maxi(1,int(ceil(float(c.get("host_bonus",20))*0.3))))
		3: return mini(6,c.count*2)
		4: return 4 if c.changed else 0
		5: return 4 if c.behind else 0
		6: return mini(6,c.fire*2)
		7: return 4 if c.count==2 else 0
		8: return 6 if c.count>=4 else 0
	return 0
static func draw(g, bounds: Rect2, edition: int, time: float) -> void:
	if edition<=0 or edition>=DATA.size(): return
	var color := Color(DATA[edition][2])
	if edition==4: color = Color.from_hsv(fposmod(time*0.12,1),0.5,1)
	g.draw_rect(bounds.grow(-2),Color(color,0.6+0.3*sin(time*3)),false,2)
	g.draw_rect(Rect2(Vector2(bounds.position.x+5,bounds.end.y-51),Vector2(bounds.size.x-10,19)),Color("101619"))
	g.label_at(Vector2(bounds.position.x+8,bounds.end.y-37),DATA[edition][0],maxi(8,mini(13,int(bounds.size.x*0.063))),color)
	for i in 9:
		var x: float = bounds.position.x+8+fposmod(i*31.0,bounds.size.x-16)
		var y: float = bounds.position.y+48+fposmod(time*25+i*37,bounds.size.y-70)
		match edition:
			1:
				var length := 3+fposmod(time*8+i*3,14)
				g.draw_line(Vector2(x,bounds.end.y-32),Vector2(x,bounds.end.y-32+length),Color(color,0.8),2)
			2:
				var alpha := maxf(0,sin(time*3+i))
				g.draw_line(Vector2(x-3,y),Vector2(x+3,y),Color(color,alpha),1)
				g.draw_line(Vector2(x,y-3),Vector2(x,y+3),Color(color,alpha),1)
			3:
				g.draw_polyline(PackedVector2Array([Vector2(bounds.position.x+3,y),Vector2(bounds.position.x+9,y+5),Vector2(bounds.position.x+3,y+12)]),Color(color,0.7),2)
			4: g.draw_line(Vector2(bounds.position.x+5,y),Vector2(bounds.end.x-5,y),Color(color,0.12),3)
			5: g.draw_circle(Vector2(x,y),3+sin(time*2+i)*2,Color(color,0.18))
			6: g.draw_rect(Rect2(x,bounds.end.y-10-fposmod(time*35+i*17,bounds.size.y-55),2,5),Color(color,0.6))
			7:
				g.draw_line(Vector2(x,y-3),Vector2(x,y+3),Color(color,0.5),1)
				g.draw_line(Vector2(x-3,y),Vector2(x+3,y),Color(color,0.5),1)
			8:
				var angle: float = time*0.6+i*TAU/9
				var p := bounds.get_center()+Vector2(cos(angle)*bounds.size.x*0.43,sin(angle)*bounds.size.y*0.43)
				g.draw_circle(p,2,Color(color,0.8))

# Translucent treatments sit behind portraits and labels for legibility.
static func surface(g, bounds: Rect2, edition: int, time: float) -> void:
	if edition<=0 or edition>=DATA.size(): return
	var area := bounds.grow(-7)
	var tint := Color(DATA[edition][2])
	if edition in [2,3,4,7]:
		for band in 12:
			var y := area.position.y+area.size.y*float(band)/12
			var hue := fposmod(time*0.09+band*0.065,1.0)
			var color := Color.from_hsv(hue,0.6,1.0) if edition==4 else tint
			var shine := pow(maxf(0,sin(time*1.5+band*0.45)),8)
			g.draw_rect(Rect2(area.position.x,y,area.size.x,area.size.y/12+1),Color(color,0.025+shine*0.12))
		var sweep := fposmod(time*0.18,1.0)
		var x := area.position.x+sweep*area.size.x
		g.draw_line(Vector2(x,area.position.y),Vector2(x,area.end.y),Color(tint,0.17),3)
	elif edition==8:
		g.draw_rect(area,Color("080514"))
		preload("res://scripts/presentation_fx.gd").vortex(g,area.get_center(),area.size.x*0.48,time,Color("d4a3ff"),1.0)
	elif edition==6:
		for i in 9:
			var x := area.position.x+area.size.x*(i+0.5)/9
			var height := 6+(sin(time*3+i)*0.5+0.5)*area.size.y*0.2
			g.draw_colored_polygon(PackedVector2Array([Vector2(x-5,area.end.y),Vector2(x+sin(time*2+i)*5,area.end.y-height),Vector2(x+5,area.end.y)]),Color(tint,0.12))
	elif edition==5:
		for i in 5:
			var y := area.position.y+fposmod(time*18+i*53,area.size.y)
			g.draw_arc(Vector2(area.get_center().x,y),area.size.x*0.35,0.2,2.9,20,Color(tint,0.10),2)
	else:
		g.draw_rect(area,Color(tint,0.035))
