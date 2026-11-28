extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var g=load("res://scripts/main.gd").new()
 root.add_child(g)
 g.set_process(false)
 AudioServer.set_bus_mute(0,true)
 var original: bool=g.mode_tutorials
 g.hell_meld.run.path="user://menu-training-route-test.cfg"
 g.guided_tutorial.progress_path="user://menu-training-progress-test.cfg"
 g.frontend.open_tutorial(g,0,false)
 assert(g.modal=="mode_tutorial")
 g.frontend.tutorial_click(g,Vector2(1000,740))
 assert(g.frontend.tutorial_page==1)
 g.frontend.tutorial_click(g,Vector2(250,740))
 assert(g.frontend.tutorial_page==0)
 g.frontend.tutorial_page=2
 g.frontend.tutorial_click(g,Vector2(1000,740))
 assert(g.modal=="home")
 g.mode_tutorials=true
 g.frontend.select_mode(g,1)
 assert(g.modal=="guided_tutorial" and g.guided_tutorial.launch_after)
 g.guided_tutorial.jump(0)
 var event:=InputEventMouseButton.new()
 event.pressed=true
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=g.guided_tutorial.NEXT.get_center()
 g.guided_tutorial.handle(g,event)
 assert(g.guided_tutorial.index==1)
 g.guided_tutorial.jump(g.guided_tutorial.LESSONS.size()-1)
 g.guided_tutorial.finish(g)
 assert(g.modal=="hell_meld" and g.frontend.started)
 g.hell_meld.run.enabled=false
 g.mode_tutorials=false
 g.frontend.select_mode(g,0)
 assert(g.modal=="new_match")
 g.frontend.open_tutorial(g,1,false)
 assert(g.modal=="guided_tutorial" and not g.guided_tutorial.launch_after)
 g.guided_tutorial.finish(g)
 assert(g.modal=="home")
 g.mode_tutorials=original
 DirAccess.remove_absolute(ProjectSettings.globalize_path(g.guided_tutorial.progress_path))
 print("PASS: Hell Deck quick start, automatic Hellatro training, chapter navigation, real-run launch, manual replay and opt-out route")
 quit()
