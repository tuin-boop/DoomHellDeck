extends Node2D
# A separate viewport keeps the real 3D model above the 2D table.
var game
var view: SubViewport
var pivot: Node3D
var age := 0.0
var wait_time := 14.0
var showing := false
var tip_index := 0
var tip := ""
var flyby := false
var cosmetic_rng := RandomNumberGenerator.new()
var tip_order: Array = []
var coach_age := 0.0
var coach_nod_age := 99.0
var coach_step := ""
const TIPS := ["Sort by value to spot Marches.", "Sort by damage type to spot Flushes.", "You can extend the combo already on the table.", "Draw/Pass refills to three when your hand is low.", "Hover a Joker to read its exact effect.", "Save credits for a pack or an upgrade.", "Check the table before starting a new combo.", "A small extension can keep your options open.", "The Field Guide shows combination examples.", "A good Joker can reward a modest play.", "Check the boss advice before you commit.", "A strong combo can still suffer a boss penalty.", "Try both sort modes when a hand looks awkward.", "Matching damage types can reveal a Flush.", "Consecutive values can reveal a March.", "Look for duplicate monsters as well as values.", "Named teams use particular monsters. Check the guide.", "Credits and scoring points are separate.", "Unused shop credits carry over.", "Rerolling gets more expensive within the same shop.", "Full Joker slots? A Joker pack can offer a trade.", "Trading a Joker loses its old progress.", "Repeat an edition to strengthen it up to level four.", "Repeat edition upgrades have diminishing returns.", "A different edition replaces the old one at level one.", "Preview a Joker upgrade before confirming it.", "Your Joker keeps its normal ability when upgraded.", "The CPU can strengthen its Jokers too.", "Hold Space to inspect your Jokers.", "Hover the CPU Jokers tab to inspect its build.", "Drawing clears the table for the next player.", "You may Draw/Pass even when you have a legal play.", "Draw/Pass still draws one card if you already have three.", "The refill can only draw cards left in the deck.", "An extra-draw Joker adds to the normal refill.", "Choose upgrades that fit the combos you play often.", "A versatile hand gives you more ways to extend.", "Sometimes a cheap combo is the right play.", "Watch the round score as well as your run score.", "Your last turn is marked in the sidebar.", "The shop has separate Jokers and Packs tabs.", "Each pack type can be purchased once per shop.", "Skipping a pack does not refund its price.", "You can return to pack choices before making a trade.", "Sort your cards before deciding the hand is hopeless.", "An extension only needs the cards you add to be legal together with the table.", "You do not need to match the opponent's exact monsters for every combo.", "Read your Joker's trigger: having it equipped is only the start.", "F8 opens the radio while you play.", "Soundtrack volume is separate from Master Volume."]

func _ready() -> void:
	cosmetic_rng.randomize()
	z_index=95
	view=SubViewport.new()
	view.size=Vector2i(192,192)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	pivot=Node3D.new()
	view.add_child(pivot)
	var model=load("res://assets/models/tuin-head.glb").instantiate()
	pivot.add_child(model)
	model.position.y=-1.45
	prepare_materials(model)
	var camera:=Camera3D.new()
	camera.position=Vector3(0,0,7)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.8
	view.add_child(camera)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-25,-30,0)
	light.light_energy=1.8
	view.add_child(light)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color.WHITE
	environment.environment.ambient_light_energy=0.65
	view.add_child(environment)

func allowed() -> bool:
	if game.modal=="home": return true
	if game.modal!="hell_meld": return false
	var m=game.hell_meld
	return not (m.progression.active or m.round_intro or m.round_over or m.power_panel or m.guide or m.support.pending or m.support.library or m.dragging or m.tools_visible())

