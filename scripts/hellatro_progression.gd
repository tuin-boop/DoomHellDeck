extends RefCounted
const Editions = preload("res://scripts/joker_editions.gd")
var enabled := false
var active := false
var credits := [0,0]
var funded_round := 0
var offers: Array = []
var rerolls := 0
var packs_bought: Array = []
var pack_kind := -1
var pack_swap := -1
var preview_pack := -1
var preview_tier := 0
var pack_tier := 0
const TIER_NAMES := ["STANDARD","RARE","LEGENDARY"]
const TIER_COLORS := [Color("ea9655"),Color("bd85ff"),Color("ffdc65")]
const PACK_ART := [
	[preload("res://assets/packs/joker-standard.png"),preload("res://assets/packs/joker-rare.png"),preload("res://assets/packs/joker-legendary.png")],
	[preload("res://assets/packs/upgrade-standard.png"),preload("res://assets/packs/upgrade-rare.png"),preload("res://assets/packs/upgrade-legendary.png")],
	[preload("res://assets/packs/combo-standard.png"),preload("res://assets/packs/combo-rare.png"),preload("res://assets/packs/combo-legendary.png")]
]

# Original art stays intact. A black inset makes the baked-in black edge
# part of the display, while the rarity light belongs to the outer frame.
func draw_pack_art(g, rect: Rect2, kind: int, tier: int) -> void:
	var color: Color = TIER_COLORS[tier]
	var pulse := 0.65+sin(g.clock*3.0)*0.15
	for layer in range(10,0,-1):
		g.draw_rect(rect.grow(6+layer),Color(color,0.012*pulse),false,2)
	g.draw_rect(rect.grow(6),Color("242b2d"))
	g.draw_rect(rect.grow(4),Color.BLACK)
	g.draw_rect(rect.grow(6),Color(color,0.65),false,1)
	g.draw_texture_rect(PACK_ART[kind][tier],rect,false)
	for corner in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
		var inward: Vector2 = (rect.get_center()-corner).sign()
		g.draw_line(corner,corner+Vector2(inward.x*14,0),Color(color,pulse),2)
		g.draw_line(corner,corner+Vector2(0,inward.y*14),Color(color,pulse),2)
func pack_cost(kind: int, tier: int) -> int:
	return [[4,7,10],[3,5,7],[3,5,8]][kind][tier]
func pack_box(i: int) -> Rect2:
	return Rect2(100+(i%4)*315,235+int(i/4)*230,295,205) if pack_choices.size()>3 else Rect2(230+i*340,230,290,410)
func reveal_at(i: int) -> float: return 1.5+i*0.25
var pack_choices: Array = []
const PACK_MENU_RECT := Rect2(1060,825,265,40)
var displayed_credits := -1
var credit_bounce := 0.0
var shop_tab := 0
var pack_age := 0.0
var apply_edition := -1
var upgrade_target := -1
var replace_warning := false
var upgrade_flash := 0.0
var upgraded_id := -1
var message := ""
var recap_open := false
var recorded := false
var earned_backs: Array = []
var new_record := false
var recap := {"best":[{},{}],"families":[{},{}],"jokers":[{},{}],"plays":[0,0],"draws":[0,0],"extensions":[0,0],"routes":[]}
func reset() -> void:
	displayed_credits = -1
	credit_bounce = 0.0
	replace_warning = false
	upgrade_target = -1
	upgrade_flash = 0
	upgraded_id = -1
	active = false
	preview_pack = -1
	credits = [0,0]
	funded_round = 0
	recap_open = false
	recorded = false
	earned_backs.clear()
	new_record = false
	recap = {"best":[{},{}],"families":[{},{}],"jokers":[{},{}],"plays":[0,0],"draws":[0,0],"extensions":[0,0],"routes":[]}
func price(m, id: int, edition: int) -> int:
	if m.support.VARIANT_TIER.has(id): return [0,9,12,14,18][m.support.VARIANT_TIER[id]]+(2 if edition>0 else 0)
	return (14 if id in m.support.LEGENDARY else 9 if id in m.support.RARE else (7 if id in m.support.UNCOMMON else 5))+(2 if edition>0 else 0)
func sale_price(m, id: int, owner: int) -> int:
	if m.support.VARIANT_TIER.has(id): return [0,4,5,6,8][m.support.VARIANT_TIER[id]]+(1 if m.support.edition_of(owner,id)>0 else 0)
	return (6 if id in m.support.LEGENDARY else 4 if id in m.support.RARE else (3 if id in m.support.UNCOMMON else 2))+(1 if m.support.edition_of(owner,id)>0 else 0)
func make_offers(m, owner: int) -> Array:
	var result: Array = []
	for id in m.support.draft_offers(m,owner):
		var edition := Editions.roll(m.random)
		result.append({"id":id,"edition":edition,"price":price(m,id,edition),"sold":false})
	return result
func open_shop(m) -> void:
	if not enabled:
		m.start_round_intro()
		return
	active = true
	if funded_round<m.round_number:
		for owner in 2: credits[owner] += 8
		funded_round = m.round_number
	rerolls = 0
	preview_pack = -1
	packs_bought.clear()
	pack_kind = -1
	pack_swap = -1
	apply_edition = -1
	upgrade_target = -1
	replace_warning = false
	message = "Both players receive 8 credits per round. Saved credits carry over."
	offers = make_offers(m,0)
	cpu_shop(m)
func sell(m, owner: int, slot: int) -> bool:
	if slot<0 or slot>=m.support.slots[owner].size(): return false
	var id: int = m.support.slots[owner][slot]
	credits[owner] += sale_price(m,id,owner)
	m.support.slots[owner].remove_at(slot)
	m.support.editions[owner].erase(id)
	m.support.edition_levels[owner].erase(id)
	# Selling a growing Joker loses its progress, preventing free buy-back growth.
	var keys := {1:["vampire"],5:["marches"],8:["sleep"],11:["chef"],20:["coffee_used"],22:["barrel"],24:["glitch_used"],26:["gluttonous"],37:["book_families"],40:["glitch_plays"],44:["campfire_ready"]}
	for key in keys.get(m.support.effect_id(id),[]): m.support.stats[owner].erase(key)
	return true
