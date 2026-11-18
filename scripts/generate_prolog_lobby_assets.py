"""
Generator Aset Terpisah untuk Prolog, Lobby Resepsionis, Formulir Pendaftaran,
Animasi Pixel Art (MC Sit & NPC Idle), dan Audio Prolog/Lobby.
Menggunakan sprite sheet bersih (54e4831a.png) dan referensi asli (a7cf4664.jpg & 42bb9a16.jpg)
dengan ukuran kanvas genap sehingga koordinat 100% presisi piksel 1:1 tanpa bagian yang hilang/terpotong.
"""

import math
import os
import struct
import wave
from collections import deque
from PIL import Image

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPRITE_SHEET = r"C:\Users\ASUS\.gemini\antigravity\brain\2dea773c-2573-4b15-b0f2-49e204714c85\.user_uploaded\media_1794886072868_54e4831a.png"
LOBBY_TEMPLATE = r"C:\Users\ASUS\.gemini\antigravity\brain\2dea773c-2573-4b15-b0f2-49e204714c85\.user_uploaded\media_1794886094529_42bb9a16.jpg"
LOBBY_SIT_TEMPLATE = r"C:\Users\ASUS\.gemini\antigravity\brain\2dea773c-2573-4b15-b0f2-49e204714c85\.user_uploaded\media_1794924551578_a7cf4664.jpg"
FORM_TEMPLATE = r"C:\Users\ASUS\.gemini\antigravity\brain\2dea773c-2573-4b15-b0f2-49e204714c85\.user_uploaded\media_1794846759816_efdba261.png"

OUT_LOBBY_WORLD = os.path.join(BASE_DIR, "assets", "lobby", "world")
OUT_LOBBY_UI = os.path.join(BASE_DIR, "assets", "lobby", "ui")
OUT_MC = os.path.join(BASE_DIR, "assets", "characters", "main_character")
OUT_RESEPSIONIS = os.path.join(BASE_DIR, "assets", "characters", "side_characters_npc", "resepsionis", "idle")
OUT_NPC = os.path.join(BASE_DIR, "assets", "characters", "side_characters_npc", "npc")
OUT_SFX = os.path.join(BASE_DIR, "assets", "audio", "sfx")
OUT_BGM = os.path.join(BASE_DIR, "assets", "audio", "bgm")

for d in [OUT_LOBBY_WORLD, OUT_LOBBY_UI, OUT_MC, OUT_RESEPSIONIS, OUT_NPC, OUT_SFX, OUT_BGM]:
    os.makedirs(d, exist_ok=True)


def save_png(img: Image.Image, path: str) -> None:
    img.save(path, "PNG", optimize=True)
    print(f"[OK] {os.path.relpath(path, BASE_DIR)} ({img.width}x{img.height})")


def lum(rgb) -> float:
    return 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]


def sat(rgb) -> int:
    return max(rgb[:3]) - min(rgb[:3])


def median3(arr):
    n = len(arr)
    out = list(arr)
    for i in range(1, n - 1):
        if arr[i - 1] is not None and arr[i] is not None and arr[i + 1] is not None:
            out[i] = sorted([arr[i - 1], arr[i], arr[i + 1]])[1]
    return out


def keep_largest_component(img: Image.Image) -> Image.Image:
    w, h = img.size
    px = img.load()
    visited = [[False] * w for _ in range(h)]
    best_comp = []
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
                if len(comp) > len(best_comp):
                    best_comp = comp

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()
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
                q.append((sx, sy))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if is_bg_fn(px[nx, ny], nx, ny):
                    visited[ny][nx] = True
                    q.append((nx, ny))
    return res


def extract_clean_plant(sheet: Image.Image) -> Image.Image:
    """Ambil langsung sprite tanaman pot bersih dari sprite sheet (54e4831a.png, Comp 18: 185..233, 394..464 -> 48x70)."""
    crop = sheet.crop((185, 394, 233, 464)).convert("RGBA")
    return keep_largest_component(crop)


def extract_coffee_table(lobby: Image.Image) -> Image.Image:
    """Box (156, 340, 230, 452) -> 74x112, exact center = (193, 396)."""
    crop = lobby.crop((156, 340, 230, 452)).convert("RGBA")
    w, h = crop.size
    seeds = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]

    def is_floor_bg(c, x, y):
        r, g, b, _ = c
        if lum((r, g, b)) < 110:
            return False
        if 8 <= x <= w - 9 and 8 <= y <= h - 9:
            return False
        return sat((r, g, b)) < 32 and lum((r, g, b)) >= 115

    cleaned = flood_clear_outside(crop, seeds, is_floor_bg)
    return keep_largest_component(cleaned)


