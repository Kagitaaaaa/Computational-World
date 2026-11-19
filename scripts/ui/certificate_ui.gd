extends CanvasLayer

signal certificate_closed

const LEBAR_BAR_PENUH: float = 484.0
const LEBAR_BORDER_KIRI: float = 3.0
const LEBAR_AREA_SEGMEN: float = 480.0
const POIN_MAKS_CABANG: int = 100

const URUTAN_CABANG: Array[String] = [
	"dekomposisi",
	"pola",
	"abstraksi",
	"algoritma"
]

const NAMA_BULAN_ID: Array[String] = [
	"Januari", "Februari", "Maret", "April", "Mei", "Juni",
	"Juli", "Agustus", "September", "Oktober", "November", "Desember"
]

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var card_root: TextureRect = $DimOverlay/CenterContainer/CardRoot
@onready var label_tanggal: Label = $DimOverlay/CenterContainer/CardRoot/LabelTanggal
@onready var label_ttd: Label = $DimOverlay/CenterContainer/CardRoot/LabelTTD

var _terbuka: bool = false
var _tween_open: Tween = null
var _opened_ms: int = 0

func _ready() -> void:
	layer = 92
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_popup_interaksi")

func apakah_terbuka() -> bool:
	return _terbuka

func tampilkan_sertifikat(pakai_arsip: bool = false) -> void:
	_terbuka = true
	visible = true
	_opened_ms = Time.get_ticks_msec()
	Global.mainkan_ui_sfx("stage_clear", -2.5)

	_isi_data_sertifikat(pakai_arsip)

	if card_root:
		card_root.pivot_offset = card_root.size * 0.5
		card_root.scale = Vector2(0.88, 0.88)
		card_root.modulate.a = 0.0
	if dim_overlay:
		dim_overlay.modulate.a = 0.0

	if _tween_open and _tween_open.is_running():
		_tween_open.kill()
	_tween_open = create_tween().set_parallel(true)
	_tween_open.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if dim_overlay:
		_tween_open.tween_property(dim_overlay, "modulate:a", 1.0, 0.22)
	if card_root:
		_tween_open.tween_property(card_root, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween_open.tween_property(card_root, "modulate:a", 1.0, 0.20)

func format_tanggal_sekarang() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var hari: int = int(dt.get("day", 18))
	var bulan_idx: int = clampi(int(dt.get("month", 11)) - 1, 0, NAMA_BULAN_ID.size() - 1)
	var tahun: int = int(dt.get("year", 2026))
	return "Pabelan, %d %s %d" % [hari, NAMA_BULAN_ID[bulan_idx], tahun]

func _format_tanggal_indonesia() -> String:
	return format_tanggal_sekarang()

func _hitung_lebar_bar(poin: int) -> float:
	var p: int = clampi(poin, 0, POIN_MAKS_CABANG)
	if p <= 0:
		return 0.0
	if p >= POIN_MAKS_CABANG:
		return LEBAR_BAR_PENUH
	return LEBAR_BORDER_KIRI + (float(p) / float(POIN_MAKS_CABANG)) * LEBAR_AREA_SEGMEN

func _isi_data_sertifikat(pakai_arsip: bool = false) -> void:
	var tanggal_tampil: String = format_tanggal_sekarang()
	var ringkasan: Dictionary = {}

	if pakai_arsip and ScoreManager.has_method("ambil_data_sertifikat_terakhir"):
		var arsip: Dictionary = ScoreManager.ambil_data_sertifikat_terakhir()
		var tgl_arsip: String = str(arsip.get("tanggal", "")).strip_edges()
		if tgl_arsip != "":
			tanggal_tampil = tgl_arsip
		ringkasan = arsip.get("ringkasan", {}) as Dictionary
	else:
		ringkasan = ScoreManager.ambil_ringkasan_semua_ct()

	if label_tanggal:
		label_tanggal.text = tanggal_tampil
	if label_ttd:
		label_ttd.text = "Prof. Reza Auditzy"

	var total_maks_terkumpul: int = 0
	for k in URUTAN_CABANG:
		var d: Dictionary = ringkasan.get(k, {}) as Dictionary
		total_maks_terkumpul += int(d.get("poin_maks_terkumpul", 0))

	# Hanya gunakan nilai 100/100 jika scene dibuka langsung sebagai pratinjau/debug
	# tanpa satu pun stage Easy/Medium/Hard yang pernah ditempuh (total_maks_terkumpul == 0).
	var mode_pratinjau: bool = (not pakai_arsip and total_maks_terkumpul <= 0)

	for i in range(URUTAN_CABANG.size()):
		var key: String = URUTAN_CABANG[i]
		var data_cabang: Dictionary = ringkasan.get(key, {}) as Dictionary
		var poin: int = int(data_cabang.get("poin", 0))
		var maks_terkumpul: int = int(data_cabang.get("poin_maks_terkumpul", 0))

		if mode_pratinjau:
			poin = POIN_MAKS_CABANG
		elif maks_terkumpul <= 0:
			poin = 0
		else:
			poin = clampi(poin, 0, POIN_MAKS_CABANG)

		if card_root == null:
			continue
		var row_node := card_root.get_node_or_null("Row_" + key) as Control
		if row_node == null:
			continue

		var lbl_val := row_node.get_node_or_null("LabelNilai") as Label
		if lbl_val:
			lbl_val.text = "%d/%d POIN" % [poin, POIN_MAKS_CABANG]

		var bar_clip := row_node.get_node_or_null("BarClip") as Control
		if bar_clip:
			var target_w: float = _hitung_lebar_bar(poin)
			bar_clip.size.x = 0.0
			var tw_bar := create_tween()
			tw_bar.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw_bar.tween_interval(0.12 + float(i) * 0.08)
			tw_bar.tween_property(bar_clip, "size:x", target_w, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func tutup_sertifikat() -> void:
	if not _terbuka:
		return
	_terbuka = false
	Global.mainkan_ui_sfx("ui_close", -2.0)

	if _tween_open and _tween_open.is_running():
		_tween_open.kill()
	_tween_open = create_tween().set_parallel(true)
	_tween_open.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if card_root:
		_tween_open.tween_property(card_root, "scale", Vector2(0.92, 0.92), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween_open.tween_property(card_root, "modulate:a", 0.0, 0.15)
	if dim_overlay:
		_tween_open.tween_property(dim_overlay, "modulate:a", 0.0, 0.15)
	_tween_open.chain().tween_callback(func() -> void:
		visible = false
		certificate_closed.emit()
	)

func _input(event: InputEvent) -> void:
	if not _terbuka:
		return
	if Time.get_ticks_msec() - _opened_ms < 250:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		tutup_sertifikat()
	elif event is InputEventScreenTouch and event.pressed:
		get_viewport().set_input_as_handled()
		tutup_sertifikat()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_F] or event.is_action_pressed("action", false):
			get_viewport().set_input_as_handled()
			tutup_sertifikat()
