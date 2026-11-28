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
 g.frontend.at_home=false
 g.modal="hell_meld"
 g.ui_text_scale=1.3
 g.ui_help.hide()
 var m=g.hell_meld
 m.start(g)
 m.run.stage=3
 m.support.pending=false
 m.progression.active=false
 m.round_intro=false
 m.draw_flights.clear()
 m.banner_age=99
 m.side=0
 m.hands[0]=[0,1,5,15,2,8,19,6]
 m.melds=[{"ids":[0,15,5],"name":"MARCH","kind":"run","points":20,"starter":1}]
 m.round_scores=[145,168]
 m.rounds=[1,1]
 m.round_number=3
 m.turns=[4,4]
 m.boss=1
 m.message="CPU played MARCH. Extend it or start a new combo."
 await create_timer(0.7).timeout
 await shot("hellatro-swirl-table")
 assert(m.hand_hit(m.hand_center(0,m.hands[0].size()))==0)
 m.round_over=true
 m.boss=-1
 m.upgrade_pending=true
 m.upgrade_offers=["run","type","team"]
 m.support.slots[0]=[22,28,2,275]
 m.route_turn=0
 m.make_routes()
 m.power_panel=true
 g.ui_help.set_process(false)
 g.ui_help.hide()
 await shot("hellatro-route-panels")
 m.route_turn=1
 m.make_routes()
 await shot("hellatro-cpu-route-panels")
 assert(g.menu_blur_texture!=null)
 m.power_panel=false
 await process_frame
 await process_frame
 assert(g.menu_blur_texture==null)
 print("PASS: board renders, hand hit test, player/CPU route layouts and menu blur lifecycle")
 m.run.enabled=false
 quit()