def extract_carpet(lobby: Image.Image) -> Image.Image:
    """Box (414, 330, 610, 686) -> 196x356, exact center = (512, 508)."""
    crop = lobby.crop((414, 330, 610, 686)).convert("RGBA")
    w, h = crop.size
    seeds = [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)] + [(x, h - 1) for x in range(w)]

    def is_bg(c, x, y):
        r, g, b, _ = c
        if r > b + 16:
            return False
        return sat((r, g, b)) < 26 and (x < 8 or x > w - 8 or y > h - 8)

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    return keep_largest_component(cleaned)


def extract_wall_paintings(lobby: Image.Image) -> Image.Image:
    """Box (170, 58, 810, 162) -> 640x104, exact center = (490, 110)."""
    x0, y0, x1, y1 = 170, 58, 810, 162
    boxes = [
        (170, 84, 218, 136),
        (240, 82, 288, 142),
        (304, 60, 372, 102),
        (304, 120, 372, 160),
        (608, 60, 666, 102),
        (608, 120, 666, 160),
        (670, 82, 728, 142),
        (736, 84, 796, 136),
    ]
    out = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    for bx0, by0, bx1, by1 in boxes:
        sub = lobby.crop((bx0, by0, bx1, by1)).convert("RGBA")
        out.paste(sub, (bx0 - x0, by0 - y0))
    return out


def extract_desk(lobby: Image.Image) -> Image.Image:
    """
    Box (310, 222, 716, 330) -> 406x108, exact center = (513, 276).
    - Clear every wall pixel above the top outline of each desk section (left wing, book,
      left monitor, central desk rim in front of receptionist, right monitor, paper holder,
      and desk plant) so zero grey wall pixels appear when the player stands behind the desk.
    """
    x0, y0, x1, y1 = 310, 222, 716, 330
    crop = lobby.crop((x0, y0, x1, y1)).convert("RGBA")
    w, h = crop.size

    for x in range(w):
        if 163 <= x <= 241:
            ty = 19
        elif 308 <= x <= 341:
            ty = 6
        elif x < 3 or x >= 402:
            ty = 20
        else:
            ty = 19
            for y in range(20):
                r, g, b, _ = crop.getpixel((x, y))
                if (g > r + 10 and g > b + 8) or (y >= 5 and lum((r, g, b)) < 116):
                    ty = y
                    break
        for y in range(ty):
            crop.putpixel((x, y), (0, 0, 0, 0))

    seeds = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]

    def is_bg(c, x, y):
        r, g, b, a = c
        if a == 0:
            return True
        if g > r + 10 and g > b + 8:
            return False
        if lum((r, g, b)) < 110:
            if y >= h - 4 and r > b + 10:
                return True
            return False
        if y >= h - 3:
            return True
        if x < 3 or x > w - 4:
            return sat((r, g, b)) < 32
        return False

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    cpx = cleaned.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = cpx[x, y]
            if a > 0 and y >= 103 and r > b + 15:
                cpx[x, y] = (0, 0, 0, 0)
    return keep_largest_component(cleaned)


def extract_sofa(lobby: Image.Image) -> Image.Image:
    """Box (36, 244, 104, 524) -> 68x280, exact center = (70, 384)."""
    x0, y0, x1, y1 = 36, 244, 104, 524
    crop = lobby.crop((x0, y0, x1, y1)).convert("RGBA")
    w, h = crop.size
    for y in range(0, 6):
        for x in range(w):
            if y < 3 or x >= 25:
                crop.putpixel((x, y), (0, 0, 0, 0))
    for x in range(25, w):
        crop.putpixel((x, 6), crop.getpixel((x, 275)))
    for y in range(7, 202):
        src_y = 204 + ((y - 7) % 42)
        for x in range(w):
            if y >= 12 or x >= 25:
                crop.putpixel((x, y), crop.getpixel((x, src_y)))

    seeds = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]

    def is_bg(c, x, y):
        r, g, b, a = c
        if a == 0:
            return True
        if lum((r, g, b)) < 118:
            return False
        return sat((r, g, b)) < 32

    cleaned = flood_clear_outside(crop, seeds, is_bg)
    return keep_largest_component(cleaned)


