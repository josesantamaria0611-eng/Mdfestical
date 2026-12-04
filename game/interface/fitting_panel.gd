extends PanelContainer

const Catalog := preload("res://sailing/fitting_catalog.gd")
const SLOT_LABELS := ["VELAMEN", "CASCO", "CAÑÓN DE BRUMA"]
var select_fitting: Callable
var close_panel: Callable
var balance: Label
var rows: Array[Button] = []
var previous: Array = []

func _ready() -> void:
	custom_minimum_size.x = 365
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#11272cf5")
	frame.border_color = Color("#c2935d")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(12)
	frame.content_margin_left = 16
	frame.content_margin_right = 16
	frame.content_margin_top = 13
	frame.content_margin_bottom = 13
	add_theme_stylebox_override("panel", frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	add_child(content)
	var title := Label.new()
	title.text = "Astillero de las Puertas de Ámbar"
	title.add_theme_color_override("font_color", Color("#f1d2a4"))
	title.add_theme_font_size_override("font_size", 20)
	content.add_child(title)
	balance = Label.new()
	content.add_child(balance)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 445
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 4)
	scroll.add_child(options)
	for slot in 3:
		var section := Label.new()
		section.text = SLOT_LABELS[slot]
		section.add_theme_color_override("font_color", Color("#88b9ae"))
		options.add_child(section)
		for tier in 3:
			var button := Button.new()
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size.y = 43
			button.pressed.connect(func() -> void: select_fitting.call(slot, tier))
			options.add_child(button)
			rows.append(button)
	var close := Button.new()
	close.text = "Cerrar"
	close.pressed.connect(func() -> void: close_panel.call())
	content.add_child(close)
	hide()

func refresh(equipped: Vector3i, owned: Vector3i, wood: int, can_fit: bool) -> void:
	var state := [equipped, owned, wood, can_fit]
	if state == previous:
		return
	previous = state
	balance.text = "Cedro disponible  %d" % wood if can_fit else "Fondea la balsa y acércate al casco."
	for slot in 3:
		for tier in 3:
			var button := rows[slot * 3 + tier]
			var cost: int = Catalog.COST[slot][tier]
			var condition := "Puesto" if equipped[slot] == tier else ("Equipar" if owned[slot] >= tier
				else ("%d cedro" % cost if owned[slot] + 1 == tier else "Bloqueado"))
			button.text = "%s  ·  %s\n%s" % [Catalog.NAMES[slot][tier], condition, Catalog.DESCRIPTION[slot][tier]]
			button.tooltip_text = Catalog.DESCRIPTION[slot][tier]
			button.disabled = not can_fit or equipped[slot] == tier or tier > owned[slot] + 1 				or (tier > owned[slot] and wood < cost)
