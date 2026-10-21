extends Sprite2D
## Overlay pembatas tembok & area gelap yang digambar DI ATAS player.
##
## Pasang node ini sebagai child dari Sprite2D map (lantai). Script ini menyalin
## tekstur map di z_index tinggi dan menggunakan shader untuk:
## 1) Menampilkan kembali garis/bingkai pembatas tembok di DEPAN player
##    (sehingga saat menempel tembok, player terlihat berada di BELAKANG
##    pembatas, bukan menembus gambarnya).
## 2) Menutup bagian tubuh player yang melewati pembatas ke area luar dengan
##    warna gelap + gradasi lembut, sehingga memberi kesan masih ada ruang.

## Batas kecerahan (0..1) untuk area hitam di luar tembok.
@export_range(0.0, 1.0) var ambang_gelap: float = 0.09
## Batas kecerahan (0..1) untuk garis pembatas/bingkai luar tembok (~0.5–0.65).
@export_range(0.0, 1.0) var ambang_pembatas: float = 0.655
## Lebar transisi lembut di sekitar ambang kecerahan.
@export_range(0.0, 0.5) var kelembutan: float = 0.01
## Jarak cek (dalam piksel tekstur) untuk mendeteksi apakah piksel pembatas
## bersebelahan dengan area hitam luar.
@export var radius_deteksi_luar: float = 10.0
## Radius gradasi gelap (dalam piksel tekstur) di luar pembatas tembok.
@export var radius_fade: float = 26.0
## z_index absolut overlay. Harus lebih tinggi dari z_index player.
@export var lapisan_z: int = 10
## Lebar bingkai hitam di luar batas gambar map (piksel tekstur).
@export var margin_luar: float = 4000.0

const SHADER_CODE := """
shader_type canvas_item;

uniform float dark_threshold = 0.09;
uniform float border_threshold = 0.655;
uniform float softness = 0.01;
uniform float border_reach = 10.0;
uniform float feather = 26.0;

float luma(sampler2D tex, vec2 uv) {
	vec3 c = texture(tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float darkness(sampler2D tex, vec2 uv) {
	return 1.0 - smoothstep(dark_threshold, dark_threshold + softness, luma(tex, uv));
}

void fragment() {
	vec4 tex_col = texture(TEXTURE, UV);
	float l = dot(tex_col.rgb, vec3(0.299, 0.587, 0.114));
	float self_dark = 1.0 - smoothstep(dark_threshold, dark_threshold + softness, l);
	float is_border_tone = 1.0 - smoothstep(border_threshold, border_threshold + softness, l);

	if (self_dark <= 0.001 && is_border_tone <= 0.001) {
		discard;
	}

	// Cek apakah ada area hitam luar di dekat piksel ini (agar bayangan dinding atas
	// di dalam ruangan tidak ikut menutupi player).
	vec2 reach_uv = TEXTURE_PIXEL_SIZE * border_reach;
	float max_dark_near = self_dark;
	for (int r = 1; r <= 4; r++) {
		float k = float(r) / 4.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7853982;
			vec2 off = vec2(cos(a), sin(a)) * reach_uv * k;
			max_dark_near = max(max_dark_near, darkness(TEXTURE, UV + off));
		}
	}

	// 1) Semua area di luar pembatas (termasuk area hitam luar) -> tutup penuh
	//    di DEPAN player, sementara garis pembatas menampilkan warna aslinya.
	float border_mask = is_border_tone * (1.0 - self_dark) * step(0.15, max_dark_near);
	float out_alpha = step(0.05, max(border_mask, self_dark));
	if (out_alpha <= 0.001) {
		discard;
	}
	vec3 out_rgb = tex_col.rgb * (1.0 - step(0.5, self_dark));
	COLOR = vec4(out_rgb, 1.0);
}
"""


func _ready() -> void:
	var map := get_parent() as Sprite2D
	if map:
		texture = map.texture
		centered = map.centered
		offset = map.offset
		flip_h = map.flip_h
		flip_v = map.flip_v
	position = Vector2.ZERO
	rotation = 0.0
	scale = Vector2.ONE

	z_as_relative = false
	z_index = lapisan_z

	var shader := Shader.new()
	shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("dark_threshold", ambang_gelap)
	mat.set_shader_parameter("border_threshold", ambang_pembatas)
	mat.set_shader_parameter("softness", kelembutan)
	mat.set_shader_parameter("border_reach", radius_deteksi_luar)
	mat.set_shader_parameter("feather", radius_fade)
	material = mat

	_buat_bingkai_luar()


## Menutup area di luar gambar map dengan hitam, supaya player yang menembus
## sampai melewati tepi gambar tetap tertutup gelap.
func _buat_bingkai_luar() -> void:
	if texture == null:
		return
	var ukuran: Vector2 = texture.get_size()
	var kiri_atas: Vector2 = offset - (ukuran / 2.0 if centered else Vector2.ZERO)
	var r := Rect2(kiri_atas + Vector2(2.0, 2.0), ukuran - Vector2(4.0, 4.0))
	var m := margin_luar
	var kotak: Array[Rect2] = [
		Rect2(r.position.x - m, r.position.y - m, r.size.x + m * 2.0, m), # atas
		Rect2(r.position.x - m, r.end.y, r.size.x + m * 2.0, m), # bawah
		Rect2(r.position.x - m, r.position.y, m, r.size.y), # kiri
		Rect2(r.end.x, r.position.y, m, r.size.y), # kanan
	]
	for k in kotak:
		var poly := Polygon2D.new()
		poly.color = Color.BLACK
		poly.polygon = PackedVector2Array([
			k.position,
			Vector2(k.end.x, k.position.y),
			k.end,
			Vector2(k.position.x, k.end.y),
		])
		add_child(poly)