def extract_door_sheet(lobby: Image.Image) -> Image.Image:
    """Box (826, 38, 950, 206) -> 124x168 per frame (248x168 sheet), exact center = (888, 122)."""
    door_frame = lobby.crop((826, 38, 950, 206)).convert("RGBA")
    w, h = door_frame.size
    dpx = door_frame.load()
    for y in range(h):
        for x in range(w):
            if x < 3 or x > w - 4 or y < 2:
                dpx[x, y] = (0, 0, 0, 0)

    sheet = Image.new("RGBA", (w * 2, h), (0, 0, 0, 0))
    sheet.paste(door_frame, (0, 0))
    sheet.paste(door_frame, (w, 0))
    return sheet


def make_clean_mc_style_5frame_idle(base: Image.Image, anchor_bottom_px: int = 24) -> Image.Image:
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


def extract_resepsionis_sheet(lobby: Image.Image):
    """Box (472, 154, 552, 248) -> 80x94 per frame, exact center = (512, 201)."""
    x0, y0, x1, y1 = 472, 154, 552, 242
    w, h = x1 - x0, y1 - y0
    out = Image.new("RGBA", (w, h + 6), (0, 0, 0, 0))
    for y in range(h):
        ly = y0 + y
        wr, wg, wb, _ = lobby.getpixel((408 if ly >= 224 else 425, ly))
        min_x = 11 if y >= 62 else (8 if y >= 56 else 0)
        max_x = 68 if y >= 62 else (71 if y >= 56 else w - 1)
        xs = []
        for x in range(min_x, max_x + 1):
            lx = x0 + x
            r, g, b, _ = lobby.getpixel((lx, ly))
            if y < 5 and b > r + 8:
                continue
            diff = abs(r - wr) + abs(g - wg) + abs(b - wb)
            if diff > 36 or (r > b + 14):
                xs.append(x)
        if xs:
            xl, xr = min(xs), max(xs)
            for x in range(xl, xr + 1):
                out.putpixel((x, y), lobby.getpixel((x0 + x, ly)))
    for y in range(h, h + 6):
        for x in range(w):
            out.putpixel((x, y), out.getpixel((x, h - 1)))
    return make_clean_mc_style_5frame_idle(out, anchor_bottom_px=34), out


def extract_npc_wanita_sheet(lobby: Image.Image):
    """Box (46, 222, 126, 334) -> 80x112 per frame, exact center = (86, 278)."""
    x0, y0, x1, y1 = 46, 222, 126, 334
    w, h = x1 - x0, y1 - y0
    xls, xrs = [None] * h, [None] * h
    for y in range(h - 1):
        ly = y0 + y
        min_x = 18 if y < 8 else (12 if y < 23 else (15 if y < 44 else 0))
        max_x = 68 if y < 12 else (74 if y < 44 else (70 if y < 58 else (63 if y < 73 else (70 if y < 80 else (75 if y < 90 else w - 1)))))
        if 64 <= y <= 98:
            xl_found = 14
            for x in range(0, 15):
                lx = x0 + x
                r, g, b, _ = lobby.getpixel((lx, ly))
                if r > b + 6:
                    xl_found = max(0, x - 1)
                    break
            xls[y] = xl_found
        elif y > 98:
            if y >= 106:
                continue
            start_x = 58 if y >= 100 else 36
            for x in range(start_x, max_x + 1):
                lx = x0 + x
                r, g, b, _ = lobby.getpixel((lx, ly))
                sr, sg, sb, _ = lobby.getpixel((min(lx, 100), 475))
                if lx < 101:
                    if abs(r - sr) + abs(g - sg) + abs(b - sb) > 30:
                        xls[y] = x
                        break
                else:
                    if lum((r, g, b)) < 115 or (r > b + 6) or lum((r, g, b)) > 175:
                        xls[y] = x
                        break
        else:
            for x in range(min_x, max_x + 1):
                lx = x0 + x
                r, g, b, _ = lobby.getpixel((lx, ly))
                if ly < 245:
                    if lum((r, g, b)) < 98 or (r > b + 10):
                        xls[y] = x
                        break
                else:
                    sr, sg, sb, _ = lobby.getpixel((min(lx, 100), 475))
                    if r > b + 6 or (abs(r - sr) + abs(g - sg) + abs(b - sb) > 32 and not ((b - r) >= 12 and lum((r, g, b)) >= 55)):
                        xls[y] = x
                        break
        for x in range(max_x, min_x - 1, -1):
            lx = x0 + x
            r, g, b, _ = lobby.getpixel((lx, ly))
            if lum((r, g, b)) < 100 or (r > b + 6) or (g > r + 4):
                xrs[y] = x
                break
    xls = median3(xls)
    xrs = median3(xrs)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h - 1):
        if xls[y] is not None and xrs[y] is not None and xls[y] <= xrs[y]:
            for x in range(xls[y], xrs[y] + 1):
                out.putpixel((x, y), lobby.getpixel((x0 + x, y0 + y)))
    return make_clean_mc_style_5frame_idle(out, anchor_bottom_px=58), out