func buy(m, index: int) -> bool:
	if not active or pack_kind>=0 or index<0 or index>=offers.size(): return false
	var item: Dictionary = offers[index]
	if item.sold or m.support.owned_family(0,item.id): return false
	if m.support.slots[0].size()>=m.slot_limit():
		message = "Slots full. Sell a Joker below before buying its replacement."
		return false
	if credits[0]<item.price:
		message = "Not enough credits. Save, sell, or continue to the round."
		return false
	credits[0] -= item.price
	m.support.slots[0].append(item.id)
	m.support.editions[0][item.id] = item.edition
	item.sold = true
	message = "Bought "+m.support.DATA[item.id][1]+"."
	return true
func reroll(m) -> bool:
	var cost := 2+rerolls
	if not active or pack_kind>=0: return false
	if credits[0]<cost:
		message = "Need %d credits to reroll." % cost
		return false
	credits[0] -= cost
	rerolls += 1
	offers = make_offers(m,0)
	message = "New offers. The next reroll costs %d credits." % (2+rerolls)
	return true
func open_pack(m, kind: int, tier := 0) -> bool:
	if not active or pack_kind>=0 or kind in packs_bought or kind<0 or kind>2: return false
	if tier<0 or tier>2: return false
	if m.run.enabled and pack_reason(m,kind,tier)!="": return false
	var cost := pack_cost(kind,tier)
	if credits[0]<cost:
		message = "Need %d credits for this pack." % cost
		return false
	if kind==1 and m.support.slots[0].is_empty(): return false
	credits[0] -= cost
	packs_bought.append(kind)
	pack_kind = kind
	pack_swap = -1
	pack_tier = tier
	pack_age = 0
	pack_choices.clear()
	if kind==0:
		var ids: Array = m.support.draft_offers(m,0,tier)
		for id in ids: pack_choices.append({"id":id,"edition":Editions.roll(m.random)})
	elif kind==1:
		var pool: Array = range(1,Editions.DATA.size())
		for i in [3,5,8][tier]: pack_choices.append(pool.pop_at(m.random.randi_range(0,pool.size()-1)))
	else:
		var pool: Array = m.FAMILIES.duplicate()
		for i in 3: pack_choices.append(pool.pop_at(m.random.randi_range(0,pool.size()-1)))
	return true
func choose_pack(m, index: int) -> bool:
	if pack_kind<0 or apply_edition>=0 or index<0 or index>=pack_choices.size() or pack_age<reveal_at(index): return false
	if pack_kind==0:
		var item: Dictionary = pack_choices[index]
		if m.support.owned_family(0,item.id): return false
		if m.support.slots[0].size()>=m.slot_limit():
			pack_swap=index
			return true
		m.support.slots[0].append(item.id)
		m.support.editions[0][item.id] = item.edition
	elif pack_kind==1:
		apply_edition = int(pack_choices[index])
		message = "STEP 2 / Choose a Joker below to preview its upgrade. Nothing applied yet."
		return true
	else:
		var family: String = pack_choices[index]
		m.upgrades[0][family] = int(m.upgrades[0].get(family,0))+[1,2,3][pack_tier]
	pack_kind = -1
	message = "Pack reward claimed."
	return true
func finish(m) -> void:
	if not active or pack_kind>=0: return
	active = false
	m.support.apply_contract(m)
	m.hint_signature = ""
	m.start_round_intro()
func cpu_shop(m, owner := 1) -> void:
	# Same income, prices, sale values and one-per-shop packs as the player.
	var stock: Array = make_offers(m,owner)
	var ids: Array = []
	for item in stock: ids.append(item.id)
	var chosen: int = m.support.auto_pick(m,owner,ids)
	for item in stock:
		if item.id!=chosen: continue
		if m.support.slots[owner].size()<m.slot_limit() and credits[owner]>=item.price:
			credits[owner] -= item.price
			m.support.slots[owner].append(item.id)
			m.support.editions[owner][item.id] = item.edition
		elif credits[owner]>=item.price and m.random.randf()<0.3:
			var slot: int = m.random.randi_range(0,m.support.slots[owner].size()-1)
			sell(m,owner,slot)
			credits[owner] -= item.price
			m.support.slots[owner].append(item.id)
			m.support.editions[owner][item.id] = item.edition
	if credits[owner]>=4 and m.support.slots[owner].size()>=m.slot_limit() and m.random.randf()<0.4:
		var candidates: Array=m.support.draft_offers(m,owner,0)
		if not candidates.is_empty():
			var pick: int=m.support.auto_pick(m,owner,candidates)
			var weakest:=0
			for i in m.support.slots[owner].size():
				if sale_price(m,m.support.slots[owner][i],owner)<sale_price(m,m.support.slots[owner][weakest],owner): weakest=i
			if trade_pack_joker(m,owner,{"id":pick,"edition":Editions.roll(m.random)},weakest): credits[owner]-=4
	if credits[owner]>=3:
		# Buy one upgrade pack, choosing from three just like the player.
		credits[owner] -= 3
		var pool: Array = m.FAMILIES.duplicate()
		var choices: Array = []
		for i in 3: choices.append(pool.pop_at(m.random.randi_range(0,pool.size()-1)))
		var best: String = choices[0]
		for family in choices:
			if m.family_plays[owner].get(family,0)>m.family_plays[owner].get(best,0): best = family
		m.upgrades[owner][best] = int(m.upgrades[owner].get(best,0))+1
	if credits[owner]>=3 and not m.support.slots[owner].is_empty():
		var edition_pool: Array=range(1,Editions.DATA.size())
		var edition_choices: Array=[]
		for i in 3: edition_choices.append(edition_pool.pop_at(m.random.randi_range(0,edition_pool.size()-1)))
		var target: int=m.support.slots[owner][0]
		var selected: int=edition_choices[0]
		for id in m.support.slots[owner]:
			var existing: int=m.support.edition_of(owner,id)
			if existing in edition_choices and m.support.can_upgrade(owner,id,existing):
				target=id; selected=existing; break
		if m.support.can_upgrade(owner,target,selected):
			credits[owner]-=3
			m.support.upgrade_edition(owner,target,selected)
