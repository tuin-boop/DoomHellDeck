extends RefCounted
const Meld = preload("res://scripts/hell_meld.gd")
const UI = preload("res://scripts/hellatro_ui.gd")
const TABLE := Rect2(440,354,805,184)
const ACTION := Rect2(360,748,260,52)
const HINT := Rect2(635,748,180,52)
const NEXT := Rect2(1110,850,265,48)
var sandbox
var progress_path := "user://hellatro_training.cfg"
var index := 0
var completed := {}
var selected: Array = []
var feedback := ""
var done := false
var launch_after := false
var phase := 0
var sorts := {}
var press_card := -1
var press_point := Vector2.ZERO
var dragging := false
var was_selected := false
var nav_first := 0
var effects: Array = []
var sounds: Array = []
var lesson_age := 0.0
var score_age := 99.0
var score_gain := 0
var burst_age := 99.0
var cosmetic_rng := RandomNumberGenerator.new()

func open(g, launch := false) -> void:
	cosmetic_rng.randomize()
	launch_after=launch
	index=0
	completed.clear()
	var config:=ConfigFile.new()
	if config.load(progress_path)==OK:
		var ids: Array=config.get_value("training","completed",[])
		for chapter in LESSONS.size():
			if LESSONS[chapter].id in ids: completed[chapter]=true
		index=clampi(int(config.get_value("training","chapter",0)),0,LESSONS.size()-1)
	setup()
	g.modal="guided_tutorial"

func save_progress() -> void:
	var ids: Array=[]
	for chapter in completed:
		if chapter>=0 and chapter<LESSONS.size(): ids.append(LESSONS[chapter].id)
	var config:=ConfigFile.new()
	config.set_value("training","completed",ids)
	config.set_value("training","chapter",index)
	config.save(progress_path)

func setup() -> void:
	sandbox=Meld.new()
	sandbox.next_round()
	sandbox.run.enabled=false
	sandbox.support.pending=false
	sandbox.support.slots=[[],[]]
	sandbox.round_intro=false
	sandbox.modifier=-1
	sandbox.relic=-1
	sandbox.boss=-1
	sandbox.side=0
	sandbox.banner_age=99
	sandbox.draw_flights.clear()
	sandbox.flights.clear()
	sandbox.melds.clear()
	sandbox.progression.active=false
	sandbox.progression.enabled=true
	sandbox.progression.credits=[8,8]
	sandbox.stock=[1,2,5,15,0,6,8]
	var lesson: Dictionary=LESSONS[index]
	sandbox.hands[0]=lesson.hand.duplicate()
	if not lesson.table.is_empty():
		var combo: Dictionary=sandbox.pattern(lesson.table)
		combo.ids=lesson.table.duplicate()
		combo.starter=1
		sandbox.melds=[combo]
	if lesson.has("joker"): sandbox.support.slots[0]=[int(lesson.joker)]
	if lesson.has("boss"): sandbox.boss=int(lesson.boss)
	if lesson.id=="tax": sandbox.mutation_last[0]="set"
	if lesson.kind=="edition":
		sandbox.support.editions[0][22]=2
		sandbox.support.edition_levels[0][22]=1
	if lesson.kind=="trade":
		sandbox.round_number=5
		sandbox.support.slots[0]=[22,2,13,1,5]
	if lesson.kind=="break": sandbox.round_scores[0]=25; sandbox.scores[0]=25
	selected.clear()
	sorts.clear()
	feedback=""
	phase=0
	press_card=-1
	dragging=false
	done=lesson.kind=="info"
	nav_first=clampi(index-3,0,maxi(0,LESSONS.size()-8))
	effects.clear()
	sounds.clear()
	lesson_age=0
	score_gain=0
	score_age=99
	burst_age=99
	for slot in sandbox.hands[0].size():
		flight("deal",sandbox.hands[0][slot],slot,Vector2(1250,950),card_rect(slot,sandbox.hands[0].size()).get_center(),slot*0.065)

func tick(delta: float, g=null) -> void:
	lesson_age+=delta
	burst_age+=delta
	score_age+=delta
	if sandbox!=null:
		sandbox.sort_age=minf(1,sandbox.sort_age+delta)
		sandbox.age+=delta
		sandbox.break_age+=delta
	for effect in effects:
		var previous: float=effect.age
		effect.age+=delta
		if previous<effect.duration and effect.age>=effect.duration and effect.kind in ["deal","place","draw"]:
			if g!=null: g.audio.play(effect.sound,1)
	effects=effects.filter(func(e): return e.age<e.duration+(0.16 if e.kind in ["deal","place","draw"] else 0.0))
	for sound in sounds:
		sound.delay-=delta
		if sound.delay<=0 and g!=null: g.audio.play(sound.key,sound.volume)
	sounds=sounds.filter(func(c): return c.delay>0)

