extends Node2D
# Cosmetic effects never consume gameplay RNG.
var bursts: Array = []
var dissolves: Array = []
func burst(center: Vector2, color: Color, strength := 1.0) -> void:
 bursts.append({"center":center,"color":color,"age":0.0,"strength":strength})
func sell_portrait(texture: Texture2D, center: Vector2) -> void:
 if texture==null: return
 var sprite := Sprite2D.new()
 sprite.texture = texture
 sprite.position = center
 sprite.scale = Vector2.ONE*minf(110.0/texture.get_width(),145.0/texture.get_height())
 var material := ShaderMaterial.new()
 material.shader = preload("res://assets/shaders/joker_dissolve.gdshader")
 sprite.material = material
 add_child(sprite)
 dissolves.append({"sprite":sprite,"age":0.0})
 burst(center,Color("ffda68"),0.65)
func _process(delta: float) -> void:
 for b in bursts: b.age += delta
 bursts = bursts.filter(func(b): return b.age<1.4)
 for d in dissolves:
  d.age += delta
  d.sprite.position.y -= delta*35
  d.sprite.material.set_shader_parameter("progress",clampf(d.age/0.9,0,1))
  if d.age>=0.9: d.sprite.queue_free()
 dissolves = dissolves.filter(func(d): return d.age<0.9)
 queue_redraw()
func _draw() -> void:
 for b in bursts:
  var fade: float = maxf(0,1-b.age/1.4)
  for i in 32:
   var direction := Vector2.from_angle(i*2.39996)
   var pos: Vector2 = b.center+direction*b.age*(80+i%8*20)*b.strength+Vector2(0,b.age*b.age*45)
   draw_rect(Rect2(pos,Vector2(2+i%3,2+i%3)),Color(b.color,fade))
  draw_arc(b.center,15+b.age*160*b.strength,0,TAU,64,Color(b.color,fade*0.6),2)
static func vortex(g, center: Vector2, radius: float, time: float, color: Color, fade := 1.0) -> void:
 for ring in 5:
  var points := PackedVector2Array()
  for i in 50:
   var t := float(i)/49
   var angle := time*1.4+ring*TAU/5+t*4.5
   points.append(center+Vector2.from_angle(angle)*radius*(0.12+t*0.88))
  g.draw_polyline(points,Color(color,fade*(0.08+ring*0.012)),2)
static func reveal(g, box: Rect2, time: float, color: Color, legendary := false) -> void:
 if time<0 or time>1.8: return
 var fade := maxf(0,1-time/1.8)
 var center := box.get_center()
 vortex(g,center,box.size.y*0.65,time*2,color,fade)
 for i in 16 if legendary else 8:
  var angle := i*TAU/(16 if legendary else 8)+time*0.4
  var direction := Vector2.from_angle(angle)
  g.draw_line(center+direction*30,center+direction*(box.size.y*0.65+time*70),Color(color,fade*0.22),3)
 g.draw_rect(box.grow(3+time*12),Color(color,fade*0.8),false,2)
