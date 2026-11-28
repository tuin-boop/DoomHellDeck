extends RefCounted
var run = preload("res://scripts/hellatro_run.gd").new()
func slot_limit() -> int: return run.slot_limit(self)
var progression = preload("res://scripts/hellatro_progression.gd").new()
var profile = preload("res://scripts/hellatro_profile.gd").new()
const Rules = preload("res://scripts/hellatro_rules.gd")
var boss := -1
var previous_boss := -1
const Cards = preload("res://scripts/cards.gd")
var effects = preload("res://scripts/meld_effects.gd").new()
var round_award_owner := -1
var round_history: Array = []
var round_start_scores := [0,0]
var finale_sound_step := -1
var finale = preload("res://scripts/match_finale.gd").new()
var support = preload("res://scripts/support_jokers.gd").new()
const CARD_BACK = preload("res://assets/cards/hellatro-back.png")
# One identity per classic monster. No rarity variants, weapons or hero cards.
const POOL := [0,1,2,3,4,5,6,7,8,14,15,16,17,18,19,20,21]
const JOKER := -1
const GUIDE_PAGES := 37
const TEAMS := [
	{"name":"BOSS ALLIANCE","ids":[8,21,6]},
	{"name":"HELL ROYALTY","ids":[6,16,7]},
	{"name":"SKY TERROR","ids":[4,5,20]},
	{"name":"IRON PATROL","ids":[1,15,17]},
	{"name":"FURNACE GUARD","ids":[0,6,18]},
	{"name":"SOUL COVEN","ids":[7,4,20]},
	{"name":"HEAVY METAL","ids":[19,21,8]},
	{"name":"FIRING SQUAD","ids":[1,3,15]},
	{"name":"SUPPRESSION SQUAD","ids":[15,3,15],"rule":"Two Chaingunners + one Shotgun Guy: 35 points."},
	{"name":"RESURRECTION CREW","ids":[7,17,4]},
	{"name":"DEMON PACK","ids":[0,2,14]}
]
const MODIFIERS := [
	{"name":"FIRESTORM","rule":"+5 per FIRE card you play"},
	{"name":"ESCALATION","rule":"+8 when you extend the combo on the table"},
	{"name":"WAR BANDS","rule":"+10 when you play a named team"},
	{"name":"HOT STREAK","rule":"+10 for changing your last combo family"},
	{"name":"ARMS RACE","rule":"Extensions: +4, +8, +12... capped at +20"},
	{"name":"FRESH BLOOD","rule":"+8 when starting a new combination"},
	{"name":"PRECISION","rule":"+8 when playing exactly two cards"},
	{"name":"HORDE","rule":"+12 when playing four or more cards"}
]
const RELICS := [
	{"name":"BERSERK","rule":"First extension: +15"},
	{"name":"SOUL SPHERE","rule":"First play of 3+ cards: +12"},
	{"name":"LUCKY SHELL","rule":"Draw, then your next play: +10"}
]
const FAMILIES := ["set","pairs","type","run","rainbow","team"]
const FAMILY_NAMES := {"set":"IDENTICAL MONSTERS","pairs":"PAIRS / ARMIES","type":"TYPE GATHERINGS","run":"MARCHES","rainbow":"APOCALYPSE","team":"NAMED TEAMS"}
const FAMILY_HELP := {
	"set":"2 or more copies of the same monster, such as two Imps.",
	"pairs":"Two or more different monster pairs, including larger armies.",
	"type":"Flush: 3 or more cards sharing a damage type. Duplicate monsters count. Scores 20 / 40 / 60 for 3 / 4 / 5 cards, then +20 per card.",
	"run":"3 or more consecutive ranks, such as ranks 1, 2 and 3.",
	"rainbow":"Equal numbers of all five damage types: Bullet, Fire, Energy, Rocket and Melee.",
	"team":"A named team from the field guide, such as Hell Royalty."
}
const PASSIVE_JOKERS := [
	{"name":"FIRE AFFINITY","rule":"+4 per Fire card played"},
	{"name":"CHAIN REACTION","rule":"+8 on every extension"},
	{"name":"TEAM SPIRIT","rule":"+10 on each named team"}
]
var match_powers := false
var upgrades := [{},{}]
var family_plays := [{},{}]
var passive_joker := [-1,-1]
var enhancements := {}
var power_panel := false
var upgrade_offers: Array = []
var upgrade_pending := false
const ROUTE_NAMES := ["INFERNO GATE","CHAIN FOUNDRY","WAR CAMP","CHAOS PORTAL","ARMS DEPOT","BLOOD SHRINE","SNIPER NEST","DEMON HIVE"]
var route_offers: Array = []
var next_route := {}
var route_turn := 0
var cpu_route := -1
var extension_chain := 0
var mutation_last := ["",""]
var modifier := -1
var relic := -1
var relic_used := [false,false]
var drew_this_round := [false,false]
const PLACE_TRAVEL := 0.18
const PLACE_STAGGER := 0.08
const PLACE_SETTLE := 0.16
var audio_random := RandomNumberGenerator.new()
var random := RandomNumberGenerator.new()
var hands := [[],[]]
var stock: Array = []
var melds: Array = []
var scores := [0,0]
var rounds := [0,0]
var turns := [0,0]
var round_number := 1
var side := 0
var selected: Array = []
const HINT_CHEAT := "johnromerogod"
var cheat_buffer := ""
var cheat_hints := false
var hint_signature := ""
var hint_cards: Array = []
var hint_combos: Dictionary = {}
var hint_all: Array = []
var hint_best_gain := -1
var target := -1
var discarded: Array = []
var clearing: Array = []
var dragging := false
var pressed_card := -1
var press_position := Vector2.ZERO
var drag_position := Vector2.ZERO
var drag_cards: Array = []
const CENTER := Rect2(330,250,950,300)
const PLAY_BUTTON := Rect2(380,885,160,48)
const DRAW_BUTTON := Rect2(550,885,150,48)
const SORT_BUTTON := Rect2(710,885,100,48)
const GUIDE_BUTTON := Rect2(820,885,145,48)
const CLEAR_BUTTON := Rect2(975,885,180,48)
const RADIO_BUTTON := Rect2(1165,885,55,48)
var guide := false
var guide_page := 0
var discovered := {}
var announcement := {}
const REVEAL_TIME := 3.2
const JOKER_BEAT := 1.4

func reveal_duration() -> float:
	return maxf(REVEAL_TIME,1.7+announcement.get("support_events",[]).size()*JOKER_BEAT+0.65)

const DRAW_PILE := Vector2(1350,420)
var draw_flights: Array = []
var sound_cues: Array = []
var round_over := false
var result_winner := -1
var result_variant := 0
var result_counts := [0,0]
var result_age := 0.0
var result_art := {}
var result_sprite: Sprite2D
var finished := false
var message := ""
var round_message := ""
var age := 0.0
var final_turn_seen := [false,false]
var final_turn_owner := -1
var final_turn_age := 99.0
var round_intro := false
var round_intro_age := 0.0
var round_intro_beat := -1
const ROUND_INTRO_TIME := 11.8
var cpu_wait := 0.0
var flights: Array = []
var banner := ""
var banner_age := 99.0
var round_scores := [0,0]
var sort_mode := ""
var sort_notice_age := 99.0
var sort_age := 1.0
var sort_origins: Array = []
var lifts: Array = []

var cpu_card_back := "hellatro"
func choose_cpu_back() -> void:
	profile.ensure_loaded()
	var choices: Array = []
	for entry in profile.entries:
		if entry.id!=profile.selected: choices.append(entry.id)
	cpu_card_back = choices.pick_random() if not choices.is_empty() else "hellatro"
func start(g) -> void:
	tools_pinned = false
	tools_hover = 0.0
	tools_reveal = 0.0
	profile.ensure_loaded()
	choose_cpu_back()
	progression.reset()
	progression.enabled = not "--balance-test" in OS.get_cmdline_user_args()
	run.begin(progression.enabled)
	previous_boss = -1
	route_turn = 0
	cpu_route = -1
	round_history.clear()
	support.reset()
	cheat_hints = false
	cheat_buffer = ""
	hint_signature = ""
	advice_signature = ""
	advice_age = 99.0
	advice_sound_cooldown = 0.0
	hint_cards.clear()
	random.randomize()
	audio_random.randomize()
	match_powers = true
	route_offers.clear()
	next_route.clear()
	upgrades = [{},{}]
	family_plays = [{},{}]
	var passive := random.randi_range(0,PASSIVE_JOKERS.size()-1)
	passive_joker = [passive,passive]
	power_panel = false
	upgrade_pending = false
	scores = [0,0]
	rounds = [0,0]
	round_number = 1
	finished = false
	discovered.clear()
	guide = false
	g.frontend.at_home = false
	g.frontend.started = true
	g.ended = false
	g.busy = false
	g.modal = "hell_meld"
	g.hero_power.armed = false
	g.cancel_drag()
	next_round()
	support.offer(self)

