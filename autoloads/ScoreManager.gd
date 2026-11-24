extends Node

signal sertifikat_berubah

const KONFIG_KESULITAN: Dictionary = {
	"tutorial": {
		"poin_maksimal": 100,
		"poin_minimal": 100,
		"penalti_salah": 0,
		"penalti_clue": 0,
		"penalti_waktu_per_interval": 0,
		"interval_detik_penalti_level": 8.0,
		"maks_penalti_waktu": 0
	},
	"easy": {
		"poin_maksimal": 20,
		"poin_minimal": 4,
		"penalti_salah": 2,
		"penalti_clue": 3,
		"penalti_waktu_per_interval": 1,
		"interval_detik_penalti_level": 7.0,
		"maks_penalti_waktu": 6
	},
	"medium": {
		"poin_maksimal": 30,
		"poin_minimal": 6,
		"penalti_salah": 3,
		"penalti_clue": 5,
		"penalti_waktu_per_interval": 1,
		"interval_detik_penalti_level": 5.0,
		"maks_penalti_waktu": 10
	},
	"hard": {
		"poin_maksimal": 50,
		"poin_minimal": 10,
		"penalti_salah": 5,
		"penalti_clue": 8,
		"penalti_waktu_per_interval": 1,
		"interval_detik_penalti_level": 5.0,
		"maks_penalti_waktu": 15
	}
}

const KONFIG_CABANG: Dictionary = {
	"dekomposisi": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 12, "medium": 16, "hard": 22},
		"bobot_salah_default": 1.0
	},
	"pola": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 4, "medium": 6, "hard": 10},
		"bobot_salah_default": 1.0
	},
	"abstraksi": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 20, "medium": 30, "hard": 45},
		"bobot_salah_default": 1.0
	},
	"algoritma": {
		"waktu_toleransi_jalan": {"tutorial": 999, "easy": 8, "medium": 12, "hard": 18},
		"bobot_salah_default": 1.0
	}
}

const KUNCI_HINT_GRATIS: Array[String] = [
	"umum",
	"lantai_1_umum",
	"lantai_3_umum",
	"lantai_4_umum",
	"lantai_4_bodyguard"
]

const MAKS_CLUE_BERBAYAR_PER_STAGE: int = 2
const POIN_MAKS_CABANG_CT: int = 100
const SAVE_SCHEMA_VERSION: int = 2
const BUILD_SAVE_EPOCH: String = "2026-11-22-r2"
const PATH_SERTIFIKAT_TERAKHIR: String = "user://sertifikat_v2.cfg"
const PATH_SERTIFIKAT_LEGACY: String = "user://sertifikat_terakhir.cfg"

var skor_ct: Dictionary = {
	"dekomposisi": 0,
	"pola": 0,
	"abstraksi": 0,
	"algoritma": 0
}

var poin_maks_terkumpul_ct: Dictionary = {
	"dekomposisi": 0,
	"pola": 0,
	"abstraksi": 0,
	"algoritma": 0
}

var persentase_ct: Dictionary = {
	"dekomposisi": 0.0,
	"pola": 0.0,
	"abstraksi": 0.0,
	"algoritma": 0.0
}

var _sertifikat_terakhir: Dictionary = {}

var timer_aktif: bool = false
var timer_menunggu_interaksi: bool = false
var timer_dijeda_transisi: bool = false
var timer_dijeda_cutscene: bool = false
var cabang_aktif: String = ""
var kesulitan_aktif: String = ""
var waktu_berjalan: float = 0.0
var penalti_salah_terkumpul: int = 0
var penalti_clue_terkumpul: int = 0
var jumlah_salah: int = 0
var jumlah_clue: int = 0
var hint_dibuka: Dictionary = {}

var _akumulator_debug: float = 0.0
@export var cetak_debug_tiap_detik: bool = true

func _ready() -> void:
	_bersihkan_arsip_sertifikat_lama()
	muat_sertifikat_terakhir()

