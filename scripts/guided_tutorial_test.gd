extends SceneTree
func _initialize() -> void: run.call_deferred()
func mouse(course,g,pos: Vector2,pressed := true) -> void:
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=pressed
	event.position=pos
	course.handle(g,event)
func run() -> void:
	var g=load("res://scripts/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	AudioServer.set_bus_mute(0,true)
	var actual=g.hell_meld
	var before: int=hash(actual.run.snapshot(actual,actual.run.MELD_KEYS))
	var before_support: int=hash(actual.run.snapshot(actual.support,actual.run.SUPPORT_KEYS))
	var before_shop: int=hash(actual.run.snapshot(actual.progression,actual.run.SHOP_KEYS))
	g.guided_tutorial.progress_path="user://guided_tutorial_test_progress.cfg"
	g.frontend.open_tutorial(g,1,false)
	assert(g.modal=="guided_tutorial")
	var course=g.guided_tutorial
	for index in course.LESSONS.size():
		course.jump(index)
		course.tick(1)
		var lesson: Dictionary=course.LESSONS[index]
		match lesson.kind:
			"info": assert(course.done); course.completed[index]=true
			"inspect":
				mouse(course,g,course.card_rect(0,3).get_center())
				mouse(course,g,course.card_rect(0,3).get_center(),false)
			"play":
				# Empty/wrong selections cannot unlock Next.
				course.attempt_play(g)
				assert(not course.done)
				mouse(course,g,course.HINT.get_center())
				assert(not course.selected.is_empty(),lesson.title+" has no solution")
				if lesson.id=="pair":
					var card: int=course.selected[0]
					mouse(course,g,course.card_rect(card,course.sandbox.hands[0].size()).get_center())
					var motion:=InputEventMouseMotion.new()
					motion.position=course.TABLE.get_center()
					course.handle(g,motion)
					mouse(course,g,course.TABLE.get_center(),false)
				else: course.action(g)
			"sort": course.action(g); course.tick(1); course.action(g)
			"edition": course.action(g); course.action(g)
			"pack":
				course.action(g)
				assert(course.sandbox.progression.credits[0]==4)
				mouse(course,g,course.card_rect(0,3).get_center())
				mouse(course,g,course.card_rect(0,3).get_center(),false)
				course.action(g)
			"family": mouse(course,g,Vector2(450,520))
			"quiz":
				mouse(course,g,Vector2(900,540))
				assert(not course.done)
				mouse(course,g,Vector2(600,540))
			_: course.action(g)
		assert(course.done,"Lesson cannot be completed: "+lesson.title)
		if lesson.kind!="info": assert(course.completed.has(index))
	assert(hash(actual.run.snapshot(actual,actual.run.MELD_KEYS))==before)
	assert(hash(actual.run.snapshot(actual.support,actual.run.SUPPORT_KEYS))==before_support)
	assert(hash(actual.run.snapshot(actual.progression,actual.run.SHOP_KEYS))==before_shop)
	course.finish(g)
	assert(g.modal=="home")
	var resumed=load("res://scripts/guided_tutorial.gd").new()
	resumed.progress_path=course.progress_path
	resumed.open(g,false)
	assert(resumed.completed.size()==28 and resumed.index==27)
	g.frontend.open_tutorial(g,1,true)
	course.jump(course.LESSONS.size()-1)
	course.finish(g)
	assert(g.modal=="hell_meld" and g.frontend.started)
	g.hell_meld.run.enabled=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(course.progress_path))
	print("PASS: all 28 chapters completable, real drag/drop, hints, score checks, pack/trade/boss lessons, and real-run state isolation")
	quit()