func record_play(owner: int, combo: Dictionary, extension := false) -> void:
	if extension: recap.extensions[owner] += 1
	recap.plays[owner] += 1
	recap.families[owner][combo.kind] = int(recap.families[owner].get(combo.kind,0))+1
	if combo.gain>recap.best[owner].get("gain",-1): recap.best[owner] = {"name":combo.name,"gain":combo.gain}
	for event in combo.get("support_events",[]):
		var id: int = event.id
		recap.jokers[owner][id] = int(recap.jokers[owner].get(id,0))+int(event.get("amount",0))
func finalize(m) -> void:
	if not enabled or recorded: return
	recorded = true
	m.profile.ensure_loaded()
	new_record = m.scores[0]>m.profile.best_total
	earned_backs = m.profile.finish(m,recap)
func draw_recap(g,m) -> void:
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color("080e12"))
	g.menu_frame(Rect2(100,75,1240,790))
	g.label_at(Vector2(145,135),"RUN RECAP"+(" / STAGE %d" % m.run.stage if m.run.enabled else "")+(" / NEW SCORE RECORD!" if new_record else ""),30,g.ORANGE)
	for owner in 2:
		var x := 150+owner*600
		g.label_at(Vector2(x,210),"YOU" if owner==0 else "CPU",28,g.INK)
		g.label_at(Vector2(x,255),"TOTAL: %d / PLAYS: %d / DRAWS: %d" % [m.scores[owner],recap.plays[owner],recap.draws[owner]],17,g.INK)
		g.label_at(Vector2(x,310),"BEST PLAY",19,g.ORANGE)
		g.label_at(Vector2(x,345),str(recap.best[owner].get("name","NO SCORING PLAY")),18,g.INK)
		g.label_at(Vector2(x,380),"+%d POINTS" % recap.best[owner].get("gain",0),22,g.INK)
		var best := -1
		for id in recap.jokers[owner]:
			if best<0 or recap.jokers[owner][id]>recap.jokers[owner][best]: best = id
		g.label_at(Vector2(x,440),"TOP JOKER / DIRECT POINTS",18,g.ORANGE)
		if best>=0 and recap.jokers[owner][best]>0:
			g.label_at(Vector2(x,475),m.support.DATA[best][1]+" / +%d" % recap.jokers[owner][best],18,g.INK)
			m.support.card(g,m,best,Rect2(x+390,300,120,175),owner,false)
		else: g.label_at(Vector2(x,475),"NO DIRECT JOKER BONUS",17,g.MUTED)
		g.label_at(Vector2(x,520),"FAMILIES PLAYED: %d / 6" % recap.families[owner].size(),18,g.INK)
		var row := 0
		for family in recap.families[owner]:
			g.label_at(Vector2(x,550+row*24),m.FAMILY_NAMES[family]+" / %d" % recap.families[owner][family],14,g.MUTED)
			row += 1
	g.label_at(Vector2(150,725),"NEW BACKS: "+(", ".join(earned_backs) if not earned_backs.is_empty() else "None this run. See Card Backs for challenges."),16,g.ORANGE)
	g.button(Rect2(350,780,300,50),"CARD BACKS")
	g.button(Rect2(790,780,300,50),"BACK TO RESULTS")
func tick(g, delta: float) -> void:
	credit_bounce = maxf(0,credit_bounce-delta)
	if credits[0]!=displayed_credits:
		if displayed_credits>=0: credit_bounce = 0.65
		displayed_credits = credits[0]
	upgrade_flash = maxf(0,upgrade_flash-delta)
	if pack_kind<0: return
	var previous := pack_age
	pack_age += delta
	if previous<0.3 and pack_age>=0.3: g.audio.play("BL_crumple1",-23)
	if previous<0.65 and pack_age>=0.65: g.audio.play("BL_crumple2",-22)
	if previous<1.0 and pack_age>=1.0:
		g.audio.play("BL_magic_crumple",-20)
		g.audio.play("BL_whoosh_long",-26)
		g.audio.play("DSBAREXP",-26)
		if pack_tier==2: g.audio.play("BL_gong",-24)
	for i in pack_choices.size():
		if previous<reveal_at(i) and pack_age>=reveal_at(i):
			var key: String = "BL_polychrome1" if pack_tier==2 else "BL_holo1" if pack_tier==1 else "BL_foil1"
			if pack_kind==1: key = {2:"BL_gold_seal",4:"BL_holo1",8:"BL_negative"}.get(int(pack_choices[i]),key)
			g.audio.play(key,-23)
			g.audio.play("BL_card3",-24)
