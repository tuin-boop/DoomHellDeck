extends SceneTree
func _initialize() -> void: run.call_deferred()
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
	m.round_intro=false
	m.draw_flights.clear()
	m.hands[0]=[0,0,0,0,0]
	m.side=0
	assert(m.play(0,[0,1,2,3,4],-1))
	m.cpu_wait=99
	var heard:={}
	for step in 64:
		await create_timer(0.025).timeout
		m.tick(g,0.025)
		for key in ["BL_card1","BL_card3"]:
			if g.audio.last_played.has(key): heard[str([key,g.audio.last_played[key]])]=true
	assert(heard.size()==5,"All five flaps must reach the audio player")
	m.hands[0]=[8,0,5,1,15]
	m.side=0
	m.sort_age=1
	m.draw_flights.clear()
	m.sort_hand("value")
	for step in 18:
		await create_timer(0.025).timeout
		m.tick(g,0.025)
	assert(g.audio.last_played.has("BL_cardFan2"))
	assert(g.audio.last_played.has("BL_cardSlide1") or g.audio.last_played.has("BL_cardSlide2"))
	assert(g.audio.voices.any(func(v): return v.stream==g.audio.sounds.BL_cardFan2 and v.volume_db>=5))
	m.run.enabled=false
	print("PASS: all five placement flaps and amplified shuffle reach actual audio voices")
	quit()
