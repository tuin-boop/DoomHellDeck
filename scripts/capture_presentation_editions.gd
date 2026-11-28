extends SceneTree
class Preview:
 extends "res://scripts/main.gd"
 func _draw() -> void:
  draw_rect(Rect2(0,0,1440,940),Color("0c171b"))
  label_at(Vector2(65,45),"JOKER EDITION EFFECTS",26,INK)
  for i in 8:
   var box := Rect2(80+(i%4)*340,80+(i/4)*420,235,350)
   preload("res://scripts/presentation_fx.gd").reveal(self,box,0.6,Color("d6a4ff"),i>=4)
   hell_meld.support.card(self,hell_meld,28,box,-1,false,i+1)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g = Preview.new()
 root.add_child(g)
 await process_frame
 AudioServer.set_bus_mute(0,true)
 await create_timer(0.8).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/presentation-editions.png")
 print("CAPTURED: all eight edition treatments")
 quit()