func draw_pack_opening(g,m) -> void:
	var t := pack_age
	var color: Color = TIER_COLORS[pack_tier]
	var center := Vector2(720,365)
	preload("res://scripts/presentation_fx.gd").vortex(g,center,220,t,TIER_COLORS[pack_tier],maxf(0,1-t/3.5))
	if t<1.5:
		var split := maxf(0,t-1.0)*420
		var shake := sin(t*65)*minf(t*9,8) if t<1.0 else 0.0
		var texture: Texture2D = PACK_ART[pack_kind][pack_tier]
		if t<1.0:
			draw_pack_art(g,Rect2(center+Vector2(-120+shake,-180),Vector2(240,360)),pack_kind,pack_tier)
		else:
			for half in 2:
				var direction := -1 if half==0 else 1
				var rect := Rect2(center+Vector2(-120+half*120+direction*split,-180+split*0.12),Vector2(120,360))
				g.draw_rect(rect,Color.BLACK)
				g.draw_texture_rect_region(texture,rect,Rect2(Vector2(half*texture.get_width()/2.0,0),Vector2(texture.get_width()/2.0,texture.get_height())))
	if t>=1.0:
		var age := t-1.0
		for spark in 36+pack_tier*20:
			var direction := Vector2.from_angle(spark*2.39996)
			var pos := center+direction*(60+age*(100+spark%7*25))+Vector2(0,age*age*45)
			g.draw_rect(Rect2(pos,Vector2(3+spark%3,3+spark%3)),Color(color,maxf(0,1-age/2.5)))
		if age<0.5: g.draw_arc(center,30+age*370,0,TAU,60,Color(color,1-age*2),4)

func pack_reason(m, kind: int, tier := 0) -> String:
	m.profile.ensure_loaded()
	if m.run.enabled and tier>0 and m.profile.highest_stage<[1,2,4][tier]: return "Reach stage %d to permanently unlock %s packs." % [[1,2,4][tier],TIER_NAMES[tier]]
	if kind in packs_bought: return "Already purchased here. Available again in the next round's shop."
	if kind==1 and m.support.slots[0].is_empty(): return "You need an owned Joker to receive an edition."
	var cost := pack_cost(kind,tier)
	if credits[0]<cost: return "Need %d credits; you have %d." % [cost,credits[0]]
	return ""
func pack_description(kind: int) -> String:
	return ["Reveal three random Jokers and keep ONE. If your slots are full, trade an owned Joker for your choice. The others are discarded. Your pick stays for this match.","Upgrade a Joker you already own. Choose one bonus effect, pick your Joker, then preview and confirm the change. Repeat the SAME edition to strengthen it: 100%, 150%, 175%, then 187.5% (four levels). A different edition replaces it at level 1. Keeps its normal ability and progress. No new slot.","Reveal three combo families and choose ONE. Every play or extension of that family earns +5 for the rest of this match. Stacks with your other family upgrades."][kind]+" One purchase per pack type per shop. Skipping an opened pack gives no refund."
func draw_pack_preview(g,m) -> void:
	g.draw_menu_backdrop()
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.8))
	g.menu_frame(Rect2(210,130,1020,680))
	var kind := preview_pack
	var cost := pack_cost(kind,preview_tier)
	var title: String = ["JOKER PACK","JOKER UPGRADE PACK","COMBO UPGRADE PACK"][kind]
	g.label_at(Vector2(250,190),title+" / "+TIER_NAMES[preview_tier],28,g.ORANGE)
	var lines: Array = [
		["Pay %d credits to reveal 3 random Jokers." % cost,"Choose ONE to keep for this match.",["Any rarity; common Jokers are more likely.","All offers are Uncommon or Rare.","Rare Jokers; occasional Legendary variants."][preview_tier],"You need a free Joker slot.","Sell an owned Joker first if your slots are full."],
		["Pay %d credits to reveal %d Joker upgrades." % [cost,[3,5,8][preview_tier]],"Choose a bonus, pick your Joker, preview and confirm.","That Joker keeps its normal ability.","Edition bonuses require this Joker to activate.","Replaces the old edition. Editions never stack."],
		["Pay %d credits to reveal 3 combo families." % cost,"Choose ONE family to upgrade.","Each play or extension of that family gains +%d." % (5*(preview_tier+1)),"Lasts for this match and stacks with upgrades.","Example: a 40-point March becomes %d points." % (40+5*(preview_tier+1))]
	][kind]
	for i in lines.size(): g.label_at(Vector2(250,290+i*35),lines[i],24,g.INK)
	g.label_at(Vector2(250,500),"Buy once per shop. Credits are separate from points.",22,g.MUTED)
	g.label_at(Vector2(250,535),"Skipping after opening loses the pack and its credits.",22,g.MUTED)
	draw_pack_art(g,Rect2(945,270,230,345),kind,preview_tier)
	for tier in 3:
		g.button(Rect2(250+tier*210,210,195,45),TIER_NAMES[tier]+(" *" if tier==preview_tier else ""))
		g.ui_help.offer(Rect2(250+tier*210,210,195,45),TIER_NAMES[tier]+" PACK","Preview this tier without spending credits. Price: %d credits. " % pack_cost(kind,tier)+pack_reason(m,kind,tier))
	var reason := pack_reason(m,kind,preview_tier)
	g.label_at(Vector2(250,635),reason if reason!="" else "Ready to open. You choose your reward after the reveal.",17,g.ORANGE)
	g.button(Rect2(250,700,280,60),"BACK TO SHOP")
	g.button(Rect2(860,700,320,60),"BUY & OPEN / %d CR" % cost,reason=="")
	g.ui_help.offer(Rect2(860,700,320,60),title,reason if reason!="" else pack_description(kind))