func flight(kind: String, id: int, slot: int, origin: Vector2, destination: Vector2, delay := 0.0) -> void:
	effects.append({"kind":kind,"id":id,"slot":slot,"from":origin,"to":destination,"age":-delay,"duration":0.22 if kind in ["place","shift_table","shift_hand"] else 0.30,"sound":"BL_card1" if cosmetic_rng.randi_range(0,1)==0 else "BL_card3"})

func table_center(slot: int,count: int) -> Vector2:
	return Vector2(TABLE.get_center().x+(slot-(count-1)/2.0)*142,459)

func hidden_slot(slot: int, table := false) -> bool:
	return effects.any(func(e): return e.slot==slot and e.kind in (["place","shift_table"] if table else ["deal","draw","shift_hand"]))

func action_ready() -> bool:
	return effects.is_empty() and (score_gain==0 or score_age>=0.5)

func finish_step(g, message: String) -> void:
	done=true
	completed[index]=true
	save_progress()
	selected.clear()
	feedback=message
	if effects.is_empty(): g.audio.play("BL_highlight2",-17)
	else: sounds.append({"key":"BL_highlight2","delay":0.22+maxi(0,effects.size()-1)*0.08,"volume":-20})

func matches_goal(indices: Array, result: Dictionary) -> bool:
	var lesson: Dictionary=LESSONS[index]
	if result.is_empty() or indices.size()!=int(lesson.get("need",0)): return false
	if result.kind!=lesson.get("family",""): return false
	if lesson.has("name") and result.name!=lesson.name: return false
	if lesson.get("wild",false) and not indices.any(func(i): return sandbox.hands[0][i]==Meld.JOKER): return false
	return true

func attempt_play(g) -> void:
	if done: return
	var result: Dictionary=sandbox.evaluate(0,selected)
	if not matches_goal(selected,result):
		feedback="Not quite. Try a different selection, or click Show Me for a hint."
		g.audio.play("BL_cancel",-20)
		return
	var chosen: Array=selected.duplicate()
	chosen.sort()
	var count:=chosen.size()
	var old_hand: Array=sandbox.hands[0].duplicate()
	var old_table: Array=sandbox.melds[0].ids.duplicate() if not sandbox.melds.is_empty() else []
	var origin: Vector2=g.get_global_mouse_position()
	if sandbox.play(0,chosen,-1):
		effects.clear()
		for slot in old_table.size(): flight("shift_table",old_table[slot],slot,table_center(slot,old_table.size()),table_center(slot,old_table.size()+count))
		var new_slot:=0
		for old_slot in old_hand.size():
			if old_slot in chosen: continue
			flight("shift_hand",old_hand[old_slot],new_slot,card_rect(old_slot,old_hand.size()).get_center(),card_rect(new_slot,sandbox.hands[0].size()).get_center())
			new_slot+=1
		for slot in count:
			flight("place",old_hand[chosen[slot]],old_table.size()+slot,origin+Vector2(slot*22,0) if dragging else card_rect(chosen[slot],old_hand.size()).get_center(),table_center(old_table.size()+slot,old_table.size()+count),slot*0.08)
		score_gain=int(result.gain)
		score_age=-(0.22+(count-1)*0.08)
		for beat in count: sounds.append({"key":"BL_multhit1" if beat%2==0 else "BL_multhit2","delay":0.22+beat*0.08,"volume":-12})
		var replies := {
			"pair":"There's your first pair!",
			"extend":"That extra Imp did the trick.",
			"flush":"Three Energy cards, one Flush.",
			"march":"That's your 1, 2, 3.",
			"house":"Three Imps and two Pinkies. Full House!",
			"squad":"The squad's all here.",
			"apocalypse":"One of every type. That's Apocalypse.",
			"wild":"Romero filled in for the missing Imp.",
			"jokers":"The Cowboy added his bonus too.",
			"gate":"You extended, so the Gatekeeper took nothing.",
			"tax":"Different family. No tax this time.",
			"glutton":"Three new cards. No penalty."
		}
		finish_step(g,result.name+" / +%d points. " % result.gain+replies.get(LESSONS[index].id,"That's it!"))

