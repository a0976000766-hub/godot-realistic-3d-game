class_name EndingScreen
extends CanvasLayer
## Ending placeholder (4a): shown when the temple opens.
## The temple gate itself is wired in 4b.

signal back_to_menu_pressed

@onready var _stats_label: Label = $Center/VBox/StatsLabel


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiTheme.style_label($Center/VBox/Title, 40, UiTheme.GOLD)
	UiTheme.style_label($Center/VBox/Body, 24, UiTheme.TEXT)
	UiTheme.style_label(_stats_label, 18, UiTheme.HINT)
	UiTheme.style_button($Center/VBox/BackButton)
	$Center/VBox/BackButton.pressed.connect(func() -> void: back_to_menu_pressed.emit())


func show_ending(fragment_count: int) -> void:
	_stats_label.text = "收集碎片 %d / 8" % fragment_count
	visible = true


func hide_ending() -> void:
	visible = false