func draw(g,m) -> void:
	m.support.guide_links.clear()
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color(0.025,0.025,0.03,0.18))
	g.menu_frame(Rect2(65,45,1310,850))
	g.label_at(Vector2(105,105),"DEMON SHOP / "+("STAGE %d / " % m.run.stage if m.run.enabled else "")+"ROUND %d" % m.round_number,27,Color("f5f2e9"))
	g.label_at(Vector2(875,102),"YOU: %d CR / CPU: %d CR" % credits,22,Color("f5f2e9"))
	g.label_at(Vector2(105,140),message,20,Color("f5f2e9"))
	if pack_swap>=0:
		draw_pack_trade(g,m)
		return
	if pack_kind<0:
		draw_spacious_shop(g,m)
		if preview_pack>=0: draw_pack_preview(g,m)
		return
	if pack_kind>=0:
		g.label_at(Vector2(105,185),("JOKER UPGRADE / "+Editions.DATA[apply_edition][0] if apply_edition>=0 else ["JOKER CRATE / CHOOSE ONE","STEP 1 / CHOOSE A JOKER UPGRADE","COMBO UPGRADE / CHOOSE A FAMILY"][pack_kind]),26,Color("f5f2e9"))
		for i in (0 if apply_edition>=0 else pack_choices.size()):
			if pack_age<1.35: continue
			var box := pack_box(i)
			if pack_age<reveal_at(i):
				g.draw_rect(box,Color("302323"))
				m.centered_at(g,"?",box.get_center(),62,g.ORANGE)
				continue
			preload("res://scripts/presentation_fx.gd").reveal(g,box,pack_age-reveal_at(i),TIER_COLORS[pack_tier],pack_tier==2)
			if pack_kind==0: m.support.card(g,m,pack_choices[i].id,box,-1,true,pack_choices[i].edition)
			else:
				g.button(box,"")
				if pack_kind==1:
					preload("res://scripts/hellatro_ui.gd").panel(g,box,Color(Editions.DATA[pack_choices[i]][2]).darkened(0.77),Color(Editions.DATA[pack_choices[i]][2]))
					Editions.surface(g,box,int(pack_choices[i]),g.clock)
					Editions.draw(g,box,int(pack_choices[i]),g.clock)
					m.centered_at(g,Editions.DATA[pack_choices[i]][0],box.get_center()-Vector2(0,22),26,Color(Editions.DATA[pack_choices[i]][2]))
					var summary: String = ["","Extension: +3","30% extra, max +6","+2/new card, max +6","Change family: +4","While behind: +4","+2/Fire card, max +6","Exactly 2 cards: +4","4+ new cards: +6"][pack_choices[i]]
					m.centered_at(g,summary,box.get_center()+Vector2(0,10),24,g.INK)
					m.centered_at(g,"WHEN YOUR JOKER ACTIVATES",box.get_center()+Vector2(0,42),18,g.MUTED)
					g.ui_help.offer(box,Editions.DATA[pack_choices[i]][0],Editions.DATA[pack_choices[i]][1])
				else:
					preload("res://scripts/hellatro_ui.gd").combo_reward(g,m,box,pack_choices[i],5*(pack_tier+1))
					g.ui_help.offer(box,m.FAMILY_NAMES[pack_choices[i]],m.FAMILY_HELP[pack_choices[i]]+" Every play or extension gains +%d for this match. Stacks with earlier upgrades. Choose this OR one of the other two rewards." % (5*(pack_tier+1)))
		if apply_edition>=0:
			g.label_at(Vector2(150,245),"STEP 2 / CHOOSE YOUR JOKER",28,g.ORANGE)
			g.label_at(Vector2(150,285),"Selected upgrade: "+Editions.DATA[apply_edition][0],23,g.INK)
			draw_wrapped(g,Editions.DATA[apply_edition][1],Vector2(150,330),920,19)
			g.label_at(Vector2(150,405),"Your Joker keeps its ability. Preview the change before applying.",18,g.MUTED)
		if pack_age<3.5: draw_pack_opening(g,m)
		g.button(Rect2(800,825,235,55),"SKIP PACK")
	if apply_edition>=0: g.label_at(Vector2(105,455),"YOUR JOKERS / %d OF %d SLOTS" % [m.support.slots[0].size(),m.slot_limit()],22,g.ORANGE)
	for i in (m.support.slots[0].size() if apply_edition>=0 else 0):
		var id: int = m.support.slots[0][i]
		m.support.card(g,m,id,Rect2(110+i*230,475,160,225),0)
		if apply_edition>=0:
			g.draw_rect(Rect2(107+i*230,472,166,231),Color(1,0.8,0.3,0.6+0.3*sin(g.clock*4)),false,3)
		if pack_kind<0 or apply_edition>=0:
			var action_rect := Rect2(105+i*230,715,200,48)
			g.button(action_rect,"PREVIEW UPGRADE" if apply_edition>=0 else "SELL / %d CR" % sale_price(m,id,0))
			g.ui_help.offer(action_rect,"PREVIEW UPGRADE" if apply_edition>=0 else "SELL JOKER",("Apply "+Editions.DATA[apply_edition][0]+": "+Editions.DATA[apply_edition][1]+" Repeat the same edition to strengthen it, up to level 4. A different edition replaces the old one." if apply_edition>=0 else "Remove "+m.support.DATA[id][1]+" and gain %d credits. Frees a slot. Its edition and accumulated Joker progress are lost." % sale_price(m,id,0)))
	if pack_kind<0: g.button(Rect2(1060,745,265,65),"ENTER ROUND")
	g.button(PACK_MENU_RECT,"MAIN MENU")
	g.label_at(Vector2(105,855),"Repeat editions: 4 levels with diminishing gains. Different editions replace.",15,Color("f5f2e9"))
	g.ui_help.offer(Rect2(1055,190,265,60),"REROLL SHOP OFFERS","Replace the three Joker offers. Does not change owned Jokers or reset purchased packs. Costs %d credits now; the next reroll costs %d." % [2+rerolls,3+rerolls])
	g.ui_help.offer(Rect2(1060,745,265,65),"ENTER ROUND","Leave the shop and start the round. Unspent credits carry over. Shop stock and pack availability refresh next round.")
	g.ui_help.offer(Rect2(800,825,235,55),"SKIP PACK","Discard this opened pack without taking a reward. Credits are not refunded; this pack type remains purchased until next round.")
	if upgrade_flash>0 and upgraded_id>=0:
		var tint := Color("ffda68")
		g.draw_rect(Rect2(250,150,940,80),Color("182b22"))
		m.centered_at(g,m.support.DATA[upgraded_id][1]+" UPGRADED!",Vector2(720,200),26,tint)
		for spark in 24:
			var point := Vector2(720,190)+Vector2.from_angle(spark*TAU/24)*(30+(3.0-upgrade_flash)*140)
			g.draw_rect(Rect2(point,Vector2(5,5)),Color(tint,upgrade_flash/3.0))
	if preview_pack>=0: draw_pack_preview(g,m)
	if upgrade_target>=0 and apply_edition>=0:
		draw_upgrade_preview(g,m)
		if replace_warning: draw_replace_warning(g,m)
