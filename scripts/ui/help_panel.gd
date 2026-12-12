class_name HelpPanel
extends PanelContainer
## Shared how-to-play panel, instanced by the main menu and the
## pause menu. Owns its own close button.

signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", UiTheme.panel_style())
	UiTheme.style_label($VBox/Title, 32, UiTheme.GOLD)
	UiTheme.style_label($VBox/Body, 26, UiTheme.TEXT)
	UiTheme.style_button($VBox/CloseButton)
	$VBox/CloseButton.pressed.connect(func() -> void:
		visible = false
		closed.emit())


func show_panel() -> void:
	visible = true
