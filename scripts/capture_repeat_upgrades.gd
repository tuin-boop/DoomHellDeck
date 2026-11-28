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
 g.modal="hell_meld"
 g.frontend.at_home=false
 g.ui_help.hide()
 var m=g.hell_meld
 m.start(g)
 m.run.stage=3
 m.support.pending=false
 m.round_intro=false
 m.support.slots[0]=[22,2,13,1,5]
 m.support.editions[0]={22:2}
 m.support.edition_levels[0]={22:2}
 m.progression.open_shop(m)
 m.progression.credits[0]=40
 assert(m.progression.open_pack(m,0))
 m.progression.pack_age=5
 assert(m.progression.choose_pack(m,0))
 await shot("full-slot-joker-trade")
 m.progression.pack_swap=-1
 m.progression.pack_kind=1
 m.progression.apply_edition=2
 m.progression.upgrade_target=22
 await shot("repeat-edition-preview")
 m.run.enabled=false
 print("CAPTURED: full-slot trade and level-three upgrade preview")
 quit()
