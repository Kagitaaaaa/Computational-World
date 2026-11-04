import struct
import zlib
import os
import math

class PixelBuffer:
    def __init__(self, width, height, bg=(0, 0, 0, 0)):
        self.width = width
        self.height = height
        self.data = bytearray(width * height * 4)
        if bg[3] > 0:
            for i in range(width * height):
                idx = i * 4
                self.data[idx] = bg[0]
                self.data[idx+1] = bg[1]
                self.data[idx+2] = bg[2]
                self.data[idx+3] = bg[3]

    def set_pixel(self, x, y, r, g, b, a=255):
        if 0 <= x < self.width and 0 <= y < self.height:
            idx = (y * self.width + x) * 4
            if a == 255 or self.data[idx+3] == 0:
                self.data[idx] = r
                self.data[idx+1] = g
                self.data[idx+2] = b
                self.data[idx+3] = a
            else:
                alpha = a / 255.0
                inv = 1.0 - alpha
                self.data[idx] = int(r * alpha + self.data[idx] * inv)
                self.data[idx+1] = int(g * alpha + self.data[idx+1] * inv)
                self.data[idx+2] = int(b * alpha + self.data[idx+2] * inv)
                self.data[idx+3] = max(self.data[idx+3], a)

    def fill_rect(self, x1, y1, x2, y2, col):
        x_min, x_max = max(0, min(x1, x2)), min(self.width - 1, max(x1, x2))
        y_min, y_max = max(0, min(y1, y2)), min(self.height - 1, max(y1, y2))
        r, g, b = col[0], col[1], col[2]
        a = col[3] if len(col) > 3 else 255
        for y in range(y_min, y_max + 1):
            for x in range(x_min, x_max + 1):
                self.set_pixel(x, y, r, g, b, a)

    def draw_outline(self, x1, y1, x2, y2, col, thickness=1):
        for t in range(thickness):
            # top & bottom
            for x in range(x1, x2 + 1):
                self.set_pixel(x, y1 + t, *col)
                self.set_pixel(x, y2 - t, *col)
            # left & right
            for y in range(y1, y2 + 1):
                self.set_pixel(x1 + t, y, *col)
                self.set_pixel(x2 - t, y, *col)

    def gradient_v(self, x1, y1, x2, y2, col1, col2):
        y_min, y_max = max(0, min(y1, y2)), min(self.height - 1, max(y1, y2))
        x_min, x_max = max(0, min(x1, x2)), min(self.width - 1, max(x1, x2))
        h = max(1, y_max - y_min)
        for y in range(y_min, y_max + 1):
            t = (y - y_min) / float(h)
            r = int(col1[0] * (1.0 - t) + col2[0] * t)
            g = int(col1[1] * (1.0 - t) + col2[1] * t)
            b = int(col1[2] * (1.0 - t) + col2[2] * t)
            a = int(col1[3] * (1.0 - t) + col2[3] * t) if len(col1) > 3 and len(col2) > 3 else 255
            for x in range(x_min, x_max + 1):
                self.set_pixel(x, y, r, g, b, a)

    def gradient_h(self, x1, y1, x2, y2, col1, col2):
        y_min, y_max = max(0, min(y1, y2)), min(self.height - 1, max(y1, y2))
        x_min, x_max = max(0, min(x1, x2)), min(self.width - 1, max(x1, x2))
        w = max(1, x_max - x_min)
        for x in range(x_min, x_max + 1):
            t = (x - x_min) / float(w)
            r = int(col1[0] * (1.0 - t) + col2[0] * t)
            g = int(col1[1] * (1.0 - t) + col2[1] * t)
            b = int(col1[2] * (1.0 - t) + col2[2] * t)
            a = int(col1[3] * (1.0 - t) + col2[3] * t) if len(col1) > 3 and len(col2) > 3 else 255
            for y in range(y_min, y_max + 1):
                self.set_pixel(x, y, r, g, b, a)

    def save_png(self, filepath):
        def chunk(tag, data):
            return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)
        raw = bytearray()
        for y in range(self.height):
            raw.append(0)
            start = y * self.width * 4
            raw.extend(self.data[start : start + self.width * 4])
        png = b'\x89PNG\r\n\x1a\n'
        png += chunk(b'IHDR', struct.pack('>IIBBBBB', self.width, self.height, 8, 6, 0, 0, 0))
        png += chunk(b'IDAT', zlib.compress(bytes(raw)))
        png += chunk(b'IEND', b'')
        os.makedirs(os.path.dirname(filepath), exist_ok=True)
        with open(filepath, 'wb') as f:
            f.write(png)
        print(f"Generated: {filepath} ({self.width}x{self.height})")