func handle(g,m,event: InputEvent) -> void:
	if pack_swap>=0:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: pack_swap=-1
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(440,740,350,55).has_point(event.position): pack_swap=-1
			else:
				for i in m.support.slots[0].size():
					if Rect2(410+i*180,580,150,55).has_point(event.position):
						if trade_pack_joker(m,0,pack_choices[pack_swap],i):
							pack_swap=-1; pack_kind=-1
							message="Joker trade complete."
							g.audio.play("DSGETPOW",-18)
		return
	if replace_warning and upgrade_target>=0 and apply_edition>=0:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: replace_warning = false
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(290,725,330,55).has_point(event.position): replace_warning = false
			elif Rect2(820,725,330,55).has_point(event.position):
				if confirm_upgrade(m): g.audio.play("DSGETPOW",-14)
		return
	if upgrade_target>=0 and apply_edition>=0:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: upgrade_target = -1
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(270,765,330,55).has_point(event.position): upgrade_target = -1
			elif Rect2(840,765,330,55).has_point(event.position):
				if m.support.edition_of(0,upgrade_target)>0 and m.support.edition_of(0,upgrade_target)!=apply_edition: replace_warning = true
				elif confirm_upgrade(m): g.audio.play("DSGETPOW",-14)
		return
	if preview_pack>=0:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: preview_pack = -1
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for tier in 3:
				if Rect2(250+tier*210,210,195,45).has_point(event.position): preview_tier = tier; return
			if Rect2(250,700,280,60).has_point(event.position): preview_pack = -1
			elif Rect2(860,700,320,60).has_point(event.position) and pack_reason(m,preview_pack,preview_tier)=="":
				if open_pack(m,preview_pack,preview_tier):
					preview_pack = -1
					g.audio.play("BL_crumpleLong1",-19)
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		g.frontend.open(g)
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT): return
	var p: Vector2 = event.position
	if pack_kind>=0 and PACK_MENU_RECT.has_point(p):
		g.frontend.open(g)
		return
	for link in m.support.guide_links:
		if link.has_point(p):
			m.guide = true
			m.guide_page = 6
			return
	if pack_kind>=0:
		if Rect2(800,825,235,55).has_point(p): pack_kind = -1; apply_edition = -1; return
		for i in pack_choices.size():
			if pack_box(i).has_point(p):
				if choose_pack(m,i): g.audio.play("DSGETPOW",-18)
		if apply_edition>=0:
			for i in m.support.slots[0].size():
				if Rect2(105+i*230,715,200,48).has_point(p) or Rect2(110+i*230,475,160,225).has_point(p):
					upgrade_target = m.support.slots[0][i]
		return
	if pack_kind<0:
		handle_spacious_shop(g,m,p)
		return

func draw_wrapped(g, text: String, origin: Vector2, width: float, size: int) -> void:
	var line := ""
	var y := 0
	for word in text.split(" "):
		if g.font.get_string_size(line+word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			g.label_at(origin+Vector2(0,y),line,size,g.INK)
			y += size+7
			line = ""
		line += word+" "
	g.label_at(origin+Vector2(0,y),line,size,g.INK)

func confirm_upgrade(m) -> bool:
	if apply_edition<1 or upgrade_target<0 or not m.support.has(0,upgrade_target): return false
	if not m.support.can_upgrade(0,upgrade_target,apply_edition): return false
	replace_warning = false
	m.support.upgrade_edition(0,upgrade_target,apply_edition)
	upgraded_id = upgrade_target
	upgrade_flash = 3.0
	message = m.support.DATA[upgrade_target][1]+" upgraded with "+Editions.DATA[apply_edition][0]+" / level %d!" % m.support.edition_level(0,upgrade_target)
	upgrade_target = -1
	apply_edition = -1
	pack_kind = -1
	return true

func draw_upgrade_preview(g,m) -> void:
	g.draw_menu_backdrop()
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.9))
	g.menu_frame(Rect2(210,70,1020,800))
	m.centered_at(g,"STEP 3 / PREVIEW YOUR JOKER UPGRADE",Vector2(720,125),25,g.ORANGE)
	var old: int = m.support.edition_of(0,upgrade_target)
	var same: bool=old==apply_edition
	var current: int=m.support.edition_level(0,upgrade_target)
	var next_level: int=current+1 if same else 1
	m.centered_at(g,"BEFORE / "+Editions.DATA[old][0]+" / L%d" % current,Vector2(450,173),18,g.MUTED)
	m.centered_at(g,"AFTER / "+Editions.DATA[apply_edition][0]+" / L%d" % mini(4,next_level),Vector2(990,173),18,Color(Editions.DATA[apply_edition][2]))
	m.support.card(g,m,upgrade_target,Rect2(355,195,190,265),0,false,old)
	m.support.card(g,m,upgrade_target,Rect2(895,195,190,265),0,false,apply_edition,mini(4,next_level))
	m.centered_at(g,">>>",Vector2(720,335),40,g.ORANGE)
	draw_wrapped(g,"KEEPS ITS ABILITY: "+m.support.DATA[upgrade_target][2],Vector2(260,500),920,17)
	draw_wrapped(g,"BASE EFFECT: "+Editions.DATA[apply_edition][1],Vector2(260,600),920,17)
	var notice: String=("Level %d -> %d / %.1f%% strength. Rounded up. Normal ability unchanged." % [current,mini(4,next_level),100*m.support.edition_strength(mini(4,next_level))]) if same else ("Replaces "+Editions.DATA[old][0]+" at level 1. The old bonus is removed." if old>0 else "Adds a level 1 bonus. No new Joker or slot; no extra charge.")
	if upgrade_target==22 and apply_edition==2 and not same:
		g.label_at(Vector2(260,690),"Every third scoring play: +20 becomes +26.",19,Color("ffda68"))
	g.label_at(Vector2(260,730),notice,16,g.ORANGE)
	g.button(Rect2(270,765,330,55),"CHOOSE ANOTHER JOKER")
	g.button(Rect2(840,765,330,55),"MAX LEVEL" if not m.support.can_upgrade(0,upgrade_target,apply_edition) else "CONFIRM UPGRADE",m.support.can_upgrade(0,upgrade_target,apply_edition))
	g.ui_help.offer(Rect2(840,765,330,55),"CONFIRM UPGRADE","Repeat the same edition for diminishing extra strength, up to level 4. A different edition replaces the old bonus at level 1. No extra charge.")
	g.ui_help.offer(Rect2(270,765,330,55),"CHOOSE ANOTHER JOKER","Return to your Jokers without applying or losing the chosen upgrade.")

