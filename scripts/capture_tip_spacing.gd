extends SceneTree
func _initialize() -> void: run.call_deferred()
func shot(name: String) -> void:
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 AudioServer.set_bus_mute(0,true)
 g.ui_text_scale=1.3
 g.ui_help.hide()
 g.ui_help.set_process(false)
 g.modal="home"
 g.frontend.at_home=true
 var head=g.get_children().filter(func(n): return n.get_script()==load("res://scripts/tip_head.gd"))[0]
 head.showing=true
 head.age=3
 head.tip="Sort by damage type to spot Flushes."
 await shot("tip-head-home")
 head.showing=false
 head.wait_time=999
 g.frontend.at_home=false
 g.modal="hell_meld"
 var m=g.hell_meld
 m.start(g)
 m.run.stage=3
 m.profile.highest_stage=4
 m.support.pending=false
 m.round_intro=false
 m.support.slots[0]=[22,28,2]
 m.progression.open_shop(m)
 m.progression.credits=[40,28]
 await shot("happy-shop")
 assert(m.progression.open_pack(m,2))
 m.progression.pack_choices=["run","type","rainbow"]
 m.progression.pack_age=6
 await shot("happy-combo-upgrades")
 m.progression.pack_kind=1
 m.progression.apply_edition=0
 await shot("spacing-upgrade-choices")
 m.progression.apply_edition=-1
 m.progression.pack_kind=-1
 m.progression.active=false
 m.round_scores=[264,231]
 m.round_number=2
 m.rounds=[0,1]
 m.turns=[8,8]
 m.side=0
 m.draw_flights.clear()
 m.banner_age=99
 m.hands[1]=[0,0,0,0,0,0,0,0,0,0]
 m.boss=1
 m.final_turn_owner=0
 m.final_turn_age=5
 m.turns[0]=9
 await shot("spacing-boss-final-turn")
 head.showing=true
 head.age=3
 head.tip="Hover a Joker to read its exact effect."
 await shot("tip-head-table")
 head.showing=false
 g.modal="options"
 await process_frame
 await shot("happy-options")
 print("CAPTURED: bright panels, combo upgrade choices, sidebar and main menu")
 m.run.enabled=false
 quit()
