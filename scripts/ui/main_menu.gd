class_name MainMenu
extends CanvasLayer
## Main menu (GDD §7, §8.2): continue / new game / how to play.
## Continue is disabled when there is no save file.

signal continue_pressed
signal new_game_pressed

@onready var _continue_button: Button = $Center/VBox/ContinueButton
@onready var _new_game_button: Button = $Center/VBox/NewGameButton
@onready var _help_button: Button = $Center/VBox/HelpButton
@onready var _help_panel: HelpPanel = $HelpPanel


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiTheme.style_label($Center/VBox/Title, 64, UiTheme.GOLD)
	UiTheme.style_label($Center/VBox/Subtitle, 36, UiTheme.TEXT)
	UiTheme.style_label($Center/VBox/Tagline, 24, UiTheme.DIM)
	UiTheme.style_button(_continue_button)
	UiTheme.style_button(_new_game_button)
	UiTheme.style_button(_help_button)
	_continue_button.pressed.connect(func() -> void: continue_pressed.emit())
	_new_game_button.pressed.connect(func() -> void: new_game_pressed.emit())
	_help_button.pressed.connect(func() -> void: _help_panel.show_panel())


func set_continue_enabled(v: bool) -> void:
	_continue_button.disabled = not v


func show_menu() -> void:
	visible = true


func hide_menu() -> void:
	visible = false
	_help_panel.visible = false