func _bersihkan_arsip_sertifikat_lama() -> void:
	for path_lama in [
		PATH_SERTIFIKAT_LEGACY,
		PATH_SERTIFIKAT_LEGACY + ".bak",
		PATH_SERTIFIKAT_LEGACY + ".tmp",
	]:
		if FileAccess.file_exists(path_lama):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path_lama))

func _process(delta: float) -> void:
	if get_tree().paused or not timer_aktif or timer_menunggu_interaksi or timer_dijeda_transisi or timer_dijeda_cutscene:
		return

	waktu_berjalan += delta
	_akumulator_debug += delta

	if cetak_debug_tiap_detik and OS.is_debug_build() and _akumulator_debug >= 1.0:
		_akumulator_debug -= 1.0
		var cfg: Dictionary = KONFIG_KESULITAN.get(kesulitan_aktif, KONFIG_KESULITAN["easy"])
		print("[DEBUG WAKTU & SKOR] Stage: %s (%s) | Waktu: %d dtk (Penalti Waktu: -%d/%d) | Skor: %d/%d Poin | Salah: %dx, Clue: %dx" % [
			cabang_aktif.to_upper(),
			kesulitan_aktif.to_upper(),
			int(waktu_berjalan),
			hitung_total_penalti_waktu(),
			int(cfg.get("maks_penalti_waktu", 0)),
			hitung_skor_saat_ini(),
			int(cfg.get("poin_maksimal", 20)),
			jumlah_salah,
			jumlah_clue
		])

func set_jeda_transisi(dijeda: bool) -> void:
	timer_dijeda_transisi = dijeda

func set_jeda_cutscene(dijeda: bool) -> void:
	timer_dijeda_cutscene = dijeda

func batalkan_stage() -> void:
	timer_aktif = false
	timer_menunggu_interaksi = false
	timer_dijeda_transisi = false
	timer_dijeda_cutscene = false
	cabang_aktif = ""
	kesulitan_aktif = ""
	waktu_berjalan = 0.0
	_akumulator_debug = 0.0
	penalti_salah_terkumpul = 0
	penalti_clue_terkumpul = 0
	jumlah_salah = 0
	jumlah_clue = 0
	hint_dibuka.clear()

func reset_semua_skor() -> void:
	batalkan_stage()
	for k in skor_ct.keys():
		skor_ct[k] = 0
		poin_maks_terkumpul_ct[k] = 0
		persentase_ct[k] = 0.0

