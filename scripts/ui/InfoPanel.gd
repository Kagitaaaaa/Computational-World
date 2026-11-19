extends Control

const COLOR_BORDER := Color(0.314, 0.173, 0.008, 1.0)
const COLOR_TRACK := Color(0.388, 0.224, 0.0, 1.0)
const COLOR_GOLD := Color(0.99, 0.80, 0.18, 1.0)
const COLOR_GOLD_HOVER := Color(1.0, 0.88, 0.36, 1.0)
const COLOR_GOLD_PRESSED := Color(0.88, 0.68, 0.12, 1.0)

@onready var scroll_konten: ScrollContainer = $Center/Susun/Panel/VBox/ScrollKonten

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_gaya_scrollbar()
	visibility_changed.connect(_on_visibility_changed)

func _on_visibility_changed() -> void:
	if visible and scroll_konten:
		scroll_konten.scroll_vertical = 0

func _gaya_scrollbar() -> void:
	if scroll_konten == null:
		return
	var vbar := scroll_konten.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 18.0
	vbar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = COLOR_TRACK
	sb_track.border_color = COLOR_BORDER
	sb_track.set_border_width_all(3)

	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = COLOR_GOLD
	sb_grab.border_color = COLOR_BORDER
	sb_grab.set_border_width_all(3)

	var sb_grab_h := StyleBoxFlat.new()
	sb_grab_h.bg_color = COLOR_GOLD_HOVER
	sb_grab_h.border_color = COLOR_BORDER
	sb_grab_h.set_border_width_all(3)

	var sb_grab_p := StyleBoxFlat.new()
	sb_grab_p.bg_color = COLOR_GOLD_PRESSED
	sb_grab_p.border_color = COLOR_BORDER
	sb_grab_p.set_border_width_all(3)

	vbar.add_theme_stylebox_override("scroll", sb_track)
	vbar.add_theme_stylebox_override("grabber", sb_grab)
	vbar.add_theme_stylebox_override("grabber_highlight", sb_grab_h)
	vbar.add_theme_stylebox_override("grabber_pressed", sb_grab_p)

