class_name InteractPrompt
extends Node2D

const TEX_BUBBLE: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_bubble.png")
const TEX_ARROW: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/ui/prompt_arrow.png")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Pixeltype.ttf")

const FONT_SIZE: int = 28
const BUBBLE_HEIGHT: float = 38.0
const MIN_BUBBLE_WIDTH: float = 136.0
const HORIZONTAL_PADDING: float = 34.0
const ARROW_TIP_TO_BUBBLE_BOTTOM: float = 8.0
const BOB_SPEED: float = 5.0
const BOB_AMPLITUDE_WORLD: float = 3.0

const COLOR_TEXT: Color = Color(0.20, 0.11, 0.01, 1.0)
const COLOR_SHADOW: Color = Color(1.0, 0.96, 0.72, 0.75)

var anchor_offset: Vector2 = Vector2.ZERO
var prompt_template: String = "[Tekan F]"
var normalize_parent_scale: bool = true

var _bubble: NinePatchRect = null
var _arrow: Sprite2D = null
var _label: Label = null
var _bob_time: float = 0.0

static func _get_global() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		return tree.root.get_node_or_null("Global")
	return null

func _ready() -> void:
	z_as_relative = false
	z_index = 40
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bangun_visual()
	var g := _get_global()
	if g and g.has_signal("kontrol_berubah") and not g.is_connected("kontrol_berubah", refresh_text):
		g.connect("kontrol_berubah", refresh_text)
	_sinkron_skala_parent()
	refresh_text()
	position = anchor_offset

func _exit_tree() -> void:
	var g := _get_global()
	if g and g.has_signal("kontrol_berubah") and g.is_connected("kontrol_berubah", refresh_text):
		g.disconnect("kontrol_berubah", refresh_text)

static func format_prompt_dinamis(teks: String) -> String:
	var g := _get_global()
	if g == null:
		return "[Tekan F]" if teks == "" else teks
	var nama_aksi: String = str(g.call("ambil_nama_tombol", "action"))
	var prompt_aksi: String = str(g.call("format_prompt_aksi"))
	if teks == "[Tekan F]" or teks == "":
		return prompt_aksi
	var hasil := teks.replace("[Tekan F]", prompt_aksi)
	hasil = hasil.replace("[F]", "[%s]" % nama_aksi)
	return hasil

func _bangun_visual() -> void:
	_bubble = NinePatchRect.new()
	_bubble.name = "Bubble"
	_bubble.texture = TEX_BUBBLE
	_bubble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble.patch_margin_left = 10
	_bubble.patch_margin_top = 10
	_bubble.patch_margin_right = 10
	_bubble.patch_margin_bottom = 10
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble)

	_arrow = Sprite2D.new()
	_arrow.name = "Arrow"
	_arrow.texture = TEX_ARROW
	_arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arrow.position = Vector2(0.0, -5.0)
	add_child(_arrow)

	_label = Label.new()
	_label.name = "PromptLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if FONT_PIXEL:
		_label.add_theme_font_override("font", FONT_PIXEL)
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", COLOR_TEXT)
	_label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	_label.add_theme_constant_override("shadow_offset_x", 0)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)

func set_prompt_template(teks: String) -> void:
	prompt_template = teks
	refresh_text()

func set_anchor_offset(offset: Vector2) -> void:
	anchor_offset = offset
	if not visible:
		position = anchor_offset

func refresh_text() -> void:
	var teks_final := format_prompt_dinamis(prompt_template)
	var lebar: float = MIN_BUBBLE_WIDTH
	if FONT_PIXEL:
		var text_sz := FONT_PIXEL.get_string_size(teks_final, HORIZONTAL_ALIGNMENT_CENTER, -1, FONT_SIZE)
		lebar = maxf(MIN_BUBBLE_WIDTH, ceilf((text_sz.x + HORIZONTAL_PADDING) * 0.5) * 2.0)

	var top_y: float = -(ARROW_TIP_TO_BUBBLE_BOTTOM + BUBBLE_HEIGHT)
	if _bubble:
		_bubble.position = Vector2(-lebar * 0.5, top_y)
		_bubble.size = Vector2(lebar, BUBBLE_HEIGHT)
	if _label:
		_label.text = teks_final
		_label.position = Vector2(-lebar * 0.5, top_y + 2.0)
		_label.size = Vector2(lebar, BUBBLE_HEIGHT - 2.0)

func _sinkron_skala_parent() -> void:
	if not normalize_parent_scale:
		scale = Vector2.ONE
		return
	var parent_2d := get_parent() as Node2D
	if parent_2d == null:
		scale = Vector2.ONE
		return
	var gs: Vector2 = parent_2d.global_scale
	scale = Vector2(
		1.0 / maxf(0.15, absf(gs.x)),
		1.0 / maxf(0.15, absf(gs.y))
	)

func _process(delta: float) -> void:
	if not visible:
		return
	_sinkron_skala_parent()
	_bob_time += delta * BOB_SPEED
	position = anchor_offset + Vector2(0.0, sin(_bob_time) * BOB_AMPLITUDE_WORLD * scale.y)
