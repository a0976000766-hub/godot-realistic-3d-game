class_name PauseMenu
extends CanvasLayer
## Pause menu (GDD §7): resume / save / load / how to play /
## back to main menu. The game tree is paused while it is open.

signal resume_pressed
signal save_pressed
signal load_pressed
signal quit_to_menu_pressed

@onready var _help_panel: HelpPanel = $HelpPanel


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiTheme.style_label($Center/VBox/Title, 32, UiTheme.GOLD)
	for name in ["ResumeButton", "SaveButton", "LoadButton", "HelpButton", "QuitButton"]:
		UiTheme.style_button($Center/VBox.get_node(name))
	$Center/VBox/ResumeButton.pressed.connect(func() -> void: resume_pressed.emit())
	$Center/VBox/SaveButton.pressed.connect(func() -> void: save_pressed.emit())
	$Center/VBox/LoadButton.pressed.connect(func() -> void: load_pressed.emit())
	$Center/VBox/HelpButton.pressed.connect(func() -> void: _help_panel.show_panel())
	$Center/VBox/QuitButton.pressed.connect(func() -> void: quit_to_menu_pressed.emit())


func show_menu() -> void:
	visible = true


func hide_menu() -> void:
	visible = false
	_help_panel.visible = false