def extract_npc_pria_sheet(lobby: Image.Image):
    """Box (52, 318, 134, 446) -> 82x128 per frame, exact center = (93, 382)."""
    x0, y0, x1, y1 = 52, 318, 134, 446
    w, h = x1 - x0, y1 - y0
    xls, xrs = [None] * h, [None] * h
    for y in range(h - 1):
        ly = y0 + y
        min_x = 14 if y < 10 else (3 if y < 50 else (8 if y < 120 else 44))
        max_x = 49 if y < 10 else (64 if y < 15 else (76 if y < 46 else (68 if y < 74 else w - 1)))
        if 50 <= y < 120:
            xls[y] = 8
        else:
            for x in range(min_x, max_x + 1):
                lx = x0 + x
                r, g, b, _ = lobby.getpixel((lx, ly))
                sr, sg, sb, _ = lobby.getpixel((min(lx, 100), 475))
                if lx < 101:
                    if abs(r - sr) + abs(g - sg) + abs(b - sb) > 30 and not ((b - r) >= 12 and lum((r, g, b)) >= 52):
                        xls[y] = x
                        break
                else:
                    if lum((r, g, b)) < 105:
                        xls[y] = x
                        break
        for x in range(max_x, min_x - 1, -1):
            lx = x0 + x
            r, g, b, _ = lobby.getpixel((lx, ly))
            if lx >= 101:
                if lum((r, g, b)) < 105 or (r > b + 6):
                    xrs[y] = x
                    break
            else:
                sr, sg, sb, _ = lobby.getpixel((lx, 475))
                if abs(r - sr) + abs(g - sg) + abs(b - sb) > 30 and not ((b - r) >= 12 and lum((r, g, b)) >= 52):
                    xrs[y] = x
                    break
    xls = median3(xls)
    xrs = median3(xrs)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h - 1):
        if xls[y] is not None and xrs[y] is not None and xls[y] <= xrs[y]:
            for x in range(xls[y], xrs[y] + 1):
                out.putpixel((x, y), lobby.getpixel((x0 + x, y0 + y)))
    return make_clean_mc_style_5frame_idle(out, anchor_bottom_px=78), out


def extract_mc_sit_lobby(lobby_idle: Image.Image, lobby_sit: Image.Image) -> Image.Image:
    """Box (56, 386, 136, 516) -> 80x130, exact center = (96, 451)."""
    x0, y0, x1, y1 = 56, 386, 136, 516
    w, h = x1 - x0, y1 - y0
    xls, xrs = [None] * h, [None] * h
    for y in range(h - 1):
        ly = y0 + y
        min_x = 12 if y < 10 else (2 if y < 48 else (4 if y < 118 else 42))
        max_x = 68 if y < 40 else (62 if y < 55 else (56 if y < 78 else (64 if y < 86 else w - 1)))
        if 48 <= y < 118:
            xls[y] = 4
        else:
            for x in range(min_x, max_x + 1):
                lx = x0 + x
                r, g, b, _ = lobby_sit.getpixel((lx, ly))
                sr, sg, sb, _ = lobby_idle.getpixel((min(lx, 100), 475))
                if lx < 101:
                    if abs(r - sr) + abs(g - sg) + abs(b - sb) > 30 and not ((b - r) >= 12 and lum((r, g, b)) >= 52):
                        xls[y] = x
                        break
                else:
                    if lum((r, g, b)) < 105:
                        xls[y] = x
                        break
        for x in range(max_x, min_x - 1, -1):
            lx = x0 + x
            r, g, b, _ = lobby_sit.getpixel((lx, ly))
            if 34 <= y <= 58 and lx >= 112:
                ir, ig, ib, _ = lobby_idle.getpixel((lx, ly))
                if abs(r - ir) + abs(g - ig) + abs(b - ib) < 38:
                    continue
            if lx >= 101:
                if lum((r, g, b)) < 100 or (b > r + 24 and b > 130) or (r > b + 6):
                    xrs[y] = x
                    break
            else:
                sr, sg, sb, _ = lobby_idle.getpixel((lx, 475))
                if abs(r - sr) + abs(g - sg) + abs(b - sb) > 30 or (b > r + 24 and b > 130):
                    xrs[y] = x
                    break
    xls = median3(xls)
    xrs = median3(xrs)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h - 1):
        if xls[y] is not None and xrs[y] is not None and xls[y] <= xrs[y]:
            for x in range(xls[y], xrs[y] + 1):
                out.putpixel((x, y), lobby_sit.getpixel((x0 + x, y0 + y)))
    return out