func _process(delta: float) -> void:
	if game.modal=="guided_tutorial":
		coach_age+=delta
		coach_nod_age+=delta
		var course=game.guided_tutorial
		var step: String=str([course.index,course.done])
		if step!=coach_step:
			coach_step=step
			if course.done and course.LESSONS[course.index].kind!="info": coach_nod_age=0
		var nod: float=sin(coach_nod_age*TAU*2)*0.10*maxf(0,1-coach_nod_age/0.8)
		pivot.rotation=Vector3(0.18+sin(coach_age*1.4)*0.025+nod,sin(coach_age*0.8)*0.18,sin(coach_age*1.2)*0.025)
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		queue_redraw()
		return
	if not allowed():
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		queue_redraw()
		return
	if not showing:
		wait_time-=delta
		if wait_time<=0:
			showing=true
			age=0
			flyby=cosmetic_rng.randf()<0.35
			if not flyby:
				if tip_order.is_empty():
					tip_order=range(TIPS.size())
					for i in range(tip_order.size()-1,0,-1):
						var j:=cosmetic_rng.randi_range(0,i)
						var saved=tip_order[i]; tip_order[i]=tip_order[j]; tip_order[j]=saved
				tip=TIPS[tip_order.pop_back()]
				tip_index+=1
			view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	else:
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		age+=delta
		pivot.rotation=Vector3(sin(age*2)*0.15,sin(age*1.5)*0.55,sin(age*2.2)*0.24) if flyby else Vector3(0.22+sin(age*1.4)*0.04,sin(age*0.9)*0.24,cos(age*1.1)*0.04)
		if age>(5.0 if flyby else 8.0):
			showing=false
			wait_time=cosmetic_rng.randf_range(28,44)
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	queue_redraw()

func _draw() -> void:
	if game.modal=="guided_tutorial":
		var center:=Vector2(1080,44+sin(coach_age*1.5)*2)
		draw_texture_rect(view.get_texture(),Rect2(center-Vector2(47,47),Vector2(94,94)),false)
		draw_string(game.font,Vector2(919,53),"YOUR GUIDE",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("f5f2e9"))
		return
	if not showing or not allowed(): return
	var home: bool=game.modal=="home"
	if flyby:
		var t: float=clampf(age/5.0,0,1)
		var center:=Vector2(lerpf(-90,1530,t),(210 if home else 350)+sin(t*TAU)*55)
		var scale: float=0.85+sin(t*PI)*0.18
		draw_texture_rect(view.get_texture(),Rect2(center-Vector2(56,56)*scale,Vector2(112,112)*scale),false)
		return
	var fade: float=minf(clampf(age/0.6,0,1),clampf((8-age)/0.6,0,1))
	var center:=Vector2(1340,615) if not home else Vector2(1200,210)
	center+=Vector2(sin(age*1.2)*14,cos(age*1.6)*17)
	center.x+=120*(1-fade)
	draw_texture_rect(view.get_texture(),Rect2(center-Vector2(62,62),Vector2(124,124)),false,Color(1,1,1,fade))
	# Borderless white captions float directly beneath the head.
	var width: float=160.0 if not home else 260.0
	var font_size: int=game.readable_size(18)
	var lines: Array[String]=[]
	var line:=""
	for word in tip.split(" "):
		var next: String=word if line=="" else line+" "+word
		if game.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width and line!="":
			lines.append(line)
			line=word
		else: line=next
	if line!="": lines.append(line)
	var text_center: float=clampf(center.x,width/2+12,1440-width/2-12)
	for row in lines.size():
		var x: float=text_center-game.font.get_string_size(lines[row],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x/2
		var origin:=Vector2(x,center.y+67+row*(font_size+4))
		draw_string(game.font,origin+Vector2(1,2),lines[row],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0,0,0,fade*0.7))
		draw_string(game.font,origin,lines[row],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(1,1,1,fade))

func prepare_materials(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in node.mesh.get_surface_count():
			var source: Material=node.get_active_material(surface)
			if source is BaseMaterial3D:
				var material: BaseMaterial3D=source.duplicate()
				# The source portrait already contains its shading. Preserve it at every angle.
				material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				material.metallic=0.0
				node.set_surface_override_material(surface,material)
	for child in node.get_children(): prepare_materials(child)