func replacement_effect(id: int, edition: int) -> String:
	if id==22:
		if edition==2: return "+6 whenever Barrel explodes. Total explosion bonus: +26."
		if edition==5: return "+4 when Barrel explodes ONLY if you were behind before the play. Total: +24 when behind; otherwise +20."
	return Editions.DATA[edition][1]

func draw_replace_warning(g,m) -> void:
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.85))
	g.menu_frame(Rect2(230,150,980,680))
	var old: int = m.support.edition_of(0,upgrade_target)
	m.centered_at(g,"REPLACE "+Editions.DATA[old][0]+"?",Vector2(720,210),30,g.ORANGE)
	g.label_at(Vector2(280,265),"YOU LOSE / "+Editions.DATA[old][0],22,Color("ff8f83"))
	draw_wrapped(g,replacement_effect(upgrade_target,old),Vector2(280,303),880,19)
	g.label_at(Vector2(280,400),"YOU GAIN / "+Editions.DATA[apply_edition][0],22,Color("9de5ed"))
	draw_wrapped(g,replacement_effect(upgrade_target,apply_edition),Vector2(280,438),880,19)
	g.label_at(Vector2(280,550),"YOU KEEP / NORMAL ABILITY AND CURRENT PROGRESS",18,g.ORANGE)
	if upgrade_target==22:
		var charge: int = int(m.support.stats[0].get("barrel",0))%3
		draw_wrapped(g,"Barrel still adds +20 every third scoring play. Charge stays %d/3: %d scoring play(s) until the next explosion. Draw/pass does not charge it." % [charge,3-charge],Vector2(280,586),880,18)
	else:
		draw_wrapped(g,"Your Joker keeps its normal ability and accumulated progress. Only its edition changes. The old edition bonus is removed; no extra credits are charged.",Vector2(280,586),880,18)
	g.button(Rect2(290,725,330,55),"KEEP "+Editions.DATA[old][0])
	g.button(Rect2(820,725,330,55),"REPLACE WITH "+Editions.DATA[apply_edition][0])
	g.ui_help.offer(Rect2(290,725,330,55),"KEEP CURRENT EDITION","Return to the preview without changing your Joker. You can choose another Joker for the new upgrade.")
	g.ui_help.offer(Rect2(820,725,330,55),"REPLACE EDITION","Remove the old edition and apply the new one. Your Joker's ability and progress stay unchanged.")

func owned_box(i: int) -> Rect2:
	return Rect2(360+i*195,180,150,205)
func stock_box(i: int) -> Rect2:
	return Rect2(355+i*325,465,255,320)
func stock_action(i: int) -> Rect2:
	return Rect2(355+i*325,800,255,55)
