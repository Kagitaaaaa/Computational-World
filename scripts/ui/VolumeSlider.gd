extends HSlider
## Slider volume untuk satu audio bus.
## Warna isi: 0 merah -> 50 kuning -> 100 hijau, dengan transisi animasi.

const MERAH := Color("d94a3d")
const KUNING := Color("f0c419")
const HIJAU := Color("4fa84a")

@export var bus_name: String = "BGM"
@export var label_persen: Label

var _sb_isi: StyleBoxFlat
var _tween_warna: Tween
var _tween_label: Tween


func _ready() -> void:
	min_value = 0.0
	max_value = 100.0
	step = 1.0

	# Stylebox isi dibuat unik per slider supaya warnanya bisa diubah sendiri.
	_sb_isi = get_theme_stylebox("grabber_area").duplicate()
	add_theme_stylebox_override("grabber_area", _sb_isi)
	add_theme_stylebox_override("grabber_area_highlight", _sb_isi)
	add_theme_icon_override("grabber", _buat_grabber(Color("ffdc53")))
	add_theme_icon_override("grabber_highlight", _buat_grabber(Color("fef6ad")))

	set_value_no_signal(Global.ambil_volume(bus_name))
	_sb_isi.bg_color = warna_untuk(value)
	_perbarui_label(false)

	value_changed.connect(_on_value_changed)
	drag_ended.connect(func(_changed: bool): Global.simpan_pengaturan())


static func warna_untuk(v: float) -> Color:
	if v <= 50.0:
		return MERAH.lerp(KUNING, v / 50.0)
	return KUNING.lerp(HIJAU, (v - 50.0) / 50.0)


func _on_value_changed(v: float) -> void:
	Global.atur_volume(bus_name, v)

	if _tween_warna and _tween_warna.is_running():
		_tween_warna.kill()
	_tween_warna = create_tween()
	_tween_warna.tween_method(_set_warna_isi, _sb_isi.bg_color, warna_untuk(v), 0.18)

	_perbarui_label(true)


func _set_warna_isi(c: Color) -> void:
	_sb_isi.bg_color = c
	queue_redraw()


func _perbarui_label(animasi: bool) -> void:
	if label_persen == null:
		return
	label_persen.text = "%d%%" % int(value)
	label_persen.add_theme_color_override("font_color", warna_untuk(value).darkened(0.25))
	if not animasi:
		return
	label_persen.pivot_offset = label_persen.size / 2.0
	if _tween_label and _tween_label.is_running():
		_tween_label.kill()
	label_persen.scale = Vector2(1.2, 1.2)
	_tween_label = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_label.tween_property(label_persen, "scale", Vector2.ONE, 0.2)


func _buat_grabber(isi: Color) -> ImageTexture:
	# Grabber kotak bergaya pixel: isi terang dengan tepi gelap.
	var ukuran := 22
	var img := Image.create(ukuran, ukuran, false, Image.FORMAT_RGBA8)
	img.fill(Color("502c02"))
	img.fill_rect(Rect2i(3, 3, ukuran - 6, ukuran - 6), isi)
	return ImageTexture.create_from_image(img)
