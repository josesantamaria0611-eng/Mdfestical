extends CanvasLayer

const FittingPanel := preload("res://interface/fitting_panel.gd")

var command: Callable
var select_fitting: Callable
var fitting_panel: FittingPanel
var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var up := false
var down := false
var hud: Label
var note: Label
var stick := -1
var look_touch := -1
var stick_center := Vector2.ZERO
var ring: Control
var puck: Control
var touch_enabled := DisplayServer.is_touchscreen_available()

func _ready() -> void:
	var frame := PanelContainer.new()
	frame.position = Vector2(22, 20)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#102828e8")
	style.border_color = Color("#41786e")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 11
	style.content_margin_bottom = 11
	frame.add_theme_stylebox_override("panel", style)
	add_child(frame)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 17)
	frame.add_child(hud)
	note = Label.new()
	note.position = Vector2(22, 154)
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_constant_override("outline_size", 5)
	add_child(note)
	fitting_panel = FittingPanel.new()
	fitting_panel.select_fitting = select_fitting
	fitting_panel.close_panel = func() -> void: command.call("yard")
	add_child(fitting_panel)
	fitting_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fitting_panel.offset_right = -22
	fitting_panel.offset_left = -397
	fitting_panel.offset_top = 82 if touch_enabled else 20
	if touch_enabled:
		touch_layout()

func touch_layout() -> void:
	var surface := Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stick_style := StyleBoxFlat.new()
	stick_style.bg_color = Color(.10, .24, .25, .50)
	stick_style.border_color = Color(.70, .95, .85, .65)
	stick_style.set_corner_radius_all(96)
	stick_style.set_border_width_all(2)
	ring = Panel.new()
	ring.add_theme_stylebox_override("panel", stick_style)
	surface.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ring.position += Vector2(35, -194)
	ring.size = Vector2(156, 156)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	puck = Panel.new()
	puck.add_theme_stylebox_override("panel", stick_style)
	ring.add_child(puck)
	puck.size = Vector2(52, 52)
	puck.position = Vector2(52, 52)
	puck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var actions := VBoxContainer.new()
	surface.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	actions.offset_right = -24
	actions.offset_bottom = -23
	for row: Array in [["Usar", "Timón", "Ancla"], ["Construir", "Pieza", "Quitar"],
			["Ascender", "Descender", "Guardar"], ["Astillero", "Bruma"]]:
		var strip := HBoxContainer.new()
		actions.add_child(strip)
		for title: String in row:
			var button := Button.new()
			button.text = title
			button.custom_minimum_size = Vector2(108, 55)
			strip.add_child(button)
			if title == "Ascender":
				button.button_down.connect(func() -> void: up = true)
				button.button_up.connect(func() -> void: up = false)
			elif title == "Descender":
				button.button_down.connect(func() -> void: down = true)
				button.button_up.connect(func() -> void: down = false)
			else:
				var action: String = {"Usar":"use","Timón":"helm","Ancla":"anchor",
					"Construir":"editor","Pieza":"add","Quitar":"remove","Guardar":"save",
					"Astillero":"yard","Bruma":"fire"}[title]
				button.pressed.connect(func() -> void: command.call(action))
	var back := Button.new()
	back.text = "Salir"
	surface.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -100
	back.offset_right = -24
	back.offset_top = 20
	back.offset_bottom = 66
	back.pressed.connect(func() -> void: command.call("exit"))

func _unhandled_input(event: InputEvent) -> void:
	if not touch_enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and ring.get_global_rect().grow(20).has_point(event.position) and stick < 0:
			stick = event.index
			stick_center = ring.get_global_rect().get_center()
			update_stick(event.position)
		elif event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * .30 and look_touch < 0:
			look_touch = event.index
		elif not event.pressed and event.index == stick:
			stick = -1
			move_vector = Vector2.ZERO
			puck.position = Vector2(52, 52)
		elif not event.pressed and event.index == look_touch:
			look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == stick:
			update_stick(event.position)
		elif event.index == look_touch:
			look_delta += event.relative

func update_stick(point: Vector2) -> void:
	move_vector = ((point - stick_center) / 58.0).limit_length()
	puck.position = Vector2(52, 52) + move_vector * 51.0
