extends RefCounted
## Pembuat StyleBox bergaya pixel retro (palet diambil dari warna judul game).
## Gambar dibuat dalam "unit pixel" kecil lalu diperbesar dengan nearest
## supaya hasilnya kotak-kotak tajam.

const UNIT := 3  # 1 unit pixel = 3 pixel layar

# Palet judul "COMPUTATIONAL WORLD"
const OUTLINE := Color("502c02")
const EMAS_TEPI := Color("db9c00")
const EMAS_KILAP := Color("fef6ad")
const EMAS_MUKA := [Color("ffdc53"), Color("ffc866"), Color("ffaa2d")]
const COKLAT := [Color("a95b07"), Color("633900")]
const KREM := Color("f6ecc6")

const TOMBOL := {
	"hijau": {
		"outline": Color("12300c"),
		"kilap": Color("c6f59a"),
		"atas": Color("86dc50"),
		"bawah": Color("3a952b"),
		"bibir": Color("1f5a17"),
	},
	"merah": {
		"outline": Color("3a0806"),
		"kilap": Color("ffb8a6"),
		"atas": Color("f26a4c"),
		"bawah": Color("b42820"),
		"bibir": Color("6a120e"),
	},
}

static var _cache: Dictionary = {}


static func panel() -> StyleBoxTexture:
	if _cache.has("panel"):
		return _cache["panel"]

	# Urutan pita dari luar ke dalam.
	var pita: Array = [OUTLINE, EMAS_TEPI, EMAS_KILAP]
	pita.append_array(EMAS_MUKA)
	pita.append_array(COKLAT)
	pita.append(OUTLINE)

	var n := pita.size()
	var sisi := n * 2 + 2
	var img := Image.create(sisi, sisi, false, Image.FORMAT_RGBA8)
	img.fill(KREM)
	for i in n:
		var r := Rect2i(i, i, sisi - i * 2, sisi - i * 2)
		_isi_bingkai(img, r, pita[i])
	# Sudut luar dipotong 1 unit agar terlihat pixel-art.
	for p in [Vector2i(0, 0), Vector2i(sisi - 1, 0), Vector2i(0, sisi - 1), Vector2i(sisi - 1, sisi - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))

	var sb := StyleBoxTexture.new()
	sb.texture = _perbesar(img)
	var m := float(n * UNIT)
	sb.texture_margin_left = m
	sb.texture_margin_top = m
	sb.texture_margin_right = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = m + 24.0
	sb.content_margin_right = m + 24.0
	sb.content_margin_top = m + 16.0
	sb.content_margin_bottom = m + 44.0  # ruang untuk tombol yang menempel di border bawah
	_cache["panel"] = sb
	return sb


## state: "normal", "hover", atau "pressed"
static func tombol(warna: String, state: String) -> StyleBoxTexture:
	var key := "tombol_%s_%s" % [warna, state]
	if _cache.has(key):
		return _cache[key]

	var w: Dictionary = TOMBOL.get(warna, TOMBOL["hijau"])
	var terang := 0.15 if state == "hover" else 0.0
	var gelap := 0.18 if state == "pressed" else 0.0
	var kilap: Color = w["kilap"].lightened(terang).darkened(gelap)
	var atas: Color = w["atas"].lightened(terang).darkened(gelap)
	var bawah: Color = w["bawah"].lightened(terang).darkened(gelap)
	var bibir: Color = w["bibir"]
	var outline: Color = w["outline"]

	var lebar := 8
	var tinggi := 20
	var tebal_bibir := 1 if state == "pressed" else 3
	var img := Image.create(lebar, tinggi, false, Image.FORMAT_RGBA8)
	img.fill(outline)

	var muka_awal := 1
	var muka_akhir := tinggi - 1 - tebal_bibir  # eksklusif
	if state == "pressed":
		# Saat ditekan, muka tombol turun: baris atas jadi bayangan.
		img.fill_rect(Rect2i(1, 1, lebar - 2, 2), bibir)
		muka_awal = 3
	else:
		img.fill_rect(Rect2i(1, 1, lebar - 2, 1), kilap)
		muka_awal = 2

	# Gradasi bertingkat (stepped) supaya terasa retro.
	var tingkat := 4
	var tinggi_muka := muka_akhir - muka_awal
	for y in range(muka_awal, muka_akhir):
		var t := float(y - muka_awal) / maxf(tinggi_muka - 1, 1)
		t = floorf(t * tingkat) / (tingkat - 1)
		img.fill_rect(Rect2i(1, y, lebar - 2, 1), atas.lerp(bawah, clampf(t, 0.0, 1.0)))
	img.fill_rect(Rect2i(1, muka_akhir, lebar - 2, tebal_bibir), bibir)

	for p in [Vector2i(0, 0), Vector2i(lebar - 1, 0), Vector2i(0, tinggi - 1), Vector2i(lebar - 1, tinggi - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))

	var sb := StyleBoxTexture.new()
	sb.texture = _perbesar(img)
	sb.texture_margin_left = 2.0 * UNIT
	sb.texture_margin_right = 2.0 * UNIT
	sb.texture_margin_top = 4.0 * UNIT
	sb.texture_margin_bottom = 5.0 * UNIT
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = float((muka_awal - 1) * UNIT)
	sb.content_margin_bottom = float((tebal_bibir + 1) * UNIT)
	_cache[key] = sb
	return sb


static func _isi_bingkai(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 1), c)
	img.fill_rect(Rect2i(r.position.x, r.end.y - 1, r.size.x, 1), c)
	img.fill_rect(Rect2i(r.position.x, r.position.y, 1, r.size.y), c)
	img.fill_rect(Rect2i(r.end.x - 1, r.position.y, 1, r.size.y), c)


static func _perbesar(img: Image) -> ImageTexture:
	img.resize(img.get_width() * UNIT, img.get_height() * UNIT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)
