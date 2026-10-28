extends CanvasLayer
## Controller Pop-up UI Bagan Pohon Dekomposisi (Monitor Diagnosis di samping Lift).
##
## Menampilkan pemecahan masalah utama [LIFT MATI TOTAL] menjadi 3 cabang sub-masalah:
## - Cabang 1: Pusat Listrik Mati
## - Cabang 2: Roda Gigi Katrol Rusak
## - Cabang 3: Otorisasi Kartu Akses Terkunci
## Lengkap dengan indikator lampu dan kotak status Merah (Belum Selesai) / Hijau (Selesai).

signal ui_closed

const TEX_BOX_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_red.png")
const TEX_BOX_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_green.png")
const TEX_ROOT_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_root_red.png")
const TEX_ROOT_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/node_box_root_green.png")
const TEX_LAMP_RED: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/lamp_red.png")
const TEX_LAMP_GREEN: Texture2D = preload("res://assets/puzzle/puzzle_lantai_1/diagnosis/lamp_green.png")

@onready var root_box: NinePatchRect = $MainPanel/TreeArea/RootNode
@onready var root_lamp: TextureRect = $MainPanel/TreeArea/RootNode/LampRoot
@onready var root_title: Label = $MainPanel/TreeArea/RootNode/LabelRootTitle
@onready var root_sub: Label = $MainPanel/TreeArea/RootNode/LabelRootSub

@onready var branch1_box: NinePatchRect = $MainPanel/TreeArea/Branch1
@onready var branch1_lamp: TextureRect = $MainPanel/TreeArea/Branch1/Lamp
@onready var branch1_title: Label = $MainPanel/TreeArea/Branch1/LabelTitle
@onready var branch1_status: Label = $MainPanel/TreeArea/Branch1/LabelStatus
@onready var line_branch1: ColorRect = $MainPanel/TreeArea/LineDrop1

@onready var branch2_box: NinePatchRect = $MainPanel/TreeArea/Branch2
@onready var branch2_lamp: TextureRect = $MainPanel/TreeArea/Branch2/Lamp
@onready var branch2_title: Label = $MainPanel/TreeArea/Branch2/LabelTitle
@onready var branch2_status: Label = $MainPanel/TreeArea/Branch2/LabelStatus
@onready var line_branch2: ColorRect = $MainPanel/TreeArea/LineDrop2

@onready var branch3_box: NinePatchRect = $MainPanel/TreeArea/Branch3
@onready var branch3_lamp: TextureRect = $MainPanel/TreeArea/Branch3/Lamp
@onready var branch3_title: Label = $MainPanel/TreeArea/Branch3/LabelTitle
@onready var branch3_status: Label = $MainPanel/TreeArea/Branch3/LabelStatus
@onready var line_branch3: ColorRect = $MainPanel/TreeArea/LineDrop3

@onready var line_stem_root: ColorRect = $MainPanel/TreeArea/LineStemRoot
@onready var line_horiz: ColorRect = $MainPanel/TreeArea/LineHoriz
@onready var btn_close: TextureButton = $MainPanel/BtnClose

const COLOR_RED_LINE := Color(0.84, 0.22, 0.20, 1.0)
const COLOR_GREEN_LINE := Color(0.24, 0.86, 0.43, 1.0)
const COLOR_RED_TEXT := Color(1.0, 0.48, 0.45, 1.0)
const COLOR_GREEN_TEXT := Color(0.45, 1.0, 0.62, 1.0)

func _ready() -> void:
	if btn_close and not btn_close.pressed.is_connected(close_ui):
		btn_close.pressed.connect(close_ui)
	var mgr := ElevatorManager.get_manager(self)
	if mgr and not mgr.status_changed.is_connected(refresh_status):
		mgr.status_changed.connect(refresh_status)
	_sync_from_manager()

func open_ui() -> void:
	_sync_from_manager()
	visible = true

func close_ui() -> void:
	if not visible:
		return
	visible = false
	ui_closed.emit()

