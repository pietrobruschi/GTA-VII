extends Node

func _ready() -> void:
	if OS.is_debug_build():
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--dev-scene="):
				var location := StringName(argument.trim_prefix("--dev-scene="))
				if SceneRouter.SCENES.has(location):
					SceneRouter.go_to(location)
					return
	UI.show_main_menu()
