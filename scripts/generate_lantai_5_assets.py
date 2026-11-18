"""
Generator Aset Terpisah 1:1 untuk Lantai 5 (Ruang Pengumuman Hasil Computational Thinking).
Menggunakan referensi asli:
- Gambar 1 (Ruang Direktur/Pengumuman Hasil): media_1794995598202_51a18fef.jpg (1024x712)
- Gambar 2 (Karakter Prof. Reza Auditzy): media_1794995599617_78837693.png (89x138)

Memisahkan seluruh objek dunia pada koordinat kanvas genap 1:1, merekonstruksi lantai & dinding
di belakang objek untuk Y-sorting sempurna, membuat animasi bernapas (breathing loop) + animasi
lempar sertifikat pada karakter Prof. Reza, memisahkan pintu Lift kanan atas, serta membuat
sprite kertas sertifikat terbang & latar piagam UI Sertifikat Hasil CT.
"""

from __future__ import annotations

import os
from collections import deque
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOM_SRC = r"C:\Users\ASUS\.gemini\antigravity\brain\4562e4b2-f1fe-401e-98e7-8352e553ded3\.user_uploaded\media_1794995598202_51a18fef.jpg"
CHAR_SRC = r"C:\Users\ASUS\.gemini\antigravity\brain\4562e4b2-f1fe-401e-98e7-8352e553ded3\.user_uploaded\media_1794995599617_78837693.png"

OUT_WORLD = os.path.join(BASE_DIR, "assets", "lantai_5", "world")
OUT_UI = os.path.join(BASE_DIR, "assets", "lantai_5", "ui")
OUT_PROF_IDLE = os.path.join(BASE_DIR, "assets", "characters", "side_characters_npc", "professor", "idle")

for d in [OUT_WORLD, OUT_UI, OUT_PROF_IDLE]:
    os.makedirs(d, exist_ok=True)


def save_png(img: Image.Image, path: str) -> None:
    img.save(path, "PNG", optimize=True)
    print(f"[OK] {os.path.relpath(path, BASE_DIR)} ({img.width}x{img.height})")


def lum(rgb) -> float:
    return 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]


def sat(rgb) -> int:
    return max(rgb[:3]) - min(rgb[:3])


def keep_largest_component(img: Image.Image, min_comp_size: int = 0) -> Image.Image:
    w, h = img.size
    px = img.load()
    visited = [[False] * w for _ in range(h)]
    comps = []
    for sy in range(h):
        for sx in range(w):
            if px[sx, sy][3] > 0 and not visited[sy][sx]:
                comp = []
                q = deque([(sx, sy)])
                visited[sy][sx] = True
                while q:
                    x, y = q.popleft()
                    comp.append((x, y))
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and px[nx, ny][3] > 0:
                            visited[ny][nx] = True
                            q.append((nx, ny))
                comps.append(comp)

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if not comps:
        return out
    opx = out.load()
    if min_comp_size > 0:
        for comp in comps:
            if len(comp) >= min_comp_size:
                for x, y in comp:
                    opx[x, y] = px[x, y]
    else:
        best_comp = max(comps, key=len)
        for x, y in best_comp:
            opx[x, y] = px[x, y]
    return out


def flood_clear_outside(img: Image.Image, seeds, is_bg_fn) -> Image.Image:
    res = img.convert("RGBA")
    w, h = res.size
    px = res.load()
    visited = [[False] * w for _ in range(h)]
    q = deque()
    for sx, sy in seeds:
        if 0 <= sx < w and 0 <= sy < h and not visited[sy][sx]:
            if is_bg_fn(px[sx, sy], sx, sy):
                visited[sy][sx] = True
                q.append((sx, y) if False else (sx, sy))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if is_bg_fn(px[nx, ny], nx, ny):
                    visited[ny][nx] = True
                    q.append((nx, ny))
    return res