func next_round() -> void:
	sort_age = 1.0
	sort_origins.clear()
	sort_mode = ""
	sort_notice_age = 99.0
	break_used = [false,false]
	round_start_scores = scores.duplicate()
	round_intro = false
	round_award_owner = -1
	support.begin_round()
	enhancements.clear()
	if match_powers:
		var gilded: int = POOL[random.randi_range(0,POOL.size()-1)]
		var charged: int = POOL[random.randi_range(0,POOL.size()-1)]
		while charged==gilded: charged = POOL[random.randi_range(0,POOL.size()-1)]
		enhancements[gilded] = "GILDED"
		enhancements[charged] = "CHARGED"
	modifier = int(next_route.get("modifier",random.randi_range(0,MODIFIERS.size()-1)))
	relic = int(next_route.get("relic",random.randi_range(0,RELICS.size()-1)))
	boss = -1
	if round_number in [3,5]:
		boss = int(next_route.get("boss",random.randi_range(0,Rules.BOSSES.size()-1)))
		if boss<0: boss = random.randi_range(0,Rules.BOSSES.size()-1)
		if boss==previous_boss: boss = (boss+1)%Rules.BOSSES.size()
		previous_boss = boss
	next_route.clear()
	extension_chain = 0
	mutation_last = ["",""]
	relic_used = [false,false]
	drew_this_round = [false,false]
	draw_flights.clear()
	sound_cues.clear()
	stock.clear()
	for id in POOL:
		for copy in 4: stock.append(id)
	stock.append(JOKER)
	for i in range(stock.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var temp = stock[i]
		stock[i] = stock[j]
		stock[j] = temp
	hands = [[],[]]
	for i in 5:
		for owner in 2:
			hands[owner].append(stock.pop_back())
			draw_flights.append({"owner":owner,"slot":i,"id":hands[owner][-1],"age":-(i*2+owner)*0.11})
	cue("DSSGCOCK",0,-22)
	cue("DSITEMUP",1.6,-20)
	melds.clear()
	selected.clear()
	flights.clear()
	target = -1
	discarded.clear()
	clearing.clear()
	cancel_drag()
	turns = [0,0]
	round_scores = [0,0]
	support.apply_contract(self)
	side = (round_number-1)%2
	cpu_wait = 2.0
	age = 0
	banner_age = 99
	lifts.clear()
	round_over = false
	final_turn_seen = [false,false]
	final_turn_owner = -1
	final_turn_age = 99.0
	result_winner = -1
	result_age = 0.0
	message = "Drag a combination into the table, or draw/refill to pass."

static func card_data(id: int) -> Dictionary:
	if id==JOKER: return {"name":"JOHN ROMERO", "art":"ROMERO", "cost":0,"type":"WILD"}
	return Cards.DATA[id]

static func pattern(ids: Array, required_kind := "") -> Dictionary:
	if not ids.has(JOKER):
		var result := plain_pattern(ids,required_kind)
		return result if required_kind=="" or result.get("kind", "")==required_kind else {}
	# One Joker in the deck. Its identity locks when played, so the centre stays readable.
	var best := {}
	for replacement in POOL:
		var resolved := ids.duplicate()
		resolved[resolved.find(JOKER)] = replacement
		var candidate := pattern(resolved,required_kind)
		if not candidate.is_empty() and candidate.points>best.get("points",-1):
			best = candidate
			best.resolved_ids = resolved
	return best

static func plain_pattern(ids: Array, required_kind := "") -> Dictionary:
	if ids.size()<2: return {}
	var candidates: Array = []
	var counts := {}
	var types := {}
	var costs: Array = []
	for id in ids:
		counts[id] = counts.get(id,0)+1
		types[Cards.DATA[id].type] = types.get(Cards.DATA[id].type,0)+1
		costs.append(Cards.DATA[id].cost)
	if ids.size()==2 and counts.has(19) and counts.has(21):
		candidates.append({"kind":"team","name":"SPIDER NEST","points":16})
	if ids.size()==2 and types.has("BULLET") and types.has("MELEE"):
		candidates.append({"kind":"team","name":"COVERING FIRE","points":10})
	if ids.size()==4 and types.size()==4:
		candidates.append({"kind":"rainbow","name":"WALKING ARSENAL","points":35})
	if ids.size()==3 and costs.filter(func(n): return n>=6).size()==1 and costs.filter(func(n): return n<=2).size()==2:
		candidates.append({"kind":"team","name":"HEAVY ESCORT","points":24})
	if ids.size()==3 and types.get("BULLET",0)==2 and types.get("FIRE",0)==1:
		candidates.append({"kind":"type","name":"CROSSFIRE","points":25})
	for team in TEAMS:
		var required := {}
		for id in team.ids: required[id]=int(required.get(id,0))+1
		if counts.size()==required.size() and required.keys().all(func(id): return counts.get(id,0)>=required[id]):
			candidates.append({"kind":"team","name":team.name+(" REINFORCED" if ids.size()>3 else ""),"points":35+15*(ids.size()-3)})
	if counts.size()==1:
		var n := ids.size()
		var name: String = Cards.DATA[ids[0]].name+" "+("DUO" if n==2 else ("PACK" if n==3 else "HORDE"))
		if ids[0]==0: name = "IMP MISCHIEF" if n==2 else ("IMP PACK" if n==3 else "IMP INFERNO")
		candidates.append({"kind":"set","name":name,"points":5*n*(n-1)})
	if counts.size()==2:
		var groups: Array = counts.values()
		groups.sort()
		if groups[0]>=2:
			var title := "DOUBLE TROUBLE"
			if groups[1]>=3: title = "FULL HOUSE"
			if groups[0]>=3: title = "TWIN LEGIONS"
			if groups[1]>=4: title = "WAR COUNCIL"
			candidates.append({"kind":"pairs","name":title,"points":25+20*(ids.size()-4)})
	if types.size()==5 and types.values().all(func(n): return n==ids.size()/5):
		var sets := ids.size()/5
		candidates.append({"kind":"rainbow","name":"APOCALYPSE" if sets==1 else ("DOUBLE APOCALYPSE" if sets==2 else "APOCALYPSE x%d" % sets),"points":65+85*(sets-1)})
	if counts.size()>=3 and counts.values().all(func(n): return n>=2):
		candidates.append({"kind":"pairs","name":"TRIPLE THREAT" if counts.size()==3 else "LEGION COUNCIL","points":25+20*(ids.size()-4)})
	if ids.size()==4 and counts.size()==4 and types.size()==2 and types.values().all(func(n): return n==2):
		candidates.append({"kind":"type","name":"BALANCED CROSSFIRE","points":40})
	var ranks := {}
	for cost in costs: ranks[cost] = ranks.get(cost,0)+1
	var ordered: Array = ranks.keys()
	ordered.sort()
	if ordered.size()>=3 and ranks.values().all(func(n): return n==2):
		var sequence := true
		for i in range(1,ordered.size()):
			if ordered[i]!=ordered[i-1]+1: sequence = false
		if sequence: candidates.append({"kind":"run","name":"DOUBLE MARCH","points":70+30*(ordered.size()-3)})
	# Flushes count cards, including duplicate monsters; marches still need distinct identities.
	if ids.size()>=3 and types.size()==1:
		var title: String = {"FIRE":"HELLFIRE","ENERGY":"PLASMA","BULLET":"GUNNER","ROCKET":"ROCKET","MELEE":"FANG"}[types.keys()[0]]
		var tier := " SMALL FLUSH" if ids.size()==3 else (" FLUSH" if ids.size()==4 else " FULL FLUSH")
		candidates.append({"kind":"type","name":title+tier,"points":20+20*(ids.size()-3)})
	if ids.size()>=3 and counts.size()==ids.size():
		costs.sort()
		var consecutive := true
		for i in range(1,costs.size()):
			if costs[i]!=costs[i-1]+1: consecutive = false
		if consecutive and ids.size()>=4 and types.size()==ids.size():
			candidates.append({"kind":"run","name":"HELL'S LADDER","points":55+25*(ids.size()-4)})
		if consecutive: candidates.append({"kind":"run","name":"DEMON MARCH" if ids.size()==3 else ("HELL PARADE" if ids.size()==4 else "DOOM PROCESSION"),"points":20+20*(ids.size()-3)})
	var best := {}
	for candidate in candidates:
		if required_kind!="" and candidate.kind!=required_kind: continue
		if candidate.points>best.get("points",-1): best = candidate
	return best


func evaluate(owner: int, indices: Array, destination := -1) -> Dictionary:
	if indices.is_empty(): return {}
	destination = -1 if melds.is_empty() else 0
	var ids: Array = []
	for index in indices: ids.append(hands[owner][index])
	if destination>=0:
		var old: Dictionary = melds[destination]
		var upgraded := Rules.special_pattern(self,owner,old.get("resolved_ids",old.ids)+ids,old.kind)
		if upgraded.is_empty() and old.kind=="set": upgraded = Rules.special_pattern(self,owner,old.get("resolved_ids",old.ids)+ids,"pairs")
		if upgraded.is_empty(): return {}
		if upgraded.kind!=old.kind and not (old.kind=="set" and upgraded.kind=="pairs"): return {}
		if upgraded.points<=old.points: return {}
		if old.has("resolved_ids") and not upgraded.has("resolved_ids"): upgraded.resolved_ids = old.resolved_ids+ids
		upgraded["gain"] = upgraded.points-old.points
		return score_play(owner,ids,upgraded,true)
	var result := Rules.special_pattern(self,owner,ids,"")
	if not result.is_empty(): result["gain"] = result.points
	return score_play(owner,ids,result,false) if not result.is_empty() else {}

func best_move(owner: int) -> Dictionary:
	var best := {"indices":[],"target":-1,"value":-1.0,"legal":[],"hints":{},"all":[]}
	# Group identical cards so large hands do not enumerate interchangeable copies.
	var order: Array=range(hands[owner].size())
	order.sort_custom(func(a,b): return hands[owner][a]<hands[owner][b] if hands[owner][a]!=hands[owner][b] else a<b)
	search(owner,[],0,best,order)
	return best

func search(owner: int, indices: Array, first: int, best: Dictionary, order: Array) -> void:
	indices.sort()
	if not indices.is_empty():
		for destination in ([-1] if melds.is_empty() else [0]):
			var combo := evaluate(owner,indices,destination)
			if combo.is_empty(): continue
			var option := {"text":combo.name+" / +%d POINTS / " % combo.gain+("EXTEND" if destination>=0 else "NEW"),"gain":combo.gain,"names":"", "indices":indices.duplicate()}
			if cheat_hints and owner==0:
				var card_names: Array[String] = []
				for member in indices:
					var label: String = card_data(hands[owner][member]).name
					if hands[owner][member]==JOKER and combo.has("resolved_ids"):
						var resolved_index: int = combo.resolved_ids.size()-indices.size()+indices.find(member)
						label += " AS "+card_data(combo.resolved_ids[resolved_index]).name
					card_names.append(label)
				option.names = ", ".join(card_names)
				best.all.append(option)
			var selected_ids: Array=[]
			for index in indices: selected_ids.append(hands[owner][index])
			for index in hands[owner].size():
				if not hands[owner][index] in selected_ids: continue
				if not best.legal.has(index): best.legal.append(index)
				if cheat_hints and owner==0:
					if not best.hints.has(index): best.hints[index] = []
					best.hints[index].append(option)
			# Score comes first; preserve cards when two plays earn the same points.
			var value: float = combo.gain*100-indices.size()
			if value>best.value:
				best.indices = indices.duplicate()
				best.target = destination
				best.value = value
	var tried := {}
	for cursor in range(first,order.size()):
		var index: int=order[cursor]
		var id: int=hands[owner][index]
		if tried.has(id): continue
		tried[id]=true
		search(owner,indices+[index],cursor+1,best,order)

func play(owner: int, indices: Array, destination: int) -> bool:
	if progression.active or support.pending or round_over or owner!=side: return false
	destination = -1 if melds.is_empty() else 0
	var combo := evaluate(owner,indices,destination)
	if combo.is_empty(): return false
	var ids: Array = []
	var landing_meld: int = melds.size() if destination<0 else destination
	var previous_name: String = "" if destination<0 else melds[destination].name
	var previous_points: int = 0 if destination<0 else melds[destination].points
	var previous_count: int = 0 if destination<0 else melds[destination].ids.size()
	var landing_count := previous_count+indices.size()
	var played_ids: Array = []
	for index in indices: played_ids.append(hands[owner][index])
	combo.gain -= combo.get("support_bonus",0)
	var support_result: Dictionary = support.score(self,owner,played_ids,combo,previous_count>0,true)
	combo.gain = support_result.gain
	combo.support_events = support_result.events
	combo.support_bonus = support_result.bonus
	combo.starter = owner if destination<0 else melds[destination].get("starter",1-owner)
	for index in indices:
		var id: int = hands[owner][index]
		ids.append(id)
		var slot := previous_count+ids.size()-1
		flights.append({"id":id,"meld":landing_meld,"slot":slot,"from":(drag_position+Vector2((ids.size()-1)*28,0) if dragging else hand_center(index,hands[0].size())) if owner==0 else Vector2(720,145),"to":center_card(slot,landing_count),"age":-(ids.size()-1)*PLACE_STAGGER})
	var sorted := indices.duplicate()
	sorted.sort()
	sorted.reverse()
	for index in sorted: hands[owner].remove_at(index)
	if destination<0:
		combo.ids = ids
		melds.append(combo)
		destination = melds.size()-1
	else:
		combo.ids = melds[destination].ids+ids
		melds[destination] = combo
	progression.record_play(owner,combo,previous_count>0)
	extension_chain = extension_chain+1 if previous_count>0 else 0
	mutation_last[owner] = combo.kind
	family_plays[owner][combo.kind] = family_plays[owner].get(combo.kind,0)+1
	if combo.relic_bonus>0: relic_used[owner] = true
	# Existing centre cards slide apart to make room for the new arrivals.
	var overtake: bool = round_scores[owner]<=round_scores[1-owner] and round_scores[owner]+combo.gain>round_scores[1-owner]
	scores[owner] += combo.gain
	round_scores[owner] += combo.gain
	banner = combo.name
	announcement = {"kind":combo.kind,"joker":ids.has(JOKER),"ids":combo.ids.duplicate(),"owner":owner,"gain":combo.gain,"upgrade":previous_count>0,"before":previous_name,"old_points":previous_points,"points":combo.points,"new":not discovered.has(combo.name),"base":combo.base_gain,"round_bonus":combo.round_bonus,"relic_bonus":combo.relic_bonus,"power_bonus":combo.power_bonus}
	announcement.run_bonus = combo.get("run_bonus",0)
	announcement.boss_penalty = combo.get("boss_penalty",0)
	announcement.overtake = overtake
	announcement.gibs = (combo.gain>=65 or combo.kind=="team") and (turns[owner]+round_number)%3==0
	announcement.support_events = combo.support_events
	announcement.support_bonus = combo.support_bonus
	discovered[combo.name] = true
	banner_age = 0
	for placed in ids.size():
		cue("BL_card1" if audio_random.randi_range(0,1)==0 else "BL_card3",PLACE_TRAVEL+placed*PLACE_STAGGER,1.0)
		cue("BL_multhit1" if audio_random.randi_range(0,1)==0 else "BL_multhit2",0.82+placed*0.10,-12)
	for beat in combo.support_events.size():
		cue("BL_coin"+str(1+mini(6,beat)),1.7+beat*JOKER_BEAT,-22)
		var entry: Dictionary = combo.support_events[beat]
		if str(entry.get("text","")).begins_with("VARIANT"): cue("BL_polychrome1",1.7+beat*JOKER_BEAT,-27)
	if combo.gain>=65: cue("BL_timpani",1.45,-23)
	cue("DSSGCOCK",0.12,-28)
	if combo.kind in ["rainbow","team","type"]: cue("DSPLASMA" if combo.kind=="rainbow" else "DSFIRSHT",1.05,-20)
	cue("DSBAREXP" if previous_count>0 or combo.gain>=65 else "DSPUNCH",0.72,-20 if combo.gain>=65 else -26)
	cue("DSGETPOW" if previous_count>0 else "DSITEMUP",1.45,-17)
	message = ("YOU" if owner==0 else "CPU")+" played "+combo.name+"."
	selected.clear()
	target = -1
	end_action(owner)
	return true

func draw_one(owner: int) -> bool:
	if progression.active or support.pending or round_over or side!=owner: return false
	extension_chain = 0
	progression.recap.draws[owner] += 1
	var joker_draw: int = support.on_draw(owner,stock.size())
	var refill: int=maxi(1,3-hands[owner].size())
	var draw_count: int=mini(stock.size(),refill+joker_draw-1)
	# The utility edition only activates if its extra card really existed.
	if joker_draw==2: support.stats[owner].edition_draw_ready=draw_count>refill
	drew_this_round[owner] = true
	for i in draw_count:
		hands[owner].append(stock.pop_back())
		draw_flights.append({"owner":owner,"slot":hands[owner].size()-1,"id":hands[owner][-1],"age":-i*0.12})
		cue("BL_card1" if audio_random.randi_range(0,1)==0 else "BL_card3",0.70+i*0.12,1.0)
	if draw_count>0:
		message=("You drew %d card(s) and passed." if owner==0 else "CPU drew %d card(s) and passed.") % draw_count
		if joker_draw==2 and draw_count>refill: message+=" Clown: +1 extra card."
	else: message = "Stock empty. Turn passed."
	if not melds.is_empty():
		var ids: Array = melds[0].ids
		for i in ids.size(): clearing.append({"id":ids[i],"from":center_card(i,ids.size()),"age":-i*0.04})
		discarded.append_array(ids)
		melds.clear()
		flights.clear()
		message += " Table cleared. Opponent leads a new combination."
		target = -1
	selected.clear()
	end_action(owner)
	return true

func end_action(owner: int) -> void:
	turns[owner] += 1
	if turns[0]>=10 and turns[1]>=10:
		var winner := -1
		if round_scores[0]!=round_scores[1]: winner = 0 if round_scores[0]>round_scores[1] else 1
		finish_round(winner,"won on round points (%d : %d)" % [round_scores[0],round_scores[1]])
		return
	side = 1-owner
	if turns[side]>=10: side = owner
	cpu_wait = 1.35

func match_winner() -> int:
	if run.enabled and rounds[0]!=rounds[1]: return 0 if rounds[0]>rounds[1] else 1
	if scores[0]==scores[1]: return -1
	return 0 if scores[0]>scores[1] else 1

func finish_round(winner: int, reason: String) -> void:
	if round_over: return
	round_over = true
	round_award_owner = winner
	result_winner = winner
	result_age = 0.0
	if winner>=0:
		cue("DSGETPOW",reveal_duration() if banner_age<reveal_duration() else 0.8,-14)
		rounds[winner] += 1
		scores[winner] += 30
		round_message = ("YOU" if winner==0 else "CPU")+" "+reason+". +30 round-win points!"
	else: round_message = "Tied round. No round bonus."
	round_history.append({"points":[scores[0]-round_start_scores[0],scores[1]-round_start_scores[1]],"winner":winner})
	finale_sound_step = -1
	finished = (rounds[0]>=3 or rounds[1]>=3 or round_number>=5) if run.enabled else round_number==5
	upgrade_pending = not finished
	upgrade_offers = FAMILIES.duplicate()
	for i in range(upgrade_offers.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var temp = upgrade_offers[i]
		upgrade_offers[i] = upgrade_offers[j]
		upgrade_offers[j] = temp
	upgrade_offers = upgrade_offers.slice(0,3)
	make_routes()
	if finished:
		result_winner = match_winner()
		finale.choose_picture(result_winner)
		run.stage_end(self)
		progression.finalize(self)
		var winner_name := "YOU WIN" if result_winner==0 else ("CPU WINS" if result_winner==1 else "DRAW")
		round_message = winner_name+" / ROUNDS %d : %d / POINTS %d : %d" % [rounds[0],rounds[1],scores[0],scores[1]]

	if result_winner>=0:
		result_variant = result_counts[result_winner]%2
		result_counts[result_winner] += 1

var break_used := [false,false]
var advice_signature := ""
var advice_age := 99.0
var advice_sound_cooldown := 0.0
var break_age := 99.0
const BREAK_BUTTON := Rect2(1140,290,230,45)
const TOOLS_TAB := Rect2(1140,30,230,45)
const TOOLS_AREA := Rect2(1128,25,254,322)
var tools_pinned := false
var tools_hover := 0.0
var tools_reveal := 0.0
func tools_item(index: int) -> Rect2:
	var boxes := [Rect2(1140,85,230,45),Rect2(1140,140,230,40),Rect2(1140,190,230,40),Rect2(1140,240,230,40),BREAK_BUTTON]
	var rect: Rect2 = boxes[index]
	var enter := clampf((tools_reveal-index*0.08)/0.68,0,1)
	rect.position.x += 30*pow(1-enter,3)
	return rect
func tools_item_shown(index: int) -> bool: return tools_reveal>index*0.08+0.05
func tools_visible() -> bool: return tools_pinned or tools_hover>0
func boss_advice() -> Array:
	if boss==0:
		if mutation_last[0]=="": return ["BEAT THE TAX", "ANY VALID COMBO", "First play is safe"]
		var previous: String = {"set":"IDENTICAL MONSTERS","pairs":"PAIRS / ARMIES","type":"TYPE GATHERINGS","run":"MARCHES","rainbow":"APOCALYPSE FAMILY","team":"NAMED TEAMS"}.get(mutation_last[0],mutation_last[0])
		return ["SWITCH COMBO TYPE", "AVOID REPEATING", previous]
	if boss==1:
		if melds.is_empty(): return ["EXTEND TO AVOID TAX", "Table is empty", "New combos lose 6"]
		return ["EXTEND THE TABLE", "ADD TO THIS COMBO", "Avoid the -6 penalty"]
	if boss==2: return ["PLAY 3+ NEW CARDS", "IN ONE VALID PLAY", "Table cards don't count"]
	return []
func draw_boss_advice(g) -> void:
	var lines := boss_advice()
	if lines.is_empty() or tools_reveal>0.05: return
	preload("res://scripts/hellatro_ui.gd").panel(g,Rect2(1135,95,250,150),Color(0.14,0.15,0.18,0.88),Color("656970"))
	var center := Vector2(1260,120)
	g.draw_set_transform(center,-0.055)
	if advice_age<1.8:
		var fade: float=1.0-advice_age/1.8
		for star in 14:
			var point:=Vector2((-110 if star%2==0 else 110)+sin(star*2.4+advice_age*4)*6,-10+fposmod(star*23.0,125))
			var radius: float=(2+3*maxf(0,sin(advice_age*8+star)))*fade
			var tint:=Color(Color.from_hsv(fposmod(star*0.12+advice_age*0.3,1),0.4,1),fade)
			g.draw_line(point-Vector2(radius,0),point+Vector2(radius,0),tint,2)
			g.draw_line(point-Vector2(0,radius),point+Vector2(0,radius),tint,2)
	for heading in [{"text":"BOSS ROUND","y":0,"size":23,"color":Color("ffd177")},{"text":"AVOID THE PENALTY","y":24,"size":15,"color":Color("e5ebdf")}]:
		var width: float = g.font.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.size).x
		var origin := Vector2(-width/2,heading.y)
		g.draw_string_outline(g.font,origin,heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.size,4,Color("081113"))
		g.draw_string(g.font,origin,heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.size,heading.color)
	for row in lines.size():
		var text: String = lines[row]
		var size := 18 if row<2 else 16
		var x: float = -g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
		for i in text.length():
			var letter := text.substr(i,1)
			var point := Vector2(x,55+row*27)
			var tint := Color.from_hsv(fposmod(g.clock*0.12+i*0.035+row*0.12,1.0),0.55,1)
			g.draw_string_outline(g.font,point,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("081113"))
			g.draw_string(g.font,point,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
			x += g.font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	g.draw_set_transform(Vector2.ZERO)
	g.ui_help.offer(Rect2(1130,105,250,160),"AVOID THE BOSS PENALTY",Rules.BOSSES[boss].rule+" You still need a legal combo. This hint follows your own plays.")
func draw_tools(g) -> void:
	draw_boss_advice(g)
	g.button(TOOLS_TAB,"TOOLS / PINNED" if tools_pinned else "TOOLS / HOVER")
	g.ui_help.offer(TOOLS_TAB,"TABLE TOOLS","Hover to see all controls. Click to pin open; click again to unpin.")
	if tools_reveal<=0.01: return
	var height := 269*(1-pow(1-tools_reveal,3))
	g.draw_rect(Rect2(1128,78,254,height),Color("091619"))
	g.draw_rect(Rect2(1128,78,254,height),Color("b78038"),false,2)
	g.draw_line(Vector2(1128,78+height),Vector2(1382,78+height),Color("ffc66a"),3)
	var labels := ["MAIN MENU","COMBINATIONS","MATCH POWERS","JOKER COLLECTION","BREAK USED" if break_used[0] else "BREAK THE TABLE"]
	for i in 5:
		if not tools_item_shown(i): continue
		var rect := tools_item(i)
		var ready := can_break(0)
		if i==4 and ready:
			var pulse := 0.5+0.5*sin(g.clock*4.5)
			for ring in range(4,0,-1):
				g.draw_rect(rect.grow(ring*2),Color(1,0.25,0.035,(0.035+0.025*pulse)),false,3)
		g.button(rect,labels[i],i!=4 or ready)
		if i==4 and ready:
			g.draw_rect(rect.grow(-2),Color(1,0.48,0.12,0.65+0.25*sin(g.clock*4.5)),false,2)
			for spark in 9:
				var phase := fposmod(g.clock*0.7+spark*0.137,1.0)
				var x := rect.position.x+8+fposmod(spark*37.0,rect.size.x-16)
				g.draw_rect(Rect2(x+sin(phase*8+spark)*3,rect.position.y-phase*18,2,3),Color(1,0.45+phase*0.3,0.1,1-phase))
		if i==4: g.ui_help.offer(rect,"BREAK THE TABLE","Once per round for each player. Clear the table for up to 10 round points. Keep your turn and start a fresh combo. CPU can use it too.")

func can_break(owner: int) -> bool:
	return side==owner and not round_over and not melds.is_empty() and not break_used[owner] and draw_flights.is_empty() and banner_age>=reveal_duration() and break_age>=0.65
func break_table(owner: int) -> bool:
	if not can_break(owner): return false
	break_used[owner] = true
	var penalty: int = mini(10,maxi(0,round_scores[owner]))
	round_scores[owner] -= penalty
	scores[owner] -= penalty
	for meld in melds:
		for i in meld.ids.size(): clearing.append({"id":meld.ids[i],"from":center_card(i,meld.ids.size()),"age":0.0})
		discarded.append_array(meld.ids)
	melds.clear()
	flights.clear()
	selected.clear()
	cancel_drag()
	target = -1
	extension_chain = 0
	break_age = 0.0
	cue("DSBAREXP",0.0,-8)
	message = ("You broke" if owner==0 else "CPU broke")+" the table! -%d points. Start a new combo; same turn." % penalty
	cpu_wait = 1.0
	return true
func tick(g, delta: float) -> void:
	sort_age = minf(1.0,sort_age+delta)
	sort_notice_age+=delta
	var pointer: Vector2 = g.get_global_mouse_position()
	if not dragging and (TOOLS_TAB.has_point(pointer) or (tools_visible() and TOOLS_AREA.has_point(pointer))): tools_hover = 0.25
	else: tools_hover = maxf(0,tools_hover-delta)
	tools_reveal = move_toward(tools_reveal,1.0 if tools_visible() else 0.0,delta*5.5)
	break_age += delta
	g.position = Vector2(sin(break_age*105),cos(break_age*87))*26*pow(maxf(0,1-break_age/0.65),2) if g.screen_shake and g.modal=="hell_meld" else Vector2.ZERO
	if is_instance_valid(result_sprite): result_sprite.visible = false
	if progression.active or progression.recap_open or profile.open:
		support.set_player_drawer(g,false)
		if g.modal=="hell_meld": progression.tick(g,delta)
		return
	if is_instance_valid(result_sprite): result_sprite.visible = false
	if g.modal!="hell_meld" or guide or power_panel or support.pending or support.library or round_intro:
		support.set_player_drawer(g,false)
	support.update_drawers(g.get_global_mouse_position(),delta,g.modal=="hell_meld" and not support.pending and not support.library and not guide and not power_panel and not dragging)
	if support.pending:
		var before: float = support.draft_age
		support.draft_age += delta
		for i in support.offers.size():
			if before<i*0.65+1 and support.draft_age>=i*0.65+1:
				g.audio.play("BL_polychrome1" if int(support.VARIANT_TIER.get(support.offers[i],0))>=3 else "BL_holo1" if support.rarity(support.offers[i])!="COMMON" else "BL_card1",-22)
		return
	if support.library: return
	if g.modal!="hell_meld": return
	if guide or power_panel: return
	if round_intro:
		if boss>=0 and round_intro_age<=-4.5: g.audio.play("BL_gong",-23)
		round_intro_age += delta
		var beat := mini(4,int(round_intro_age/2.2))
		if beat!=round_intro_beat:
			round_intro_beat = beat
			g.audio.play("DSGETPOW",-18)
			if boss>=0 and beat==0: g.audio.play("BL_gong",-22)
		if round_intro_age>=ROUND_INTRO_TIME: round_intro = false
		return
	advice_age+=delta
	advice_sound_cooldown=maxf(0,advice_sound_cooldown-delta)
	if boss>=0 and not round_over and tools_reveal<=0.05:
		var next_advice: String=str([round_number,boss,boss_advice()])
		if next_advice!=advice_signature:
			advice_signature=next_advice
			advice_age=0
			if advice_sound_cooldown<=0:
				g.audio.play("BL_highlight2",-20)
				advice_sound_cooldown=3.0
	var signature := str([hands[0],melds,side,round_over,cheat_hints,support.slots,support.stats,support.editions,support.edition_levels,support.drained,upgrades,modifier,relic,relic_used,drew_this_round,enhancements,mutation_last,round_scores,run.stage,boss])
	if signature!=hint_signature:
		hint_signature = signature
		hint_cards = []
		hint_combos = {}
		hint_all = []
		hint_best_gain = -1
		if cheat_hints and side==0 and not round_over:
			var moves := best_move(0)
			hint_cards = moves.legal
			hint_combos = moves.hints
			hint_all = moves.all
			for option in hint_all: hint_best_gain = maxi(hint_best_gain,option.gain)
	if draw_flights.is_empty() and not round_over:
		support.reminder_age = minf(support.REMINDER_TIME,support.reminder_age+delta)
	age += delta
	for sound in sound_cues:
		sound.delay -= delta
		if sound.delay<=0: g.audio.play(sound.key,sound.volume)
	sound_cues = sound_cues.filter(func(c): return c.delay>0)
	for card in draw_flights: card.age += delta
	draw_flights = draw_flights.filter(func(c): return c.age<0.85)
	for card in clearing: card.age += delta
	clearing = clearing.filter(func(c): return c.age<0.75)
	while lifts.size()<hands[0].size(): lifts.append(0.0)
	for i in hands[0].size(): lifts[i] = lerpf(float(lifts[i]),32.0 if selected.has(i) else 0.0,1-exp(-delta*15))
	banner_age += delta
	if round_over and banner_age>=reveal_duration():
		result_age += delta
		if finished:
			var step := mini(round_history.size(),int(maxf(0,result_age-0.5)/2.0))
			if step!=finale_sound_step:
				finale_sound_step = step
				g.audio.play("DSBAREXP" if step<round_history.size() else "DSGETPOW",-18)
	final_turn_age += delta
	if not round_over and turns[side]==9 and not final_turn_seen[side] and banner_age>=reveal_duration() and draw_flights.is_empty():
		final_turn_seen[side] = true
		final_turn_owner = side
		final_turn_age = 0.0
		g.audio.play("DSGETPOW",-16)
		if side==1: cpu_wait = maxf(cpu_wait,2.5)
	for flight in flights: flight.age += delta
	flights = flights.filter(func(f): return f.age<PLACE_TRAVEL+PLACE_SETTLE)
	if side==1 and not round_over and not guide and banner_age>=reveal_duration() and draw_flights.is_empty():
		cpu_wait -= delta
		if cpu_wait<=0:
			var move := best_move(1)
			if move.indices.is_empty():
				if can_break(1):
					var old_table := melds
					melds = []
					var fresh := best_move(1)
					melds = old_table
					if not fresh.indices.is_empty():
						break_table(1)
						return
				draw_one(1)
			else: play(1,move.indices,move.target)
	if finished: g.ended = true

func hand_center(index: int, count: int) -> Vector2:
	var step := minf(135,880.0/maxi(1,count-1))
	var x: float = (index-(count-1)/2.0)*step
	return Vector2(835+x,770+pow(absf(x)/600,2)*28)

func sort_hand(mode: String) -> void:
	if sort_age<0.75 or dragging or not draw_flights.is_empty(): return
	var order: Array = range(hands[0].size())
	var types := ["FIRE","BULLET","ENERGY","ROCKET","MELEE"]
	order.sort_custom(func(a,b):
		var ca: Dictionary = card_data(hands[0][a])
		var cb: Dictionary = card_data(hands[0][b])
		if hands[0][a]==JOKER or hands[0][b]==JOKER:
			return hands[0][a]!=JOKER and hands[0][b]==JOKER
		if mode=="type" and ca.type!=cb.type: return types.find(ca.type)<types.find(cb.type)
		if ca.cost!=cb.cost: return ca.cost<cb.cost
		if hands[0][a]!=hands[0][b]: return hands[0][a]<hands[0][b]
		return a<b)
	var old_hand: Array = hands[0].duplicate()
	var old_selected: Array = selected.duplicate()
	var old_lifts: Array = lifts.duplicate()
	selected.clear()
	lifts.clear()
	sort_origins.clear()
	for i in order.size():
		var source: int = order[i]
		hands[0][i] = old_hand[source]
		sort_origins.append(hand_center(source,order.size()))
		lifts.append(old_lifts[source] if source<old_lifts.size() else 0.0)
		if old_selected.has(source): selected.append(i)
	sort_age = 0.0
	sort_mode = mode
	sort_notice_age = 0.0
	cue("BL_cardFan2",0.0,5.0)
	for slide in 2:
		cue("BL_cardSlide1" if audio_random.randi_range(0,1)==0 else "BL_cardSlide2",0.06+slide*0.16,1.0)
	hint_signature = ""

func sorted_card_center(index: int) -> Vector2:
	var target := hand_center(index,hands[0].size())
	if index>=sort_origins.size() or sort_age>=0.75: return target
	var t := clampf((sort_age-index*0.015)/0.52,0,1)
	var ease := 1-pow(1-t,3)
	return (sort_origins[index] as Vector2).lerp(target,ease)+Vector2(0,-sin(t*PI)*24)

func center_card(index: int, count: int) -> Vector2:
	return Vector2(805+(index-(count-1)/2.0)*minf(145,790.0/maxi(1,count-1)),410)

func cancel_drag() -> void:
	dragging = false
	pressed_card = -1
	drag_cards.clear()

func hand_hit(pos: Vector2) -> int:
	if sort_age<0.75: return -1
	for i in range(hands[0].size()-1,-1,-1):
		var center := hand_center(i,hands[0].size())-Vector2(0,float(lifts[i]) if i<lifts.size() else 0.0)
		if Rect2(center-Vector2(77,105),Vector2(155,210)).has_point(pos): return i
	return -1

func draw_card(g, id: int, center: Vector2, size: Vector2, tilt := 0.0, chosen := false) -> void:
	var local: Vector2 = (g.get_global_mouse_position()-center)/size
	var hovered: bool = Rect2(center-size/2,size).has_point(g.get_global_mouse_position()) and not support.pending and not support.library and not power_panel
	g.draw_set_transform_matrix(preload("res://scripts/card_tilt.gd").pose(center,local.x,hovered,tilt,g.clock,id+center.x*0.01,local.y))
	var rect := Rect2(-size/2,size)
	g.draw_style_box(card_style(chosen),rect)
	var d: Dictionary = card_data(id)
	var explanation: String = "Rank %d, %s damage type. Combine matching monsters, damage types or consecutive ranks; see the field guide for teams." % [d.cost,d.type]
	if id==JOKER: explanation = "Romero is a WILD monster card: replaces one missing monster, then keeps that identity while on the table. Support Jokers occupy separate slots."
	if enhancements.has(id): explanation += " "+enhancements[id]+(": +4 points when played." if enhancements[id]=="GILDED" else ": +8 points when extending the combo on the table.")
	if support.drained[0].has(id): explanation += " Your copies are drained this round: their enhancement is inactive. CPU copies are unaffected."
	g.ui_help.offer(Rect2(center-size/2,size),d.name,explanation)
	var frames: Array = g.art.textures.get(d.art,[])
	if not frames.is_empty():
		var tex: Texture2D = frames[int(age*2)%frames.size()]
		var dimensions: Vector2 = tex.get_size()
		dimensions *= minf(size.x*0.8/dimensions.x,size.y*0.63/dimensions.y)
		var sprite_rect := Rect2(Vector2(-dimensions.x/2,-size.y*0.25),dimensions)
		if id!=JOKER and Cards.base_id(id)==14:
			# Spectre uses Pinky's silhouette, with a spectral shimmer instead of solid flesh.
			for ghost in [-1,1]:
				g.draw_texture_rect(tex,Rect2(sprite_rect.position+Vector2(ghost*(3+sin(age*4)*2),0),dimensions),false,Color(0.12,0.8,1,0.13))
			g.draw_texture_rect(tex,sprite_rect,false,Color(0.12,0.85,1,0.52+sin(age*3)*0.08))
			for row in range(0,int(dimensions.y),7):
				var stripe := Rect2(sprite_rect.position+Vector2(sin(age*7+row)*2,row),Vector2(dimensions.x,minf(2,dimensions.y-row)))
				var source := Rect2(0,row/dimensions.y*tex.get_height(),tex.get_width(),stripe.size.y/dimensions.y*tex.get_height())
				g.draw_texture_rect_region(tex,stripe,source,Color(0.2,0.9,1,0.25))
		else:
			g.draw_texture_rect(tex,sprite_rect,false)
	if enhancements.has(id):
		var enhanced_color := Color("ffd679") if enhancements[id]=="GILDED" else Color("6adfff")
		g.draw_rect(rect.grow(-3),enhanced_color,false,2)
		g.label_at(Vector2(-size.x/2+8,size.y/2-35),enhancements[id],12 if size.x>120 else 8,enhanced_color)
	if id==JOKER or enhancements.has(id):
		var perimeter := 2*(size.x+size.y)
		for spark in 20:
			var distance := fposmod(age*95+spark*perimeter/20,perimeter)
			var point := Vector2.ZERO
			if distance<size.x: point = Vector2(distance,0)
			elif distance<size.x+size.y: point = Vector2(size.x,distance-size.x)
			elif distance<2*size.x+size.y: point = Vector2(2*size.x+size.y-distance,size.y)
			else: point = Vector2(0,perimeter-distance)
			var color := Color.from_hsv(fposmod(age*0.2+spark/20.0,1),0.8,1)
			if id!=JOKER: color = Color("ffdf70") if enhancements[id]=="GILDED" else Color("6aeaff")
			g.draw_rect(Rect2(point-size/2-Vector2(2,2),Vector2(4,4)),color)
	var font_size: int = g.readable_size(17) if size.x>120 else 12
	while font_size>8 and g.font.get_string_size(d.name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>size.x-16: font_size -= 1
	g.label_at(rect.position+Vector2(8,23),d.name,font_size,g.INK)
	g.label_at(Vector2(-size.x/2+8,size.y/2-14),("WILD" if id==JOKER else "%d / %s" % [d.cost,d.type]),g.readable_size(14) if size.x>120 else 11,g.TYPE_COLORS.get(d.type,Color("ffe594")))
	if hovered: g.draw_line(rect.position+Vector2(5,3),rect.position+Vector2(size.x-5,3),Color(1,1,1,0.65),2)
	g.draw_set_transform(Vector2.ZERO)

func card_style(chosen: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("17312e") if chosen else Color("111e20")
	style.border_color = Color("ffd979") if chosen else Color("889c8d")
	style.set_border_width_all(3 if chosen else 2)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(0,0,0,0.6)
	style.shadow_size = 7
	style.shadow_offset = Vector2(3,5)
	return style

func draw(g) -> void:
	if profile.open:
		profile.draw(g)
		return
	if progression.recap_open:
		progression.draw_recap(g,self)
		return
	if progression.active:
		if guide: draw_guide(g)
		else: progression.draw(g,self)
		return
	if power_panel and round_over and upgrade_pending:
		g.draw_menu_backdrop()
		g.ui_help.reset()
		preload("res://scripts/hellatro_ui.gd").routes(g,self)
		return
	g.draw_rect(Rect2(0,0,1440,940),Color(0.015,0.07,0.055,0.10))
	preload("res://scripts/hellatro_ui.gd").text(g,Vector2(340,60),"THE TABLE",32,g.INK)
	if run.enabled: g.label_at(Vector2(340,96),"CPU PRESSURE +%d / PLAY" % run.pressure(),20,Color("ffda68"))
	if boss>=0:
		var tint := Color.from_hsv(fmod(g.clock*0.12,1.0),0.5,1.0)
		g.label_at(Vector2(340,143),"BOSS / "+Rules.BOSSES[boss].name,24,tint)
		g.ui_help.offer(Rect2(330,115,420,38),Rules.BOSSES[boss].name,Rules.BOSSES[boss].rule+" Both players; before Joker bonuses.")
	g.button(RADIO_BUTTON,"F8")
	for i in hands[1].size():
		if draw_flights.any(func(c): return c.owner==1 and c.slot==i): continue
		draw_back(g,cpu_card(i),Vector2(56,82),0.0,cpu_card_back)
	for i in 4 if not stock.is_empty() else 0:
		draw_back(g,DRAW_PILE+Vector2(i*3,-i*4),Vector2(100,144))
	g.label_at(Vector2(1310,518),"%d LEFT" % stock.size(),16,g.INK)
	g.label_at(Vector2(1303,543),"DRAW / PASS",12,g.ORANGE)
	g.label_at(Vector2(660,140),"CPU: %d CARDS / TURN %d OF 10" % [hands[1].size(),mini(10,turns[1]+1)],16,g.MUTED)
	if modifier>=0:
		g.draw_rect(Rect2(330,172,770,28),Color(1.0,0.48,0.16,0.05+sin(age*2)*0.02))
		g.draw_line(Vector2(330,203),Vector2(1100,203),Color(1.0,0.48,0.16,0.25+sin(age*2)*0.1),1)
		g.label_at(Vector2(340,197),"ROUND: "+MODIFIERS[modifier].name+" / "+MODIFIERS[modifier].rule,21,g.ORANGE)
	if relic>=0:
		g.label_at(Vector2(340,230),RELICS[relic].name+" / "+RELICS[relic].rule,20,g.INK)
		for owner in 2: draw_relic_status(g,owner,Rect2(650+owner*155,151,145,19))
	preload("res://scripts/hellatro_ui.gd").panel(g,CENTER,Color(0.04,0.12,0.12,0.23),Color("a8b69c") if dragging else Color(0.5,0.7,0.65,0.22))
	if melds.is_empty():
		g.label_at(Vector2(535,365),"DROP A COMBINATION HERE",26,g.MUTED)
		g.label_at(Vector2(510,410),"Extend what is left, or draw and pass.",18,g.MUTED)
	else:
		var meld: Dictionary = melds[0]
		animated_combo_title(g,meld.name+" / "+str(meld.points)+" POINTS",Vector2(355,285),23,1.0,false)
		for i in meld.ids.size():
			if flights.any(func(f): return f.slot==i and f.age<PLACE_TRAVEL+PLACE_SETTLE): continue
			var impact := clampf((banner_age-0.72)/0.38,0,1)
			var shake := Vector2(sin(banner_age*85),cos(banner_age*69))*(1-impact)*9*float(g.screen_shake) if banner_age>=0.72 else Vector2.ZERO
			var pose := celebration_pose(i,meld.ids.size())
			draw_card(g,meld.ids[i],pose.center+shake,Vector2(145,205)*pose.scale*(1+sin(impact*PI)*0.12),pose.tilt)
	if not melds.is_empty() and melds[0].ids.has(JOKER):
		var slot: int = melds[0].ids.find(JOKER)
		var identity: int = melds[0].get("resolved_ids",melds[0].ids)[slot]
		g.label_at(Vector2(340,575),"ROMERO PLAYS AS: "+card_data(identity).name,14,Color("ffe594"))
	g.label_at(Vector2(1130,565),"DISCARDED: "+str(discarded.size()),14,g.MUTED)
	if sort_notice_age<2.2:
		var fade: float=clampf((2.2-sort_notice_age)/0.4,0,1)
		var rise: float=4*(1-clampf(sort_notice_age/0.18,0,1))
		g.label_at(Vector2(340,605+rise),"SORTED BY VALUE / LOW TO HIGH" if sort_mode=="value" else "SORTED BY DAMAGE TYPE / MATCHING TYPES TOGETHER",22,Color(Color("dab8ff") if sort_mode=="value" else Color("8ce9ce"),fade))
	else:
		g.label_at(Vector2(340,605),message.left(98),18,g.INK)
	g.label_at(Vector2(340,641),"YOUR TURN %d / 10 / %d CARDS" % [mini(10,turns[0]+1),hands[0].size()] if side==0 else "CPU IS THINKING...",24,g.ORANGE)
	g.label_at(Vector2(340,667),"Drag selected cards to play. Hover cards for details.",18,g.INK)
	for i in hands[0].size():
		if dragging and drag_cards.has(i): continue
		if draw_flights.any(func(c): return c.owner==0 and c.slot==i): continue
		var center := sorted_card_center(i)
		if i<lifts.size(): center.y -= float(lifts[i])
		var hint := hint_cards.has(i) and cheat_hints and side==0 and not round_over and banner_age>=reveal_duration() and draw_flights.is_empty()
		var wiggle := sin(age*11+i*0.7) if hint else 0.0
		center.y += wiggle*5
		draw_card(g,hands[0][i],center,Vector2(155,210),(i-(hands[0].size()-1)/2.0)*0.018+sin(age*2+i)*0.003+wiggle*0.035,selected.has(i) or hint)
		if hint and hands[0][i]==JOKER:
			var badge := Rect2(center+Vector2(-76,78),Vector2(152,27))
			g.draw_rect(badge,Color("102824"))
			g.draw_rect(badge,Color("80f5bf"),false,2)
			g.label_at(badge.position+Vector2(8,19),"CAN EXTEND" if not melds.is_empty() else "CAN COMBINE",14,Color("80f5bf"))
	if cheat_hints and side==0 and not round_over and banner_age>=reveal_duration():
		var hovered := hand_hit(g.get_global_mouse_position())
		if hint_combos.has(hovered):
			offer_combo_hints(g,Rect2(hand_center(hovered,hands[0].size())-Vector2(85,135),Vector2(170,250)),hint_combos[hovered])
	g.button(PLAY_BUTTON,"PLAY SELECTION",side==0 and not selected.is_empty() and not round_over and banner_age>=reveal_duration())
	g.button(DRAW_BUTTON,"DRAW / PASS",side==0 and not round_over and draw_flights.is_empty() and banner_age>=reveal_duration())
	g.button(SORT_BUTTON,"SORT",sort_age>=0.75 and not dragging and draw_flights.is_empty())
	g.ui_help.offer(SORT_BUTTON,"SORT HAND","Click to alternate between value and damage type. Next: "+("DAMAGE TYPE" if sort_mode=="value" else "VALUE")+". Selected cards stay selected.")
	g.button(GUIDE_BUTTON,"FIELD GUIDE")
	g.button(CLEAR_BUTTON,"CLEAR SELECTION")
	if cheat_hints:
		g.label_at(Vector2(1135,610),"GOD HINTS / HOVER",14,Color("ffe594"))
		offer_combo_hints(g,Rect2(1125,585,250,35),hint_all)
	g.label_at(Vector2(1280,878),"STOCK: "+str(stock.size()),16,g.MUTED)
	for flight in flights:
		if flight.age<0 or flight.age>=PLACE_TRAVEL+PLACE_SETTLE: continue
		var t := 1-pow(1-clampf(flight.age/PLACE_TRAVEL,0,1),3)
		var center: Vector2 = flight.from.lerp(flight.to,t)+Vector2(0,-sin(t*PI)*35)
		var pop: float=1.0+0.10*sin(clampf((flight.age-PLACE_TRAVEL)/PLACE_SETTLE,0,1)*PI)
		draw_card(g,flight.id,center,Vector2(155,210).lerp(Vector2(145,205),t)*pop,sin(t*PI)*0.09,true)
	for card in clearing:
		if card.age<0: continue
		var t := smoothstep(0,1,clampf(card.age/0.7,0,1))
		draw_card(g,card.id,card.from.lerp(Vector2(1550,520),t)+Vector2(0,-sin(t*PI)*65),Vector2(145,205)*(1-t*0.5),t*0.45)
	if dragging:
		for i in drag_cards.size(): draw_card(g,hands[0][drag_cards[i]],drag_position+Vector2(i*28,-sin(age*5)*3),Vector2(155,210),(i-(drag_cards.size()-1)/2.0)*0.05,true)
	for card in draw_flights:
		if card.age<0: continue
		var progress := smoothstep(0,1,clampf(card.age/0.85,0,1))
		var destination := hand_center(card.slot,hands[0].size()) if card.owner==0 else cpu_card(card.slot)
		var center: Vector2 = DRAW_PILE.lerp(destination,progress)+Vector2(0,-sin(progress*PI)*110)
		var size := Vector2(100,144).lerp(Vector2(155,210) if card.owner==0 else Vector2(56,82),progress)
		if card.owner==0 and progress>0.55:
			size.x *= maxf(0.08,(progress-0.55)/0.45)
			draw_card(g,card.id,center,size,-sin(progress*PI)*0.18,true)
		else: draw_back(g,center,size,sin(progress*PI)*0.18,cpu_card_back if card.owner==1 else "")
	effects.draw(g,self)
	preload("res://scripts/hellatro_ui.gd").sidebar(g,self)
	if banner_age<reveal_duration():
		draw_combo_projectiles(g)
		draw_announcement(g)
	if not guide and not power_panel and not round_over: draw_final_turn(g)
	if guide: draw_guide(g)
	if finished and round_over and banner_age>=reveal_duration():
		finale.draw(g,self)
		return
	if round_over and banner_age>=reveal_duration() and not guide:
		if not power_panel:
			if boss>=0: draw_boss_reaction(g)
			else: draw_result_popup(g)
		draw_result_frame(g,Rect2(550,310,850,270))
		g.label_at(Vector2(585,370),"MATCH COMPLETE" if finished else "ROUND COMPLETE",32,g.ORANGE)
		g.label_at(Vector2(585,420),round_message,16,g.INK)
		effects.draw_tally(g,self)
		g.button(Rect2(590,480,350,60),"PLAY AGAIN" if finished else "CHOOSE ROUTE")
		g.button(Rect2(980,480,350,60),"MAIN MENU")

	if power_panel: draw_powers(g)
	if not power_panel and not guide: support.draw(g,self)
	if not power_panel and not guide and not support.pending and not support.library and not round_intro and not round_over: draw_tools(g)
	if round_intro and not support.pending: draw_round_intro(g)

func draw_final_turn(g) -> void:
	if final_turn_owner<0 or final_turn_owner!=side or turns[side]!=9: return
	var accent := Color("ffd16c") if side==0 else Color("ff8957")
	g.draw_rect(Rect2(39,681,230,32),Color(accent,0.45+0.25*sin(final_turn_age*5)),false,2)

func draw_result_frame(g, rect: Rect2) -> void:
	var trim := Color("e9a344")
	g.draw_rect(Rect2(rect.position+Vector2(7,9),rect.size),Color(0,0,0,0.65))
	g.draw_rect(rect.grow(6),Color("080c0c"))
	g.draw_rect(rect,Color("303a3a"))
	g.draw_rect(rect.grow(-5),Color("0b1718"))
	g.draw_rect(rect.grow(-1),Color("65716b"),false,2)
	g.draw_rect(rect.grow(-7),trim.darkened(0.4),false,1)
	# Riveted corner plates and bright angular brackets.
	for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		var point: Vector2 = rect.position+rect.size*corner
		var inward: Vector2 = Vector2.ONE-corner*2
		var plate := Rect2(point+Vector2(-23 if corner.x>0 else 0,-23 if corner.y>0 else 0),Vector2(23,23))
		g.draw_rect(plate,Color("424c47"))
		g.draw_circle(point+inward*12,3,Color("0b1010"))
		g.draw_circle(point+inward*11,1,Color("b4b6a0"))
		g.draw_line(point+Vector2(inward.x*37,0),point,trim,3)
		g.draw_line(point,point+Vector2(0,inward.y*37),trim,3)
	# Short animated energy strip, kept within the top metal rail.
	var travel := fposmod(result_age*100.0,rect.size.x-160.0)
	var start := rect.position+Vector2(45+travel,2)
	g.draw_line(start,start+Vector2(55,0),Color("ffe3a0"),3)
	g.draw_line(rect.position+Vector2(30,95),rect.position+Vector2(rect.size.x-30,95),Color("3c4942"),1)

func boss_remark() -> String:
	if round_award_owner<0: return "A draw? Hell demands a rematch!"
	var defeated := round_award_owner==0
	match boss:
		0: return "Keep your points. I'll collect next time!" if defeated else "Your debt to Hell keeps growing!"
		1: return "You broke my gate. Enjoy the next one!" if defeated else "Nobody leaves through MY gate!"
		_: return "That combo was too much to swallow!" if defeated else "Small combos. Such a tasty snack!"

func draw_boss_reaction(g) -> void:
	# Fit the entire monster inside the left column, with room for its horns/feet.
	var arrival := 1.0-pow(1.0-clampf(result_age/0.9,0,1),3)
	var top := lerpf(960.0,320.0,arrival)
	preload("res://scripts/presentation_fx.gd").vortex(g,Vector2(720,380),250,g.clock,Color("e975ff"),1.0)
	g.frontend.draw_monster(g,["BOSS","CYBR","FATT"][boss],Rect2(30,top,390,560))
	if result_age<0.65: return
	var box := Rect2(30,150,400,145)
	g.draw_rect(box,Color("101e22"))
	g.draw_rect(box,Color("ffb35f"),false,2)
	g.label_at(box.position+Vector2(15,28),Rules.BOSSES[boss].name,19,g.ORANGE)
	var line := ""
	var y := 60
	for word in boss_remark().split(" "):
		if g.font.get_string_size(line+word,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>365:
			g.label_at(box.position+Vector2(15,y),line,18,g.INK)
			y += 25
			line = ""
		line += word+" "
	g.label_at(box.position+Vector2(15,y),line,18,g.INK)

func draw_result_popup(g) -> void:
	if result_winner<0: return
	var key := "%s-win-%d" % ["player" if result_winner==0 else "cpu",result_variant+1]
	if not result_art.has(key):
		result_art[key] = load("res://assets/results/"+key+".png")
	var texture: Texture2D = result_art[key]
	if texture==null: return
	# Rise from below the viewport, leaving the result text and buttons clear.
	var progress := clampf(result_age/0.8,0.0,1.0)
	var eased := 1.0-pow(1.0-progress,3.0)
	var size := texture.get_size()*(880.0/texture.get_height())
	var top := lerpf(960.0,80.0,eased)
	draw_outlined_result(g,texture,Vector2(20,top),880.0/texture.get_height())

func draw_outlined_result(g, texture: Texture2D, pos: Vector2, art_scale: float) -> void:
	if not is_instance_valid(result_sprite):
		result_sprite = Sprite2D.new()
		result_sprite.centered = false
		var outline := ShaderMaterial.new()
		outline.shader = load("res://assets/shaders/result_outline.gdshader")
		result_sprite.material = outline
		g.add_child(result_sprite)
	result_sprite.texture = texture
	result_sprite.position = pos
	result_sprite.scale = Vector2.ONE*art_scale
	result_sprite.material.set_shader_parameter("source_pixels_per_screen_pixel",1.0/art_scale)
	result_sprite.visible = true

func handle(g, event: InputEvent) -> void:
	if profile.open:
		profile.handle(event)
		return
	if progression.recap_open:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: progression.recap_open = false
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(350,780,300,50).has_point(event.position): profile.open = true
			if Rect2(790,780,300,50).has_point(event.position): progression.recap_open = false
		return
	if progression.active:
		if guide:
			if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: guide = false
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				if Rect2(190,760,210,50).has_point(event.position): guide_page = posmod(guide_page-1,GUIDE_PAGES)
				elif Rect2(1040,760,210,50).has_point(event.position): guide_page = (guide_page+1)%GUIDE_PAGES
				elif Rect2(600,760,240,50).has_point(event.position): guide = false
			return
		progression.handle(g,self,event)
		return
	if event is InputEventKey and event.keycode==KEY_SPACE and not event.pressed:
		support.set_player_drawer(g,false)
		return
	if round_intro and not support.pending:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_ESCAPE]: round_intro = false
		if event is InputEventMouseButton and event.pressed and Rect2(1120,810,180,45).has_point(event.position): round_intro = false
		return
	if not power_panel and not guide and support.handle(g,self,event): return
	if event is InputEventKey and event.pressed and not event.echo and event.unicode>=32:
		cheat_buffer = (cheat_buffer+String.chr(event.unicode).to_lower()).right(HINT_CHEAT.length())
		if cheat_buffer==HINT_CHEAT:
			cheat_hints = not cheat_hints
			cheat_buffer = ""
			hint_signature = ""
			message = "ROMERO GOD: combo hints "+("ON. Playable cards wiggle." if cheat_hints else "OFF.")
			g.audio.play("DSGETPOW" if cheat_hints else "DSSWTCHN",-16)
			return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		if pressed_card>=0: cancel_drag()
		elif power_panel:
			power_panel = false
		elif guide: guide = false
		else: g.frontend.open(g)
		return
	if event is InputEventMouseMotion and pressed_card>=0:
		drag_position = event.position
		if not dragging and press_position.distance_to(drag_position)>9:
			dragging = true
			drag_cards = selected.duplicate() if selected.has(pressed_card) else [pressed_card]
		return
	if not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT): return
	var pos: Vector2 = event.position
	if not event.pressed:
		if pressed_card>=0:
			if dragging:
				if CENTER.has_point(pos):
					if not play(0,drag_cards.duplicate(),-1): message = "That pattern does not fit the table. Check the field guide and try again."
			elif selected.has(pressed_card): selected.erase(pressed_card)
			else: selected.append(pressed_card)
			cancel_drag()
		return
	if power_panel:
		if Rect2(35,738,238,63).has_point(pos): progression.recap_open = true; return
		if Rect2(35,822,238,63).has_point(pos):
			g.frontend.open(g)
			g.modal = "options"
			return
		if Rect2(600,790,240,50).has_point(pos) and not (round_over and upgrade_pending):
			power_panel = false
		elif round_over and upgrade_pending:
			for i in upgrade_offers.size():
				if route_choice_rect(i).has_point(pos): choose_upgrade(i)
		return
	if guide:
		if Rect2(190,760,210,50).has_point(pos): guide_page = posmod(guide_page-1,GUIDE_PAGES)
		elif Rect2(1040,760,210,50).has_point(pos): guide_page = (guide_page+1)%GUIDE_PAGES
		elif Rect2(600,760,240,50).has_point(pos): guide = false
		return
	if round_over:
		if banner_age<reveal_duration(): return
		if finished:
			if not finale.done(self):
				if Rect2(1120,820,220,40).has_point(pos): result_age = finale.duration(self)
				return
			if not profile.pending_score.is_empty() and (Rect2(550,800,340,55).has_point(pos) or Rect2(960,800,340,55).has_point(pos)):
				g.frontend.show_scores(g)
				return
			if Rect2(1040,705,280,48).has_point(pos): progression.recap_open = true
			elif Rect2(550,800,340,55).has_point(pos):
				if run.enabled and result_winner!=1: run.continue_stage(g,self)
				else: start(g)
			elif Rect2(960,800,340,55).has_point(pos): g.frontend.open(g)
			return
		if Rect2(590,480,350,60).has_point(pos):
			if finished: start(g)
			else:
				power_panel = true
		elif Rect2(980,480,350,60).has_point(pos): g.frontend.open(g)
		return
	if Rect2(35,738,238,63).has_point(pos): progression.recap_open = true; return
	if Rect2(35,822,238,63).has_point(pos):
		g.frontend.open(g)
		g.modal = "options"
		return
	if TOOLS_TAB.has_point(pos):
		tools_pinned = not tools_pinned
		tools_hover = 0.25
		return
	if tools_visible() and TOOLS_AREA.has_point(pos):
		if tools_item_shown(4) and tools_item(4).has_point(pos): break_table(0)
		elif tools_item_shown(0) and tools_item(0).has_point(pos):
			cancel_drag()
			g.frontend.open(g)
		elif tools_item_shown(1) and tools_item(1).has_point(pos): guide = true
		elif tools_item_shown(2) and tools_item(2).has_point(pos): power_panel = true
		elif tools_item_shown(3) and tools_item(3).has_point(pos): support.library = true
		return
	if RADIO_BUTTON.has_point(pos): g.radio.open(g)
	elif side==0 and banner_age>=reveal_duration() and draw_flights.is_empty():
		if PLAY_BUTTON.has_point(pos):
			if sort_age>=0.75 and not play(0,selected.duplicate(),-1): message = "No matching pattern. Check the field guide and try again."
		elif DRAW_BUTTON.has_point(pos) or Rect2(DRAW_PILE-Vector2(55,80),Vector2(115,170)).has_point(pos):
			if sort_age>=0.75:
				draw_one(0)
		elif SORT_BUTTON.has_point(pos):
			sort_hand("type" if sort_mode=="value" else "value")
		elif GUIDE_BUTTON.has_point(pos):
			guide = true
		elif CLEAR_BUTTON.has_point(pos): selected.clear()
		else:
			pressed_card = hand_hit(pos)
			press_position = pos
			drag_position = pos

func centered(g, text: String, y: float, size: int, color: Color) -> void:
	g.draw_string_outline(g.font,Vector2(-g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color(0,0,0,color.a))
	g.draw_string(g.font,Vector2(-g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func animated_combo_title(g, text: String, origin: Vector2, size: int, alpha := 1.0, align_center := true) -> void:
	var width: float = g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x: float = origin.x-width/2.0 if align_center else origin.x
	for i in text.length():
		var letter := text.substr(i,1)
		var phase: float = g.clock*3.0-i*0.38
		var lift := sin(phase)*2.5
		var shine := pow(maxf(0.0,sin(phase*0.7)),8.0)
		var tint := Color("efac4d").lerp(Color("fff6c5"),shine)
		tint.a = alpha
		var point := Vector2(x,origin.y+lift)
		g.draw_string_outline(g.font,point,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(0,0,0,alpha))
		g.draw_string(g.font,point+Vector2(0,2),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(0.55,0.12,0.02,alpha*0.7))
		g.draw_string(g.font,point,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)
		x += g.font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func draw_announcement(g) -> void:
	if announcement.is_empty(): return
	var t := banner_age-0.72
	if t<0: return
	var upgraded: bool = announcement.upgrade
	var tint := Color("ffb05c") if announcement.owner==1 else Color("8fffe0")
	var fade := clampf((reveal_duration()-banner_age)/0.4,0,1)
	var punch := 1.0+pow(1-clampf(t/0.28,0,1),2)*(0.65 if upgraded else 0.4)
	var force := 1.0 if upgraded else 0.55
	if t<0.16: g.draw_rect(Rect2(0,0,1440,940),Color(tint,(1-t/0.16)*0.22*force))
	for i in 40 if upgraded else 22:
		var angle := i*2.39996
		var distance := 70+t*(160+(i%5)*55)
		var pos := Vector2(720,390)+Vector2(cos(angle)*1.7,sin(angle))*distance
		var alpha := clampf(1-t/1.1,0,1)
		g.draw_rect(Rect2(pos,Vector2(5+i%4,5+i%4)),Color(tint,alpha))
	g.draw_set_transform(Vector2(720+sin(t*74)*maxf(0,1-t/0.3)*minf(14,announcement.gain/7.0)*float(g.screen_shake),220),0,Vector2.ONE*punch)
	g.draw_rect(Rect2(-540,-10,1080,155),Color(0.025,0.045,0.04,0.96*fade))
	g.draw_line(Vector2(-540,-10),Vector2(540,-10),Color(tint,fade),4 if upgraded else 2)
	for i in 16 if upgraded else 8:
		var angle := i*TAU/(16 if upgraded else 8)
		var origin := Vector2(cos(angle)*490,sin(angle)*65+60)
		g.draw_line(origin,origin+Vector2(cos(angle),sin(angle))*minf(t*75,40),Color(tint,fade*(1-clampf(t/1.4,0,1))),3)
	centered(g,("CPU" if announcement.owner==1 else "YOU")+(" / COMBO UPGRADED!" if upgraded else " / COMBO PLAYED!"),16,18,Color(tint,fade))
	var title_size := 44 if upgraded else 36
	while g.font.get_string_size(banner,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>1020: title_size -= 1
	animated_combo_title(g,banner,Vector2(0,58),title_size,fade)
	var support_events: Array = announcement.get("support_events",[])
	var initial_gain: int = announcement.gain-announcement.get("support_bonus",0)
	var gain := int(round(initial_gain*smoothstep(0,1,clampf((t-0.25)/0.65,0,1))))
	var joker_time := banner_age-1.7
	if joker_time>=0:
		for i in support_events.size():
			if joker_time<i*JOKER_BEAT: break
			var previous: int = initial_gain if i==0 else support_events[i-1].get("total",initial_gain)
			var target_score: int = support_events[i].get("total",announcement.gain)
			gain = int(round(lerpf(previous,target_score,smoothstep(0,1,clampf((joker_time-i*JOKER_BEAT)/0.65,0,1)))))
		if joker_time>=support_events.size()*JOKER_BEAT: gain = announcement.gain
	centered(g,"+%d POINTS" % gain,102,38 if upgraded else 32,Color(tint,fade))
	var detail := "%d TOTAL" % announcement.points
	if upgraded: detail = "%d > %d / INCREASE EARNED" % [announcement.old_points,announcement.points]
	if announcement.get("round_bonus",0)>0 or announcement.get("relic_bonus",0)>0 or announcement.get("power_bonus",0)>0:
		detail = "%d BASE + %d ROUND + %d RELIC + %d POWERS" % [announcement.base,announcement.round_bonus,announcement.relic_bonus,announcement.get("power_bonus",0)]
	elif announcement.new: detail += " / FIRST SIGHTING"
	if announcement.get("support_bonus",0)>0: detail += " + %d JOKERS" % announcement.support_bonus
	if announcement.get("run_bonus",0)>0: detail += " / RUN +%d" % announcement.run_bonus
	if announcement.get("boss_penalty",0)>0: detail += " / BOSS -%d" % announcement.boss_penalty
	centered(g,detail,130,14,Color(0.85,0.88,0.8,fade))
	if not support_events.is_empty() and joker_time>=0:
		var event: Dictionary = support_events[mini(support_events.size()-1,int(joker_time/JOKER_BEAT))]
		centered(g,support.DATA[event.id][1]+" / "+event.text,160,19,Color("ffe594")*Color(1,1,1,fade))
	g.draw_set_transform(Vector2.ZERO)
	if not support_events.is_empty() and joker_time>=0 and joker_time<support_events.size()*JOKER_BEAT:
		var span: float = JOKER_BEAT
		var event_index := mini(support_events.size()-1,int(joker_time/span))
		var phase := clampf((joker_time-event_index*span)/span,0,1)
		var event: Dictionary = support_events[event_index]
		var size := Vector2(160,225)*(0.8+0.2*sin(phase*PI))
		var position := Vector2(720,555)+Vector2(sin(phase*TAU)*12,-sin(phase*PI)*30)
		for ray in 12:
			var direction := Vector2.from_angle(ray*TAU/12+t)
			g.draw_line(position+direction*125,position+direction*(135+sin(phase*PI)*35),Color("ffd979"),2)
		support.card(g,self,event.id,Rect2(position-size/2,size),-1,false)
		g.label_at(position+Vector2(-70,145),("CPU " if announcement.owner==1 else "YOU ")+event.text,22,Color("ffe594"))

func draw_guide(g) -> void:
	g.draw_menu_backdrop()
	var pages := [
		{"title":"IDENTICAL MONSTERS", "ids":[0,0,0], "rule":"2+ copies of ONE monster. Add another copy to upgrade.", "path":"IMP MISCHIEF 10 > IMP PACK 30 > IMP INFERNO 60", "tip":"A pair invites your opponent to claim +20 with just one Imp."},
		{"title":"TWO ARMIES", "ids":[0,0,2,2,2], "rule":"Two monster identities, at least TWO copies of each.", "path":"DOUBLE TROUBLE 25 > FULL HOUSE 45 > TWIN LEGIONS 65", "tip":"A pair can become two pairs. Four copies in either army: WAR COUNCIL."},
		{"title":"DAMAGE TYPE FLUSHES", "ids":[0,0,18], "rule":"3+ cards with the SAME damage type. Duplicate monsters count.", "path":"SMALL FLUSH 20 > FLUSH 40 > FULL FLUSH 60 / then +20 per card", "tip":"Uses Type upgrades. Highest base score wins a new play; extensions keep the table family."},
		{"title":"THE DEMON MARCH", "ids":[0,2,5,17], "rule":"3+ DIFFERENT monsters with consecutive printed costs.", "path":"DEMON MARCH 20 > HELL PARADE 40 > DOOM PROCESSION 60", "tip":"Add a cost at either end. Costs are ranks here, not energy payments."},
		{"title":"APOCALYPSE", "ids":[0,1,2,5,8], "rule":"FIVE cards: one FIRE, BULLET, MELEE, ENERGY and ROCKET.", "path":"APOCALYPSE / 65 POINTS / A COMPLETE FIVE-CARD FINISH", "tip":"Extend with another complete set of five types for DOUBLE APOCALYPSE."},
		{"title":"READ THE TABLE", "ids":[0,0,0,0], "rule":"Lead or extend a pattern, or draw and pass. Score only the increase.", "path":"SELECT > DRAG > REVEAL / NO AUTOMATIC HAND SOLVER", "tip":"Draw whenever you want: take at least one card, refill to three if low, clear the table and pass."}
	]
	for team in TEAMS:
		pages.append({"title":team.name,"ids":team.ids,"rule":team.get("rule","Play all THREE named monsters together: 35 points."),"path":"Add copies of these members: +15 base points per extra card.","tip":"Only the listed monsters belong to this team. Required duplicate copies must be present. No substitutes."})
	pages.append({"title":"ROUND MODIFIERS","ids":[0,7,18],"rule":"One random rule per round, shared by BOTH players.","path":"FIRESTORM: +5 per new Fire card / ESCALATION: +8 per extension", "tip":"WAR BANDS: +10 per named-team play. Bonuses do not inflate table combo value."})
	pages.append({"title":"TEMPORARY DOOM RELICS","ids":[],"rule":"Both sides receive the same relic, with ONE use each per round.","path":"BERSERK: first extension +15 / SOUL SPHERE: first 3+ card play +12", "tip":"LUCKY SHELL: draw, then play for +10. Automatic trigger; resets next round."})
	pages.append({"title":"DOUBLE APOCALYPSE","ids":[1,8,14,16,7],"rule":"Add a SECOND complete set: one card of EACH damage type.","path":"APOCALYPSE 65 > DOUBLE APOCALYPSE 150 > x3 235", "tip":"Play all five together. Each complete added set scores +85 base points."})
	pages.append({"title":"TRIPLE THREAT / DOUBLE MARCH","ids":[0,0,2,2,5,5],"rule":"Three pairs: TRIPLE THREAT 65. More pairs: LEGION COUNCIL.","path":"DOUBLE MARCH: two of each consecutive rank, at least three ranks = 70", "tip":"You can double an existing run by adding its missing ranks together."})
	pages.append({"title":"JOHN ROMERO / THE JOKER","ids":[0,JOKER],"rule":"One Romero in the 69-card deck. Wild: fills ONE missing monster.","path":"The highest-scoring legal identity is chosen automatically when played.","tip":"His identity then locks for this pile. Wild cards earn no Firestorm bonus."})
	pages.append({"title":"ROUTES & MUTATIONS","ids":[],"rule":"Route control alternates between you and CPU. Each picks a personal +5 family upgrade for the rest of the run.","path":"HOT STREAK: change your own family / ARMS RACE: extend for +4 up to +20", "tip":"Battlefields last next round only, for both players. Upgrades reward future matching plays; past scores never change."})
	pages.append({"title":"DEMON SHOP & PACKS","ids":[],"rule":"Both players get 8 credits per round. Credits and builds carry between stages; scores never buy items.","path":"Standard / Rare / Legendary packs. Rare unlocks at stage 2; Legendary at stage 4. Preview every pack before buying.","tip":"Joker: 4/7/10 CR, higher rarities. Edition: 3/5/7 CR, choose from 3/5/8. Upgrade: 3/5/8 CR, +5/+10/+15."})
	pages.append({"title":"JOKER EDITIONS","ids":[],"rule":"Editions activate only when their own Joker scores, grows or changes the rules. Golden adds 30% of its bonus (round up, max +6); utility triggers give +6.","path":"Bloodstained / Golden / Plasma / Holographic / Haunted / Infernal / Frozen / Void", "tip":"Plasma: +2 per NEW card (max +6) when its Joker activates. Draw effects ready the next scoring play that round. One edition per Joker; Mime never copies editions."})
	pages.append({"title":"NAMED JOKER VARIANTS","ids":[],"rule":"Every base Joker has four hidden variants. Find them in run offers and packs; the collection shows only base Jokers.","path":"Rare / Epic / Legendary / Mythic unlock at stages 2 / 3 / 4 / 6. Discovery odds rise with stage depth.","tip":"Variants keep their own ability and can also receive an edition. One Joker from each base family may be held at a time."})
	pages.append({"title":"ENDLESS RUNS","ids":[],"rule":"Win best-of-five stages to keep your build. First to 3 round wins advances. At round 5: round wins decide, then points; exact draws replay the stage.","path":"Stage 2: Crossfire + Rare packs / Stage 3: Twin Trinity / Stage 4: Chaos March + Legendary packs.","tip":"CPU gains +3 per scoring play per stage after the first. Both sides gain +2 per extra stage on extensions or 4+ cards. Saves automatically. Run score is cumulative; losing ends the run."})
	pages.append({"title":"BOSSES & RULE BREAKERS","ids":[],"rule":"Boss rules affect BOTH players. Rounds 3 and 5 at every stage. Routes preview the boss penalty.","path":"Rift Walker: skip a rank / Hell Recruiter: Imp substitutes / Prism Core: one off-type", "tip":"Rule Jokers affect their owner. Crossfire (stage 2): 4 distinct, 2 of each type. Twin Trinity (3): two triples. Chaos March (4): 4+ distinct ranks, one missing rank."})
	pages.append({"title":"FULL HOUSE","ids":[0,0,0,2,2],"rule":"Exactly three of one monster and two of another. Uses Army upgrades.","path":"FULL HOUSE 45 > TWIN LEGIONS 65 (3+3) / WAR COUNCIL 65 (4+2)", "tip":"Counts as the Pairs / Armies family for Jokers and upgrades."})
	pages.append({"title":"BALANCED CROSSFIRE","ids":[1,3,0,7],"rule":"Four DIFFERENT monsters: two of one damage type and two of another.","path":"BALANCED CROSSFIRE / 40 BASE POINTS / uses Type Gathering upgrades", "tip":"This exact four-card pattern cannot extend. Draw/pass clears the table."})
	pages.append({"title":"HELL'S LADDER","ids":[1,2,5,7],"rule":"A March of 4+ cards with no repeated damage type.","path":"HELL'S LADDER 55 / +25 per added rank / uses March upgrades", "tip":"An ordinary March can become a Ladder. Highest base score wins overlaps."})
	pages.append({"title":"SPIDER NEST","ids":[21,19],"rule":"Spider Mastermind + Arachnotron. Exactly two cards.","path":"16 BASE POINTS / Named Teams upgrades","tip":"A compact team. Use a break to lead it when the table is blocked."})
	pages.append({"title":"COVERING FIRE","ids":[15,2],"rule":"One Bullet monster + one Melee monster. Exactly two cards.","path":"10 BASE POINTS / Named Teams upgrades","tip":"A modest scoring escape for a mixed hand."})
	pages.append({"title":"WALKING ARSENAL","ids":[0,8,2,19],"rule":"Exactly four cards with four different damage types.","path":"35 BASE POINTS / Apocalypse upgrades","tip":"Add the missing fifth damage type to extend into Apocalypse."})
	pages.append({"title":"HEAVY ESCORT","ids":[8,0,15],"rule":"One strength 6+ monster and two strength 1-2 monsters.","path":"24 BASE POINTS / Named Teams upgrades","tip":"Exactly three cards. Check the number at the bottom of each card."})
	pages.append({"title":"CROSSFIRE","ids":[21,15,0],"rule":"Exactly two Bullet monsters + one Fire monster.","path":"25 BASE POINTS / Type Gathering upgrades","tip":"Different from Balanced Crossfire: four distinct monsters, two of each type."})
	pages.append({"title":"BREAK THE TABLE","ids":[],"rule":"Once per round, each side can clear the table without spending a turn.","path":"Costs 10 round points, or your remaining round points if fewer.","tip":"Then play a fresh combo. No cards are drawn. The CPU has the same ability."})
	pages.append({"title":"BUNNY HOP / MARINE DAISY","ids":[],"rule":"With Marine Daisy: 3+ monsters whose values jump by TWO each step.","path":"1 / 3 / 5 or 2 / 4 / 6 / 20 points, then +20 per extra card", "tip":"Uses March upgrades. Extend at either end by two. Only the player holding Daisy can use this rule."})
	var page: Dictionary = pages[guide_page]
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.7))
	g.ui_help.reset()
	g.menu_frame(Rect2(160,175,1120,650))
	g.draw_set_transform(Vector2(720,215))
	centered(g,"FIELD GUIDE / %d OF %d" % [guide_page+1,pages.size()],0,18,g.ORANGE)
	animated_combo_title(g,page.title,Vector2(0,45),28)
	centered(g,page.rule,90,17,g.INK)
	g.draw_set_transform(Vector2.ZERO)
	if page.title=="TEMPORARY DOOM RELICS":
		for i in RELICS.size():
			var rect := Rect2(205+i*350,350,330,190)
			g.draw_style_box(card_style(false),rect)
			g.draw_circle(rect.position+Vector2(165,45),23,Color("da8b36"))
			g.label_at(rect.position+Vector2(157,51),str(i+1),20,Color("0b1718"))
			g.label_at(rect.position+Vector2(20,105),RELICS[i].name,21,g.ORANGE)
			g.label_at(rect.position+Vector2(20,145),RELICS[i].rule,14,g.INK)
	for i in page.ids.size():
		draw_card(g,page.ids[i],Vector2(720+(i-(page.ids.size()-1)/2.0)*175,445),Vector2(155,210),0)
	g.draw_set_transform(Vector2(720,600))
	centered(g,page.path,0,16,g.ORANGE)
	centered(g,page.tip,42,16,g.INK)
	centered(g,"Examples only: the guide never checks your hand. %d combo names seen this match." % discovered.size(),82,15,g.MUTED)
	centered(g,"10 turns each. Highest round score wins +30. Empty hand? Draw to keep playing.",116,15,g.MUTED)
	g.draw_set_transform(Vector2.ZERO)
	g.button(Rect2(190,760,210,50),"PREVIOUS")
	g.button(Rect2(600,760,240,50),"BACK TO TABLE")
	g.button(Rect2(1040,760,210,50),"NEXT")

func cue(key: String, delay: float, volume: float) -> void:
	sound_cues.append({"key":key,"delay":delay,"volume":volume})

func cpu_card(index: int) -> Vector2:
	return Vector2(660+index*minf(32,220.0/maxi(1,hands[1].size())),75)

func draw_back(g, center: Vector2, size: Vector2, tilt := 0.0, back_id := "") -> void:
	var local: Vector2 = (g.get_global_mouse_position()-center)/size
	var hover := Rect2(center-size/2,size).has_point(g.get_global_mouse_position())
	g.draw_set_transform_matrix(preload("res://scripts/card_tilt.gd").pose(center,local.x,hover,tilt,g.clock,center.x*0.01,local.y))
	g.draw_style_box(card_style(false),Rect2(-size/2,size))
	# Preserve the complete supplied artwork, fitting it inside the card border.
	profile.draw_back(g,Rect2(-size/2+Vector2(2,2),size-Vector2(4,4)),back_id)
	g.draw_set_transform(Vector2.ZERO)

func score_play(owner: int, ids: Array, combo: Dictionary, extension: bool) -> Dictionary:
	# Bonuses belong to this action, never to the shared centre's base value.
	var bonus := 0
	if modifier==0:
		for id in ids:
			if card_data(id).type=="FIRE": bonus += 5
	elif modifier==1 and extension: bonus = 8
	elif modifier==2 and combo.kind=="team": bonus = 10
	elif modifier==3 and mutation_last[owner]!="" and mutation_last[owner]!=combo.kind: bonus = 10
	elif modifier==4 and extension: bonus = mini(20,4*(extension_chain+1))
	elif modifier==5 and not extension: bonus = 8
	elif modifier==6 and ids.size()==2: bonus = 8
	elif modifier==7 and ids.size()>=4: bonus = 12
	var relic_bonus := 0
	if not relic_used[owner]:
		if relic==0 and extension: relic_bonus = 15
		elif relic==1 and ids.size()>=3: relic_bonus = 12
		elif relic==2 and drew_this_round[owner]: relic_bonus = 10
	var power_bonus := int(upgrades[owner].get(combo.kind,0))*5
	for id in ids:
		if support.enhancement(self,owner,id)=="GILDED": power_bonus += 4
		elif support.enhancement(self,owner,id)=="CHARGED" and extension: power_bonus += 8
	if passive_joker[owner]==0:
		for id in ids:
			if card_data(id).type=="FIRE": power_bonus += 4
	elif passive_joker[owner]==1 and extension: power_bonus += 8
	elif passive_joker[owner]==2 and combo.kind=="team": power_bonus += 10
	combo.power_bonus = power_bonus
	combo.base_gain = combo.gain
	combo.round_bonus = bonus
	combo.relic_bonus = relic_bonus
	var run_bonus := run.combo_bonus(ids,extension)+(run.pressure() if owner==1 else 0)
	combo.run_bonus = run_bonus
	combo.gain += bonus+relic_bonus+power_bonus+run_bonus
	combo.boss_penalty = Rules.boss_loss(boss,combo.gain,ids.size(),extension,mutation_last[owner]==combo.kind)
	combo.gain -= combo.boss_penalty
	var result: Dictionary = support.score(self,owner,ids,combo,extension)
	combo.support_bonus = result.bonus
	combo.gain = result.gain
	return combo

func celebration_pose(index: int, count: int) -> Dictionary:
	var center := center_card(index,count)
	var tilt := sin(index*2.1)*0.025
	var scale := 1.0
	var t := banner_age-0.95
	if t<0 or banner_age>=reveal_duration() or announcement.is_empty():
		return {"center":center,"tilt":tilt,"scale":scale}
	var envelope := sin(clampf(t/(reveal_duration()-0.95),0,1)*PI)
	var phase := t*TAU*1.7+index*0.8
	var kind: String = announcement.get("kind", "")
	if kind=="rainbow":
		var angle := index*TAU/count+t*TAU*0.65
		var orbit := Vector2(720+cos(angle)*430,425+sin(angle)*65)
		center = center.lerp(orbit,envelope)
		tilt += sin(angle)*0.22*envelope
		scale -= 0.2*envelope
	elif kind=="team":
		center += Vector2(sin(phase)*20,-absf(sin(phase))*60)*envelope
		tilt += sin(phase)*0.18*envelope
	elif kind=="run":
		center += Vector2(sin(t*5)*20,sin(phase)*50)*envelope
		tilt += cos(phase)*0.16*envelope
	elif kind=="pairs":
		center += Vector2(sin(phase)*28,-absf(sin(phase))*40)*envelope
		tilt += sin(phase)*0.25*envelope
	else:
		center += Vector2(sin(phase)*12,sin(phase)*35)*envelope
		scale += sin(phase)*0.07*envelope
	if announcement.get("joker",false) and index<announcement.get("ids",[]).size() and announcement.ids[index]==JOKER:
		tilt += TAU*smoothstep(0,1,clampf(t/1.65,0,1))
		center.y -= 35*envelope
	return {"center":center,"tilt":tilt,"scale":scale}

func draw_combo_projectiles(g) -> void:
	var t := banner_age-0.8
	if t<0 or announcement.is_empty(): return
	var kind: String = announcement.get("kind", "")
	var special: bool = kind in ["rainbow","team","type","run","pairs"] or announcement.get("joker",false) or announcement.get("upgrade",false)
	if not special: return
	var fade := minf(clampf(t/0.2,0,1),clampf((reveal_duration()-banner_age)/0.45,0,1))
	var count := 16 if kind=="rainbow" else 8
	for i in count:
		var effect := "PLSS"
		var tint := Color("70dfff")
		if kind=="rainbow" or kind=="team":
			effect = ["BAL1","PLSS","MISL","BAL2"][i%4]
			tint = [Color("ff7b32"),Color("70dfff"),Color("ffcf80"),Color("8aff70")][i%4]
		elif announcement.get("ids",[]).size()>0:
			var type: String = card_data(announcement.ids[0]).type
			effect = {"FIRE":"BAL1","ENERGY":"PLSS","ROCKET":"MISL","BULLET":"PUFF","MELEE":"BAL2","WILD":"PLSS"}.get(type,"PLSS")
			tint = g.TYPE_COLORS.get(type,Color("ffe594"))
		var phase := i*TAU/count+t*3.4
		var position := Vector2(720+cos(phase)*560,410+sin(phase)*145)
		var direction := Vector2(-sin(phase)*560,cos(phase)*145).normalized()
		if kind=="team" or kind=="run":
			var travel := fposmod(t*0.7+i/float(count),1.0)
			position = Vector2(100+travel*1240,360+(i%3)*65+sin(travel*PI)*50)
			direction = Vector2(1,cos(travel*PI)*0.13).normalized()
		for tail in 5:
			var point := position-direction*(tail+1)*13
			g.draw_rect(Rect2(point-Vector2.ONE*3,Vector2.ONE*(6-tail*0.7)),Color(tint,fade*(1-tail/5.0)*0.65))
		var frames: Array = g.art.effect_textures.get(effect,[])
		if not frames.is_empty():
			var tex: Texture2D = frames[0 if effect=="MISL" else int(t*14+i)%mini(2,frames.size())]
			var size: Vector2 = tex.get_size()
			size *= 36.0/maxf(size.x,size.y)
			g.draw_set_transform(position,direction.angle() if effect=="MISL" else 0)
			g.draw_texture_rect(tex,Rect2(-size/2,size),false,Color(1,1,1,fade))
			g.draw_set_transform(Vector2.ZERO)
		else:
			g.draw_circle(position,9,Color(tint,fade*0.3))
			g.draw_rect(Rect2(position-Vector2(3,3),Vector2(6,6)),Color(tint,fade))
	# A final ring bursts outward as the cards return to their places.
	if t>1.5:
		var burst := (t-1.5)/0.8
		for i in 28:
			var angle := i*TAU/28
			var position := Vector2(720,430)+Vector2(cos(angle)*1.8,sin(angle))*(90+burst*220)
			g.draw_rect(Rect2(position,Vector2(5,5)),Color(1,0.65,0.2,fade*(1-clampf(burst,0,1))))


func make_routes() -> void:
	cpu_route = -1
	route_offers.clear()
	var available: Array = range(MODIFIERS.size())
	available.erase(modifier)
	for i in upgrade_offers.size():
		var pick := random.randi_range(0,available.size()-1)
		var mutation: int = available.pop_at(pick)
		var route_boss := -1
		if round_number+1 in [3,5]:
			var bosses: Array = range(Rules.BOSSES.size())
			bosses.erase(previous_boss)
			route_boss = bosses[random.randi_range(0,bosses.size()-1)]
		route_offers.append({"modifier":mutation,"relic":random.randi_range(0,RELICS.size()-1),"boss":route_boss})

	# CPU commits before the player's upgrade choice and before the next deal.
	if route_turn%2==1 and not route_offers.is_empty():
		cpu_route = random.randi_range(0,route_offers.size()-1)

func route_choice_rect(index: int) -> Rect2:
	return Rect2(330+index*355,345,305,480)

func route_help(index: int) -> String:
	var route: Dictionary = route_offers[cpu_route if route_turn%2==1 and cpu_route>=0 else index]
	var family: String = upgrade_offers[index]
	var text: String = FAMILY_NAMES[family]+": +5 on future plays or extensions of this family. Stacks for the rest of the run; past scores never change. " + FAMILY_HELP[family]
	if route_turn%2==1:
		text += " CPU controls the battlefield: clicking here chooses ONLY your upgrade. The marked CPU route applies to both players."
	else: text += " Click to take this upgrade and choose this battlefield for BOTH players."
	text += " NEXT ROUND ONLY: "+MODIFIERS[route.modifier].name+" - "+MODIFIERS[route.modifier].rule+". Relic: "+RELICS[route.relic].name+" - "+RELICS[route.relic].rule+" (once per player)."
	if route.get("boss",-1)>=0: text += " Boss: "+Rules.BOSSES[route.boss].rule+" Both players, before Joker bonuses; minimum 1 point."
	return text

func choose_upgrade(index: int) -> void:
	if not round_over or finished or not upgrade_pending or index<0 or index>=upgrade_offers.size(): return
	var route_index := cpu_route if route_turn%2==1 and cpu_route>=0 else index
	if route_index<route_offers.size(): next_route = route_offers[route_index].duplicate()
	route_turn += 1
	progression.recap.routes.append(next_route.duplicate())
	var family: String = upgrade_offers[index]
	upgrades[0][family] = upgrades[0].get(family,0)+1
	var cpu_family: String = upgrade_offers[0]
	for candidate in upgrade_offers:
		if family_plays[1].get(candidate,0)>family_plays[1].get(cpu_family,0): cpu_family = candidate
	upgrades[1][cpu_family] = upgrades[1].get(cpu_family,0)+1
	upgrade_pending = false
	power_panel = false
	round_number += 1
	next_round()
	support.offer(self)

func draw_powers(g) -> void:
	g.draw_menu_backdrop()
	if round_over and upgrade_pending:
		g.ui_help.reset()
		preload("res://scripts/hellatro_ui.gd").routes(g,self)
		return
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.88))
	g.ui_help.reset()
	g.menu_frame(Rect2(120,80,1200,780))
	g.label_at(Vector2(160,137),"MATCH POWERS",32,g.ORANGE)
	g.label_at(Vector2(930,132),("STAGE %d / " % run.stage if run.enabled else "")+"ROUND %d / 5" % round_number,18,g.MUTED)
	if round_over and upgrade_pending:
		g.label_at(Vector2(175,205),("CHOOSE YOUR ROUTE" if route_turn%2==0 else "CPU CHOSE THE ROUTE / PICK YOUR UPGRADE"),24,g.INK)
		g.label_at(Vector2(175,240),"Route control alternates. Upgrade: rest of run. Battlefield: next round, both players.",14,g.MUTED)
		if route_turn%2==1 and cpu_route>=0:
			var chosen: Dictionary = route_offers[cpu_route]
			var locked := Rect2(175,270,1080,195)
			g.draw_rect(locked,Color("172b30"))
			g.draw_rect(locked,Color("9de5ed"),false,2)
			g.label_at(Vector2(195,302),"CPU BATTLEFIELD / LOCKED",20,Color("9de5ed"))
			g.label_at(Vector2(195,333),ROUTE_NAMES[chosen.modifier]+" / NEXT ROUND / BOTH PLAYERS",16,g.INK)
			g.label_at(Vector2(195,365),MODIFIERS[chosen.modifier].name+": "+MODIFIERS[chosen.modifier].rule,15,g.ORANGE)
			g.label_at(Vector2(195,397),RELICS[chosen.relic].name+": "+RELICS[chosen.relic].rule,15,Color("9de5ed"))
			if chosen.get("boss",-1)>=0:
				g.label_at(Vector2(195,433),"BOSS: "+Rules.BOSSES[chosen.boss].name,15,Color("ff7777"))
		for i in upgrade_offers.size():
			var box := route_choice_rect(i)
			if route_turn%2==1:
				g.button(box,"")
				g.label_at(box.position+Vector2(20,38),"YOUR COMBO UPGRADE",16,g.ORANGE)
				g.label_at(box.position+Vector2(20,83),FAMILY_NAMES[upgrade_offers[i]],19,g.INK)
				g.label_at(box.position+Vector2(20,125),"+5 PER MATCHING PLAY",16,Color("ffdb78"))
				g.label_at(box.position+Vector2(20,166),"REST OF RUN / YOUR BONUS ONLY",12,g.MUTED)
				g.ui_help.offer(box,"UPGRADE / "+FAMILY_NAMES[upgrade_offers[i]],route_help(i))
				continue
			var route: Dictionary = route_offers[i]
			var mutation: int = route.modifier
			var tint := Color.from_hsv(float(mutation)/MODIFIERS.size(),0.5,0.95)
			g.button(box,"")
			if i==cpu_route:
				g.draw_rect(box.grow(3),Color("ffdb78"),false,3)
				g.label_at(box.position+Vector2(20,29),"CPU ROUTE / BOTH PLAYERS",14,Color("ffdb78"))
			var x: float = box.position.x+20
			var center := Vector2(box.get_center().x,355)
			for ring in 3:
				g.draw_arc(center,30+ring*13,g.clock*0.5+ring,g.clock*0.5+ring+TAU*0.8,40,Color(tint,0.35),2)
			g.label_at(Vector2(x,425),ROUTE_NAMES[mutation],21,tint)
			g.label_at(Vector2(x,465),"UPGRADE / +5 MATCHING PLAY",15,g.ORANGE)
			g.label_at(Vector2(x,493),FAMILY_NAMES[upgrade_offers[i]],16,g.INK)
			g.label_at(Vector2(x,537),MODIFIERS[mutation].name,18,tint)
			g.label_at(Vector2(x,564),MODIFIERS[mutation].rule,12,g.INK)
			g.label_at(Vector2(x,608),RELICS[route.relic].name,17,Color("9de5ed"))
			g.label_at(Vector2(x,635),RELICS[route.relic].rule,13,g.INK)
			if route.get("boss",-1)>=0:
				g.label_at(Vector2(x,675),"BOSS: "+Rules.BOSSES[route.boss].name,13,Color("ff7777"))
				g.ui_help.offer(box,Rules.BOSSES[route.boss].name,Rules.BOSSES[route.boss].rule+" Both players. Before Joker bonuses.")
			g.ui_help.offer(box,ROUTE_NAMES[mutation],route_help(i))
		g.label_at(Vector2(175,735),"+5 is earned on future matching plays. Past scores never change.",15,g.INK)
		g.label_at(Vector2(175,760),"Both keep their own upgrades until run over. CPU picks its upgrade independently.",14,g.MUTED)
	else:
		var bonus_rect := Rect2(160,165,1120,115)
		var bonus_style := card_style(false)
		bonus_style.bg_color = Color("34251a")
		bonus_style.border_color = Color("d38d46")
		g.draw_style_box(bonus_style,bonus_rect)
		var joker: int = passive_joker[0]
		var symbol := "+4" if joker==0 else ("+8" if joker==1 else "+10")
		g.label_at(Vector2(185,237),symbol,44,Color("ffd482"))
		if joker>=0:
			g.label_at(Vector2(325,203),PASSIVE_JOKERS[joker].name,23,g.ORANGE)
			g.label_at(Vector2(325,235),PASSIVE_JOKERS[joker].rule,20,g.INK)
		g.label_at(Vector2(325,260),"BOTH PLAYERS / AUTOMATIC / ALL MATCH",12,g.MUTED)
		g.ui_help.offer(bonus_rect,"SHARED MATCH BONUS","Both players earn the bonus whenever the condition is met. This is separate from your personal support Jokers.")
		for column in 2:
			var panel := Rect2(160+column*575,305,545,445)
			var style := card_style(false)
			style.bg_color = Color("14232b") if column==0 else Color("242139")
			style.border_color = Color("547b8b") if column==0 else Color("8a759e")
			g.draw_style_box(style,panel)
		g.label_at(Vector2(180,342),"ENHANCED THIS ROUND",20,Color("9de5ed"))
		g.label_at(Vector2(180,367),"Both players / every copy of these monsters",12,g.MUTED)
		var row := 0
		for id in enhancements:
			var x := 305+row*250
			var gilded: bool = enhancements[id]=="GILDED"
			var tint := Color("ffdc78") if gilded else Color("8de9fa")
			g.draw_circle(Vector2(x,505),100,Color(tint,0.04+sin(age*2)*0.01))
			draw_card(g,id,Vector2(x,507),Vector2(160,220))
			g.label_at(Vector2(x-90,650),enhancements[id]+(" / +4" if gilded else " / +8"),18,tint)
			g.label_at(Vector2(x-90,676),"WHEN PLAYED" if gilded else "WHEN EXTENDING",13,g.INK)
			g.ui_help.offer(Rect2(x-105,395,210,300),card_data(id).name,enhancements[id]+(": +4 whenever you play this monster." if gilded else ": +8 when you add this monster to the combo on the table.")+" Applies to both players. Enhanced species change next round.")
			row += 1
		g.label_at(Vector2(180,726),"New enhanced monsters are chosen next round.",12,g.MUTED)
		g.label_at(Vector2(755,342),"ROUND POWERS",20,Color("d6b3f2"))
		if modifier>=0:
			g.label_at(Vector2(755,380),MODIFIERS[modifier].name+" / ACTIVE",18,g.ORANGE)
			g.label_at(Vector2(755,407),MODIFIERS[modifier].rule,14,g.INK)
		if relic>=0:
			g.label_at(Vector2(755,451),RELICS[relic].name,18,Color("9de5ed"))
			g.label_at(Vector2(755,478),RELICS[relic].rule+" / ONCE EACH PER ROUND",12,g.INK)
			for owner in 2: draw_relic_status(g,owner,Rect2(755+owner*250,492,230,32))
		g.label_at(Vector2(755,560),"YOUR COMBO UPGRADES / REST OF RUN",17,Color("d6b3f2"))
		if boss>=0:
			g.label_at(Vector2(755,549),"BOSS / "+Rules.BOSSES[boss].name,14,Color("ff7979"))
			g.ui_help.offer(Rect2(755,530,505,30),Rules.BOSSES[boss].name,Rules.BOSSES[boss].rule)
		var upgrade_row := 0
		for family in FAMILY_NAMES:
			var box := Rect2(755,576+upgrade_row*25,505,23)
			var amount := int(upgrades[0].get(family,0))*5
			g.draw_rect(box,Color("39304b") if amount>0 else Color("1c1d2b"))
			g.label_at(box.position+Vector2(10,17),FAMILY_NAMES[family],12,g.INK if amount>0 else g.MUTED)
			g.label_at(box.position+Vector2(440,17),"+%d" % amount,14,g.INK if amount>0 else g.MUTED)
			g.ui_help.offer(box,FAMILY_NAMES[family],FAMILY_HELP[family]+" Upgrade: +%d points." % amount)
			upgrade_row += 1
	g.button(Rect2(600,790,240,50),"BACK TO TABLE")

func start_round_intro() -> void:
	round_intro = match_powers or boss>=0
	round_intro_age = -4.5 if boss>=0 else 0.0
	round_intro_beat = -1
	support.player_drawer_open = false

func draw_round_intro(g) -> void:
	if boss>=0 and round_intro_age<0.0:
		g.draw_rect(Rect2(0,0,1440,940),Color("150a0b"))
		g.menu_frame(Rect2(180,170,1080,590))
		for ring in 9:
			var tint := Color.from_hsv(fmod(g.clock*0.12+ring*0.07,1.0),0.65,1.0)
			g.draw_arc(Vector2(720,360),65+ring*22,g.clock+ring,g.clock+ring+TAU*0.85,48,Color(tint,0.45),3)
		preload("res://scripts/presentation_fx.gd").vortex(g,Vector2(720,380),250,g.clock,Color("e975ff"),1.0)
		g.frontend.draw_monster(g,["BOSS","CYBR","FATT"][boss],Rect2(635,265+sin(g.clock*2)*5,170,190))
		centered_at(g,"BOSS ROUND %d" % round_number,Vector2(720,240),32,Color("ff7777"))
		centered_at(g,Rules.BOSSES[boss].name,Vector2(720,485+sin(g.clock*5)*3),42,Color.from_hsv(fmod(g.clock*0.12,1.0),0.55,1.0))
		centered_at(g,Rules.BOSSES[boss].rule,Vector2(720,550),22,g.INK)
		centered_at(g,"BOTH PLAYERS / BEFORE JOKER BONUSES / MINIMUM 1 POINT",Vector2(720,620),16,g.MUTED)
		g.button(Rect2(1120,810,180,45),"SKIP / ENTER")
		return
	g.ui_help.reset()
	g.draw_rect(Rect2(0,0,1440,940),Color(0,0,0,0.92))
	g.menu_frame(Rect2(100,75,1240,800))
	centered_at(g,"ROUND %d / POWER REVEAL" % round_number,Vector2(720,145),32,g.ORANGE)
	centered_at(g,"SHARED POWERS / BOTH PLAYERS",Vector2(720,184),16,g.MUTED)
	if run.enabled:
		centered_at(g,"STAGE %d / CPU +%d PER PLAY / BOTH +%d ON EXTENSIONS OR 4+ CARDS" % [run.stage,run.pressure(),maxi(0,run.stage-1)*2],Vector2(720,216),15,g.ORANGE)
	if round_intro_age>=6.6:
		draw_round_power_reveal(g)
		return
	var ids: Array = enhancements.keys()
	for i in 3:
		var elapsed := round_intro_age-i*2.2
		var x := 310+i*410
		if elapsed<0:
			g.draw_rect(Rect2(x-180,245,360,500),Color("111f25"))
			centered_at(g,"?",Vector2(x,495),64,g.MUTED)
			continue
		var enter := 1.0-pow(1.0-clampf(elapsed/0.65,0,1),3)
		var y := 245+(1-enter)*75
		var tint := Color("ffac58") if i==0 else (Color("ffdc78") if i==1 else Color("8de9fa"))
		var box := Rect2(x-180,y,360,500)
		g.draw_rect(box,Color("13232a"))
		g.draw_rect(box,tint,false,2)
		for ray in 12:
			var angle := ray*TAU/12+elapsed*0.15
			g.draw_line(Vector2(x,y+230)+Vector2.from_angle(angle)*80,Vector2(x,y+230)+Vector2.from_angle(angle)*150,Color(tint,0.18*enter),3)
		if i==0:
			var joker: int = passive_joker[0]
			centered_at(g,"MATCH BONUS",Vector2(x,y+45),22,tint)
			if joker>=0:
				centered_at(g,["+4","+8","+10"][joker],Vector2(x,y+245),64,tint)
				centered_at(g,PASSIVE_JOKERS[joker].name,Vector2(x,y+340),20,tint)
				centered_at(g,["PER FIRE CARD PLAYED","WHEN EXTENDING","WHEN PLAYING A NAMED TEAM"][joker],Vector2(x,y+390),14,g.INK)
			centered_at(g,"ACTIVE ALL MATCH",Vector2(x,y+455),14,g.MUTED)
		elif ids.size()>=i:
			var id: int = ids[i-1]
			centered_at(g,enhancements[id],Vector2(x,y+45),22,tint)
			draw_card(g,id,Vector2(x,y+225),Vector2(175,235)*maxf(0.1,enter))
			centered_at(g,"+4 WHEN PLAYED" if i==1 else "+8 WHEN EXTENDING",Vector2(x,y+390),19,tint)
			centered_at(g,"EVERY COPY / THIS ROUND",Vector2(x,y+455),14,g.MUTED)
		var sweep := clampf(elapsed/0.85,0,1)
		if sweep<1: g.draw_line(Vector2(x-175,y+500*sweep),Vector2(x+175,y+500*sweep),Color(tint,1-sweep),4)
	g.button(Rect2(1120,810,180,45),"SKIP / ENTER")
	centered_at(g,"REVEALING THIS ROUND'S POWERS",Vector2(650,820),16,g.MUTED)

func centered_at(g, text: String, position: Vector2, size: int, color: Color) -> void:
	g.label_at(position-Vector2(g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,0),text,size,color)

func relic_status(owner: int) -> String:
	if relic_used[owner]: return "USED"
	if relic==2 and not drew_this_round[owner]: return "DRAW TO READY"
	return "READY"

func draw_relic_status(g, owner: int, rect: Rect2) -> void:
	var status := relic_status(owner)
	var tint := Color("63706c") if status=="USED" else (Color("ffd482") if status=="DRAW TO READY" else Color("76e9d8"))
	var glow: float = 0.1 if status=="USED" else 0.3+sin(age*3)*0.12
	for ring in 3: g.draw_rect(rect.grow(ring*2),Color(tint,glow/(ring+2)),false,2)
	g.draw_rect(rect,Color("13232a"))
	g.label_at(rect.position+Vector2(7,rect.size.y*0.68),("YOU: " if owner==0 else "CPU: ")+status,14,tint)
	g.ui_help.offer(rect,RELICS[relic].name,RELICS[relic].rule+". Once per player each round. "+status)

func draw_round_power_reveal(g) -> void:
	for i in 2:
		var elapsed: float = round_intro_age-6.6-i*2.2
		var x: float = 410+i*620
		var box := Rect2(x-270,245,540,500)
		var tint := Color("ffb15d") if i==0 else Color("76e9d8")
		g.draw_rect(box,Color("13232a"))
		if elapsed<0:
			centered_at(g,"?",Vector2(x,500),64,g.MUTED)
			continue
		var enter := smoothstep(0,0.65,elapsed)
		g.draw_rect(box,Color(tint,enter),false,3)
		for ring in 4: g.draw_arc(Vector2(x,440),60+ring*18+sin(age*2)*5,age*0.4,age*0.4+TAU*0.8,48,Color(tint,0.15),2)
		centered_at(g,"ROUND MUTATION" if i==0 else "ROUND RELIC",Vector2(x,295),23,tint)
		var index: int = modifier if i==0 else relic
		if index>=0:
			var data: Dictionary = MODIFIERS[index] if i==0 else RELICS[index]
			centered_at(g,["+5","+8","+10","+10","+4 > 20","+8","+8","+12"][index] if i==0 else ["+15","+12","+10"][index],Vector2(x,465),60,tint)
			centered_at(g,data.name,Vector2(x,570),25,tint)
			centered_at(g,data.rule,Vector2(x,610),16,g.INK)
			if i==1:
				for owner in 2: draw_relic_status(g,owner,Rect2(x-245+owner*250,635,235,35))
		centered_at(g,"ACTIVE ALL ROUND" if i==0 else "ONCE PER PLAYER / RESETS NEXT ROUND",Vector2(x,710),14,g.MUTED)
	g.button(Rect2(1120,810,180,45),"SKIP / ENTER")
	centered_at(g,"ROUND BONUS + RELIC / BOTH PLAYERS",Vector2(650,820),16,g.MUTED)

func offer_combo_hints(g, rect: Rect2, options: Array) -> void:
	var ordered := options.duplicate()
	ordered.sort_custom(func(a,b): return a.gain>b.gain)
	var content: Array = [{"text":"Legal plays on the CURRENT table / highest score first. New teams need an empty table. Scroll with mouse wheel. Rainbow = best legal score.","color":Color("a9b8bd")}]
	for option in ordered:
		content.append({"text":("BEST / " if option.gain==hint_best_gain else "")+option.text+"\n"+option.names,"color":Color("e5ebdf"),"rainbow":option.gain==hint_best_gain})
	if ordered.is_empty(): content.append({"text":"No legal play on the current table. Try Break the Table or draw/pass.","color":Color("ffc078")})
	g.ui_help.offer_sections(rect,"AVAILABLE COMBOS / %d" % ordered.size(),content)
