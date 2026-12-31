extends MapScript

func run() -> void:
	var core = load(get_script().resource_path.get_base_dir().path_join("tutorial_core.gd")).new()
	core.name = "TutorialCore"
	add_child(core)
	core.run()