func action(g) -> void:
	if not action_ready(): return
	var lesson: Dictionary=LESSONS[index]
	match lesson.kind:
		"play": attempt_play(g)
		"draw":
			var previous: Array=sandbox.hands[0].duplicate()
			var old_table: Array=sandbox.melds[0].ids.duplicate() if not sandbox.melds.is_empty() else []
			if not done and sandbox.draw_one(0):
				effects.clear()
				for slot in old_table.size(): flight("clear",old_table[slot],slot,table_center(slot,old_table.size()),Vector2(1450,480),slot*0.04)
				for slot in previous.size(): flight("shift_hand",previous[slot],slot,card_rect(slot,previous.size()).get_center(),card_rect(slot,sandbox.hands[0].size()).get_center())
				for slot in range(previous.size(),sandbox.hands[0].size()): flight("draw",sandbox.hands[0][slot],slot,Vector2(1320,620),card_rect(slot,sandbox.hands[0].size()).get_center(),(slot-previous.size())*0.12)
				finish_step(g,"You've got %d cards now. The table is clear, and it's the CPU's turn." % sandbox.hands[0].size())
		"sort":
			if sandbox.sort_age<0.75: return
			var mode: String="type" if sandbox.sort_mode=="value" else "value"
			sandbox.selected=selected.duplicate()
			sandbox.sort_hand(mode)
			selected=sandbox.selected.duplicate()
			sorts[mode]=true
			g.audio.play("BL_cardFan2",5)
			g.audio.play("BL_cardSlide1" if mode=="value" else "BL_cardSlide2",1)
			feedback="SORTED BY "+("VALUE" if mode=="value" else "DAMAGE TYPE")
			if sorts.size()==2: finish_step(g,"That's both ways to sort. Use whichever helps you see your next play.")
		"luck":
			var hits:=0
			for play in 8:
				if sandbox.support.score(sandbox,0,[0,0],{"gain":10,"kind":"set"},false,true).bonus==20: hits+=1
			finish_step(g,"He helped %d times out of 8. A fresh 25%% chance each time." % hits)
		"edition":
			if sandbox.support.edition_level(0,22)<4: sandbox.support.upgrade_edition(0,22,2)
			var level: int=sandbox.support.edition_level(0,22)
			feedback="Golden is now level %d: %.1f%% of its original bonus." % [level,100*sandbox.support.edition_strength(level)]
			if level>=3: finish_step(g,feedback)
		"pack":
			if phase==0:
				sandbox.progression.active=true
				if sandbox.progression.open_pack(sandbox,0):
					sandbox.progression.pack_age=5
					phase=1
					feedback="Pack open! Pick one Joker, then click Keep Selected."
			elif not selected.is_empty() and sandbox.progression.choose_pack(sandbox,selected[0]):
				phase=2
				finish_step(g,"That Joker is yours. You've still got %d credits left." % sandbox.progression.credits[0])
		"trade":
			if not done and sandbox.progression.trade_pack_joker(sandbox,0,{"id":44,"edition":0},0):
				finish_step(g,"Campfire Imps joins your crew. The Barrel is gone, and you still have five Jokers.")
		"break":
			var old_table: Array=sandbox.melds[0].ids.duplicate() if not sandbox.melds.is_empty() else []
			if not done and sandbox.break_table(0):
				burst_age=0
				for slot in old_table.size(): flight("clear",old_table[slot],slot,table_center(slot,old_table.size()),Vector2(1490,470+slot*25),slot*0.035)
				g.audio.play("DSBAREXP",-16)
				finish_step(g,"Table's clear! You've got 15 points left, and it's still your turn.")

func finish(g) -> void:
	completed[index]=true
	save_progress()
	selected.clear()
	dragging=false
	if launch_after: g.hell_meld.start(g)
	else: g.modal="home"

func jump(to: int) -> void:
	index=clampi(to,0,LESSONS.size()-1)
	setup()
	save_progress()

func card_rect(slot: int, count: int) -> Rect2:
	return Rect2(855-(count-1)*80+slot*160-73,555,146,162)