func mulai_stage(cabang: String, kesulitan: String) -> void:
	var key_kesulitan: String = kesulitan.to_lower()
	if not KONFIG_KESULITAN.has(key_kesulitan):
		push_warning("Kesulitan tidak dikenal di ScoreManager: " + kesulitan)
		key_kesulitan = "easy"

	if timer_aktif and cabang_aktif == cabang and kesulitan_aktif == key_kesulitan:
		var cfg_lanjut: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
		print("==========================================================")
		print("[DEBUG SKOR] MELANJUTKAN / MENGULANG STAGE: %s - %s" % [cabang.to_upper(), key_kesulitan.to_upper()])
		print("[DEBUG SKOR] Waktu berjalan: %d dtk | Penalti Salah: -%d | Skor Saat Ini: %d/%d Poin" % [
			int(waktu_berjalan),
			penalti_salah_terkumpul,
			hitung_skor_saat_ini(),
			int(cfg_lanjut["poin_maksimal"])
		])
		print("==========================================================")
		return

	cabang_aktif = cabang
	kesulitan_aktif = key_kesulitan
	waktu_berjalan = 0.0
	_akumulator_debug = 0.0
	penalti_salah_terkumpul = 0
	penalti_clue_terkumpul = 0
	jumlah_salah = 0
	jumlah_clue = 0
	hint_dibuka.clear()
	timer_aktif = true
	timer_menunggu_interaksi = true

	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var toleransi: int = _ambil_waktu_toleransi(cabang_aktif, kesulitan_aktif)
	var interval: float = _ambil_interval_penalti(cabang_aktif, kesulitan_aktif)
	print("==========================================================")
	print("[DEBUG SKOR] MULAI STAGE BARU: %s - %s (Timer menunggu interaksi interface pertama)" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("[DEBUG SKOR] Poin Maks: %d | Toleransi: %d dtk | Penalti Waktu: -%d tiap %.1f dtk (Cap: -%d) | Poin Min: %d" % [
		int(cfg["poin_maksimal"]),
		toleransi,
		int(cfg["penalti_waktu_per_interval"]),
		interval,
		int(cfg["maks_penalti_waktu"]),
		int(cfg["poin_minimal"])
	])
	print("==========================================================")

func picu_mulai_waktu_stage(sumber: String = "") -> void:
	if not timer_aktif or not timer_menunggu_interaksi:
		return
	timer_menunggu_interaksi = false
	var tag: String = sumber if sumber != "" else "interface"
	print("[DEBUG SKOR] TIMER STAGE AKTIF: %s (%s) — dipicu oleh %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper(), tag])

func _ambil_waktu_toleransi(cabang: String, kesulitan: String) -> int:
	if KONFIG_CABANG.has(cabang):
		var peta_tol: Dictionary = KONFIG_CABANG[cabang].get("waktu_toleransi_jalan", {})
		if peta_tol.has(kesulitan):
			return int(peta_tol[kesulitan])
	return 0

func _ambil_interval_penalti(cabang: String, kesulitan: String = "") -> float:
	var key_diff: String = kesulitan if kesulitan != "" else kesulitan_aktif
	if KONFIG_KESULITAN.has(key_diff):
		var iv_level: float = float(KONFIG_KESULITAN[key_diff].get("interval_detik_penalti_level", 0.0))
		if iv_level > 0.0:
			return maxf(0.5, iv_level)
	if KONFIG_CABANG.has(cabang) and KONFIG_CABANG[cabang].has("interval_detik_penalti"):
		return maxf(0.5, float(KONFIG_CABANG[cabang].get("interval_detik_penalti", 1.0)))
	return 5.0

func _ambil_bobot_salah_default(cabang: String) -> float:
	if KONFIG_CABANG.has(cabang):
		return float(KONFIG_CABANG[cabang].get("bobot_salah_default", 1.0))
	return 1.0

func hitung_detik_efektif_penalti() -> int:
	var toleransi: int = _ambil_waktu_toleransi(cabang_aktif, kesulitan_aktif)
	var detik_lewat: float = maxf(0.0, waktu_berjalan - float(toleransi))
	var interval: float = _ambil_interval_penalti(cabang_aktif, kesulitan_aktif)
	return int(floor(detik_lewat / interval))

func hitung_total_penalti_waktu() -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var per_interval: int = int(cfg.get("penalti_waktu_per_interval", 0))
	if per_interval <= 0:
		return 0
	var unit_waktu_penalti: int = hitung_detik_efektif_penalti()
	var penalti_mentah: int = unit_waktu_penalti * per_interval
	var batas_maks: int = int(cfg.get("maks_penalti_waktu", 0))
	if batas_maks > 0:
		return mini(batas_maks, penalti_mentah)
	return penalti_mentah

func hitung_skor_saat_ini() -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var total_penalti_waktu: int = hitung_total_penalti_waktu()
	var skor_mentah: int = int(cfg["poin_maksimal"]) - total_penalti_waktu - penalti_salah_terkumpul - penalti_clue_terkumpul
	return maxi(int(cfg["poin_minimal"]), skor_mentah)

func hitung_persentase_saat_ini() -> float:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0.0
	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var maks: float = float(cfg["poin_maksimal"])
	if maks <= 0.0:
		return 0.0
	return snappedf((float(hitung_skor_saat_ini()) / maks) * 100.0, 0.1)

func catat_salah(bobot_kustom: float = -1.0) -> int:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return 0
	picu_mulai_waktu_stage("catat_salah")
	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var dasar_salah: int = int(cfg.get("penalti_salah", 0))
	var bobot: float = bobot_kustom if bobot_kustom >= 0.0 else _ambil_bobot_salah_default(cabang_aktif)
	var penalti: int = 0
	if dasar_salah > 0 and bobot > 0.0:
		penalti = maxi(1, int(round(float(dasar_salah) * bobot)))
	jumlah_salah += 1
	penalti_salah_terkumpul += penalti
	var skor_sekarang: int = hitung_skor_saat_ini()

	print("----------------------------------------------------------")
	print("[DEBUG SKOR] LANGKAH / JAWABAN SALAH! (Kesalahan ke-%d)" % jumlah_salah)
	print("[DEBUG SKOR] Penalti Salah: -%d Poin | Total Penalti Salah: -%d Poin" % [penalti, penalti_salah_terkumpul])
	print("[DEBUG SKOR] Waktu Berjalan: %d dtk | Skor Tersisa: %d/%d Poin" % [
		int(waktu_berjalan),
		skor_sekarang,
		int(cfg["poin_maksimal"])
	])
	print("----------------------------------------------------------")
	return skor_sekarang

func gunakan_clue(maks_clue: int = MAKS_CLUE_BERBAYAR_PER_STAGE) -> bool:
	if not KONFIG_KESULITAN.has(kesulitan_aktif):
		return false
	picu_mulai_waktu_stage("clue")
	if jumlah_clue >= maks_clue:
		print("[DEBUG SKOR] Clue berbayar sudah mencapai batas maksimal (%d/%d)!" % [jumlah_clue, maks_clue])
		return false

	var cfg: Dictionary = KONFIG_KESULITAN[kesulitan_aktif]
	var penalti: int = int(cfg["penalti_clue"])
	jumlah_clue += 1
	penalti_clue_terkumpul += penalti
	var skor_sekarang: int = hitung_skor_saat_ini()

	print("----------------------------------------------------------")
	print("[DEBUG SKOR] CLUE DIGUNAKAN (%d/%d) | Penalti Clue: -%d Poin | Skor Sekarang: %d/%d Poin" % [
		jumlah_clue,
		maks_clue,
		penalti,
		skor_sekarang,
		int(cfg["poin_maksimal"])
	])
	print("----------------------------------------------------------")
	return true

func apakah_hint_gratis(kunci: String) -> bool:
	var k: String = kunci.strip_edges().to_lower()
	if k == "" or k in KUNCI_HINT_GRATIS or k.ends_with("_umum"):
		return true
	return false

func apakah_hint_sudah_dibuka(kunci: String) -> bool:
	return bool(hint_dibuka.get(kunci, false))

func gunakan_hint_berkunci(kunci: String) -> bool:
	if apakah_hint_gratis(kunci):
		hint_dibuka[kunci] = true
		print("[DEBUG SKOR] Hint navigasi/umum '%s' dibuka (Gratis, 0 penalti)." % kunci)
		return false
	if apakah_hint_sudah_dibuka(kunci):
		print("[DEBUG SKOR] Hint '%s' sudah pernah dibuka. Tidak ada pengurangan poin tambahan." % kunci)
		return false
	hint_dibuka[kunci] = true
	var berhasil: bool = gunakan_clue(MAKS_CLUE_BERBAYAR_PER_STAGE)
	print("[DEBUG SKOR] Membuka hint baru '%s'. Poin berkurang: %s" % [kunci, str(berhasil)])
	return berhasil

func reset_hint_terbuka() -> void:
	hint_dibuka.clear()

func selesaikan_stage() -> int:
	timer_aktif = false
	timer_menunggu_interaksi = false
	var cfg: Dictionary = KONFIG_KESULITAN.get(kesulitan_aktif, KONFIG_KESULITAN["easy"])
	var skor_akhir: int = hitung_skor_saat_ini()
	var poin_maks_stage: int = int(cfg["poin_maksimal"])

	if kesulitan_aktif != "tutorial" and skor_ct.has(cabang_aktif):
		skor_ct[cabang_aktif] = mini(POIN_MAKS_CABANG_CT, int(skor_ct[cabang_aktif]) + skor_akhir)
		poin_maks_terkumpul_ct[cabang_aktif] = mini(POIN_MAKS_CABANG_CT, int(poin_maks_terkumpul_ct[cabang_aktif]) + poin_maks_stage)
		persentase_ct[cabang_aktif] = float(skor_ct[cabang_aktif])

	var detik_akhir: int = int(floor(waktu_berjalan))
	var unit_efektif: int = hitung_detik_efektif_penalti()
	var total_penalti_waktu: int = hitung_total_penalti_waktu()

	print("==========================================================")
	print("[DEBUG SKOR] STAGE SELESAI: %s - %s" % [cabang_aktif.to_upper(), kesulitan_aktif.to_upper()])
	print("  - Poin Dasar (Maks)    : %d Poin" % poin_maks_stage)
	print("  - Waktu Total          : %d detik (Unit Penalti: %d -> -%d Poin, Cap: -%d)" % [
		detik_akhir,
		unit_efektif,
		total_penalti_waktu,
		int(cfg.get("maks_penalti_waktu", 0))
	])
	print("  - Jumlah Salah         : %dx (Penalti Salah: -%d Poin)" % [jumlah_salah, penalti_salah_terkumpul])
	print("  - Penggunaan Clue      : %dx (Penalti Clue: -%d Poin)" % [jumlah_clue, penalti_clue_terkumpul])
	print("  - SKOR STAGE INI       : +%d / %d Poin" % [skor_akhir, poin_maks_stage])
	print("  - TOTAL %s : %d / %d Poin" % [
		cabang_aktif.to_upper(),
		int(skor_ct.get(cabang_aktif, 0)),
		POIN_MAKS_CABANG_CT
	])
	print("  - Rekap Poin CT (0-100): %s" % str(skor_ct))
	print("==========================================================")

	cabang_aktif = ""
	kesulitan_aktif = ""
	return skor_akhir

func ambil_persentase_ct(cabang: String) -> float:
	return float(skor_ct.get(cabang.to_lower(), 0))

func ambil_ringkasan_semua_ct() -> Dictionary:
	var hasil: Dictionary = {}
	for k in skor_ct.keys():
		var p: int = int(skor_ct[k])
		var maks_terkumpul: int = int(poin_maks_terkumpul_ct.get(k, 0))
		hasil[k] = {
			"poin": p,
			"poin_maksimal": POIN_MAKS_CABANG_CT,
			"poin_maks_terkumpul": maks_terkumpul,
			"persentase": float(p)
		}
	return hasil

func apakah_ada_skor_tercatat() -> bool:
	for k in poin_maks_terkumpul_ct.keys():
		if int(poin_maks_terkumpul_ct.get(k, 0)) > 0:
			return true
	return false

func simpan_sertifikat_terakhir(nama_pemain: String = "", tanggal_teks: String = "", izinkan_preview_bila_kosong: bool = false) -> void:
	var ringkasan_kini := ambil_ringkasan_semua_ct()
	var ada_skor: bool = apakah_ada_skor_tercatat()
	var pakai_pratinjau_default: bool = (not ada_skor) and izinkan_preview_bila_kosong and OS.is_debug_build()
	if not ada_skor and not pakai_pratinjau_default:
		return
	if pakai_pratinjau_default:
		for k in skor_ct.keys():
			ringkasan_kini[k] = {
				"poin": POIN_MAKS_CABANG_CT,
				"poin_maksimal": POIN_MAKS_CABANG_CT,
				"poin_maks_terkumpul": POIN_MAKS_CABANG_CT,
				"persentase": float(POIN_MAKS_CABANG_CT)
			}

	_sertifikat_terakhir = {
		"version": SAVE_SCHEMA_VERSION,
		"tersimpan": true,
		"nama_pemain": nama_pemain,
		"tanggal": tanggal_teks,
		"ringkasan": ringkasan_kini
	}
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SAVE_SCHEMA_VERSION)
	cfg.set_value("meta", "build_epoch", BUILD_SAVE_EPOCH)
	cfg.set_value("sertifikat", "tersimpan", true)
	cfg.set_value("sertifikat", "nama_pemain", nama_pemain)
	cfg.set_value("sertifikat", "tanggal", tanggal_teks)
	for k in skor_ct.keys():
		var data_k: Dictionary = ringkasan_kini.get(k, {}) as Dictionary
		cfg.set_value("skor", str(k), int(data_k.get("poin", 0)))
		cfg.set_value("maks_terkumpul", str(k), int(data_k.get("poin_maks_terkumpul", 0)))
	var tmp_path := PATH_SERTIFIKAT_TERAKHIR + ".tmp"
	var bak_path := PATH_SERTIFIKAT_TERAKHIR + ".bak"
	var err_save := cfg.save(tmp_path)
	if err_save == OK:
		if FileAccess.file_exists(PATH_SERTIFIKAT_TERAKHIR):
			DirAccess.rename_absolute(
				ProjectSettings.globalize_path(PATH_SERTIFIKAT_TERAKHIR),
				ProjectSettings.globalize_path(bak_path)
			)
		DirAccess.rename_absolute(
			ProjectSettings.globalize_path(tmp_path),
			ProjectSettings.globalize_path(PATH_SERTIFIKAT_TERAKHIR)
		)
	else:
		push_warning("Gagal menyimpan sertifikat sementara: %s" % error_string(err_save))
	sertifikat_berubah.emit()

func _baca_sertifikat_dari_path(path_file: String) -> Dictionary:
	if not FileAccess.file_exists(path_file):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(path_file) != OK:
		return {}
	var ver: int = int(cfg.get_value("meta", "version", 0))
	if ver != SAVE_SCHEMA_VERSION:
		return {}
	var epoch: String = str(cfg.get_value("meta", "build_epoch", ""))
	if epoch != BUILD_SAVE_EPOCH:
		return {}
	if not bool(cfg.get_value("sertifikat", "tersimpan", false)):
		return {}
	var ringkasan_muat: Dictionary = {}
	var total_maks: int = 0
	for k in skor_ct.keys():
		var p: int = clampi(int(cfg.get_value("skor", str(k), 0)), 0, POIN_MAKS_CABANG_CT)
		var maks_t: int = maxi(0, int(cfg.get_value("maks_terkumpul", str(k), 0)))
		total_maks += maks_t
		ringkasan_muat[k] = {
			"poin": p,
			"poin_maksimal": POIN_MAKS_CABANG_CT,
			"poin_maks_terkumpul": maks_t,
			"persentase": float(p)
		}
	if total_maks <= 0:
		return {}
	var tgl_muat: String = str(cfg.get_value("sertifikat", "tanggal", "")).replace("Jakarta,", "Pabelan,")
	return {
		"version": ver,
		"tersimpan": true,
		"nama_pemain": str(cfg.get_value("sertifikat", "nama_pemain", "")),
		"tanggal": tgl_muat,
		"ringkasan": ringkasan_muat
	}

func muat_sertifikat_terakhir() -> void:
	_sertifikat_terakhir = {}
	for kandidat in [PATH_SERTIFIKAT_TERAKHIR, PATH_SERTIFIKAT_TERAKHIR + ".bak"]:
		var data := _baca_sertifikat_dari_path(kandidat)
		if not data.is_empty():
			_sertifikat_terakhir = data
			return

func hapus_sertifikat_terakhir() -> void:
	_sertifikat_terakhir = {}
	for path_file in [
		PATH_SERTIFIKAT_TERAKHIR,
		PATH_SERTIFIKAT_TERAKHIR + ".bak",
		PATH_SERTIFIKAT_TERAKHIR + ".tmp",
		PATH_SERTIFIKAT_LEGACY,
		PATH_SERTIFIKAT_LEGACY + ".bak",
		PATH_SERTIFIKAT_LEGACY + ".tmp",
	]:
		if FileAccess.file_exists(path_file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path_file))
	sertifikat_berubah.emit()

func apakah_punya_sertifikat_tersimpan() -> bool:
	return bool(_sertifikat_terakhir.get("tersimpan", false))

func ambil_data_sertifikat_terakhir() -> Dictionary:
	return _sertifikat_terakhir.duplicate(true)
