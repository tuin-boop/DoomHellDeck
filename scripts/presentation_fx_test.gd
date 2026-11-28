extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g = load("res://scripts/main.gd").new()
 root.add_child(g)
 await process_frame
 await process_frame
 AudioServer.set_bus_mute(0,true)
 for name in ["cardFan2","cardSlide1","crumpleLong1","magic_crumple","chips1","coin7","foil1","holo1","negative","polychrome1"]:
  assert(g.audio.sounds.has("BL_"+name))
  assert(g.audio.sounds["BL_"+name].get_length()>0)
 var m = g.hell_meld
 m.start(g)
 m.draw_flights.clear()
 m.sort_age = 1.0
 m.sort_hand("type")
 assert(m.sound_cues.any(func(c): return c.key=="BL_cardFan2"))
 m.support.pending = false
 m.progression.active = true
 m.support.slots[0] = [0]
 var count: int = m.support.slots[0].size()
 assert(m.progression.sell(m,0,0))
 assert(m.support.slots[0].size()==count-1)
 var tex: Texture2D = load("res://assets/jokers/clown_doomguy.png")
 g.presentation_fx.sell_portrait(tex,Vector2(500,500))
 assert(g.presentation_fx.dissolves.size()==1)
 await create_timer(1.1).timeout
 assert(g.presentation_fx.dissolves.is_empty())
 m.run.enabled = false
 print("PASS: presentation audio loads, sort cues, sale rules, dissolve lifecycle")
 quit()
