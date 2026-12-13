extends Node
## Global game flow: screens, pause and quit.
## Contract: docs/architecture/contracts.md

signal screen_changed(screen_name: String)

var current_screen: String = ""


func change_screen(screen_name: String) -> void:
	# Screens will be registered in the screen-flow issue.
	current_screen = screen_name
	screen_changed.emit(screen_name)