func _sync_from_manager() -> void:
	var mgr := ElevatorManager.get_manager(self)
	if mgr:
		refresh_status(mgr.power_fixed, mgr.gear_fixed, mgr.card_scanned)
	else:
		refresh_status(Global.lantai1_power_fixed, Global.lantai1_gear_fixed, Global.lantai1_card_scanned)

func refresh_status(power_ok: bool, gear_ok: bool, card_ok: bool) -> void:
	if not is_node_ready():
		return
	var all_ok: bool = power_ok and gear_ok and card_ok
	
	# Root Node [LIFT MATI TOTAL]
	if root_box:
		root_box.texture = TEX_ROOT_GREEN if all_ok else TEX_ROOT_RED
	if root_lamp:
		root_lamp.texture = TEX_LAMP_GREEN if all_ok else TEX_LAMP_RED
	if root_title:
		root_title.text = "[ LIFT AKTIF & SIAP ]" if all_ok else "[ LIFT MATI TOTAL ]"
		root_title.modulate = COLOR_GREEN_TEXT if all_ok else Color(1.0, 0.92, 0.75)
	if root_sub:
		var selesai_count: int = int(power_ok) + int(gear_ok) + int(card_ok)
		root_sub.text = "Dekomposisi Masalah: %d / 3 Tugas Selesai" % selesai_count
	if line_stem_root:
		line_stem_root.color = COLOR_GREEN_LINE if all_ok else Color(0.23, 0.82, 0.94, 0.9)
	if line_horiz:
		line_horiz.color = COLOR_GREEN_LINE if all_ok else Color(0.23, 0.82, 0.94, 0.85)
	
	# Cabang 1: Pusat Listrik
	_atur_cabang(
		branch1_box, branch1_lamp, branch1_title, branch1_status, line_branch1,
		power_ok,
		"CABANG 1\nPusat Listrik Aktif",
		"CABANG 1\nPusat Listrik Mati",
		"STATUS: SELESAI [HIJAU]\nKabel tersambung & Breaker ON",
		"STATUS: BELUM SELESAI [MERAH]\nPerbaiki Panel Listrik di dinding"
	)
	
	# Cabang 2: Roda Gigi Katrol
	_atur_cabang(
		branch2_box, branch2_lamp, branch2_title, branch2_status, line_branch2,
		gear_ok,
		"CABANG 2\nRoda Gigi Katrol Normal",
		"CABANG 2\nRoda Gigi Katrol Rusak",
		"STATUS: SELESAI [HIJAU]\nRoda gigi baru telah berputar",
		"STATUS: BELUM SELESAI [MERAH]\nGanti roda gigi berkarat di Mesin"
	)
	
	# Cabang 3: Otorisasi Kartu Akses
	_atur_cabang(
		branch3_box, branch3_lamp, branch3_title, branch3_status, line_branch3,
		card_ok,
		"CABANG 3\nOtorisasi Kartu Akses Aktif",
		"CABANG 3\nOtorisasi Kartu Akses Terkunci",
		"STATUS: SELESAI [HIJAU]\nKeycard telah dipindai di Scanner",
		"STATUS: BELUM SELESAI [MERAH]\nAmbil Keycard di meja & Scan di Lift"
	)

func _atur_cabang(
	box: NinePatchRect,
	lamp: TextureRect,
	lbl_title: Label,
	lbl_status: Label,
	line_drop: ColorRect,
	selesai: bool,
	teks_judul_ok: String,
	teks_judul_err: String,
	teks_status_ok: String,
	teks_status_err: String
) -> void:
	if box:
		box.texture = TEX_BOX_GREEN if selesai else TEX_BOX_RED
	if lamp:
		lamp.texture = TEX_LAMP_GREEN if selesai else TEX_LAMP_RED
	if lbl_title:
		lbl_title.text = teks_judul_ok if selesai else teks_judul_err
	if lbl_status:
		lbl_status.text = teks_status_ok if selesai else teks_status_err
		lbl_status.modulate = COLOR_GREEN_TEXT if selesai else COLOR_RED_TEXT
	if line_drop:
		line_drop.color = COLOR_GREEN_LINE if selesai else COLOR_RED_LINE