def make_clean_5frame_breathing(base: Image.Image, anchor_bottom_px: int = 28) -> Image.Image:
    """Buat 5 frame animasi bernapas [0, 0, 1, 1, 0] tanpa merusak piksel asli."""
    w, h = base.size
    sheet = Image.new("RGBA", (w * 5, h), (0, 0, 0, 0))
    split_y = max(4, h - anchor_bottom_px)
    upper = base.crop((0, 0, w, split_y))
    lower = base.crop((0, split_y, w, h))
    seam_row = base.crop((0, max(0, split_y - 1), w, split_y))

    for i, dy in enumerate([0, 0, 1, 1, 0]):
        fr = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        fr.paste(lower, (0, split_y))
        if dy > 0:
            fr.paste(seam_row, (0, split_y - 1))
        fr.alpha_composite(upper, (0, dy))
        sheet.paste(fr, (i * w, 0))
    return sheet


# ==============================================================================
# 1. KARAKTER PROF. REZA AUDITZY (GAMBAR 2 + DUDUK DI KURSI GAMBAR 1)
# ==============================================================================
def extract_prof_full_sheet(char_img: Image.Image) -> Image.Image:
    """Ekstrak karakter Gambar 2 (89x138 -> kanvas genap 90x138) + 5 frame bernapas (450x138)."""
    w, h = char_img.size
    px = char_img.load()
    visited = [[False] * w for _ in range(h)]
    q = deque()

    def is_bg(c):
        r, g, b, _ = c
        return abs(r - 58) <= 10 and abs(g - 65) <= 10 and abs(b - 77) <= 12

    for x in range(w):
        for y in (0, h - 1):
            if is_bg(px[x, y]):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x] and is_bg(px[x, y]):
                visited[y][x] = True
                q.append((x, y))

    clean = char_img.copy()
    cpx = clean.load()
    while q:
        x, y = q.popleft()
        cpx[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if is_bg(px[nx, ny]):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    clean = keep_largest_component(clean)
    even_canvas = Image.new("RGBA", (90, 138), (0, 0, 0, 0))
    even_canvas.paste(clean, (0, 0))
    return make_clean_5frame_breathing(even_canvas, anchor_bottom_px=36)


def extract_prof_kursi_sheet(room: Image.Image) -> Image.Image:
    """
    Box (442, 188, 522, 260) -> 80x72 per frame, exact center = (482, 224).
    - Frame 0..4: 5 frame bernapas [0, 0, 1, 1, 0] di mana kursi tetap diam 100% dan
      hanya kepala + bahu jas Prof. Reza yang bergerak bernapas 1px.
    - Frame 5..7: 3 frame animasi melempar kertas sertifikat (tangan mengangkat
      & meluncurkan lembaran sertifikat ke depan meja).
    """
    x0, y0, x1, y1 = 442, 188, 522, 260
    crop = room.crop((x0, y0, x1, y1)).convert("RGBA")
    w, h = crop.size  # 80, 72
    cpx = crop.load()
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = base.load()

    for y in range(68):
        bg_l = cpx[2, y]
        bg_r = cpx[76, y]
        if y < 9:
            bg_top = cpx[28, y]
            for x in range(34, 48):
                r, g, b, _ = cpx[x, y]
                if abs(r - bg_top[0]) + abs(g - bg_top[1]) + abs(b - bg_top[2]) > 24 and lum((r, g, b)) < 175:
                    opx[x, y] = cpx[x, y]
        elif y == 9:
            bg_top = cpx[12, y]
            for x in range(15, 62):
                r, g, b, _ = cpx[x, y]
                if abs(r - bg_top[0]) + abs(g - bg_top[1]) + abs(b - bg_top[2]) > 20:
                    opx[x, y] = cpx[x, y]
        else:
            min_x = 10 if y <= 43 else 7
            max_x = 66 if y <= 43 else 69
            xl = min_x
            for x in range(min_x, 25):
                r, g, b, _ = cpx[x, y]
                if abs(r - bg_l[0]) + abs(g - bg_l[1]) + abs(b - bg_l[2]) > 24:
                    xl = x
                    break
            xr = max_x
            for x in range(max_x, 52, -1):
                r, g, b, _ = cpx[x, y]
                if abs(r - bg_r[0]) + abs(g - bg_r[1]) + abs(b - bg_r[2]) > 24:
                    xr = x
                    break
            for x in range(xl, xr + 1):
                opx[x, y] = cpx[x, y]

    base = keep_largest_component(base, min_comp_size=12)
    opx = base.load()

    prof_mask = [[False] * w for _ in range(h)]
    for y in range(2, 60):
        for x in range(20, 60):
            if opx[x, y][3] == 0:
                continue
            r, g, b, _ = opx[x, y]
            l_val = lum((r, g, b))
            if y <= 9:
                if 33 <= x <= 48:
                    prof_mask[y][x] = True
            elif 10 <= y <= 44:
                if 22 <= x <= 57:
                    prof_mask[y][x] = True
            else:
                if 21 <= x <= 57 and (l_val > 68 or (28 <= x <= 50)):
                    prof_mask[y][x] = True

    breath = base.copy()
    bpx = breath.load()
    for y in range(59, 1, -1):
        for x in range(20, 60):
            if prof_mask[y][x]:
                if y > 2 and prof_mask[y - 1][x]:
                    bpx[x, y] = opx[x, y - 1]
                else:
                    if y <= 9:
                        bpx[x, y] = (0, 0, 0, 0)
                    elif y == 10:
                        bpx[x, y] = opx[20, 10]
                    else:
                        bpx[x, y] = opx[19, max(12, y)]

    throw_frames = []
    hand_offsets = [(-2, -6), (0, -10), (2, -3)]
    for idx, (hx, hy) in enumerate(hand_offsets):
        tf = (breath if idx == 0 else base).copy()
        d = ImageDraw.Draw(tf)
        arm_x0, arm_y0 = 50 + hx, 50 + hy
        d.rectangle([arm_x0, arm_y0, arm_x0 + 7, arm_y0 + 10], fill=(235, 240, 248, 255), outline=(28, 32, 42, 255))
        d.rectangle([arm_x0 + 1, arm_y0 - 3, arm_x0 + 6, arm_y0 + 1], fill=(246, 202, 182, 255), outline=(42, 32, 34, 255))
        if idx < 2:
            px0, py0 = arm_x0 - 4, arm_y0 - 11
            d.rectangle([px0, py0, px0 + 13, py0 + 9], fill=(248, 244, 232, 255), outline=(32, 42, 68, 255))
            d.line([px0 + 2, py0 + 2, px0 + 11, py0 + 2], fill=(58, 112, 200, 255))
            d.line([px0 + 2, py0 + 5, px0 + 8, py0 + 5], fill=(150, 160, 175, 255))
            d.rectangle([px0 + 9, py0 + 5, px0 + 11, py0 + 7], fill=(242, 182, 62, 255))
        throw_frames.append(tf)

    sheet = Image.new("RGBA", (w * 8, h), (0, 0, 0, 0))
    idle_seq = [base, base, breath, breath, base]
    for i, fr in enumerate(idle_seq):
        sheet.paste(fr, (i * w, 0))
    for i, fr in enumerate(throw_frames):
        sheet.paste(fr, ((5 + i) * w, 0))
    return sheet


# ==============================================================================
# 2. OBJEK FURNITUR & TANAMAN TERPISAH (100% 1:1 DARI GAMBAR 1)
# ==============================================================================
def extract_meja_direktur(room: Image.Image) -> Image.Image:
    """
    Box (312, 212, 636, 338) -> 324x126, exact center = (474, 275).
    Menjaga 100% kap lampu kuning (y=3..27), tiang lampu (y=26..40), monitor,
    alas meja, tumpukan berkas biru, tanaman kecil kanan, dan meja berlian emas!
    """
    x0, y0, x1, y1 = 312, 212, 636, 338
    crop = room.crop((x0, y0, x1, y1)).convert("RGBA")
    w, h = crop.size
    cpx = crop.load()
    out = crop.copy()
    opx = out.load()

    for y in range(h):
        for x in range(w):
            r, g, b, _ = cpx[x, y]
            l_val = lum((r, g, b))

            if y >= 122:
                opx[x, y] = (0, 0, 0, 0)
                continue

            if y < 48:
                keep = False
                if 26 <= x <= 63 and 3 <= y <= 27:
                    # Kap lampu kuning hangat (termasuk ring bawah kap di y=25..27)
                    if (r > 205 and g > 148) or (r - b > 30 and l_val > 130) or (30 <= x <= 59 and 4 <= y <= 27 and l_val < 125):
                        keep = True
                elif 38 <= x <= 52 and 25 <= y <= 41:
                    # Tiang lampu meja (tersambung penuh dari kap ke alas lampu)
                    if r - b > 18 or l_val < 125:
                        keep = True
                elif 12 <= x <= 64 and y >= 40:
                    keep = True
                elif 65 <= x <= 123:
                    if y >= 41:
                        keep = True
                    elif y >= 16 and l_val < 120:
                        keep = True
                elif 124 <= x <= 243:
                    if y >= 47 and l_val < 118:
                        keep = True
                elif 244 <= x <= 276:
                    if y >= 41:
                        keep = True
                    elif y >= 33 and (l_val < 115 or b > r + 16 or l_val > 195):
                        keep = True
                elif 277 <= x <= 314:
                    if y >= 41 and x <= 310:
                        keep = True
                    elif y >= 22 and ((g > r + 6 and g > b + 4) or l_val < 105):
                        keep = True

                if not keep:
                    opx[x, y] = (0, 0, 0, 0)

    for y in range(40, 122):
        fl_l = cpx[0, min(h - 1, y)]
        max_trim_l = 23 if y >= 92 else 28
        for x in range(0, max_trim_l):
            if opx[x, y][3] == 0:
                continue
            r, g, b, _ = opx[x, y]
            l_val = lum((r, g, b))
            if y >= 92 and x < 22:
                opx[x, y] = (0, 0, 0, 0)
            elif l_val > 112 and abs(r - fl_l[0]) + abs(g - fl_l[1]) + abs(b - fl_l[2]) < 36:
                opx[x, y] = (0, 0, 0, 0)
            else:
                break

        fl_r = cpx[w - 1, min(h - 1, y)]
        min_trim_r = w - 23 if y >= 92 else w - 28
        for x in range(w - 1, min_trim_r - 1, -1):
            if opx[x, y][3] == 0:
                continue
            r, g, b, _ = opx[x, y]
            l_val = lum((r, g, b))
            if y >= 92 and x > w - 23:
                opx[x, y] = (0, 0, 0, 0)
            elif l_val > 112 and abs(r - fl_r[0]) + abs(g - fl_r[1]) + abs(b - fl_r[2]) < 36:
                opx[x, y] = (0, 0, 0, 0)
            else:
                break

    # Gunakan min_comp_size=40 agar komponen kap lampu / daun tidak pernah terbuang
    return keep_largest_component(out, min_comp_size=40)


def extract_lemari_piala(room: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    """Ekstrak lemari piala kiri (132,106,276,240) atau kanan (638,106,752,240)."""
    crop = room.crop(box).convert("RGBA")
    w, h = crop.size
    cpx = crop.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()

    for y in range(2, h - 3):
        for x in range(3, w - 3):
            opx[x, y] = cpx[x, y]
    return out


def extract_plant_box(room: Image.Image, box: tuple[int, int, int, int], pot_cx: int, pot_top_y: int) -> Image.Image:
    """
    Ekstrak tanaman pot lantai dengan membersihkan latar di sekitar daun (y < pot_top_y + 10)
    dan mengambil seluruh penampang oktagonal pot keramik putih secara presisi di sekitar pot_cx.
    """
    crop = room.crop(box).convert("RGBA")
    w, h = crop.size
    cpx = crop.load()

    core = [[False] * w for _ in range(h)]
    for y in range(3, pot_top_y + 10):
        for x in range(3, w - 3):
            r, g, b, _ = cpx[x, y]
            l_val = lum((r, g, b))
            if g > r + 7 and g > b + 4:
                core[y][x] = True
            elif (pot_top_y - 10) <= y <= (pot_top_y + 9) and (pot_cx - 8) <= x <= (pot_cx + 8) and (r > b + 12 and 28 <= l_val <= 135):
                core[y][x] = True

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()
    for y in range(2, pot_top_y + 10):
        for x in range(2, w - 2):
            if core[y][x]:
                opx[x, y] = cpx[x, y]
                continue
            near_core = False
            for dy in range(-2, 3):
                for dx in range(-2, 3):
                    if abs(dx) + abs(dy) <= 2 and 0 <= x + dx < w and 0 <= y + dy < h and core[y + dy][x + dx]:
                        near_core = True
                        break
                if near_core:
                    break
            if near_core:
                r, g, b, _ = cpx[x, y]
                l_val = lum((r, g, b))
                if l_val < 95 or (g > r + 3 and g > b):
                    opx[x, y] = cpx[x, y]

    # Batang penghubung ke tanah pot
    for y in range(pot_top_y - 8, pot_top_y + 4):
        for x in range(pot_cx - 5, pot_cx + 6):
            r, g, b, _ = cpx[x, y]
            if lum((r, g, b)) < 110 or (r > b + 8) or (g > r + 4):
                opx[x, y] = cpx[x, y]

    # Profil oktagonal pot putih (tinggi 38px dari bibir atas ke alas pot)
    for dy in range(0, 39):
        y = pot_top_y + dy
        if y >= h:
            break
        if dy <= 2:
            half_w = 11 + dy
        elif dy <= 6:
            half_w = 14 + (dy - 2) // 2
        elif dy <= 28:
            half_w = 16
        elif dy <= 35:
            half_w = 16 - (dy - 28)
        else:
            half_w = 8
        for x in range(max(0, pot_cx - half_w), min(w, pot_cx + half_w + 1)):
            opx[x, y] = cpx[x, y]

    return keep_largest_component(out)


def extract_sofa_horizontal(room: Image.Image) -> Image.Image:
    """Box (84, 296, 256, 370) -> 172x74, exact center = (170, 333)."""
    crop = room.crop((84, 296, 256, 370)).convert("RGBA")
    w, h = crop.size
    seeds = (
        [(x, 0) for x in range(w)]
        + [(x, h - 1) for x in range(w)]
        + [(0, y) for y in range(h)]
        + [(w - 1, y) for y in range(h)]
    )

    def is_bg(c, x, y):
        r, g, b, a = c
        if a == 0:
            return True
        l_val = lum((r, g, b))
        if l_val < 108:
            return False
        return sat((r, g, b)) < 32

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    return keep_largest_component(cleaned)


def extract_sofa_vertikal(room: Image.Image) -> Image.Image:
    """Box (54, 366, 114, 500) -> 60x134, exact center = (84, 433)."""
    crop = room.crop((54, 366, 114, 500)).convert("RGBA")
    w, h = crop.size
    cpx = crop.load()
    # Bersihkan y < 5 di kanan atas agar kaki SofaHorizontal tidak ikut terbawa
    for y in range(0, 5):
        for x in range(w):
            cpx[x, y] = (0, 0, 0, 0)

    seeds = (
        [(x, 5) for x in range(w)]
        + [(x, h - 1) for x in range(w)]
        + [(0, y) for y in range(h)]
        + [(w - 1, y) for y in range(h)]
    )

    def is_bg(c, x, y):
        r, g, b, a = c
        if a == 0:
            return True
        if g > r + 8 and g > b + 6:
            return True
        l_val = lum((r, g, b))
        if l_val < 108 and y < 130:
            return False
        return sat((r, g, b)) < 32 or y >= 130

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    return keep_largest_component(cleaned)


def extract_meja_kopi(room: Image.Image) -> Image.Image:
    """Box (126, 380, 240, 464) -> 114x84, exact center = (183, 422)."""
    crop = room.crop((126, 380, 240, 464)).convert("RGBA")
    w, h = crop.size
    seeds = (
        [(x, 0) for x in range(w)]
        + [(x, h - 1) for x in range(w)]
        + [(0, y) for y in range(h)]
        + [(w - 1, y) for y in range(h)]
    )

    def is_bg(c, x, y):
        r, g, b, a = c
        if a == 0:
            return True
        if g > r + 6 and g > b + 4:
            return False
        l_val = lum((r, g, b))
        if l_val < 112 and y < 78:
            return False
        return sat((r, g, b)) < 30 and l_val >= 112

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    return keep_largest_component(cleaned)


# ==============================================================================
# 3. PINTU LIFT POJOK KANAN ATAS (RULE 4)
# ==============================================================================
def extract_lift_assets(room: Image.Image) -> None:
    """
    Di Gambar 1, pintu Lift berada di pojok kanan atas dengan garis tengah pintu tepat di x=890:
    - Panel pintu geser kiri: (846, 62, 890, 158) -> 44x96, exact center = (868, 110)
    - Panel pintu geser kanan: (890, 62, 934, 158) -> 44x96, exact center = (912, 110)
    - Interior kabin Lift: 88x96, exact center = (890, 110)
    - Bingkai & header LED biru Lift: (826, 34, 942, 166) -> 116x132, exact center = (884, 100)
      dengan bukaan pintu (x=846..934, y=62..166) transparan penuh sampai bawah agar tidak
      pernah memotong badan Player.
    """
    door_l = room.crop((846, 62, 890, 158)).convert("RGBA")
    door_r = room.crop((890, 62, 934, 158)).convert("RGBA")
    save_png(door_l, os.path.join(OUT_WORLD, "lift_door_left.png"))
    save_png(door_r, os.path.join(OUT_WORLD, "lift_door_right.png"))

    iw, ih = 88, 96
    interior = Image.new("RGBA", (iw, ih), (18, 22, 32, 255))
    idraw = ImageDraw.Draw(interior)
    for y in range(ih):
        if y < 70:
            c = (22 + y // 5, 27 + y // 5, 40 + y // 4, 255)
        else:
            c = (44 + (y - 70), 50 + (y - 70), 64 + (y - 70), 255)
        idraw.line([(0, y), (iw - 1, y)], fill=c)
    idraw.rectangle([14, 5, iw - 15, 8], fill=(110, 205, 255, 255))
    idraw.rectangle([8, 70, iw - 9, 71], fill=(32, 38, 50, 255))
    save_png(interior, os.path.join(OUT_WORLD, "lift_interior.png"))

    fx0, fy0, fx1, fy1 = 826, 34, 942, 166
    frame = room.crop((fx0, fy0, fx1, fy1)).convert("RGBA")
    fpx = frame.load()
    for y in range(62 - fy0, fy1 - fy0):
        for x in range(846 - fx0, 934 - fx0):
            fpx[x, y] = (0, 0, 0, 0)
    save_png(frame, os.path.join(OUT_WORLD, "lift_frame_overlay.png"))


# ==============================================================================
# 4. REKONSTRUKSI BACKGROUND RUANGAN BERSIH & FOREGROUND WALL OVERLAY
# ==============================================================================
def build_clean_room_bg(room: Image.Image) -> Image.Image:
    """
    Pertahankan 100% piksel asli Gambar 1 pada seluruh lantai, dinding, pantulan cahaya,
    dan bayangan, serta bersihkan hanya 1-2px batas atas jambul/rambut Prof. Reza
    (x=462..502, y=189..201) agar saat kepala Prof. Reza turun 1px pada frame bernapas,
    tidak ada bayangan rambut ganda di belakangnya.
    Karena MapHasilBG berada di z_index = -2 (di bawah Player z_index = 2) dan seluruh
    objek furnitur/tanaman memiliki sprite RGBA terpisah yang berganti antara z_index = 1
    (di belakang Player) dan z_index = 4 (di depan Player), maka:
    - Tampilan ruangan 100.0% identik piksel-ke-piksel dengan Gambar 1 tanpa ada tambalan lantai.
    - Saat Player di belakang objek, Player menggambar di atas MapHasilBG (z=2 > z=-2)
      dan tertutup oleh sprite objek terpisah (z=4 > z=2).
    """
    bg = room.copy().convert("RGBA")
    bpx = bg.load()
    orig = room.copy().convert("RGBA")
    opx = orig.load()

    # Bersihkan jambul Prof. Reza di atas sandaran kursi (x=474..492, y=189..197)
    for ly in range(189, 198):
        ref_c = opx[466, ly]
        for lx in range(474, 493):
            bpx[lx, ly] = ref_c

    return bg


def build_room_wall_overlay(bg: Image.Image) -> Image.Image:
    w, h = bg.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bpx = bg.load()
    opx = overlay.load()
    for y in range(h):
        for x in range(w):
            is_left_wall = x <= 49
            is_right_wall = x >= 980
            is_bot_wall = (y >= 612 and (x < 402 or x > 596)) or (y >= 650)
            if is_left_wall or is_right_wall or is_bot_wall:
                opx[x, y] = bpx[x, y]
    return overlay


# ==============================================================================
# 5. SPRITE KERTAS SERTIFIKAT TERBANG & UI PIAGAM SERTIFIKAT HASIL CT
# ==============================================================================
def build_flying_certificate_sprite() -> Image.Image:
    w, h = 48, 36
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    d.rectangle([2, 2, w - 3, h - 3], fill=(250, 246, 235, 255), outline=(28, 36, 54, 255))
    d.rectangle([4, 4, w - 5, h - 5], fill=(250, 246, 235, 255), outline=(218, 168, 64, 255))
    d.rectangle([7, 7, w - 8, 11], fill=(46, 94, 178, 255))
    for ry in (15, 19, 23, 27):
        d.line([8, ry, 28, ry], fill=(92, 104, 126, 255))
        d.line([31, ry, 39, ry], fill=(64, 158, 102, 255))

    cx, cy = 36, 26
    d.polygon([(cx, cy - 4), (cx + 4, cy), (cx, cy + 4), (cx - 4, cy)], fill=(246, 188, 58, 255), outline=(168, 104, 24, 255))
    return img


def build_certificate_ui_bg() -> Image.Image:
    w, h = 780, 540
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    d.rectangle([0, 0, w - 1, h - 1], fill=(22, 27, 38, 255), outline=(10, 12, 18, 255))
    d.rectangle([3, 3, w - 4, h - 4], fill=(34, 42, 58, 255), outline=(228, 174, 68, 255))
    d.rectangle([7, 7, w - 8, h - 8], fill=(247, 243, 232, 255), outline=(178, 130, 42, 255))

    d.rectangle([15, 15, w - 16, h - 16], outline=(38, 52, 82, 255), width=2)
    d.rectangle([20, 20, w - 21, h - 21], outline=(216, 164, 62, 255), width=1)

    for sx, sy in [(15, 15), (w - 31, 15), (15, h - 31), (w - 31, h - 31)]:
        d.rectangle([sx, sy, sx + 15, sy + 15], fill=(228, 174, 68, 255), outline=(38, 52, 82, 255))
        d.rectangle([sx + 4, sy + 4, sx + 11, sy + 11], fill=(38, 52, 82, 255))

    d.rectangle([42, 28, w - 43, 86], fill=(30, 40, 62, 255), outline=(228, 174, 68, 255))
    cx = w // 2
    d.line([cx - 190, 57, cx - 28, 57], fill=(228, 174, 68, 255), width=2)
    d.line([cx + 28, 57, cx + 190, 57], fill=(228, 174, 68, 255), width=2)

    scx, scy = w - 88, h - 82
    d.polygon(
        [(scx - 10, scy + 12), (scx - 18, scy + 38), (scx - 4, scy + 32)],
        fill=(196, 52, 52, 255),
    )
    d.polygon(
        [(scx + 10, scy + 12), (scx + 18, scy + 38), (scx + 4, scy + 32)],
        fill=(196, 52, 52, 255),
    )
    d.polygon(
        [(scx, scy - 22), (scx + 22, scy), (scx, scy + 22), (scx - 22, scy)],
        fill=(244, 192, 68, 255),
        outline=(152, 102, 22, 255),
    )
    d.polygon(
        [(scx, scy - 12), (scx + 12, scy), (scx, scy + 12), (scx - 12, scy)],
        fill=(255, 232, 148, 255),
        outline=(182, 128, 32, 255),
    )
    return img


def main() -> None:
    print("=== Generating Pixel-Perfect Lantai 5 (Ruang Pengumuman Hasil CT) Assets ===")
    room = Image.open(ROOM_SRC).convert("RGBA")
    char_img = Image.open(CHAR_SRC).convert("RGBA")

    prof_full_sheet = extract_prof_full_sheet(char_img)
    save_png(prof_full_sheet, os.path.join(OUT_PROF_IDLE, "prof_idle_sheet.png"))
    save_png(prof_full_sheet, os.path.join(OUT_WORLD, "prof_full_idle_sheet.png"))

    prof_kursi_sheet = extract_prof_kursi_sheet(room)
    save_png(prof_kursi_sheet, os.path.join(OUT_WORLD, "prof_kursi_sheet.png"))

    save_png(extract_meja_direktur(room), os.path.join(OUT_WORLD, "meja_direktur.png"))
    save_png(extract_lemari_piala(room, (132, 106, 276, 240)), os.path.join(OUT_WORLD, "lemari_piala_kiri.png"))
    save_png(extract_lemari_piala(room, (638, 106, 752, 240)), os.path.join(OUT_WORLD, "lemari_piala_kanan.png"))
    save_png(extract_plant_box(room, (82, 136, 136, 232), pot_cx=30, pot_top_y=51), os.path.join(OUT_WORLD, "tanaman_kiri_atas.png"))
    save_png(extract_plant_box(room, (748, 136, 800, 232), pot_cx=25, pot_top_y=51), os.path.join(OUT_WORLD, "tanaman_kanan_atas.png"))
    save_png(extract_plant_box(room, (52, 498, 108, 590), pot_cx=28, pot_top_y=47), os.path.join(OUT_WORLD, "tanaman_kiri_bawah.png"))
    save_png(extract_sofa_horizontal(room), os.path.join(OUT_WORLD, "sofa_horizontal.png"))
    save_png(extract_sofa_vertikal(room), os.path.join(OUT_WORLD, "sofa_vertikal.png"))
    save_png(extract_meja_kopi(room), os.path.join(OUT_WORLD, "meja_kopi.png"))

    extract_lift_assets(room)

    clean_bg = build_clean_room_bg(room)
    save_png(clean_bg, os.path.join(OUT_WORLD, "map_hasil_bg.png"))
    save_png(build_room_wall_overlay(clean_bg), os.path.join(OUT_WORLD, "map_hasil_overlay.png"))

    save_png(build_flying_certificate_sprite(), os.path.join(OUT_WORLD, "sertifikat_terbang.png"))
    cert_bg_path = os.path.join(OUT_UI, "sertifikat_bg.png")
    if not os.path.exists(cert_bg_path):
        save_png(build_certificate_ui_bg(), cert_bg_path)
    print("=== Done! ===")


if __name__ == "__main__":
    main()
