extends SceneTree
func _initialize() -> void: run.call_deferred()
func press(g,m,pos: Vector2,double: bool) -> void:
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.double_click=double
	event.position=pos
	m.handle(g,event)
func run() -> void:
	var g=load("res://scripts/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	AudioServer.set_bus_mute(0,true)
	var m=g.hell_meld
	m.start(g)
	g.modal="hell_meld"
	m.progression.active=false
	m.support.pending=false
	m.support.slots=[[],[]]
	m.round_intro=false
	m.round_over=false
	for target in [m.DRAW_BUTTON.get_center(),m.DRAW_PILE]:
		m.side=0
		m.hands[0]=[0]
		m.stock=[1,2,3,4]
		m.melds=[{"ids":[0,0],"kind":"set","points":10,"starter":1}]
		m.turns=[0,0]
		m.banner_age=99
		m.sort_age=1
		m.draw_flights.clear()
		press(g,m,target,false)
		assert(m.hands[0].size()==3 and m.stock.size()==2 and m.turns[0]==1 and m.melds.is_empty())
		press(g,m,target,true)
		assert(m.hands[0].size()==3 and m.stock.size()==2 and m.turns[0]==1 and m.melds.is_empty())
	var texture=m.support.HELMET_TEXTURE
	assert(texture is AnimatedTexture and texture.frames==5)
	for frame in texture.frames:
		assert(texture.get_frame_texture(frame)!=null)
		assert(texture.get_frame_texture(frame).get_width()>0)
	m.run.enabled=false
	print("PASS: button/deck use single-click, refill once, and all five Helmet Doomguy frames load")
	quit()
