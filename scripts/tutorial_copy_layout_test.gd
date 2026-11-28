extends SceneTree
func _initialize() -> void: run.call_deferred()
func lines(font: Font,text: String,width: float,size: int) -> int:
	var count:=1
	var line:=""
	for word in text.split(" "):
		var candidate: String=word if line=="" else line+" "+word
		if line!="" and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			count+=1
			line=word
		else: line=candidate
	return count
func run() -> void:
	var g=load("res://scripts/main.gd").new()
	root.add_child(g)
	AudioServer.set_bus_mute(0,true)
	for index in g.guided_tutorial.LESSONS.size():
		var lesson: Dictionary=g.guided_tutorial.LESSONS[index]
		assert(lines(g.font,lesson.body,1020,25)<=3,lesson.id+": explanation overlaps goal")
		assert(lines(g.font,"Try this: "+lesson.goal,1025,21)<=2,lesson.id+": goal overflows")
		assert(lines(g.font,str(index+1)+". "+lesson.title,216,20)<=2,lesson.id+": chapter label overflows")
		for panel in lesson.get("details",[]): assert(lines(g.font,panel,980,23)<=2)
	print("PASS: all rewritten explanations, goals, chapter labels and detail panels fit their areas")
	quit()