def generate_assets():
    print("=== Generating Lantai 3 Assets ===")

    # -------------------------------------------------------------
    # 1. Map Lantai 3 (1280 x 720) - Box room matching Image 1
    # -------------------------------------------------------------
    w, h = 1280, 720
    map_buf = PixelBuffer(w, h, (20, 24, 30, 255))

    # Room bounds:
    # Outer frame: 0 to 100 on left, 1180 to 1280 on right, 680 to 720 on bottom
    # Wall: y=0 to 220
    # Floor: y=220 to 680

    # Draw Wall gradient (cool metallic lab panels)
    # Ceiling trim
    map_buf.gradient_v(0, 0, w-1, 35, (45, 55, 68, 255), (65, 78, 92, 255))
    map_buf.fill_rect(0, 35, w-1, 38, (30, 38, 48, 255))
    map_buf.fill_rect(0, 39, w-1, 40, (120, 140, 160, 255)) # highlight seam

    # Upper wall panels
    map_buf.gradient_v(0, 41, w-1, 130, (140, 158, 172, 255), (120, 136, 148, 255))
    # Wall seam horizontal groove
    map_buf.fill_rect(0, 131, w-1, 133, (80, 92, 102, 255))
    map_buf.fill_rect(0, 134, w-1, 135, (160, 180, 195, 255))

    # Lower wall panels
    map_buf.gradient_v(0, 136, w-1, 198, (115, 130, 142, 255), (95, 108, 118, 255))

    # Baseboard / Wall kickplate
    map_buf.fill_rect(0, 199, w-1, 203, (240, 195, 45, 255)) # Subtle yellow safety accent line
    map_buf.fill_rect(0, 204, w-1, 218, (48, 56, 66, 255)) # dark metal kickplate
    map_buf.fill_rect(0, 219, w-1, 222, (25, 30, 36, 255)) # deep shadow onto floor

    # Vertical panel seams on wall (every 160 px)
    for x in range(160, w, 160):
        map_buf.fill_rect(x, 41, x+1, 198, (70, 80, 90, 255))
        map_buf.fill_rect(x+2, 41, x+2, 198, (165, 182, 196, 255))
        # Small metal rivets along the seams
        for ry in [55, 90, 125, 150, 180]:
            map_buf.fill_rect(x-1, ry, x+3, ry+2, (40, 48, 55, 255))
            map_buf.set_pixel(x, ry, 210, 225, 240, 255)

    # Recessed horizontal fluorescent tube lights (like Image 1)
    # Positions: x=240, x=580, x=920
    for lx in [250, 600, 950]:
        # Light fixture casing
        map_buf.fill_rect(lx - 80, 60, lx + 80, 78, (50, 60, 70, 255))
        map_buf.fill_rect(lx - 78, 62, lx + 78, 76, (25, 32, 40, 255))
        # White glowing tube
        map_buf.fill_rect(lx - 74, 65, lx + 74, 73, (240, 252, 255, 255))
        map_buf.fill_rect(lx - 70, 67, lx + 70, 71, (255, 255, 255, 255))
        # Soft ambient glow below light
        for gy in range(79, 95):
            alpha = int(45 * (1.0 - (gy - 79) / 16.0))
            map_buf.fill_rect(lx - 85, gy, lx + 85, gy, (180, 240, 255, alpha))

    # Warning sign on wall (right of desk, near x=860, y=140)
    wx, wy = 860, 140
    # Yellow triangle
    for ty in range(24):
        tw = int(ty * 1.0)
        map_buf.fill_rect(wx - tw, wy + ty, wx + tw, wy + ty, (245, 195, 30, 255))
    # Black exclamation mark in center
    map_buf.fill_rect(wx - 1, wy + 6, wx + 1, wy + 16, (20, 20, 20, 255))
    map_buf.fill_rect(wx - 1, wy + 19, wx + 1, wy + 21, (20, 20, 20, 255))

    # Floor (y=222 to 620 in main room, down to 690 in entrance corridor):
    # Ceramic lab grid tiles (36x36 tiles)
    tile_size = 36
    floor_y_start = 222
    floor_y_end = 620
    floor_x_start = 100
    floor_x_end = 1180

    for fy in range(floor_y_start, floor_y_end, tile_size):
        for fx in range(floor_x_start, floor_x_end, tile_size):
            v = ((fx * 17 + fy * 31) % 9) - 4
            base_r = max(0, min(255, 218 + v))
            base_g = max(0, min(255, 224 + v))
            base_b = max(0, min(255, 235 + v))
            map_buf.fill_rect(fx, fy, fx + tile_size - 1, fy + tile_size - 1, (base_r, base_g, base_b, 255))
            # Top-left highlight
            map_buf.fill_rect(fx + 1, fy + 1, fx + tile_size - 2, fy + 2, (min(255, base_r + 12), min(255, base_g + 12), min(255, base_b + 12), 255))
            # Grout lines
            map_buf.fill_rect(fx, fy, fx + tile_size - 1, fy, (168, 178, 194, 255))
            map_buf.fill_rect(fx, fy, fx, fy + tile_size - 1, (168, 178, 194, 255))

    # Entrance corridor floor (between x=540 and x=740, from y=620 to y=690)
    for fy in range(620, 690, tile_size):
        for fx in range(540, 740, tile_size):
            v = ((fx * 17 + fy * 31) % 9) - 4
            base_r = max(0, min(255, 218 + v))
            base_g = max(0, min(255, 224 + v))
            base_b = max(0, min(255, 235 + v))
            map_buf.fill_rect(fx, fy, min(739, fx + tile_size - 1), min(689, fy + tile_size - 1), (base_r, base_g, base_b, 255))
            map_buf.fill_rect(fx, fy, min(739, fx + tile_size - 1), fy, (168, 178, 194, 255))
            map_buf.fill_rect(fx, fy, fx, min(689, fy + tile_size - 1), (168, 178, 194, 255))

    # Metallic floor grates (ventilation tiles like Image 1)
    for gx, gy in [(220, 360), (420, 480), (840, 480), (980, 380)]:
        map_buf.fill_rect(gx, gy, gx + tile_size - 1, gy + tile_size - 1, (130, 142, 156, 255))
        map_buf.fill_rect(gx + 2, gy + 2, gx + tile_size - 3, gy + tile_size - 3, (70, 78, 88, 255))
        for px in range(gx + 4, gx + tile_size - 4, 3):
            for py in range(gy + 4, gy + tile_size - 4, 3):
                map_buf.set_pixel(px, py, 35, 40, 48, 255)
                map_buf.set_pixel(px+1, py+1, 160, 175, 190, 255)

    # Outer wall borders (solid room boundary aesthetics)
    # Left outer boundary
    map_buf.gradient_v(0, 0, 99, h-1, (30, 36, 44, 255), (18, 22, 28, 255))
    map_buf.fill_rect(96, 0, 99, h-1, (75, 88, 102, 255))
    # Right outer boundary
    map_buf.gradient_v(1181, 0, w-1, h-1, (30, 36, 44, 255), (18, 22, 28, 255))
    map_buf.fill_rect(1181, 0, 1184, h-1, (75, 88, 102, 255))

    # Bottom Walls (Left: x=100 to 540, Right: x=740 to 1180, from y=620 to 720)
    # Exactly matching Lantai 2 entrance doorway from media_1793759087697_b00b2bab.png!
    # Left Bottom Wall Block
    map_buf.fill_rect(100, 620, 539, h-1, (0, 0, 0, 255))
    # Horizontal top trim on left bottom wall
    map_buf.fill_rect(100, 620, 539, 623, (156, 160, 169, 255))
    map_buf.fill_rect(100, 624, 539, 627, (85, 92, 104, 255))
    # Vertical right corner trim on left bottom wall (doorway edge)
    map_buf.fill_rect(536, 620, 539, 685, (156, 160, 169, 255))
    map_buf.fill_rect(532, 624, 535, 685, (85, 92, 104, 255))
    # Inner corner shadow
    map_buf.fill_rect(528, 628, 531, 685, (45, 50, 58, 255))

    # Right Bottom Wall Block
    map_buf.fill_rect(740, 620, 1180, h-1, (0, 0, 0, 255))
    # Horizontal top trim on right bottom wall
    map_buf.fill_rect(740, 620, 1180, 623, (156, 160, 169, 255))
    map_buf.fill_rect(740, 624, 1180, 627, (85, 92, 104, 255))
    # Vertical left corner trim on right bottom wall (doorway edge)
    map_buf.fill_rect(740, 620, 743, 685, (156, 160, 169, 255))
    map_buf.fill_rect(744, 624, 747, 685, (85, 92, 104, 255))
    # Inner corner shadow
    map_buf.fill_rect(748, 628, 751, 685, (45, 50, 58, 255))

    # Pure black void below the corridor entrance (y=690 to 720, x=540 to 740)
    map_buf.fill_rect(540, 690, 739, h-1, (0, 0, 0, 255))
    # Entrance threshold shadow line
    map_buf.fill_rect(540, 689, 739, 691, (50, 55, 65, 255))

    map_buf.save_png("assets/puzzle/puzzle_lantai_3/world/map_lantai_3_easy.png")

    # -------------------------------------------------------------
    # 2. Whiteboard (Papan Tulis) In-World Sprite (220 x 120)
    # -------------------------------------------------------------
    wb_w, wb_h = 240, 130
    wb_buf = PixelBuffer(wb_w, wb_h)
    # Cast shadow underneath
    wb_buf.fill_rect(4, 4, wb_w - 1, wb_h - 1, (0, 0, 0, 65))
    # Aluminum outer frame
    wb_buf.fill_rect(0, 0, wb_w - 6, wb_h - 6, (145, 158, 172, 255))
    wb_buf.draw_outline(0, 0, wb_w - 6, wb_h - 6, (90, 102, 115, 255), 2)
    # Frame bevel highlight
    wb_buf.draw_outline(1, 1, wb_w - 7, wb_h - 7, (215, 228, 240, 255), 1)

    # Board white surface
    wb_buf.fill_rect(6, 6, wb_w - 12, wb_h - 16, (246, 248, 252, 255))
    # Board subtle gradient
    wb_buf.gradient_v(6, 6, wb_w - 12, wb_h - 16, (252, 253, 255, 255), (238, 242, 248, 255))

    # Diagrams on whiteboard (flowchart, arrows, route_65, log notes)
    # Flowchart boxes (black/blue ink)
    # Box 1
    wb_buf.draw_outline(18, 16, 65, 42, (35, 45, 60, 255), 2)
    wb_buf.fill_rect(20, 18, 63, 40, (230, 238, 248, 255))
    # Mock text lines in box 1
    wb_buf.fill_rect(24, 22, 58, 24, (40, 50, 65, 255))
    wb_buf.fill_rect(24, 28, 52, 30, (40, 50, 65, 255))
    wb_buf.fill_rect(24, 34, 44, 36, (190, 40, 40, 255)) # red highlight

    # Box 2 (middle)
    wb_buf.draw_outline(90, 28, 145, 62, (35, 45, 60, 255), 2)
    wb_buf.fill_rect(92, 30, 143, 60, (250, 245, 230, 255))
    wb_buf.fill_rect(96, 35, 138, 37, (40, 50, 65, 255))
    wb_buf.fill_rect(96, 42, 130, 44, (190, 40, 40, 255))
    wb_buf.fill_rect(96, 49, 120, 51, (40, 50, 65, 255))

    # Box 3 (right)
    wb_buf.draw_outline(165, 18, 218, 48, (35, 45, 60, 255), 2)
    wb_buf.fill_rect(170, 24, 212, 26, (40, 50, 65, 255))
    wb_buf.fill_rect(170, 31, 205, 33, (40, 50, 65, 255))
    wb_buf.fill_rect(170, 38, 195, 40, (30, 120, 60, 255))

    # Red directional connection arrows
    # Arrow 1: Box 1 -> Box 2
    for ax in range(66, 89):
        wb_buf.set_pixel(ax, 30, 210, 45, 45, 255)
        wb_buf.set_pixel(ax, 31, 210, 45, 45, 255)
    wb_buf.fill_rect(86, 28, 88, 33, (210, 45, 45, 255))

    # Arrow 2: Box 2 -> Box 3
    for ax in range(146, 164):
        wb_buf.set_pixel(ax, 38, 210, 45, 45, 255)
        wb_buf.set_pixel(ax, 39, 210, 45, 45, 255)
    wb_buf.fill_rect(161, 36, 163, 41, (210, 45, 45, 255))

    # Lower scribbles: network route & logs
    wb_buf.fill_rect(20, 70, 80, 72, (195, 35, 35, 255)) # "route_65"
    wb_buf.fill_rect(20, 78, 105, 80, (40, 50, 65, 255))
    wb_buf.fill_rect(20, 85, 75, 87, (40, 50, 65, 255))
    wb_buf.fill_rect(20, 92, 90, 94, (40, 50, 65, 255))

    # Yellow sticky note
    wb_buf.fill_rect(125, 74, 155, 100, (250, 225, 80, 255))
    wb_buf.fill_rect(126, 75, 154, 76, (255, 240, 120, 255))
    wb_buf.fill_rect(130, 80, 150, 82, (120, 100, 20, 255))
    wb_buf.fill_rect(130, 86, 146, 88, (120, 100, 20, 255))
    wb_buf.fill_rect(130, 92, 142, 94, (180, 30, 30, 255)) # red pin code note!

    # Blue sticky note
    wb_buf.fill_rect(168, 68, 195, 92, (120, 210, 255, 255))
    wb_buf.fill_rect(172, 74, 190, 76, (20, 70, 110, 255))
    wb_buf.fill_rect(172, 80, 186, 82, (20, 70, 110, 255))

    # Bottom marker tray
    wb_buf.fill_rect(10, wb_h - 12, wb_w - 16, wb_h - 6, (110, 122, 136, 255))
    wb_buf.fill_rect(10, wb_h - 12, wb_w - 16, wb_h - 11, (185, 198, 212, 255))
    # Small markers on tray (black, red, blue, green) and eraser
    wb_buf.fill_rect(30, wb_h - 10, 48, wb_h - 8, (25, 30, 35, 255))
    wb_buf.fill_rect(54, wb_h - 10, 72, wb_h - 8, (210, 35, 35, 255))
    wb_buf.fill_rect(78, wb_h - 10, 96, wb_h - 8, (35, 110, 210, 255))
    # Felt eraser
    wb_buf.fill_rect(110, wb_h - 11, 135, wb_h - 7, (45, 55, 65, 255))
    wb_buf.fill_rect(110, wb_h - 8, 135, wb_h - 7, (60, 120, 70, 255))

    wb_buf.save_png("assets/puzzle/puzzle_lantai_3/world/whiteboard.png")

    # -------------------------------------------------------------
    # 3. PC Desk In-World Sprite (160 x 115)
    # -------------------------------------------------------------
    pc_w, pc_h = 160, 115
    pc_buf = PixelBuffer(pc_w, pc_h)
    # Desk shadow
    pc_buf.fill_rect(6, pc_h - 16, pc_w - 6, pc_h - 1, (0, 0, 0, 70))

    # Desk table surface (grey metal / office laminate)
    desk_top_y = 52
    desk_bot_y = 105
    # Table top
    pc_buf.fill_rect(12, desk_top_y, pc_w - 12, desk_top_y + 10, (118, 130, 144, 255))
    pc_buf.fill_rect(12, desk_top_y, pc_w - 12, desk_top_y + 2, (175, 188, 202, 255)) # highlight rim
    pc_buf.fill_rect(12, desk_top_y + 10, pc_w - 12, desk_top_y + 12, (70, 80, 92, 255)) # edge shadow

    # Desk body & drawers
    # Left drawer pedestal
    pc_buf.fill_rect(14, desk_top_y + 12, 44, desk_bot_y, (82, 92, 104, 255))
    # Right drawer pedestal
    pc_buf.fill_rect(pc_w - 44, desk_top_y + 12, pc_w - 14, desk_bot_y, (82, 92, 104, 255))
    # Center leg opening
    pc_buf.fill_rect(44, desk_top_y + 12, pc_w - 44, desk_bot_y - 12, (45, 52, 60, 255))
    # Drawer dividing lines & handles
    for dy in [desk_top_y + 24, desk_top_y + 38]:
        pc_buf.fill_rect(15, dy, 43, dy, (55, 62, 70, 255))
        pc_buf.fill_rect(pc_w - 43, dy, pc_w - 15, dy, (55, 62, 70, 255))
        # Chrome handles
        pc_buf.fill_rect(24, dy - 5, 34, dy - 3, (210, 222, 235, 255))
        pc_buf.fill_rect(pc_w - 34, dy - 5, pc_w - 24, dy - 3, (210, 222, 235, 255))

    # CRT Monitor on desk (center)
    mon_x = 52
    mon_y = 8
    mon_w = 56
    mon_h = 44
    # Monitor stand
    pc_buf.fill_rect(mon_x + 18, mon_y + mon_h, mon_x + mon_w - 18, desk_top_y + 2, (65, 72, 82, 255))
    pc_buf.fill_rect(mon_x + 12, desk_top_y - 2, mon_x + mon_w - 12, desk_top_y + 2, (95, 105, 118, 255))
    # Monitor casing
    pc_buf.fill_rect(mon_x, mon_y, mon_x + mon_w, mon_y + mon_h, (95, 105, 118, 255))
    pc_buf.draw_outline(mon_x, mon_y, mon_x + mon_w, mon_y + mon_h, (60, 68, 78, 255), 2)
    # Bevel highlight
    pc_buf.fill_rect(mon_x + 2, mon_y + 2, mon_x + mon_w - 2, mon_y + 3, (155, 168, 182, 255))

    # CRT Screen (dark green bezel & phosphor display)
    pc_buf.fill_rect(mon_x + 6, mon_y + 6, mon_x + mon_w - 6, mon_y + mon_h - 10, (15, 30, 20, 255))
    pc_buf.draw_outline(mon_x + 6, mon_y + 6, mon_x + mon_w - 6, mon_y + mon_h - 10, (10, 20, 14, 255), 1)
    # Green phosphor terminal text lines
    # "LOGIN REQUIRED"
    pc_buf.fill_rect(mon_x + 10, mon_y + 11, mon_x + mon_w - 10, mon_y + 13, (68, 225, 95, 255))
    # "PASSWORD"
    pc_buf.fill_rect(mon_x + 14, mon_y + 17, mon_x + mon_w - 14, mon_y + 19, (68, 225, 95, 255))
    # Password boxes [][][][]
    for bx in range(mon_x + 12, mon_x + mon_w - 12, 8):
        pc_buf.draw_outline(bx, mon_y + 23, bx + 5, mon_y + 27, (68, 225, 95, 255), 1)

    # Monitor buttons & red power LED
    pc_buf.set_pixel(mon_x + 8, mon_y + mon_h - 5, 235, 45, 45, 255)
    pc_buf.fill_rect(mon_x + mon_w - 16, mon_y + mon_h - 6, mon_x + mon_w - 8, mon_y + mon_h - 4, (45, 52, 60, 255))

    # Keyboard in front of monitor
    pc_buf.fill_rect(mon_x + 4, desk_top_y + 3, mon_x + mon_w - 4, desk_top_y + 12, (185, 194, 205, 255))
    pc_buf.draw_outline(mon_x + 4, desk_top_y + 3, mon_x + mon_w - 4, desk_top_y + 12, (95, 105, 116, 255), 1)
    # Key rows
    for ky in [desk_top_y + 5, desk_top_y + 7, desk_top_y + 9]:
        for kx in range(mon_x + 7, mon_x + mon_w - 7, 3):
            pc_buf.set_pixel(kx, ky, 70, 78, 88, 255)

    # Mouse
    pc_buf.fill_rect(mon_x + mon_w + 3, desk_top_y + 5, mon_x + mon_w + 9, desk_top_y + 10, (195, 205, 215, 255))

    # Stack of paper documents on right
    pap_x = pc_w - 38
    pap_y = desk_top_y - 8
    for i in range(8):
        ox = (i % 3) - 1
        pc_buf.fill_rect(pap_x + ox, pap_y + i * 2, pap_x + ox + 22, pap_y + i * 2 + 3, (244, 246, 250, 255))
        pc_buf.draw_outline(pap_x + ox, pap_y + i * 2, pap_x + ox + 22, pap_y + i * 2 + 3, (160, 172, 186, 255), 1)

    # Green biohazard waste bin on floor (left side)
    bin_x = 0
    bin_y = pc_h - 35
    pc_buf.fill_rect(bin_x, bin_y, bin_x + 22, bin_y + 32, (45, 125, 60, 255))
    pc_buf.draw_outline(bin_x, bin_y, bin_x + 22, bin_y + 32, (25, 80, 38, 255), 1)
    # Biohazard symbol on bin
    pc_buf.fill_rect(bin_x + 6, bin_y + 10, bin_x + 16, bin_y + 20, (25, 70, 35, 255))
    pc_buf.set_pixel(bin_x + 11, bin_y + 15, 220, 240, 100, 255)

    pc_buf.save_png("assets/puzzle/puzzle_lantai_3/world/pc_desk.png")

    # -------------------------------------------------------------
    # 4. Bookshelf (Lemari Buku) In-World Sprite (100 x 125)
    # -------------------------------------------------------------
    bs_w, bs_h = 100, 125
    bs_buf = PixelBuffer(bs_w, bs_h)
    # Bookshelf shadow
    bs_buf.fill_rect(4, bs_h - 10, bs_w - 4, bs_h - 1, (0, 0, 0, 75))

    # Bookshelf frame (silver/grey steel with dark interior)
    bs_buf.fill_rect(2, 2, bs_w - 4, bs_h - 6, (128, 140, 154, 255))
    bs_buf.draw_outline(2, 2, bs_w - 4, bs_h - 6, (75, 85, 96, 255), 2)
    # Highlight top
    bs_buf.fill_rect(4, 4, bs_w - 6, 6, (195, 208, 222, 255))

    # Shelves (3 compartments)
    shelf_h = 34
    shelf_y1 = 8
    shelf_y2 = shelf_y1 + shelf_h
    shelf_y3 = shelf_y2 + shelf_h

    for sy in [shelf_y1, shelf_y2, shelf_y3]:
        # Dark recess background for books
        bs_buf.fill_rect(6, sy, bs_w - 8, sy + shelf_h - 4, (38, 45, 54, 255))
        # Horizontal metal shelf bar
        bs_buf.fill_rect(4, sy + shelf_h - 4, bs_w - 6, sy + shelf_h - 1, (145, 158, 172, 255))
        bs_buf.fill_rect(4, sy + shelf_h - 4, bs_w - 6, sy + shelf_h - 3, (210, 224, 238, 255))

    # Shelf 1: Reference books (crimson, blue, dark leather, gold)
    book_colors_1 = [
        (185, 45, 45), (45, 95, 175), (145, 85, 45), (65, 140, 75),
        (175, 135, 40), (160, 40, 40), (55, 65, 130), (140, 95, 50)
    ]
    cur_x = 10
    for col in book_colors_1:
        bw = 8 + (cur_x % 5)
        bh = shelf_h - 8 - (cur_x % 4)
        by = shelf_y1 + shelf_h - 4 - bh
        if cur_x + bw > bs_w - 10:
            break
        bs_buf.fill_rect(cur_x, by, cur_x + bw - 2, by + bh, (*col, 255))
        # Spine detail / gold line
        bs_buf.fill_rect(cur_x + 1, by + 3, cur_x + bw - 3, by + 4, (235, 215, 110, 255))
        cur_x += bw

    # Shelf 2: Binders and thick manuals
    book_colors_2 = [
        (65, 75, 88), (200, 205, 215), (190, 50, 50), (45, 115, 160),
        (220, 225, 230), (70, 130, 80), (135, 75, 135)
    ]
    cur_x = 10
    for col in book_colors_2:
        bw = 10 + (cur_x % 4)
        bh = shelf_h - 7
        by = shelf_y2 + shelf_h - 4 - bh
        if cur_x + bw > bs_w - 10:
            break
        bs_buf.fill_rect(cur_x, by, cur_x + bw - 2, by + bh, (*col, 255))
        # Binder finger hole
        bs_buf.set_pixel(cur_x + bw // 2 - 1, by + bh // 2, 30, 35, 42, 255)
        cur_x += bw

    # Shelf 3: Big Archive Binders including the "CODES" book!
    cur_x = 10
    # Left binder
    bs_buf.fill_rect(cur_x, shelf_y3 + 5, cur_x + 12, shelf_y3 + shelf_h - 4, (45, 55, 65, 255))
    cur_x += 15
    # "CODES" gold binder
    codes_w = 26
    bs_buf.fill_rect(cur_x, shelf_y3 + 4, cur_x + codes_w, shelf_y3 + shelf_h - 4, (230, 195, 60, 255))
    bs_buf.draw_outline(cur_x, shelf_y3 + 4, cur_x + codes_w, shelf_y3 + shelf_h - 4, (140, 110, 25, 255), 1)
    # White label on binder
    bs_buf.fill_rect(cur_x + 3, shelf_y3 + 9, cur_x + codes_w - 3, shelf_y3 + 22, (250, 250, 252, 255))
    # "CODES" text scribble
    bs_buf.fill_rect(cur_x + 5, shelf_y3 + 13, cur_x + codes_w - 5, shelf_y3 + 17, (30, 35, 45, 255))
    cur_x += codes_w + 6
    # Other binders on right
    for col in [(175, 45, 45), (45, 110, 175), (65, 120, 75)]:
        if cur_x + 11 > bs_w - 10:
            break
        bs_buf.fill_rect(cur_x, shelf_y3 + 5, cur_x + 10, shelf_y3 + shelf_h - 4, (*col, 255))
        cur_x += 13

    bs_buf.save_png("assets/puzzle/puzzle_lantai_3/world/bookshelf.png")

    # -------------------------------------------------------------
    # 5. Security Door & Keypad In-World Sprites
    # -------------------------------------------------------------
    # Door Frame (140 x 170)
    df_w, df_h = 140, 170
    df_buf = PixelBuffer(df_w, df_h)
    # Frame outer border
    df_buf.fill_rect(0, 0, df_w - 1, df_h - 1, (65, 75, 88, 255))
    df_buf.draw_outline(0, 0, df_w - 1, df_h - 1, (40, 48, 58, 255), 3)
    df_buf.fill_rect(3, 3, df_w - 4, 6, (145, 160, 175, 255)) # highlight rim
    # Inner opening (interior corridor visible when door opens)
    df_buf.gradient_v(16, 26, df_w - 17, df_h - 1, (20, 28, 38, 255), (45, 60, 78, 255))
    # Overhead door header sign: "SECURE ACCESS" plate
    df_buf.fill_rect(25, 7, df_w - 26, 21, (30, 36, 44, 255))
    df_buf.draw_outline(25, 7, df_w - 26, 21, (85, 98, 112, 255), 1)
    df_buf.fill_rect(35, 12, df_w - 36, 16, (210, 230, 245, 255)) # plate text glow
    df_buf.save_png("assets/puzzle/puzzle_lantai_3/world/door_frame.png")

    # Door Sliding Panels (Left & Right, each 55 x 142)
    dp_w, dp_h = 55, 142
    # Left Door Panel
    dl_buf = PixelBuffer(dp_w, dp_h)
    dl_buf.gradient_h(0, 0, dp_w - 1, dp_h - 1, (135, 148, 162, 255), (105, 118, 130, 255))
    dl_buf.draw_outline(0, 0, dp_w - 1, dp_h - 1, (60, 70, 80, 255), 2)
    # Metal ribs / ridges
    for ry in [25, 55, 85, 115]:
        dl_buf.fill_rect(6, ry, dp_w - 6, ry + 12, (88, 98, 110, 255))
        dl_buf.draw_outline(6, ry, dp_w - 6, ry + 12, (50, 58, 66, 255), 1)
        dl_buf.fill_rect(7, ry + 1, dp_w - 7, ry + 2, (175, 188, 202, 255))
    # Handle recess on right edge
    dl_buf.fill_rect(dp_w - 10, 60, dp_w - 4, 82, (45, 52, 60, 255))
    dl_buf.save_png("assets/puzzle/puzzle_lantai_3/world/door_panel_left.png")

    # Right Door Panel
    dr_buf = PixelBuffer(dp_w, dp_h)
    dr_buf.gradient_h(0, 0, dp_w - 1, dp_h - 1, (105, 118, 130, 255), (135, 148, 162, 255))
    dr_buf.draw_outline(0, 0, dp_w - 1, dp_h - 1, (60, 70, 80, 255), 2)
    for ry in [25, 55, 85, 115]:
        dr_buf.fill_rect(6, ry, dp_w - 6, ry + 12, (88, 98, 110, 255))
        dr_buf.draw_outline(6, ry, dp_w - 6, ry + 12, (50, 58, 66, 255), 1)
        dr_buf.fill_rect(7, ry + 1, dp_w - 7, ry + 2, (175, 188, 202, 255))
    # Handle recess on left edge
    dr_buf.fill_rect(4, 60, 10, 82, (45, 52, 60, 255))
    dr_buf.save_png("assets/puzzle/puzzle_lantai_3/world/door_panel_right.png")

    # Wall-mounted Keypad (28 x 44)
    kp_w, kp_h = 28, 44
    kp_buf = PixelBuffer(kp_w, kp_h)
    kp_buf.fill_rect(0, 0, kp_w - 1, kp_h - 1, (85, 95, 108, 255))
    kp_buf.draw_outline(0, 0, kp_w - 1, kp_h - 1, (45, 52, 60, 255), 1)
    # Status LED & LCD display
    kp_buf.fill_rect(4, 4, kp_w - 5, 14, (20, 32, 22, 255))
    kp_buf.fill_rect(6, 6, kp_w - 7, 12, (45, 140, 55, 255)) # green/active LCD
    # Status LED (red dot)
    kp_buf.fill_rect(kp_w - 8, 5, kp_w - 5, 8, (235, 45, 45, 255))
    # Mini numeric buttons
    for by in [18, 24, 30, 36]:
        for bx in [5, 12, 19]:
            kp_buf.fill_rect(bx, by, bx + 4, by + 3, (175, 185, 195, 255))
            kp_buf.set_pixel(bx, by, 220, 230, 240, 255)
    kp_buf.save_png("assets/puzzle/puzzle_lantai_3/world/wall_keypad.png")

    # Door Status Lamps (Red & Green)
    lamp_r = PixelBuffer(28, 14)
    lamp_r.fill_rect(0, 0, 27, 13, (50, 58, 68, 255))
    lamp_r.fill_rect(3, 3, 24, 10, (235, 40, 40, 255))
    lamp_r.fill_rect(6, 4, 21, 8, (255, 130, 130, 255))
    lamp_r.save_png("assets/puzzle/puzzle_lantai_3/world/door_lamp_red.png")

    lamp_g = PixelBuffer(28, 14)
    lamp_g.fill_rect(0, 0, 27, 13, (50, 58, 68, 255))
    lamp_g.fill_rect(3, 3, 24, 10, (40, 215, 65, 255))
    lamp_g.fill_rect(6, 4, 21, 8, (140, 255, 160, 255))
    lamp_g.save_png("assets/puzzle/puzzle_lantai_3/world/door_lamp_green.png")

    # -------------------------------------------------------------
    # 6. UI Popups (Whiteboard, Book, PC, Keypad)
    # -------------------------------------------------------------
    # UI Dimensions: 860 x 540 for content popups, 520 x 600 for Keypad
    ui_w, ui_h = 860, 540

    # A. Whiteboard Popup (Image 3)
    pwb_buf = PixelBuffer(ui_w, ui_h)
    # Outer dark metal border with corner chamfers
    pwb_buf.fill_rect(10, 10, ui_w - 11, ui_h - 11, (52, 58, 68, 255))
    pwb_buf.draw_outline(10, 10, ui_w - 11, ui_h - 11, (30, 35, 42, 255), 4)
    pwb_buf.draw_outline(14, 14, ui_w - 15, ui_h - 15, (85, 95, 110, 255), 2)
    # Corner hex bolts
    for bx, by in [(24, 24), (ui_w - 25, 24), (24, ui_h - 25), (ui_w - 25, ui_h - 25)]:
        pwb_buf.fill_rect(bx - 5, by - 5, bx + 5, by + 5, (120, 132, 148, 255))
        pwb_buf.draw_outline(bx - 5, by - 5, bx + 5, by + 5, (25, 30, 36, 255), 1)
        pwb_buf.set_pixel(bx, by, 220, 230, 240, 255)

    # Clean Whiteboard interior area
    pwb_buf.fill_rect(32, 32, ui_w - 33, ui_h - 40, (246, 248, 252, 255))
    pwb_buf.draw_outline(32, 32, ui_w - 33, ui_h - 40, (190, 200, 212, 255), 2)
    pwb_buf.fill_rect(34, 34, ui_w - 35, 42, (255, 255, 255, 255)) # highlight top
    # Bottom marker tray in popup
    pwb_buf.fill_rect(60, ui_h - 38, ui_w - 61, ui_h - 24, (100, 112, 126, 255))
    pwb_buf.fill_rect(60, ui_h - 38, ui_w - 61, ui_h - 36, (175, 188, 202, 255))
    # Small markers on tray
    for mx, col in [(90, (30, 30, 30)), (130, (215, 40, 40)), (170, (40, 100, 215)), (210, (35, 140, 60))]:
        pwb_buf.fill_rect(mx, ui_h - 34, mx + 26, ui_h - 28, (*col, 255))
        pwb_buf.fill_rect(mx + 22, ui_h - 33, mx + 25, ui_h - 29, (220, 220, 220, 255)) # marker cap
    # Eraser
    pwb_buf.fill_rect(260, ui_h - 35, 305, ui_h - 27, (45, 52, 60, 255))
    pwb_buf.fill_rect(260, ui_h - 30, 305, ui_h - 27, (75, 135, 85, 255))
    pwb_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/popup_whiteboard.png")

    # B. Book Popup (Image 2)
    bk_buf = PixelBuffer(ui_w, ui_h)
    # Book drop shadow
    bk_buf.fill_rect(16, 16, ui_w - 17, ui_h - 17, (0, 0, 0, 85))
    # Leather cover border
    bk_buf.fill_rect(10, 10, ui_w - 11, ui_h - 15, (92, 54, 28, 255))
    bk_buf.draw_outline(10, 10, ui_w - 11, ui_h - 15, (52, 28, 12, 255), 4)
    bk_buf.draw_outline(14, 14, ui_w - 15, ui_h - 19, (138, 86, 48, 255), 2)
    # Embossed leather corners
    for bx, by in [(24, 24), (ui_w - 25, 24), (24, ui_h - 29), (ui_w - 25, ui_h - 29)]:
        bk_buf.fill_rect(bx - 6, by - 6, bx + 6, by + 6, (175, 120, 55, 255))
        bk_buf.draw_outline(bx - 6, by - 6, bx + 6, by + 6, (60, 35, 15, 255), 1)

    # Pages: Left page & Right page
    center_x = ui_w // 2
    # Parchment page background
    page_col = (248, 243, 228, 255)
    page_shade = (232, 224, 204, 255)
    # Left page
    bk_buf.gradient_h(32, 24, center_x - 12, ui_h - 32, (244, 238, 220, 255), (252, 248, 236, 255))
    # Left page spine shadow
    bk_buf.gradient_h(center_x - 35, 24, center_x - 12, ui_h - 32, (252, 248, 236, 255), (210, 200, 180, 255))
    # Right page
    bk_buf.gradient_h(center_x + 12, 24, ui_w - 33, ui_h - 32, (252, 248, 236, 255), (244, 238, 220, 255))
    # Right page spine shadow
    bk_buf.gradient_h(center_x + 12, 24, center_x + 35, ui_h - 32, (210, 200, 180, 255), (252, 248, 236, 255))

    # Center book spine crease / groove
    bk_buf.fill_rect(center_x - 11, 22, center_x + 11, ui_h - 30, (75, 45, 22, 255))
    bk_buf.fill_rect(center_x - 5, 22, center_x + 5, ui_h - 30, (40, 22, 10, 255))
    # Red bookmark ribbon in the center
    bk_buf.fill_rect(center_x - 4, 12, center_x + 4, ui_h - 10, (195, 35, 35, 255))
    bk_buf.fill_rect(center_x - 2, 12, center_x + 2, ui_h - 10, (235, 60, 60, 255)) # ribbon shine
    # Ribbon swallowtail cut at bottom
    for ty in range(8):
        bk_buf.set_pixel(center_x - ty, ui_h - 10 + ty, 0, 0, 0, 0)
        bk_buf.set_pixel(center_x + ty, ui_h - 10 + ty, 0, 0, 0, 0)

    # Page edges (stacked sheets effect on bottom and sides)
    bk_buf.fill_rect(32, ui_h - 32, center_x - 12, ui_h - 26, (220, 212, 192, 255))
    bk_buf.fill_rect(center_x + 12, ui_h - 32, ui_w - 33, ui_h - 26, (220, 212, 192, 255))
    bk_buf.draw_outline(28, 22, ui_w - 29, ui_h - 25, (160, 145, 120, 255), 1)

    bk_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/popup_book.png")

    # C. PC / CRT Monitor Popup (Image 4)
    pc_buf = PixelBuffer(ui_w, ui_h)
    # CRT monitor body
    pc_buf.fill_rect(12, 12, ui_w - 13, ui_h - 13, (88, 96, 108, 255))
    pc_buf.draw_outline(12, 12, ui_w - 13, ui_h - 13, (48, 54, 62, 255), 5)
    # Highlight top curve
    pc_buf.fill_rect(20, 16, ui_w - 21, 22, (145, 158, 175, 255))
    # Top air vents
    for vx in range(80, ui_w - 80, 20):
        pc_buf.fill_rect(vx, 26, vx + 12, 30, (40, 46, 54, 255))

    # Inner bezel (dark charcoal)
    pc_buf.fill_rect(36, 42, ui_w - 37, ui_h - 75, (32, 38, 46, 255))
    pc_buf.draw_outline(36, 42, ui_w - 37, ui_h - 75, (18, 22, 28, 255), 4)

    # Dark CRT screen interior with curved glass shading
    pc_buf.gradient_v(48, 54, ui_w - 49, ui_h - 87, (12, 25, 16, 255), (6, 15, 10, 255))
    # Glass glare reflection on top left
    for rx in range(54, 260):
        alpha = int(45 * (1.0 - (rx - 54) / 206.0))
        pc_buf.fill_rect(rx, 60, rx, 85, (160, 255, 180, alpha))

    # Bottom control panel
    bpanel_y = ui_h - 68
    # Red power LED on left
    pc_buf.fill_rect(58, bpanel_y + 12, 70, bpanel_y + 24, (240, 35, 35, 255))
    pc_buf.draw_outline(58, bpanel_y + 12, 70, bpanel_y + 24, (120, 15, 15, 255), 1)
    pc_buf.fill_rect(61, bpanel_y + 14, 65, bpanel_y + 18, (255, 180, 180, 255)) # LED highlight
    # Power icon / label
    pc_buf.fill_rect(76, bpanel_y + 16, 120, bpanel_y + 20, (180, 192, 205, 255))

    # Two rotary dials on bottom right
    dial1_x = ui_w - 140
    dial2_x = ui_w - 80
    dial_y = bpanel_y + 18
    for dx in [dial1_x, dial2_x]:
        # Dial knob
        for dy in range(-14, 15):
            for dxx in range(-14, 15):
                if dxx*dxx + dy*dy <= 196:
                    pc_buf.set_pixel(dx + dxx, dial_y + dy, 60, 68, 78, 255)
        # Dial bevel outline
        for dy in range(-14, 15):
            for dxx in range(-14, 15):
                dist = dxx*dxx + dy*dy
                if 169 <= dist <= 196:
                    pc_buf.set_pixel(dx + dxx, dial_y + dy, 30, 35, 42, 255)
        # Indicator notch on dial
        pc_buf.fill_rect(dx - 2, dial_y - 12, dx + 2, dial_y - 4, (220, 230, 240, 255))

    pc_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/popup_pc.png")

    # D. Keypad Terminal Popup (Image 5) (520 x 600)
    kp_w, kp_h = 520, 600
    kp_buf = PixelBuffer(kp_w, kp_h)
    # Heavy industrial steel chassis with chamfered 45-degree corners
    kp_buf.fill_rect(16, 16, kp_w - 17, kp_h - 17, (135, 145, 160, 255))
    kp_buf.draw_outline(16, 16, kp_w - 17, kp_h - 17, (55, 62, 72, 255), 5)
    kp_buf.draw_outline(22, 22, kp_w - 23, kp_h - 23, (180, 192, 208, 255), 2)
    # 4 Heavy Hex Bolts on corners
    for bx, by in [(36, 36), (kp_w - 37, 36), (36, kp_h - 37), (kp_w - 37, kp_h - 37)]:
        kp_buf.fill_rect(bx - 9, by - 9, bx + 9, by + 9, (90, 100, 115, 255))
        kp_buf.draw_outline(bx - 9, by - 9, bx + 9, by + 9, (35, 40, 48, 255), 2)
        # Hex cross slot
        kp_buf.fill_rect(bx - 5, by - 1, bx + 5, by + 1, (25, 30, 36, 255))
        kp_buf.fill_rect(bx - 1, by - 5, bx + 1, by + 5, (25, 30, 36, 255))

    # Top Status Bar Housing (holds "TERKUNCI" / "TERBUKA" & LED)
    kp_buf.fill_rect(50, 42, kp_w - 51, 80, (48, 56, 66, 255))
    kp_buf.draw_outline(50, 42, kp_w - 51, 80, (25, 30, 36, 255), 2)

    # Digital LCD Screen
    lcd_y1 = 90
    lcd_y2 = 175
    kp_buf.fill_rect(50, lcd_y1, kp_w - 51, lcd_y2, (20, 36, 22, 255)) # Dark green LCD
    kp_buf.draw_outline(50, lcd_y1, kp_w - 51, lcd_y2, (10, 22, 12, 255), 3)
    # LCD subtle scanlines
    for ly in range(lcd_y1 + 4, lcd_y2 - 4, 3):
        kp_buf.fill_rect(54, ly, kp_w - 55, ly, (28, 48, 30, 255))

    # Subtitle Area Header: "PANEL AKSES PINTU"
    kp_buf.fill_rect(50, 185, kp_w - 51, 205, (105, 116, 130, 255))
    kp_buf.draw_outline(50, 185, kp_w - 51, 205, (45, 52, 60, 255), 1)

    # Keypad Grid Area (Buttons will be placed here by Godot UI)
    kp_buf.fill_rect(50, 215, kp_w - 51, kp_h - 35, (75, 84, 96, 255))
    kp_buf.draw_outline(50, 215, kp_w - 51, kp_h - 35, (38, 44, 52, 255), 2)

    kp_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/popup_keypad.png")

    # E. Keypad Button Textures (80 x 65)
    btn_w, btn_h = 80, 65

    # Button Normal
    btn_n = PixelBuffer(btn_w, btn_h)
    btn_n.fill_rect(0, 0, btn_w - 1, btn_h - 1, (160, 172, 188, 255))
    btn_n.draw_outline(0, 0, btn_w - 1, btn_h - 1, (65, 75, 88, 255), 2)
    btn_n.fill_rect(2, 2, btn_w - 3, 5, (220, 232, 245, 255)) # Top highlight
    btn_n.fill_rect(2, 2, 5, btn_h - 3, (200, 215, 230, 255)) # Left highlight
    btn_n.fill_rect(2, btn_h - 6, btn_w - 3, btn_h - 3, (110, 122, 136, 255)) # Bottom shadow
    btn_n.save_png("assets/puzzle/puzzle_lantai_3/ui/keypad_btn_normal.png")

    # Button Hover
    btn_h_buf = PixelBuffer(btn_w, btn_h)
    btn_h_buf.fill_rect(0, 0, btn_w - 1, btn_h - 1, (190, 215, 235, 255))
    btn_h_buf.draw_outline(0, 0, btn_w - 1, btn_h - 1, (50, 130, 190, 255), 2)
    btn_h_buf.fill_rect(2, 2, btn_w - 3, 5, (245, 252, 255, 255))
    btn_h_buf.fill_rect(2, btn_h - 6, btn_w - 3, btn_h - 3, (130, 165, 190, 255))
    btn_h_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/keypad_btn_hover.png")

    # Button Pressed
    btn_p = PixelBuffer(btn_w, btn_h)
    btn_p.fill_rect(0, 0, btn_w - 1, btn_h - 1, (120, 132, 148, 255))
    btn_p.draw_outline(0, 0, btn_w - 1, btn_h - 1, (40, 48, 58, 255), 2)
    btn_p.fill_rect(2, 2, btn_w - 3, 6, (80, 90, 102, 255)) # Inset top shadow
    btn_p.fill_rect(2, 2, 6, btn_h - 3, (80, 90, 102, 255)) # Inset left shadow
    btn_p.save_png("assets/puzzle/puzzle_lantai_3/ui/keypad_btn_pressed.png")

    # Close Button (reuse 44x44 or generate crisp matching button)
    close_buf = PixelBuffer(44, 44)
    close_buf.fill_rect(2, 2, 41, 41, (190, 50, 50, 255))
    close_buf.draw_outline(2, 2, 41, 41, (100, 20, 20, 255), 2)
    close_buf.fill_rect(4, 4, 39, 6, (250, 120, 120, 255))
    # 'X' symbol in white
    for i in range(12, 32):
        close_buf.fill_rect(i, i, i + 1, i + 1, (255, 255, 255, 255))
        close_buf.fill_rect(43 - i, i, 44 - i, i + 1, (255, 255, 255, 255))
    close_buf.save_png("assets/puzzle/puzzle_lantai_3/ui/btn_close.png")

    print("=== All Lantai 3 Assets Generated Successfully! ===")

if __name__ == '__main__':
    generate_assets()
