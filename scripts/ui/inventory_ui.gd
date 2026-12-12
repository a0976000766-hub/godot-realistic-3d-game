class_name InventoryUI
extends CanvasLayer
## Backpack screen (GDD §8.2): rune slots on the left,
## fragment list on the right; tapping a collected fragment
## opens a reading popup.

signal closed

var _inventory: Inventory

@onready var _rune_rows := {
	"tide": $Panel/VBox/MainRow/LeftCol/RuneRowTide/RuneStateTide as Label,
	"light": $Panel/VBox/MainRow/LeftCol/RuneRowLight/RuneStateLight as Label,
	"mechanism": $Panel/VBox/MainRow/LeftCol/RuneRowMechanism/RuneStateMechanism as Label,
}
@onready var _frag_count: Label = $Panel/VBox/MainRow/RightCol/FragTitle
@onready var _frag_list: VBoxContainer = $Panel/VBox/MainRow/RightCol/FragScroll/FragList
@onready var _read_popup: PanelContainer = $ReadPopup
@onready var _read_title: Label = $ReadPopup/VBox/ReadTitle
@onready var _read_body: Label = $ReadPopup/VBox/ReadBody


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UiTheme.style_button($Panel/VBox/CloseButton)
	UiTheme.style_button($ReadPopup/VBox/ReadClose)
	UiTheme.style_label($Panel/VBox/Title, 36, UiTheme.GOLD)
	UiTheme.style_label($Panel/VBox/MainRow/LeftCol/RuneTitle, 28, UiTheme.GOLD)
	UiTheme.style_label(_frag_count, 28, UiTheme.GOLD)
	UiTheme.style_label($ReadPopup/VBox/ReadTitle, 30, UiTheme.GOLD)
	UiTheme.style_label($ReadPopup/VBox/ReadBody, 26, UiTheme.TEXT)
	for rune_id in Inventory.RUNE_ORDER:
		var name_label: Label = get_node("Panel/VBox/MainRow/LeftCol/RuneRow" + rune_id.capitalize() + "/RuneName" + rune_id.capitalize())
		UiTheme.style_label(name_label, 26, UiTheme.TEXT)
	$Panel/VBox/CloseButton.pressed.connect(close)
	$ReadPopup/VBox/ReadClose.pressed.connect(func() -> void: _read_popup.visible = false)


func open(inventory: Inventory) -> void:
	_inventory = inventory
	_refresh()
	_read_popup.visible = false
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _refresh() -> void:
	if _inventory == null:
		return
	for rune_id in Inventory.RUNE_ORDER:
		var state_label: Label = _rune_rows[rune_id]
		if _inventory.has_rune(rune_id):
			state_label.text = "已獲得"
			UiTheme.style_label(state_label, 26, UiTheme.GOLD)
		else:
			state_label.text = "未獲得"
			UiTheme.style_label(state_label, 26, UiTheme.DIM)
	_frag_count.text = "碎片（%d / 8）" % _inventory.fragment_count()
	for child in _frag_list.get_children():
		child.queue_free()
	for frag in Inventory.FRAGMENTS:
		var btn := Button.new()
		var owned := _inventory.has_fragment(frag["id"])
		btn.text = frag["title"] if owned else "？？？"
		btn.disabled = not owned
		btn.custom_minimum_size = Vector2(0, 44)
		UiTheme.style_button(btn)
		UiTheme.style_label(btn, 26, UiTheme.TEXT)
		var frag_id: String = frag["id"]
		btn.pressed.connect(func() -> void: show_fragment(frag_id))
		_frag_list.add_child(btn)


func show_fragment(fragment_id: String) -> void:
	var frag := _inventory.fragment_text(fragment_id)
	if frag.is_empty():
		return
	_read_title.text = "%s（%s）" % [frag["title"], frag["place"]]
	_read_body.text = frag["text"]
	_read_popup.visible = true
