class_name TestLaunchConfig
extends Resource
## What the main menu's Test button opens (with the debug panel on top).
## Edit test_launch.tres in the inspector to point it at another scene.

## Scene to open. Empty: the button only shows a warning.
@export_file("*.tscn") var scene_path: String = ""
## Text on the button.
@export var button_text: String = "Test"
## What is being tested right now (shown under the button). Optional.
@export_multiline var note: String = ""