func draw_spacious_shop(g,m) -> void:
	# A stable sidebar and one large row of purchases keep the shop readable.
	preload("res://scripts/hellatro_ui.gd").panel(g,Rect2(85,165,235,705),Color("303237"),Color("62656b"))
	var ui = preload("res://scripts/hellatro_ui.gd")
	ui.panel(g,Rect2(98,178,209,139),Color("352b17"),Color("987338"))
	ui.text(g,Vector2(113,209),"YOUR CREDITS",23,Color("ffe3a1"))
	var bounce := sin(credit_bounce/0.65*PI)*0.065
	g.draw_set_transform(Vector2(200,257),sin(g.clock*1.8)*0.006,Vector2.ONE*(1+bounce))
	var value := "%d CR" % credits[0]
	var origin := Vector2(-g.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,46).x/2,7)
	g.draw_string_outline(g.font,origin+Vector2(0,3),value,HORIZONTAL_ALIGNMENT_LEFT,-1,46,3,Color("402810"))
	g.draw_string(g.font,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,46,Color("ffdc65"))
	g.draw_set_transform(Vector2.ZERO)
	for spark in 3:
		var x := 118+fposmod(g.clock*13+spark*59,165)
		var y := 225+sin(g.clock*1.4+spark*2.0)*8
		var alpha := pow(maxf(0,sin(g.clock*2+spark*2.5)),5)*0.6
		g.draw_line(Vector2(x-2,y),Vector2(x+2,y),Color(1,0.9,0.45,alpha),1)
		g.draw_line(Vector2(x,y-2),Vector2(x,y+2),Color(1,0.9,0.45,alpha),1)
	ui.text(g,Vector2(115,299),"CPU: %d CR" % credits[1],21,Color("c6b991"))
	ui.action_button(g,Rect2(105,335,195,60),"JOKERS",Color("9857c4") if shop_tab==0 else Color("604572"),shop_tab==0)
	ui.action_button(g,Rect2(105,410,195,60),"PACKS",Color("269ab7") if shop_tab==1 else Color("315d72"),shop_tab==1)
	ui.action_button(g,Rect2(105,510,195,65),"REROLL / %d CR" % (2+rerolls),Color("b78b2d"),false,shop_tab==0 and credits[0]>=2+rerolls)
	g.ui_help.offer(Rect2(105,510,195,65),"REROLL JOKERS","Replace the three shop Jokers for %d credits. Packs and your owned Jokers stay." % (2+rerolls))
	ui.action_button(g,Rect2(105,680,195,75),"ENTER ROUND",Color("d74f43"),false,true,true)
	ui.action_button(g,Rect2(105,780,195,55),"MAIN MENU",Color("bd7a28"))
	g.label_at(Vector2(355,172),"YOUR JOKERS  /  %d OF %d" % [m.support.slots[0].size(),m.slot_limit()],24,g.ORANGE)
	for i in 5:
		var box := owned_box(i)
		if i<m.support.slots[0].size():
			var id: int = m.support.slots[0][i]
			m.support.card(g,m,id,box,0)
			g.button(Rect2(box.position.x-3,397,156,40),"SELL / %d CR" % sale_price(m,id,0))
			g.ui_help.offer(Rect2(box.position.x-3,397,156,40),"SELL JOKER","Gain %d credits. Removes this Joker, its edition and stored progress." % sale_price(m,id,0))
		else:
			g.draw_style_box(m.card_style(false),box)
			m.centered_at(g,"EMPTY" if i<m.slot_limit() else "LOCKED",box.get_center(),22,g.MUTED)
	if shop_tab==0:
		for i in offers.size():
			var item: Dictionary = offers[i]
			m.support.card(g,m,item.id,stock_box(i),-1,true,item.edition)
			g.button(stock_action(i),"SOLD" if item.sold else "BUY / %d CR" % item.price,not item.sold)
			g.ui_help.offer(stock_action(i),m.support.DATA[item.id][1],m.support.DATA[item.id][2]+" Price: %d credits. Requires a free Joker slot." % item.price)
	else:
		for kind in 3:
			var box := stock_box(kind)
			var bought: bool = kind in packs_bought
			g.draw_style_box(m.card_style(false),box)
			draw_pack_art(g,Rect2(box.position+Vector2(24,8),Vector2(207,285)),kind,0)
			g.button(stock_action(kind),"PURCHASED" if bought else "INSPECT / %d CR" % pack_cost(kind,0),not bought)
			g.label_at(Vector2(box.position.x,887),["New Joker","Upgrade your Joker","Upgrade a combo"][kind],23,g.INK)
			g.ui_help.offer(box,["JOKER PACK","JOKER UPGRADE","COMBO UPGRADE"][kind],pack_description(kind)+" Choose Standard, Rare or Legendary before buying.")
func handle_spacious_shop(g,m,p: Vector2) -> void:
	if Rect2(105,335,195,60).has_point(p): shop_tab=0; g.audio.play("BL_button",-23); return
	if Rect2(105,410,195,60).has_point(p): shop_tab=1; g.audio.play("BL_button",-23); return
	if Rect2(105,510,195,65).has_point(p) and shop_tab==0:
		if reroll(m): g.audio.play("BL_cardFan2",-22)
		return
	if Rect2(105,680,195,75).has_point(p): finish(m); return
	if Rect2(105,780,195,55).has_point(p): g.frontend.open(g); return
	for i in m.support.slots[0].size():
		var box := owned_box(i)
		if Rect2(box.position.x-3,397,156,40).has_point(p):
			var id: int = m.support.slots[0][i]
			var path := "res://assets/jokers/"+str(m.support.DATA[m.support.base_id(id)][0])+".png"
			var portrait: Texture2D = load(path) if ResourceLoader.exists(path) else null
			if sell(m,0,i):
				g.presentation_fx.sell_portrait(portrait,box.get_center())
				g.audio.play("BL_coin3",-22)
			return
	for i in 3:
		if stock_box(i).has_point(p) or stock_action(i).has_point(p):
			if shop_tab==0:
				if buy(m,i): g.audio.play("BL_coin1",-22)
			elif not i in packs_bought: preview_pack=i; preview_tier=0
			return

func trade_pack_joker(m, owner: int, item: Dictionary, slot: int) -> bool:
	if slot<0 or slot>=m.support.slots[owner].size() or m.support.owned_family(owner,item.id): return false
	var before: int=credits[owner]
	if not sell(m,owner,slot): return false
	credits[owner]=before # A trade gives no sale payout.
	m.support.slots[owner].insert(slot,item.id)
	m.support.editions[owner][item.id]=item.edition
	m.hint_signature=""
	return true

func draw_pack_trade(g,m) -> void:
	var item: Dictionary=pack_choices[pack_swap]
	g.label_at(Vector2(105,190),"KEEP THIS JOKER / CHOOSE WHO TO TRADE",27,g.INK)
	m.support.card(g,m,item.id,Rect2(130,240,220,310),-1,false,item.edition)
	g.label_at(Vector2(410,245),"YOUR SLOTS ARE FULL",26,g.INK)
	draw_wrapped(g,"Trade one owned Joker for the reward on the left. Its old edition and progress are lost. No extra cost and no sale refund.",Vector2(410,280),850,21)
	for i in m.support.slots[0].size():
		m.support.card(g,m,m.support.slots[0][i],Rect2(410+i*180,350,150,210),0)
		g.button(Rect2(410+i*180,580,150,55),"TRADE THIS")
	g.button(Rect2(440,740,350,55),"BACK TO PACK CHOICES")
