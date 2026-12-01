extends Control

const TEX_SCROLL_TRACK: Texture2D = preload("res://assets/ui_ux/panel/scroll_track.png")
const TEX_SCROLL_GRAB_NORMAL: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_normal.png")
const TEX_SCROLL_GRAB_HOVER: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_hover.png")
const TEX_SCROLL_GRAB_PRESSED: Texture2D = preload("res://assets/ui_ux/panel/scroll_grab_pressed.png")

@onready var scroll_konten: ScrollContainer = $Center/Susun/Panel/VBox/ScrollKonten

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_gaya_scrollbar()
	visibility_changed.connect(_on_visibility_changed)

func _on_visibility_changed() -> void:
	if visible and scroll_konten:
		scroll_konten.scroll_vertical = 0

func _buat_sb_scroll(tex: Texture2D) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 5.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 5.0
	return sb

func _gaya_scrollbar() -> void:
	if scroll_konten == null:
		return
	var vbar := scroll_konten.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 18.0
	vbar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	vbar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var styles := {
		"scroll": TEX_SCROLL_TRACK,
		"grabber": TEX_SCROLL_GRAB_NORMAL,
		"grabber_highlight": TEX_SCROLL_GRAB_HOVER,
		"grabber_pressed": TEX_SCROLL_GRAB_PRESSED,
	}
	for k in styles.keys():
		vbar.add_theme_stylebox_override(str(k), _buat_sb_scroll(styles[k] as Texture2D))