def create_mc_sit_sheet(mc_sit_lobby: Image.Image) -> Image.Image:
    fw, fh = 145, 238
    sheet = Image.new("RGBA", (fw * 10, fh), (0, 0, 0, 0))
    if mc_sit_lobby.width == fw * 5 and mc_sit_lobby.height == fh:
        for i in range(5):
            fr = mc_sit_lobby.crop((i * fw, 0, (i + 1) * fw, fh))
            sheet.paste(fr, (i * fw, 0))
            sheet.paste(fr.transpose(Image.Transpose.FLIP_LEFT_RIGHT), ((i + 5) * fw, 0))
        return sheet
    sit_2x = mc_sit_lobby.resize((mc_sit_lobby.width * 2, mc_sit_lobby.height * 2), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    px = max(0, (fw - sit_2x.width) // 2)
    py = max(0, (fh - sit_2x.height) // 2)
    canvas.alpha_composite(sit_2x, (px, py))
    flipped = canvas.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for i in range(5):
        sheet.paste(canvas, (i * fw, 0))
        sheet.paste(flipped, ((i + 5) * fw, 0))
    return sheet


def build_clean_lobby_bg(lobby: Image.Image) -> Image.Image:
    bg = lobby.copy().convert("RGBA")
    bpx = bg.load()

    # 1. Erase 4 corner plants from background and reconstruct floor tiles & wall trim seamlessly
    orig = bg.copy()
    opx = orig.load()

    def _clamp(v: float) -> int:
        return max(0, min(255, int(round(v))))

    def _avg_rgb(x_range, y_range):
        r = g = b = n = 0
        for y in y_range:
            for x in x_range:
                c = opx[x, y]
                r += c[0]; g += c[1]; b += c[2]; n += 1
        return (r / n, g / n, b / n)

    # Bottom-Left (x = 52..112, y = 526..613) via Coons patch + grout profiles
    xL, xR, yT, yB = 51, 113, 525, 615
    v_top_ref = _avg_rgb(range(115, 150), [yT])
    v_bot_ref = _avg_rgb(range(115, 150), [yB])
    v_grout_delta = {}
    for ly in range(yT, yB + 1):
        ty = (ly - yT) / float(yB - yT)
        rc = _avg_rgb(range(115, 150), [ly])
        lin = [v_top_ref[c] * (1 - ty) + v_bot_ref[c] * ty for c in range(3)]
        v_grout_delta[ly] = [rc[c] - lin[c] for c in range(3)]

    h_left_ref = _avg_rgb([xL], range(616, 626))
    h_right_ref = _avg_rgb([xR], range(616, 626))
    h_grout_delta = {}
    for lx in range(xL, xR + 1):
        tx = (lx - xL) / float(xR - xL)
        cc = _avg_rgb([lx], range(616, 626))
        lin = [h_left_ref[c] * (1 - tx) + h_right_ref[c] * tx for c in range(3)]
        h_grout_delta[lx] = [cc[c] - lin[c] for c in range(3)]

    c_TL, c_TR = _avg_rgb([xL], [yT]), _avg_rgb([xR], [yT])
    c_BL, c_BR = _avg_rgb([xL], range(615, 618)), _avg_rgb([xR], range(615, 618))
    for ly in range(526, 614):
        ty = (ly - yT) / float(yB - yT)
        left_y_clean = [_avg_rgb([xL], [ly])[c] - v_grout_delta[ly][c] for c in range(3)]
        right_y = [_avg_rgb([xR], [ly])[c] - v_grout_delta[ly][c] for c in range(3)]
        for lx in range(52, 113):
            tx = (lx - xL) / float(xR - xL)
            top_x = [_avg_rgb([lx], [yT])[c] - h_grout_delta[lx][c] for c in range(3)]
            bot_x = [_avg_rgb([lx], range(615, 618))[c] - h_grout_delta[lx][c] for c in range(3)]
            base = [
                (1 - tx) * left_y_clean[c] + tx * right_y[c] +
                (1 - ty) * top_x[c] + ty * bot_x[c] -
                ((1 - tx) * (1 - ty) * c_TL[c] + tx * (1 - ty) * c_TR[c] +
                 (1 - tx) * ty * c_BL[c] + tx * ty * c_BR[c])
                for c in range(3)
            ]
            hd, vd = h_grout_delta[lx], v_grout_delta[ly]
            scale_v = 0.25 if ((102 <= lx <= 104) and vd[0] < -4) else 1.0
            bpx[lx, ly] = (_clamp(base[0] + hd[0] + vd[0] * scale_v), _clamp(base[1] + hd[1] + vd[1] * scale_v), _clamp(base[2] + hd[2] + vd[2] * scale_v), 255)

    # Bottom-Right (x = 922..982, y = 526..613)
    ref_top_br = _avg_rgb(range(868, 916), range(520, 526))
    ref_bot_br = _avg_rgb(range(868, 916), range(615, 622))
    for ly in range(526, 614):
        t = (ly - 522.5) / (618.0 - 522.5)
        row_c = _avg_rgb(range(868, 916), [ly])
        base_c = [ref_top_br[c] * (1 - t) + ref_bot_br[c] * t for c in range(3)]
        v_delta = [row_c[c] - base_c[c] for c in range(3)]
        for lx in range(922, 983):
            top_x = _avg_rgb([lx], range(520, 526))
            bot_x = _avg_rgb([lx], range(615, 622))
            h_val = [top_x[c] * (1 - t) + bot_x[c] * t for c in range(3)]
            scale_d = 0.25 if ((923 <= lx <= 925) and v_delta[0] < -4) else 1.0
            bpx[lx, ly] = (_clamp(h_val[0] + v_delta[0] * scale_d), _clamp(h_val[1] + v_delta[1] * scale_d), _clamp(h_val[2] + v_delta[2] * scale_d), 255)

    # Top-Left (x = 52..112, y = 148..225)
    ref_wall_tl_top = _avg_rgb(range(114, 136), range(136, 147))
    for ly in range(148, 200):
        row_wall = _avg_rgb(range(114, 136), [ly])
        for lx in range(52, 113):
            col_top = _avg_rgb([lx], range(136, 147))
            h_delta = [col_top[c] - ref_wall_tl_top[c] for c in range(3)]
            w = max(0.0, (70 - lx) / 18.0) if lx < 70 else 0.0
            bpx[lx, ly] = (_clamp(row_wall[0] + h_delta[0] * w), _clamp(row_wall[1] + h_delta[1] * w), _clamp(row_wall[2] + h_delta[2] * w), 255)

    ref_fl_tl_bot = _avg_rgb(range(114, 150), range(227, 236))
    for ly in range(200, 226):
        row_fl = _avg_rgb(range(114, 150), [ly])
        v_delta = [row_fl[c] - ref_fl_tl_bot[c] for c in range(3)]
        for lx in range(52, 113):
            col_bot = _avg_rgb([lx], range(227, 236))
            bpx[lx, ly] = (_clamp(col_bot[0] + v_delta[0]), _clamp(col_bot[1] + v_delta[1]), _clamp(col_bot[2] + v_delta[2]), 255)

    # Top-Right (x = 776..834, y = 152..249)
    for ly in range(152, 174):
        for lx in range(827, 835):
            col_trim = _avg_rgb([lx], range(136, 151))
            bpx[lx, ly] = (_clamp(col_trim[0]), _clamp(col_trim[1]), _clamp(col_trim[2]), 255)
    for ly in range(152, 200):
        max_x = 827 if ly < 174 else 830
        row_wall = _avg_rgb(range(744, 774), [ly])
        for lx in range(776, max_x):
            bpx[lx, ly] = (_clamp(row_wall[0]), _clamp(row_wall[1]), _clamp(row_wall[2]), 255)
    ref_fl_tr_bot = _avg_rgb(range(744, 774), range(250, 256))
    for ly in range(200, 250):
        row_fl = _avg_rgb(range(744, 774), [ly])
        v_delta = [row_fl[c] - ref_fl_tr_bot[c] for c in range(3)]
        for lx in range(776, 830):
            col_bot = _avg_rgb([lx], range(250, 256))
            bpx[lx, ly] = (_clamp(col_bot[0] + v_delta[0]), _clamp(col_bot[1] + v_delta[1]), _clamp(col_bot[2] + v_delta[2]), 255)

    # 2. Clean behind Receptionist strictly between monitors (using x=408 for ly>=224 so monitor pixels at x=425 are NEVER copied!)
    for ly in range(155, 240):
        x_start = 474 if ly >= 224 else 470
        x_end = 552 if ly >= 224 else 554
        ref_x = 408 if ly >= 224 else 425
        for lx in range(x_start, x_end):
            if ly < 160 and (bpx[lx, ly][2] > bpx[lx, ly][0] + 10):
                continue
            bpx[lx, ly] = lobby.getpixel((ref_x, ly))

    # 3. Clean behind NPC Wanita & NPC Pria heads/floor
    for ly in range(220, 448):
        for lx in range(44, 136):
            if ly < 245:
                bpx[lx, ly] = lobby.getpixel((136 + (lx % 12), ly))
            elif ly <= 250:
                if lx >= 62 and lx <= 100:
                    bpx[lx, ly] = lobby.getpixel((lx, 475))
                elif lx >= 101:
                    bpx[lx, ly] = lobby.getpixel((136 + (lx % 12), ly))
            else:
                if lx <= 101:
                    src_y = 460 + ((ly - 251) % 34)
                    bpx[lx, ly] = lobby.getpixel((lx, src_y))
                else:
                    bpx[lx, ly] = lobby.getpixel((136 + (lx % 12), ly))

    return bg


def build_lobby_wall_overlay(bg: Image.Image) -> Image.Image:
    """
    Create a 1024x686 foreground wall-border overlay that contains the outer
    left, right, and bottom wall rims (z_index = 10) and is 100% transparent inside
    the room, preventing any black pixels on NPCs or furniture.
    """
    w, h = bg.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bpx = bg.load()
    opx = overlay.load()
    for y in range(h):
        for x in range(w):
            is_left_wall = (x <= 31) or (x <= 42 and (y < 240 or y > 528))
            is_right_wall = x >= 982
            is_bot_wall = (y >= 634 and (x < 413 or x > 610)) or (y >= 674)
            if is_left_wall or is_right_wall or is_bot_wall:
                opx[x, y] = bpx[x, y]
    return overlay


def create_registration_form_bg() -> Image.Image:
    src = Image.open(FORM_TEMPLATE).convert("RGBA")
    px = src.load()
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = px[x, y]
            if a < 210 and g > r + 15:
                px[x, y] = (0, 0, 0, 0)
    return src


def write_wav_mono(path: str, samples, sample_rate: int = 44100) -> None:
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(v * 32767.0))
        wf.writeframes(bytes(frames))
    print(f"[OK] {os.path.relpath(path, BASE_DIR)} ({len(samples)/sample_rate:.2f}s)")


def generate_audio_assets() -> None:
    sr = 44100
    dur_alarm = 1.35
    n_alarm = int(sr * dur_alarm)
    alarm_samples = []
    for i in range(n_alarm):
        t = i / sr
        env = math.exp(-t * 2.2)
        freq = 980.0 if int(t * 14.0) % 2 == 0 else 740.0
        sq = 1.0 if math.sin(2.0 * math.pi * freq * t) >= 0 else -1.0
        tone = 0.45 * sq + 0.35 * math.sin(2.0 * math.pi * freq * 1.5 * t)
        thump = 0.65 * math.sin(2.0 * math.pi * (120.0 * math.exp(-t * 12.0) + 45.0) * t) * math.exp(-t * 10.0)
        alarm_samples.append((tone * env * 0.65 + thump) * 0.72)
    write_wav_mono(os.path.join(OUT_SFX, "alarm_jumpscare.wav"), alarm_samples, sr)

    dur_chime = 1.05
    n_chime = int(sr * dur_chime)
    chime_samples = []
    for i in range(n_chime):
        t = i / sr
        s = 0.0
        if t < 0.42:
            env1 = min(1.0, t / 0.015) * math.exp(-t * 6.5)
            s += env1 * (0.65 * math.sin(2.0 * math.pi * 783.99 * t) + 0.25 * math.sin(2.0 * math.pi * 1567.98 * t))
        if t >= 0.32:
            t2 = t - 0.32
            env2 = min(1.0, t2 / 0.015) * math.exp(-t2 * 4.2)
            s += env2 * (0.72 * math.sin(2.0 * math.pi * 1046.50 * t2) + 0.25 * math.sin(2.0 * math.pi * 2093.0 * t2))
        chime_samples.append(s * 0.55)
    write_wav_mono(os.path.join(OUT_SFX, "speaker_chime.wav"), chime_samples, sr)

    dur_bgm = 16.0
    n_bgm = int(sr * dur_bgm)
    chords = [
        (261.63, 329.63, 392.00, 493.88),
        (220.00, 261.63, 329.63, 392.00),
        (174.61, 220.00, 261.63, 329.63),
        (196.00, 246.94, 293.66, 392.00),
    ]
    melody_notes = [
        (0.0, 523.25, 0.48), (0.5, 659.25, 0.48), (1.0, 783.99, 0.95), (2.0, 659.25, 0.48), (2.5, 587.33, 0.48), (3.0, 523.25, 0.95),
        (4.0, 440.00, 0.48), (4.5, 523.25, 0.48), (5.0, 659.25, 0.95), (6.0, 587.33, 0.48), (6.5, 523.25, 0.48), (7.0, 493.88, 0.95),
        (8.0, 523.25, 0.48), (8.5, 587.33, 0.48), (9.0, 659.25, 0.95), (10.0, 783.99, 0.48), (10.5, 659.25, 0.48), (11.0, 587.33, 0.95),
        (12.0, 659.25, 0.48), (12.5, 587.33, 0.48), (13.0, 523.25, 0.95), (14.0, 587.33, 0.95), (15.0, 493.88, 0.95),
    ]
    bgm_samples = [0.0] * n_bgm
    for bar_idx, chord in enumerate(chords):
        bar_start = int(bar_idx * 4.0 * sr)
        bar_end = int((bar_idx + 1) * 4.0 * sr)
        for i in range(bar_start, min(bar_end, n_bgm)):
            lt = (i - bar_start) / sr
            env = min(1.0, lt / 0.18) * min(1.0, (4.0 - lt) / 0.25)
            pad = sum(math.sin(2.0 * math.pi * f * (i / sr)) for f in chord) * 0.055
            bgm_samples[i] += pad * env

    for start_t, freq, dur_n in melody_notes:
        i0 = int(start_t * sr)
        i1 = min(n_bgm, int((start_t + dur_n) * sr))
        for i in range(i0, i1):
            lt = (i - i0) / sr
            env = min(1.0, lt / 0.02) * math.exp(-lt * 3.4) * min(1.0, (dur_n - lt) / 0.04)
            tri = (2.0 / math.pi) * math.asin(math.sin(2.0 * math.pi * freq * lt))
            bgm_samples[i] += (0.14 * math.sin(2.0 * math.pi * freq * lt) + 0.05 * tri) * env

    write_wav_mono(os.path.join(OUT_BGM, "prolog_morning_bgm.wav"), bgm_samples, sr)


def main() -> None:
    print("=== Regenerating Pixel-Perfect Lobby, Form, Character & Audio Assets ===")
    sheet = Image.open(SPRITE_SHEET).convert("RGBA")
    lobby = Image.open(LOBBY_TEMPLATE).convert("RGBA")
    lobby_sit = Image.open(LOBBY_SIT_TEMPLATE).convert("RGBA")

    resep_sheet, _ = extract_resepsionis_sheet(lobby)
    wanita_sheet, _ = extract_npc_wanita_sheet(lobby)
    pria_sheet, _ = extract_npc_pria_sheet(lobby)
    mc_sit_lobby = extract_mc_sit_lobby(lobby, lobby_sit)

    clean_bg = build_clean_lobby_bg(lobby)
    save_png(clean_bg, os.path.join(OUT_LOBBY_WORLD, "map_lobby_bg.png"))
    save_png(build_lobby_wall_overlay(clean_bg), os.path.join(OUT_LOBBY_WORLD, "map_lobby_overlay.png"))
    save_png(extract_wall_paintings(lobby), os.path.join(OUT_LOBBY_WORLD, "lukisan_dinding.png"))
    save_png(extract_carpet(lobby), os.path.join(OUT_LOBBY_WORLD, "karpet_merah.png"))
    save_png(extract_desk(lobby), os.path.join(OUT_LOBBY_WORLD, "meja_resepsionis.png"))
    save_png(extract_sofa(lobby), os.path.join(OUT_LOBBY_WORLD, "sofa_tunggu.png"))
    save_png(extract_coffee_table(lobby), os.path.join(OUT_LOBBY_WORLD, "meja_tunggu.png"))
    save_png(extract_clean_plant(sheet), os.path.join(OUT_LOBBY_WORLD, "tanaman_lobby.png"))
    save_png(extract_door_sheet(lobby), os.path.join(OUT_LOBBY_WORLD, "pintu_ujian.png"))
    save_png(mc_sit_lobby, os.path.join(OUT_LOBBY_WORLD, "mc_sit_lobby.png"))

    save_png(resep_sheet, os.path.join(OUT_RESEPSIONIS, "resepsionis_idle_sheet.png"))
    save_png(wanita_sheet, os.path.join(OUT_NPC, "npc_wanita_idle_sheet.png"))
    save_png(pria_sheet, os.path.join(OUT_NPC, "npc_pria_idle_sheet.png"))
    save_png(create_mc_sit_sheet(mc_sit_lobby), os.path.join(OUT_MC, "MC_Sit.png"))

    save_png(create_registration_form_bg(), os.path.join(OUT_LOBBY_UI, "form_pendaftaran_bg.png"))
    generate_audio_assets()
    print("=== Done! ===")


if __name__ == "__main__":
    main()
