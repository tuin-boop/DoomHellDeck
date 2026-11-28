extends Node2D
var game
var title := ""
var body := ""
var sections: Array = []
var key := ""
var age := 0.0
var last_key := ""
var scroll_line := 0
var scroll_max := 0
func _input(event: InputEvent) -> void:
	if body=="" or age<0.4 or scroll_max==0: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: scroll_line = mini(scroll_max,scroll_line+3)
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: scroll_line = maxi(0,scroll_line-3)
		else: return
		get_viewport().set_input_as_handled()
func _ready() -> void:
	z_index = 100
func reset() -> void:
	sections.clear()
	title = ""
	body = ""
	key = ""
func offer(rect: Rect2, heading: String, explanation: String) -> void:
	if rect.has_point(game.get_global_mouse_position()):
		sections.clear()
		title = heading
		body = explanation
		key = str(rect)+heading
func offer_sections(rect: Rect2, heading: String, content: Array) -> void:
	if rect.has_point(game.get_global_mouse_position()):
		title = heading
		body = "rich"
		sections = content
		key = str(rect)+heading
func _process(delta: float) -> void:
	if key!=last_key:
		age = 0
		scroll_line = 0
		last_key = key
	else: age += delta
	queue_redraw()
func _draw() -> void:
	if body=="" or age<0.4: return
	var body_size: int = game.readable_size(18)
	var line_height := body_size+7
	var tooltip_width := 535
	var max_lines := mini(24,int(790.0/line_height))
	var lines: Array = []
	var content: Array = sections if not sections.is_empty() else [{"text":body,"color":Color("e5ebdf")}]
	for section in content:
		if not lines.is_empty() and not sections.is_empty(): lines.append({"text":"","color":Color.WHITE})
		for paragraph in str(section.text).split("\n"):
			var line := ""
			for word in paragraph.split(" "):
				var candidate := word if line=="" else line+" "+word
				if line!="" and game.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,body_size).x>tooltip_width-36:
					lines.append({"text":line,"color":section.color,"rainbow":section.get("rainbow",false)})
					line = word
				else: line = candidate
			if line!="": lines.append({"text":line,"color":section.color,"rainbow":section.get("rainbow",false)})
	scroll_max = maxi(0,lines.size()-max_lines)
	scroll_line = mini(scroll_line,scroll_max)
	var visible_lines: Array = lines.slice(scroll_line,scroll_line+max_lines)
	var height := 62+visible_lines.size()*line_height+(25 if scroll_max>0 else 0)
	var mouse: Vector2 = game.get_global_mouse_position()
	var pos := Vector2(clampf(mouse.x+20,10,1440-tooltip_width-10),clampf(mouse.y+24,10,930-height))
	draw_rect(Rect2(pos+Vector2(4,5),Vector2(tooltip_width,height)),Color(0,0,0,0.6))
	draw_rect(Rect2(pos,Vector2(tooltip_width,height)),Color("101e22"))
	draw_rect(Rect2(pos,Vector2(tooltip_width,height)),Color("edb665"),false,2)
	var heading: String = "AUTOMATIC TUTORIALS" if "DON'T SHOW TUTORIALS" in title else title
	var heading_size: int=game.readable_size(20)
	while heading_size>12 and game.font.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,heading_size).x>tooltip_width-30:
		heading_size-=1
	draw_string(game.font,pos+Vector2(15,28),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,heading_size,Color("ffd482"))
	for i in visible_lines.size():
		var line: Dictionary = visible_lines[i]
		var origin := pos+Vector2(15,55+i*line_height)
		if line.get("rainbow",false):
			for letter in str(line.text).length():
				var character: String = str(line.text).substr(letter,1)
				draw_string(game.font,origin,character,HORIZONTAL_ALIGNMENT_LEFT,-1,body_size,Color.from_hsv(fposmod(game.clock*0.18+letter*0.035,1.0),0.65,1))
				origin.x += game.font.get_string_size(character,HORIZONTAL_ALIGNMENT_LEFT,-1,body_size).x
		else: draw_string(game.font,origin,line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,body_size,line.color)
	if scroll_max>0: draw_string(game.font,pos+Vector2(15,height-12),"SCROLL / %d-%d OF %d" % [scroll_line+1,mini(scroll_line+max_lines,lines.size()),lines.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("ffd482"))
func button_help(text: String) -> String:
	if game.modal=="guided_tutorial":
		var tutorial_help := {
			"NEXT":"Ready for the next bit? Finish this step, then carry on.",
			"TRY AGAIN":"Start this step over with a fresh hand.",
			"SKIP THIS":"Go to the next chapter. You can come back later.",
			"SHOW ME":"I'll select the cards for you. Drag them to the table when you're ready.",
			"BACK TO MENU":"Head back to the menu. Your place in the tutorial is saved.",
			"BACK":"Go back one chapter.",
			"EARLIER":"Show the earlier chapters.",
			"LATER":"Show the later chapters."
		}
		if tutorial_help.has(text): return tutorial_help[text]
	var lookup := {
	"HELL DECK":"Tactical battles with heroes, weapons and squads. Choose a built deck or random cards next.",
	"HOW TO PLAY":"Open the guided practice course for Hellatro, or the quick start for Hell Deck.",
	"EXIT TRAINING":"Return to the main menu.",
	"NEXT LESSON":"Continue after completing this practice goal.",
	"RETRY":"Reset the current practice lesson.",
	"SKIP LESSON":"Move on without completing the current practice goal.",
	"SHOW ME":"Select the cards that meet this practice goal. You still choose when to play them.",
	"HELLATRO":"An endless saved run of best-of-five stages. Win stages to continue with your build and unlock higher pack tiers. Lose a stage and the run ends. Points build your high score.",
	"JOKER COLLECTION":"Browse all support Jokers. Hover each card for its exact effect. Your personal Jokers stay active throughout the match.",
	"MATCH POWERS":"Inspect the shared Match Bonus, enhanced cards, your hand upgrades, and your personal Joker effects.",
	"COMBINATIONS":"Illustrated examples of every combination. This guide does not solve your hand.",
	"FIELD GUIDE":"Illustrated examples of every combination. This guide does not solve your hand.",
	"PLAY SELECTION":"Commit your selected cards. They must form a new combination or extend the combo on the table. Invalid attempts keep your cards.",
	"DRAW / PASS":"Click this button or the deck to draw at least one card, refilling your hand to three if needed and stock allows. Clear the table and end your turn. Extra-draw Jokers add to this refill. You may pass even with a legal play.",
	"SORT":"Alternate sorting your hand by value or damage type. A brief message shows the applied sort. Selected cards stay selected.",
	"SORT HAND":"Alternate sorting your hand by value or damage type. Selected cards stay selected.",
	"CLEAR SELECTION":"Deselect all cards without playing them.",
	"CHOOSE ROUTE":"Open the next-round choices. You and CPU alternate route control; each chooses their own +5 combo-family upgrade. Upgrades last the run. The shared mutation, relic and boss last only the next round. Past points never change.",
	"CHOOSE UPGRADE":"Choose a personal +5 family upgrade for the rest of the run. You and CPU alternate choosing the next battlefield. Past scores do not change.",
	"OPTIONS":"Change master volume, fullscreen and battle presentation.",
	"BUILT DECK":"Start a battle using your selected saved deck.",
	"RANDOM CARDS":"Start a battle with freshly randomized decks for both sides.",
	"DECK BUILDER":"Create or edit a 20-card deck within its points budget.",
	"CHOOSE HERO":"Choose your hero and their special ability.",
	"MAIN MENU":"Return to the game-mode menu. An unfinished match asks for confirmation before ending.",
	"LEAVE / MAIN MENU":"Return to the main menu. Hellatro saves your run for resuming; Hell Deck ends the current battle.",
	"KEEP PLAYING":"Close the warning and continue your current match.",
	"PLAY AGAIN":"Begin a fresh run. Run upgrades and powers reset.",
	"RESUME HELLATRO":"Resume your saved run with the same cards, Jokers, credits, pack choices and current turn.",
	"PLAY HELLATRO":"Start an endless run. Win best-of-five stages; defeat ends the run. Saves automatically.",
	"CONTINUE RUN":"Advance to the next stage. Keep Jokers, editions, credits and upgrades. Stage scores reset; run score continues.",
	"REPLAY STAGE":"An exactly tied stage can be replayed with your build intact.",
	"NEW RUN":"Start again from stage 1. Your high score, unlocked card backs and pack tiers are kept.",
	"BACK TO SHOP":"Close the preview without buying anything.",
	"RUN RECAP":"See your build performance, strongest play and newly unlocked card backs.",
	"PACK PURCHASED":"Already purchased in this shop. Each type may be bought once per round, across all tiers.",
	"PAUSE":"Pause the music without changing the current song.",
	"PLAY":"Start or resume radio music.",
	"NEXT":"Play the next song using the selected radio mode, or move to the next guide page.",
	"STOP":"Stop radio playback. Music stays off until you play it again.",
	"PLAY ALBUM IN ORDER":"Play the selected album in track order, looping back to its first song at the end.",
	"SHUFFLE THIS ALBUM":"Choose random songs only from the selected album, avoiding immediate repeats.",
	"SHUFFLE ALL MUSIC":"Choose from all installed music, avoiding immediate repeats.",
	"QUIT":"Close the game.",
	"RADIO / F8":"Open Hell Radio. Choose albums, tracks, shuffle and music volume. F8 also opens it during gameplay.",
	"F8":"Hell Radio: music controls and album selection. You can also press F8.",
	"BACK / F8":"Return to the previous screen while music continues.",
	"BACK TO TABLE":"Close this panel and return to your cards.",
	"PREVIOUS":"View the previous guide page.",
	"BACK":"Return to the previous menu.",
	"BACK TO MAIN MENU":"Return to the game-mode selection screen."
	}
	if "DON'T SHOW TUTORIALS" in text:
		return "Checked: skip tutorials when starting a game. Unchecked: show the tutorial before playing. You can still open How to Play from the main menu."
	var label := text.trim_prefix("* ")
	if lookup.has(label): return lookup[label]
	if game.modal=="hell_meld" and game.hell_meld.power_panel:
		if game.hell_meld.round_over:
			for family in game.hell_meld.FAMILY_NAMES:
				if game.hell_meld.FAMILY_NAMES[family]==label: return game.hell_meld.FAMILY_HELP[family]+" Earn +5 extra points each time you play or extend this family. Stacks for the rest of this match."
	if label=="+" or label=="-": return "Adjust volume. Radio volume is separate from the game's master volume." if game.modal=="radio" else "Adjust the master sound volume."
	if "ALBUMS" in label: return "Browse another page of albums. Click an album to start listening."
	if "TRACKS" in label: return "Browse another page of tracks in the selected album. Click a song to play it."
	if game.modal=="radio": return "Select this album or song to play it. Music continues after closing the radio."
	if "FULLSCREEN" in label: return "Toggle between fullscreen and a window."
	if "BATTLE VIEW" in label: return "Toggle the cinematic side-view combat animations."
	if "DECK" in label: return "Manage this deck. A playable deck needs 20 cards within its points budget."
	return "Select this option. Grey controls need their requirements met before they can be used."