func handle(g,event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE: save_progress(); g.modal="home"; return
		if event.keycode==KEY_F8: g.radio.open(g); return
		if event.keycode==KEY_ENTER and done and action_ready():
			if index==LESSONS.size()-1: finish(g)
			else: completed[index]=true; jump(index+1)
			return
	if event is InputEventMouseMotion and press_card>=0:
		if event.position.distance_to(press_point)>8: dragging=true
		return
	if not event is InputEventMouseButton: return
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.position.x<295:
		nav_first=clampi(nav_first+(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1),0,maxi(0,LESSONS.size()-8))
		return
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	var pos: Vector2=event.position
	if not event.pressed:
		if press_card>=0:
			if dragging and TABLE.has_point(pos) and LESSONS[index].kind=="play": attempt_play(g)
			elif not dragging and was_selected: selected.erase(press_card)
		press_card=-1; dragging=false
		return
	if Rect2(1190,24,210,48).has_point(pos): save_progress(); g.modal="home"; return
	for row in mini(8,LESSONS.size()-nav_first):
		if Rect2(38,195+row*70,240,62).has_point(pos): jump(nav_first+row); return
	if Rect2(38,790,112,44).has_point(pos): nav_first=maxi(0,nav_first-8); return
	if Rect2(160,790,112,44).has_point(pos): nav_first=mini(maxi(0,LESSONS.size()-8),nav_first+8); return
	if Rect2(350,850,140,48).has_point(pos): jump(index-1); return
	if Rect2(500,850,140,48).has_point(pos): setup(); return
	if Rect2(650,850,180,48).has_point(pos):
		if index==LESSONS.size()-1: finish(g)
		else: jump(index+1)
		return
	if NEXT.has_point(pos) and done and action_ready():
		completed[index]=true
		if index==LESSONS.size()-1: finish(g)
		else: jump(index+1)
		return
	if ACTION.has_point(pos): action(g); return
	if HINT.has_point(pos) and LESSONS[index].kind=="play" and not done:
		for mask in range(1,1<<sandbox.hands[0].size()):
			var indices: Array=[]
			for i in sandbox.hands[0].size():
				if mask&(1<<i): indices.append(i)
			if matches_goal(indices,sandbox.evaluate(0,indices)):
				selected=indices; feedback="Try these cards. Drag them onto the table, or click Play Selection."; return
	if LESSONS[index].kind=="family":
		for i in 3:
			if Rect2(390+i*310,475,290,100).has_point(pos):
				var family: String=["run","type","team"][i]
				sandbox.upgrades[0][family]=1
				finish_step(g,sandbox.FAMILY_NAMES[family]+" will give you an extra 5 points on matching plays from now on.")
		return
	if LESSONS[index].kind=="quiz":
		if Rect2(520,495,260,90).has_point(pos): finish_step(g,"You win! Three rounds beats two. Total points only settle a tie in round wins.")
		elif Rect2(810,495,260,90).has_point(pos): feedback="Look at the round wins first. Who has more?"
		return
	if not effects.is_empty() or (LESSONS[index].kind=="sort" and sandbox.sort_age<0.75): return
	var count: int=sandbox.progression.pack_choices.size() if LESSONS[index].kind=="pack" and phase==1 else sandbox.hands[0].size()
	for i in range(count-1,-1,-1):
		if card_rect(i,count).has_point(pos):
			was_selected=selected.has(i)
			if not was_selected:
				if LESSONS[index].kind=="pack": selected.clear()
				selected.append(i)
			press_card=i; press_point=pos
			if LESSONS[index].kind=="inspect" and sandbox.hands[0][i]==0: finish_step(g,"That's the Imp: value 1, Fire. You'll use those details to find combos.")
			return

func draw(g) -> void:
	g.ui_help.reset()
	UI.panel(g,Rect2(26,90,265,820),Color("303237"),Color("62656b"))
	UI.panel(g,Rect2(310,90,1105,820),Color(0.08,0.12,0.14,0.76),Color("536a71"))
	g.label_at(Vector2(34,57),"HELLATRO / HOW TO PLAY",32,g.INK)
	g.button(Rect2(1190,24,210,48),"BACK TO MENU")
	g.label_at(Vector2(44,130),"CHAPTERS",25,g.INK)
	g.label_at(Vector2(44,166),"%d / %d finished" % [completed.size(),LESSONS.size()],20,g.MUTED)
	for row in mini(8,LESSONS.size()-nav_first):
		var chapter:=nav_first+row
		var rect:=Rect2(38,195+row*70,240,62)
		UI.panel(g,rect,Color("52406d") if chapter==index else Color("272b32"),Color("bd9ce7") if chapter==index else Color("555d67"))
		UI.wrap_text(g,("+ " if completed.has(chapter) else "")+str(chapter+1)+". "+LESSONS[chapter].title,rect.position+Vector2(12,24),216,20,g.INK)
	g.button(Rect2(38,790,112,44),"EARLIER")
	g.button(Rect2(160,790,112,44),"LATER")
	g.label_at(Vector2(44,875),"Scroll to browse",17,g.MUTED)
	var lesson: Dictionary=LESSONS[index]
	g.label_at(Vector2(345,140),"%02d / %s" % [index+1,lesson.title.to_upper()],30,g.INK)
	UI.wrap_text(g,lesson.body,Vector2(345,182),1020,25,g.INK)
	UI.panel(g,Rect2(335,280,1060,65),Color("293c41"),Color("7ab9bd"))
	UI.wrap_text(g,"That's it. Click Next when you're ready." if done and lesson.kind!="info" else "Try this: "+lesson.goal,Vector2(350,307),1025,21,Color("a5e5d8") if done else Color("ffe1a0"))
	if lesson.kind=="info":
		var details: Array=lesson.get("details",[])
		for i in details.size():
			UI.panel(g,Rect2(350,385+i*82,1020,70),Color("29343d"),Color("586773"))
			UI.wrap_text(g,details[i],Vector2(368,414+i*82),980,23,g.INK)
	elif lesson.kind in ["luck","edition","trade"]:
		var ids: Array=sandbox.support.slots[0]
		for i in ids.size():
			sandbox.support.card(g,sandbox,ids[i],Rect2(755,380,200,285) if ids.size()==1 else Rect2(445+i*175,390,150,230),0)
		if lesson.kind=="edition":
			var level: int=sandbox.support.edition_level(0,22)
			g.label_at(Vector2(650,706),"GOLDEN / LEVEL %d / %.1f%%" % [level,100*sandbox.support.edition_strength(level)],22,Color("ffe1a0"))
		if lesson.kind=="trade":
			g.label_at(Vector2(450,680),"REWARD: CAMPFIRE IMPS / replaces the Barrel in the first slot",22,g.INK)
	elif lesson.kind=="family":
		for i in 3:
			g.button(Rect2(390+i*310,475,290,100),["MARCHES +5","TYPE GATHERINGS +5","NAMED TEAMS +5"][i])
	elif lesson.kind=="quiz":
		g.label_at(Vector2(540,422),"ROUNDS WON / YOU 3 : CPU 2",30,Color("ffd783"))
		g.button(Rect2(520,495,260,90),"YOU WIN")
		g.button(Rect2(810,495,260,90),"CPU WINS")
	else:
		var ready: bool=not selected.is_empty() and lesson.kind=="play" and matches_goal(selected,sandbox.evaluate(0,selected))
		UI.panel(g,TABLE,Color(0.04,0.12,0.105,0.78),Color("ffe3a0") if ready else Color("698f83"))
		if ready:
			for edge in 3: g.draw_rect(TABLE.grow(2+edge*2),Color(1,0.8,0.35,0.04+0.02*sin(g.clock*4)),false,2)
		g.label_at(Vector2(350,397),"TABLE",19,g.MUTED)
		if sandbox.melds.is_empty(): g.label_at(Vector2(645,445),"DROP SELECTED CARDS HERE",24,g.MUTED)
		else:
			var meld: Dictionary=sandbox.melds[0]
			g.label_at(Vector2(455,375),meld.name,20,Color("ffe1a0"))
			for i in meld.ids.size():
				if not hidden_slot(i,true): sandbox.draw_card(g,meld.ids[i],table_center(i,meld.ids.size()),Vector2(122,158),0,false)
		var rewards: bool=lesson.kind=="pack" and phase==1
		var count: int=sandbox.progression.pack_choices.size() if rewards else sandbox.hands[0].size()
		for i in count:
			if not rewards and hidden_slot(i): continue
			var rect:=card_rect(i,count)
			if lesson.kind=="sort" and sandbox.sort_age<0.75 and i<sandbox.sort_origins.size():
				var old_slot:=i
				for source in count:
					if sandbox.hand_center(source,count).distance_to(sandbox.sort_origins[i])<0.5: old_slot=source
				var t: float=clampf((sandbox.sort_age-i*0.015)/0.52,0,1)
				rect.position=card_rect(old_slot,count).position.lerp(rect.position,1-pow(1-t,3))+Vector2(0,-sin(t*PI)*18)
			if selected.has(i): rect.position.y-=12
			if rewards:
				var reward: Dictionary=sandbox.progression.pack_choices[i]
				sandbox.support.card(g,sandbox,reward.id,rect,-1,false,reward.edition)
			else: sandbox.draw_card(g,sandbox.hands[0][i],rect.get_center(),rect.size,0,selected.has(i))
			if selected.has(i): g.draw_rect(rect.grow(3),Color("ffd783"),false,2)
		if count==0 and lesson.kind=="pack": g.label_at(Vector2(640,620),"YOUR CREDITS / %d" % sandbox.progression.credits[0],30,Color("ffd783"))
	if lesson.kind=="draw":
		sandbox.draw_back(g,Vector2(1320,620),Vector2(70,100))
		g.label_at(Vector2(1272,690),"%d LEFT" % sandbox.stock.size(),17,g.MUTED)
	draw_effects(g)
	var labels := {"play":"PLAY SELECTION","draw":"DRAW / PASS","sort":"SORT","luck":"ROLL 8 PRACTICE PLAYS","edition":"UPGRADE GOLDEN","pack":"OPEN PACK / 4 CR" if phase==0 else "KEEP SELECTED","trade":"TRADE THE BARREL","break":"BREAK THE TABLE"}
	if labels.has(lesson.kind): g.button(ACTION,labels[lesson.kind],not done or lesson.kind in ["luck","sort","edition"])
	if lesson.kind=="play": g.button(HINT,"SHOW ME",not done)
	UI.wrap_text(g,feedback,Vector2(350,823),1020,19,Color("a5e5d8") if done else Color("ffce87"))
	g.button(Rect2(350,850,140,48),"BACK",index>0)
	g.button(Rect2(500,850,140,48),"TRY AGAIN")
	g.button(Rect2(650,850,180,48),"SKIP THIS")
	g.button(NEXT,("PLAY HELLATRO" if launch_after else "BACK TO MENU") if index==LESSONS.size()-1 else "NEXT",done and action_ready())
	if dragging:
		for slot in selected.size():
			sandbox.draw_card(g,sandbox.hands[0][selected[slot]],g.get_global_mouse_position()+Vector2(slot*24,0),Vector2(100,138),0,true)
const LESSONS := [{"id": "welcome", "title": "Pull up a chair", "body": "Let's play a few hands together. We'll start with a pair, then try the trickier stuff. Take your time—you can go back, ask for a hint or skip ahead.", "goal": "Have a look below, then press Next.", "kind": "info", "hand": [], "table": [], "details": ["Make combos with the monsters in your hand.", "Add to what's on the table, or draw to clear it.", "Win rounds and pick upgrades to keep your run going."]}, {"id": "read", "title": "What's on a card?", "body": "Look at the bottom of each card. The number is its value, and the word beside it is its damage type. You'll use both to make combos. You don't pay that number to play the card.", "goal": "Click the Imp. What value and damage type does it have?", "kind": "inspect", "hand": [0, 15, 5], "table": []}, {"id": "pair", "title": "Two Imps will do", "body": "Click the two Imps to select them, then drag either one onto the table. They'll move together. If you prefer, click Play Selection instead.", "goal": "Put the two Imps on the table.", "kind": "play", "hand": [0, 0, 2, 8], "table": [], "family": "set", "need": 2}, {"id": "extend", "title": "One more Imp", "body": "The CPU left two Imps on the table. That pair is worth 10 points. Add your Imp and it becomes a 30-point Imp Pack. You get the extra 20 points.", "goal": "Add your Imp to the pair.", "kind": "play", "hand": [0, 2, 5], "table": [0, 0], "family": "set", "need": 1}, {"id": "blocked", "title": "A good hand, but the wrong table", "body": "Those two Chaingunners and the Shotgun Guy make Suppression Squad. Trouble is, there's already a March on the table. You need to extend that March or clear it before playing your team.", "goal": "Click Draw / Pass to clear the table.", "kind": "draw", "hand": [15, 3, 15], "table": [1, 2, 5]}, {"id": "refill", "title": "Running low?", "body": "Drawing gives you at least one card. If you have fewer than three, it tops your hand up to three—as long as the deck has enough left. It also clears the table and ends your turn.", "goal": "You've only got one card. Click Draw / Pass to get back to three.", "kind": "draw", "hand": [0], "table": []}, {"id": "sort", "title": "Tidy up your hand", "body": "It's easier to spot a combo when your cards are in order. Click Sort to arrange them by value. Click it again to group matching damage types. You can sort for free, and selected cards stay selected.", "goal": "Click Sort, wait for the cards to settle, then click it again.", "kind": "sort", "hand": [8, 0, 5, 1, 15], "table": []}, {"id": "flush", "title": "Get the same type together", "body": "These three Energy cards make a Flush, even though they're different monsters. Three matching cards are worth 20 points, four are worth 40, and five are worth 60. Each extra card adds another 20. Copies of the same monster count too.", "goal": "Pick the three Energy cards and play them together.", "kind": "play", "hand": [5, 6, 19, 0, 15], "table": [], "family": "type", "need": 3}, {"id": "march", "title": "Count 1, 2, 3", "body": "Zombieman is a 1, Pinky is a 2, and Cacodemon is a 3. Play them together for a Demon March. You can add the next value at either end later. A normal March needs different monsters with no repeated values.", "goal": "Make a March with Zombieman, Pinky and Cacodemon.", "kind": "play", "hand": [1, 2, 5, 8], "table": [], "family": "run", "need": 3}, {"id": "house", "title": "Three of these, two of those", "body": "Three Imps and two Pinkies make a Full House, worth 45 points. It uses Pairs / Armies upgrades. More copies can turn it into an even bigger army.", "goal": "Play all five cards together.", "kind": "play", "hand": [0, 0, 0, 2, 2], "table": [], "family": "pairs", "need": 5}, {"id": "squad", "title": "Meet Suppression Squad", "body": "Some monsters make a special team. This one needs two Chaingunners and a Shotgun Guy: 35 points. Once it's on the table, more copies of either member add 15 points each.", "goal": "Pick both Chaingunners and the Shotgun Guy. Leave the Imp behind.", "kind": "play", "hand": [15, 3, 15, 0], "table": [], "family": "team", "name": "SUPPRESSION SQUAD", "need": 3}, {"id": "apocalypse", "title": "A bit of everything", "body": "You've got one of each damage type: Bullet, Rocket, Melee, Energy and Fire. That's Apocalypse, worth 65 points. Later, another full set of all five types can turn it into Double Apocalypse.", "goal": "Play all five cards to make Apocalypse.", "kind": "play", "hand": [1, 8, 14, 16, 7], "table": [], "family": "rainbow", "need": 5}, {"id": "wild", "title": "Romero can fill the gap", "body": "John Romero is a wild card. Here, he can become another Imp so you can make a pair. Once he's on the table, he keeps that identity. He still has to fit the combo you're playing or extending.", "goal": "Play Romero and the Imp together.", "kind": "play", "hand": [0, -1, 8], "table": [], "family": "set", "need": 2, "wild": true}, {"id": "jokers", "title": "Let your Jokers help", "body": "Your Jokers stay beside the table and add bonuses when their conditions are met. This Cowboy Doomguy gives you +4 for each Bullet card you play. The Chaingunner pair should earn you an extra 8 points.", "goal": "Play the two Chaingunners and watch the bonus.", "kind": "play", "hand": [15, 15, 0], "table": [], "family": "set", "need": 2, "joker": 2}, {"id": "lucky", "title": "Feeling lucky?", "body": "Lucky Imp has a 25% chance to add 20 points to a scoring play. He can hit twice in a row or miss several times. The hint uses his average bonus; it can't tell you whether the next roll will win.", "goal": "Try eight rolls and see how often he helps.", "kind": "luck", "hand": [], "table": [], "joker": 3}, {"id": "editions", "title": "Give that edition another upgrade", "body": "You can upgrade the same edition more than once. Its strength goes from 100% to 150%, then 175%, then 187.5%. Point bonuses round up. Choosing a different edition replaces the old one and starts at level 1.", "goal": "Upgrade this Golden Barrel twice to reach level 3.", "kind": "edition", "hand": [], "table": [], "joker": 22}, {"id": "shop", "title": "Open something good", "body": "You and the CPU get 8 credits each round. Keep what you don't spend. A standard Joker pack costs 4 credits and gives you three Jokers to choose from. You keep one. Your score points are separate from your credits.", "goal": "Open the pack, click a Joker you like, then press Keep Selected.", "kind": "pack", "hand": [], "table": []}, {"id": "trade", "title": "Five Jokers already?", "body": "You can still open packs when your slots are full. Pick a new Joker, then choose one of your old ones to trade away. Its upgrades and built-up progress go with it. You don't get sale credits for a trade.", "goal": "Swap the Barrel for Campfire Imps.", "kind": "trade", "hand": [], "table": []}, {"id": "family", "title": "Pick a bonus you'll use", "body": "Choose a combo family and you'll get +5 on matching plays and extensions for the rest of the run. Pick it again later to add another +5. The CPU picks its own upgrade. Battlefield rules and relics last just one round and affect you both.", "goal": "Choose a family to upgrade.", "kind": "family", "hand": [], "table": []}, {"id": "gate", "title": "The Gatekeeper wants an extension", "body": "The Gatekeeper takes 6 points off new combos before your Jokers add their bonuses. Extensions keep all their points. There's an Imp pair waiting here, so you have a way around his penalty.", "goal": "Add your Imp to the pair on the table.", "kind": "play", "hand": [0, 2, 5], "table": [0, 0], "family": "set", "need": 1, "boss": 1}, {"id": "tax", "title": "The Tax Collector hates repeats", "body": "This boss takes up to 8 points when you repeat the family of your own last scoring play. Your last one was a Set. A March will switch things up and avoid the tax. The penalty can't take a play below 1 point.", "goal": "Make a March with the 1, 2 and 3.", "kind": "play", "hand": [1, 2, 5, 0, 0], "table": [], "family": "run", "need": 3, "boss": 0}, {"id": "glutton", "title": "The Glutton wants more cards", "body": "The Glutton takes up to 7 points if you play only one or two cards. Play at least three new cards to avoid it. Cards already on the table don't count, and the penalty can't take your play below 1 point.", "goal": "Play all three Imps together.", "kind": "play", "hand": [0, 0, 0, 2], "table": [], "family": "set", "need": 3, "boss": 2}, {"id": "relic", "title": "Check the round bonuses", "body": "Have a quick look at the round banner and relic before you play. Both players can use them. Each player gets their own one-use relic trigger; the little status labels under the CPU hand show when it's ready or used.", "goal": "Here's what a few of those bonuses do.", "kind": "info", "hand": [], "table": [], "details": ["Firestorm gives +5 for each new Fire card you play.", "Berserk gives +15 on your first extension of the round.", "Soul Sphere gives +12 the first time you play three or more new cards.", "Lucky Shell gives +10 on your next scoring play after you draw."]}, {"id": "break", "title": "Sometimes you just need to smash it", "body": "Open Tools to find Break the Table. Once per round, you can clear the table and keep your turn. It costs 10 round points, or whatever you have left if it's less than 10. The CPU can use it too.", "goal": "Break this table. You'll have 15 points left and can still play.", "kind": "break", "hand": [15, 3, 15], "table": [1, 2, 5]}, {"id": "rounds", "title": "What actually wins the stage?", "body": "You each get ten turns per round, even if you run out of cards. The higher round score wins, with 30 extra run points for the winner. Win three rounds to clear the stage.", "goal": "You won three rounds. The CPU won two but scored more points overall. Who wins?", "kind": "quiz", "hand": [], "table": []}, {"id": "progress", "title": "On to the next stage", "body": "Win the stage and you keep your Jokers, credits and family upgrades for the next one. Lose a stage and the run ends. As you get further, stronger packs and Joker variants become available, and CPU pressure rises.", "goal": "A few things to remember before you head deeper:", "kind": "info", "hand": [], "table": [], "details": ["Variants unlock at stages 2, 3, 4 and 6: Rare, Epic, Legendary and Mythic. You can hold one Joker from each base family.", "You can buy each pack type once per shop. Rerolling costs more each time in that shop.", "Skipping an opened pack won't give your credits back, so check the price before buying.", "An edition only adds its bonus when the Joker it's attached to actually triggers."]}, {"id": "tools", "title": "Need a hand later?", "body": "The Field Guide has combo examples and shows how they extend. Hold Space to look at your Jokers, or hover the CPU Jokers tab to see its crew. You'll find the other help screens in Tools.", "goal": "Keep these shortcuts in mind:", "kind": "info", "hand": [], "table": [], "details": ["Type JOHNROMEROGOD for hints. Playable cards wiggle; hover them to see your options.", "Rainbow text marks your best legal score. A combo that needs a clear table won't show as playable yet.", "Sort whenever you like. It doesn't use your turn.", "F8 opens the radio. Music has its own Soundtrack volume setting in Options."]}, {"id": "finish", "title": "Your turn", "body": "That's everything for now. Have a go at a real run, or revisit anything you'd like to try again. Your progress here is saved. You can come back through How to Play in the main menu.", "goal": "Ready? Let's play.", "kind": "info", "hand": [], "table": [], "details": ["Look for a combo, then see what you can add to the table.", "If you're stuck, draw to refill and clear it—or break it to keep your turn.", "Check your Jokers and the boss rule before a big play."]}]

func draw_effects(g) -> void:
	for effect in effects:
		if effect.age<0: continue
		var t: float=clampf(effect.age/effect.duration,0,1)
		var eased: float=1-pow(1-t,3)
		var center: Vector2=effect.from.lerp(effect.to,eased)
		if effect.kind in ["place","draw","deal"]: center.y-=sin(t*PI)*30
		var size:=Vector2(146,162)
		if effect.kind=="place": size=size.lerp(Vector2(122,158),eased)
		elif effect.kind in ["clear","shift_table"]: size=Vector2(122,158)
		var pop: float=1+0.12*sin(clampf((effect.age-effect.duration)/0.16,0,1)*PI)
		var tilt: float=sin(t*PI)*0.09
		if effect.kind=="clear": size*=1-t*0.4; tilt=t*0.45
		sandbox.draw_card(g,effect.id,center,size*pop,tilt,effect.kind=="place")
		if effect.kind=="place" and effect.age>=effect.duration:
			var fade: float=1-clampf((effect.age-effect.duration)/0.16,0,1)
			for spark in 6:
				var angle: float=spark*TAU/6
				var point:=center+Vector2(cos(angle)*72,sin(angle)*84)*(1+(1-fade)*0.2)
				var tint:=Color(Color("ffe3a0"),fade)
				g.draw_line(point-Vector2(3*fade,0),point+Vector2(3*fade,0),tint,2)
				g.draw_line(point-Vector2(0,3*fade),point+Vector2(0,3*fade),tint,2)
	if score_gain>0 and score_age>=0:
		var rect:=Rect2(1257,400,132,108)
		UI.panel(g,rect,Color("263c35"),Color("9fceb0"))
		var amount: int=roundi(score_gain*(1-pow(1-clampf(score_age/0.45,0,1),3)))
		var value:="+%d" % amount
		var center:=rect.get_center()
		var pop: float=1+sin(clampf(score_age/0.35,0,1)*PI)*0.12
		g.draw_set_transform(center,0,Vector2.ONE*pop)
		UI.text(g,Vector2(-g.font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,38).x/2,5),value,38,Color("ffe3a0"))
		UI.text(g,Vector2(-30,31),"POINTS",17,Color("d1e9d7"))
		g.draw_set_transform(Vector2.ZERO)
		if score_age<0.8:
			for spark in 10:
				var angle: float=spark*TAU/10+0.15
				var point:=center+Vector2(cos(angle),sin(angle))*(24+score_age*90)
				g.draw_circle(point,2*(1-score_age/0.8),Color(Color("ffe3a0"),1-score_age/0.8))
	if burst_age<0.6:
		var fade: float=1-burst_age/0.6
		for ray in 18:
			var angle: float=ray*TAU/18
			var direction:=Vector2(cos(angle),sin(angle)*0.35)
			var point:=TABLE.get_center()+direction*(30+burst_age*300)
			g.draw_line(point,point+direction*24*fade,Color(1,0.5,0.15,fade),3)
