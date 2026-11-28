extends RefCounted
static func panel(g, rect: Rect2, color := Color("1c3034"), border := Color("51686a")) -> void:
 var style := StyleBoxFlat.new()
 style.bg_color=color
 style.border_color=border
 style.set_border_width_all(2)
 style.set_corner_radius_all(12)
 style.shadow_color=Color(0,0,0,0.55)
 style.shadow_size=5
 style.shadow_offset=Vector2(0,5)
 g.draw_style_box(style,rect)
 g.draw_line(rect.position+Vector2(12,5),rect.position+Vector2(rect.size.x-12,5),Color(1,1,1,0.14),2)
 if rect.size.x>160 and rect.size.y>70:
  var sweep: float=fposmod(g.clock*32+rect.position.y,rect.size.x-30)
  g.draw_line(rect.position+Vector2(15+sweep,2),rect.position+Vector2(minf(rect.size.x-12,40+sweep),2),Color(border.lightened(0.3),0.7),2)
static func text(g, pos: Vector2, value: String, size: int, color: Color) -> void:
 var x: float=pos.x
 for i in value.length():
  var letter:=value.substr(i,1)
  var origin:=Vector2(x,pos.y+sin(g.clock*1.8+i*0.38)*(0.85 if size>=28 else 0.0))
  var tint:=color.lightened(0.07*maxf(0,sin(g.clock*1.4+i*0.25))) if size>=28 else color
  if color.get_luminance()>0.25:
   g.draw_string_outline(g.font,origin,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("0a171a"))
  g.draw_string(g.font,origin,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
  x+=g.font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
static func sidebar(g,m,route := false) -> void:
 panel(g,Rect2(18,25,272,890),Color("303237"),Color("62656b"))
 panel(g,Rect2(32,42,244,86),Color("42454b"),Color("85888e"))
 text(g,Vector2(50,79),"HELLATRO",36,Color("f6df9d"))
 text(g,Vector2(50,111),"CHOOSE ROUTE" if route else "BOSS ROUND" if m.boss>=0 else "MONSTER BATTLE",20,Color("e5ebdf"))
 var values: Array=m.effects.round_values(m)
 text(g,Vector2(45,164),"ROUND SCORE",22,Color("b7ccca"))
 for owner in 2:
  var y:=181+owner*104
  var accent:=Color("55bed4") if owner==0 else Color("ef746b")
  panel(g,Rect2(34,y,240,92),Color("204651") if owner==0 else Color("4a2b39"),accent.darkened(0.15))
  text(g,Vector2(48,y+27),"YOU" if owner==0 else "CPU",21,accent)
  text(g,Vector2(48,y+67),str(roundi(values[owner])),46,Color("f6f0d9"))
  var share: float=m.effects.bar_share(values,owner)
  g.draw_rect(Rect2(43,y+78,222,6),Color("24363b"))
  g.draw_rect(Rect2(43,y+78,222*share,6),accent)
 panel(g,Rect2(34,403,240,92),Color("3c3059"),Color("ac82cf"))
 text(g,Vector2(48,434),"ROUNDS WON",20,Color("b7ccca"))
 text(g,Vector2(48,478),"%d : %d" % m.rounds,38,Color("ffcf72"))
 for col in 2:
  var x:=34+col*124
  panel(g,Rect2(x,513,116,87),Color("584223") if col==0 else Color("24505b"),Color("d6af64") if col==0 else Color("6cb4c7"))
  text(g,Vector2(x+12,542),"STAGE" if col==0 else "ROUND",20,Color("b7ccca"))
  text(g,Vector2(x+12,583),str(m.run.stage) if col==0 else "%d / 5" % m.round_number,32,Color("ffcf72"))
 panel(g,Rect2(34,615,240,106),Color("2d353e"),Color("687e94"))
 text(g,Vector2(44,637),"RUN  %d" % m.run.score(m),23,Color("ffcf72"))
 text(g,Vector2(44,670),"BEST  %d" % maxi(m.profile.best_run,m.run.score(m)),22,Color("a9c8bc"))
 text(g,Vector2(48,704),("FINAL TURN / YOU" if m.side==0 else "FINAL TURN / CPU") if m.turns[m.side]==9 else "TURN  %d / 10" % mini(10,m.turns[m.side]+1),22,Color("ffd16c") if m.turns[m.side]==9 else Color("f0ede0"))
 action_button(g,Rect2(35,738,238,63),"RUN INFO",Color("d7524c"))
 action_button(g,Rect2(35,822,238,63),"OPTIONS",Color("d58c25"))
static func wrap_text(g, value: String, pos: Vector2, width: float, size: int, color: Color) -> void:
 var line := ""
 var row:=0
 for word in value.split(" "):
  var candidate: String=word if line=="" else line+" "+word
  if line!="" and g.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   text(g,pos+Vector2(0,row*(size+6)),line,size,color)
   line=word
   row+=1
  else: line=candidate
 if line!="": text(g,pos+Vector2(0,row*(size+6)),line,size,color)
static func routes(g,m) -> void:
 sidebar(g,m,true)
 text(g,Vector2(330,43),"YOUR JOKERS",22,Color("e8eada"))
 for i in m.support.slots[0].size(): m.support.card(g,m,m.support.slots[0][i],Rect2(340+i*195,58,138,183),0)
 var cpu: bool=m.route_turn%2==1
 var heading: String="CPU CHOSE THE BATTLEFIELD / PICK YOUR UPGRADE" if cpu else "CHOOSE YOUR NEXT BATTLEFIELD"
 text(g,Vector2(330,281),heading,26,Color("f4e7ba"))
 if cpu and m.cpu_route>=0:
  var chosen: Dictionary=m.route_offers[m.cpu_route]
  wrap_text(g,"LOCKED: "+m.ROUTE_NAMES[chosen.modifier]+" / "+m.MODIFIERS[chosen.modifier].rule,Vector2(330,315),1030,21,Color("94e4eb"))
 else: text(g,Vector2(330,315),"Your upgrade lasts this run. Battlefield effects last one round, for both players.",21,Color("b7ccca"))
 for i in m.upgrade_offers.size():
  var box: Rect2=m.route_choice_rect(i)
  var route: Dictionary=m.route_offers[i]
  var tint:=Color("ffbb62") if route.get("boss",-1)<0 else Color("ec87a6")
  var hover: bool=box.has_point(g.get_global_mouse_position())
  panel(g,box,Color("294348") if hover else Color("1a3036"),tint if hover else Color("647d80"))
  panel(g,Rect2(box.position+Vector2(12,14),Vector2(box.size.x-24,59)),Color("3c3329"),tint)
  wrap_text(g,"COMBO UPGRADE" if cpu else m.ROUTE_NAMES[route.modifier],box.position+Vector2(25,51),box.size.x-50,24,tint)
  var center:=box.position+Vector2(box.size.x/2,131)
  for ring in 3: g.draw_arc(center,30+ring*7,g.clock*0.3+ring,g.clock*0.3+ring+TAU*0.85,40,Color(tint,0.5),2)
  text(g,center+Vector2(-22,12),"+5",35,Color("ffe3a3"))
  wrap_text(g,m.FAMILY_NAMES[m.upgrade_offers[i]],box.position+Vector2(22,206),box.size.x-44,25,Color("f0ede0"))
  text(g,box.position+Vector2(22,251),"PER MATCHING PLAY",18,Color("d1af70"))
  if not cpu:
   wrap_text(g,m.MODIFIERS[route.modifier].name+": "+m.MODIFIERS[route.modifier].rule,box.position+Vector2(22,293),box.size.x-44,21,Color("dce8dd"))
   wrap_text(g,m.RELICS[route.relic].name+": "+m.RELICS[route.relic].rule,box.position+Vector2(22,370),box.size.x-44,20,Color("8cdee4"))
  else: wrap_text(g,"Your permanent combo bonus. CPU chooses its own upgrade.",box.position+Vector2(22,300),box.size.x-44,23,Color("c7d4ca"))
  g.button(Rect2(box.position+Vector2(18,box.size.y-65),Vector2(box.size.x-36,48)),"CHOOSE UPGRADE" if cpu else "SELECT ROUTE")
  g.ui_help.offer(box,"COMBO UPGRADE" if cpu else m.ROUTE_NAMES[route.modifier],m.route_help(i))
 text(g,Vector2(330,882),"Upgrades add to future plays. Past scores never change.",23,Color("dce8dd"))


static func action_button(g, rect: Rect2, label: String, color: Color, selected := false, enabled := true, attention := false) -> void:
 var back_sound: bool=label.begins_with("BACK") or label.contains("CANCEL") or label.contains("MAIN MENU") or label.contains("KEEP PLAYING") or label.contains("CLOSE") or label.contains("CHOOSE ANOTHER")
 g.button_sound_regions.append({"rect":rect,"enabled":enabled and not g.busy,"sound":"BL_cancel" if back_sound else "BL_button"})
 var hover: bool = enabled and not g.busy and rect.has_point(g.get_global_mouse_position())
 var pulse: float = 0.5+0.5*sin(g.clock*2.6)
 var fill := color if enabled else color.lerp(Color("27343b"),0.8)
 if hover: fill=fill.lightened(0.12)
 if attention and enabled:
  for ring in range(3,0,-1): g.draw_rect(rect.grow(ring*2),Color(color,(0.025+pulse*0.025)*(4-ring)),false,2)
 var base := StyleBoxFlat.new()
 base.bg_color=fill.darkened(0.44)
 base.set_corner_radius_all(9)
 base.shadow_color=Color(0,0,0,0.65)
 base.shadow_offset=Vector2(0,5)
 base.shadow_size=3
 g.draw_style_box(base,Rect2(rect.position+Vector2(0,5),rect.size))
 var face := StyleBoxFlat.new()
 face.bg_color=fill
 face.set_corner_radius_all(9)
 face.border_color=fill.lightened(0.2)
 face.border_width_top=2
 g.draw_style_box(face,rect)
 g.draw_line(rect.position+Vector2(9,5),rect.position+Vector2(rect.size.x-9,5),Color(1,1,1,0.14),2)
 if selected:
  g.draw_rect(Rect2(rect.position+Vector2(9,12),Vector2(4,rect.size.y-24)),Color("fff3b1"))
 var size: int = g.readable_size(21)
 while size>16 and g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>rect.size.x-28: size-=1
 var wiggle: float = sin(g.clock*2.0+rect.position.y*0.02)*(0.016 if hover else 0.008 if attention or selected else 0.005 if enabled else 0.0)
 var bob: float = sin(g.clock*2.0+rect.position.y*0.02)*(1.0 if attention or hover else 0.0)
 g.draw_set_transform(rect.get_center()+Vector2(0,bob),wiggle)
 var origin := Vector2(-g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,size*0.3)
 g.draw_string_outline(g.font,origin+Vector2(0,2),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,2,fill.darkened(0.5))
 g.draw_string(g.font,origin,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("fff6df") if enabled else Color("8e9999"))
 g.draw_set_transform(Vector2.ZERO)
 g.ui_help.offer(rect,label,g.ui_help.button_help(label)+(" Currently unavailable." if not enabled else ""))

static func family_color(family: String) -> Color:
 return Color({"set":"df7754","pairs":"cf739e","type":"49bac7","run":"9d84e2","rainbow":"e6bd5a","team":"72bd85"}.get(family,"75b9ba"))
static func combo_reward(g,m,box: Rect2,family: String,amount: int) -> void:
 var tint:=family_color(family)
 var hover: bool=box.has_point(g.get_global_mouse_position())
 panel(g,box,tint.darkened(0.70 if hover else 0.78),tint)
 var header:=Rect2(box.position+Vector2(12,14),Vector2(box.size.x-24,64))
 panel(g,header,tint.darkened(0.35),tint.lightened(0.2))
 wrap_text(g,m.FAMILY_NAMES[family],header.position+Vector2(14,30),header.size.x-28,24,Color("fff2dc"))
 var center:=box.get_center()-Vector2(0,30)
 var symbol_size:=Vector2(43,62)
 var count:=3
 for i in count:
  var x: float=(i-1)*47
  var y:=sin(g.clock*1.8+i*0.8)*5
  var card:=Rect2(center+Vector2(x-21,y-28),symbol_size)
  panel(g,card,tint.darkened(0.45),tint.lightened(0.3))
  var symbol: String=str(i+1) if family=="run" else "=" if family in ["set","pairs"] else "+" if family=="team" else "*"
  text(g,card.position+Vector2(13,39),symbol,29,Color.from_hsv(fposmod(g.clock*0.1+i*0.23,1),0.55,1) if family=="rainbow" else Color("fff2dc"))
 var gain:= "+%d" % amount
 text(g,Vector2(box.get_center().x-g.font.get_string_size(gain,HORIZONTAL_ALIGNMENT_LEFT,-1,52).x/2,box.end.y-135),gain,52,tint.lightened(0.25))
 text(g,box.position+Vector2(22,box.size.y-99),"PER MATCHING PLAY",19,Color("ebeedb"))
 action_button(g,Rect2(box.position+Vector2(16,box.size.y-70),Vector2(box.size.x-32,49)),"CHOOSE UPGRADE",tint.darkened(0.15),false,true,hover)
