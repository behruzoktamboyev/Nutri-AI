#!/usr/bin/env python3
"""Trace solid color regions of the real Nutri AI logo PNG into normalized
vector polygons for NutriLogoPainter.

Reads:  mobile/assets/logo_mark.png (512x512, opaque)
Writes: tools/zoom_flood_logo_paths.json
        mobile/lib/app/nutri_logo_paths.g.dart
"""
from __future__ import annotations

import json
import math
import os
from collections import defaultdict, deque

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "mobile/assets/logo_mark.png")
OUT_JSON = os.path.join(ROOT, "tools/zoom_flood_logo_paths.json")
OUT_DART = os.path.join(ROOT, "mobile/lib/app/nutri_logo_paths.g.dart")
OUT_SVG = os.path.join(ROOT, "tools/intro_anim/brand/nutri_logo.svg")


def rdp(points, eps):
    if len(points) < 3:
        return points[:]

    def perp_dist(p, a, b):
        ax, ay = a
        bx, by = b
        px, py = p
        dx, dy = bx - ax, by - ay
        if dx == 0 and dy == 0:
            return math.hypot(px - ax, py - ay)
        t = ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)
        t = max(0.0, min(1.0, t))
        qx, qy = ax + t * dx, ay + t * dy
        return math.hypot(px - qx, py - qy)

    # Closed polygon: split at the farthest point from the start.
    start = points[0]
    far_idx = max(range(len(points)), key=lambda i: (points[i][0] - start[0]) ** 2 + (points[i][1] - start[1]) ** 2)
    chain1 = points[: far_idx + 1]
    chain2 = points[far_idx:] + [points[0]]

    def simplify_open(chain):
        if len(chain) < 3:
            return chain[:]
        stack = [(0, len(chain) - 1)]
        keep = [False] * len(chain)
        keep[0] = keep[-1] = True
        while stack:
            a, b = stack.pop()
            if b <= a + 1:
                continue
            max_d = -1.0
            idx = -1
            for i in range(a + 1, b):
                d = perp_dist(chain[i], chain[a], chain[b])
                if d > max_d:
                    max_d = d
                    idx = i
            if max_d > eps and idx != -1:
                keep[idx] = True
                stack.append((a, idx))
                stack.append((idx, b))
        return [chain[i] for i in range(len(chain)) if keep[i]]

    out = simplify_open(chain1)[:-1] + simplify_open(chain2)[:-1]
    return out if len(out) >= 3 else points[:]


def trace_mask(mask: np.ndarray, min_area_px: float = 6.0, eps: float = 0.55):
    h, w = mask.shape
    # Directed boundary edges around on-pixels.
    edges = defaultdict(list)
    ys, xs = np.where(mask)
    for y, x in zip(ys.tolist(), xs.tolist()):
        if y == 0 or not mask[y - 1, x]:
            edges[(x, y)].append((x + 1, y))
        if y == h - 1 or not mask[y + 1, x]:
            edges[(x + 1, y + 1)].append((x, y + 1))
        if x == w - 1 or not mask[y, x + 1]:
            edges[(x + 1, y)].append((x + 1, y + 1))
        if x == 0 or not mask[y, x - 1]:
            edges[(x, y + 1)].append((x, y))

    loops = []
    while edges:
        start, ends = next(iter(edges.items()))
        end = ends.pop()
        if not ends:
            del edges[start]
        loop = [start]
        prev = start
        cur = end
        guard = 0
        while cur != start and guard < 2_000_000:
            guard += 1
            loop.append(cur)
            nxts = edges.get(cur)
            if not nxts:
                break
            if len(nxts) == 1:
                nxt = nxts.pop()
                del edges[cur]
            else:
                # Prefer the sharpest right turn to keep outer/hole loops clean.
                in_dx, in_dy = cur[0] - prev[0], cur[1] - prev[1]
                best_i = 0
                best_score = -1e9
                for i, cand in enumerate(nxts):
                    out_dx, out_dy = cand[0] - cur[0], cand[1] - cur[1]
                    cross = in_dx * out_dy - in_dy * out_dx
                    dot = in_dx * out_dx + in_dy * out_dy
                    score = cross * 2 - dot
                    if score > best_score:
                        best_score = score
                        best_i = i
                nxt = nxts.pop(best_i)
                if not nxts:
                    del edges[cur]
            prev = cur
            cur = nxt
        if len(loop) < 3:
            continue
        area = 0.0
        for i in range(len(loop)):
            x1, y1 = loop[i]
            x2, y2 = loop[(i + 1) % len(loop)]
            area += x1 * y2 - x2 * y1
        area = abs(area) / 2.0
        if area < min_area_px:
            continue
        simp = rdp(loop, eps)
        if len(simp) >= 3:
            loops.append((simp, area))
    return loops


def smooth_mask(mask: np.ndarray, radius: float = 1.0) -> np.ndarray:
    from PIL import ImageFilter

    img = Image.fromarray((mask.astype(np.uint8) * 255), mode="L")
    blurred = np.array(img.filter(ImageFilter.GaussianBlur(radius=radius)))
    return blurred > 127


def main():
    im = Image.open(SRC).convert("RGB")
    a = np.array(im)
    h, w, _ = a.shape
    r = a[:, :, 0].astype(int)
    g = a[:, :, 1].astype(int)
    b = a[:, :, 2].astype(int)
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)

    white = mn > 195
    leaf = (mx > 95) & (g > r + 8) & (~white)

    layers = []
    # Draw order: tile is procedural; then leaf, then white ribbon/star.
    for name, color, mask, smooth_eps in [
        ("leaf", "#6BBB93", smooth_mask(leaf, 1.1), 1.25),
        ("white", "#FFFFFF", smooth_mask(white, 0.75), 2.1),
    ]:
        raw_loops = trace_mask(mask, min_area_px=40.0, eps=0.25)
        poly_loops = []
        smooth_loops = []
        for loop, area in raw_loops:
            if area >= 1000.0:
                anchors = rdp(loop, smooth_eps)
                if len(anchors) >= 3:
                    smooth_loops.append([[round(x / w, 5), round(y / h, 5)] for x, y in anchors])
            else:
                dense = rdp(loop, 0.30)
                if len(dense) >= 3:
                    poly_loops.append([[round(x / w, 5), round(y / h, 5)] for x, y in dense])
        layers.append({
            "name": name,
            "color": color,
            "loops": poly_loops,
            "smoothLoops": smooth_loops,
        })
        pts = sum(len(l) for l in poly_loops) + sum(len(l) for l in smooth_loops)
        print(f"{name}: {len(poly_loops)} poly loops, {len(smooth_loops)} smooth loops, {pts} points")

    data = {
        "source": "mobile/assets/logo_mark.png",
        "size": [w, h],
        "tileColor": "#0C2C20",
        "layers": layers,
    }
    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump(data, f, separators=(",", ":"))

    # Emit compact Dart data file.
    lines = [
        "// GENERATED by tools/zoom_flood_trace.py from mobile/assets/logo_mark.png.",
        "// Normalized [0..1] solid-color contours traced from the real logo.",
        "// ignore_for_file: prefer_const_constructors",
        "",
        "const List<NutriTraceLayer> kNutriLogoTracedLayers = <NutriTraceLayer>[",
    ]
    for layer in layers:
        lines.append("  NutriTraceLayer(")
        lines.append(f"    color: 0xFF{layer['color'][1:]},")
        lines.append("    loops: <List<double>>[")
        for loop in layer["loops"]:
            flat = []
            for x, y in loop:
                flat.append(f"{x:.4f}")
                flat.append(f"{y:.4f}")
            lines.append("      <double>[" + ",".join(flat) + "],")
        lines.append("    ],")
        lines.append("    smoothLoops: <List<double>>[")
        for loop in layer["smoothLoops"]:
            flat = []
            for x, y in loop:
                flat.append(f"{x:.4f}")
                flat.append(f"{y:.4f}")
            lines.append("      <double>[" + ",".join(flat) + "],")
        lines.append("    ],")
        lines.append("  ),")
    lines.append("];")
    lines.append("")
    lines.append("class NutriTraceLayer {")
    lines.append("  const NutriTraceLayer({")
    lines.append("    required this.color,")
    lines.append("    required this.loops,")
    lines.append("    required this.smoothLoops,")
    lines.append("  });")
    lines.append("  final int color;")
    lines.append("  final List<List<double>> loops; // dense polygons [x0,y0,x1,y1,...]")
    lines.append("  final List<List<double>> smoothLoops; // Catmull-Rom anchors")
    lines.append("}")
    lines.append("")
    with open(OUT_DART, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))

    # Emit standalone vector SVG for Manim (viewBox 0 0 512 512; no raster).
    svg = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">',
        '  <rect id="tile" x="0" y="0" width="512" height="512" rx="122.88" ry="122.88" fill="#0C2C20"/>',
    ]

    def fmt(v):
        return f"{v:.2f}"

    def smooth_path(flat, scale):
        n = len(flat) // 2
        if n < 3:
            return ""
        def vx(i):
            return flat[(((i % n) + n) % n) * 2] * scale
        def vy(i):
            return flat[(((i % n) + n) % n) * 2 + 1] * scale
        parts = [f"M {fmt(vx(0))} {fmt(vy(0))}"]
        for i in range(n):
            x0, y0 = vx(i - 1), vy(i - 1)
            x1, y1 = vx(i), vy(i)
            x2, y2 = vx(i + 1), vy(i + 1)
            x3, y3 = vx(i + 2), vy(i + 2)
            c1x, c1y = x1 + (x2 - x0) / 6.0, y1 + (y2 - y0) / 6.0
            c2x, c2y = x2 - (x3 - x1) / 6.0, y2 - (y3 - y1) / 6.0
            parts.append(f"C {fmt(c1x)} {fmt(c1y)} {fmt(c2x)} {fmt(c2y)} {fmt(x2)} {fmt(y2)}")
        parts.append("Z")
        return " ".join(parts)

    def poly_path(flat, scale):
        if len(flat) < 6:
            return ""
        parts = [f"M {fmt(flat[0] * scale)} {fmt(flat[1] * scale)}"]
        for i in range(2, len(flat) - 1, 2):
            parts.append(f"L {fmt(flat[i] * scale)} {fmt(flat[i + 1] * scale)}")
        parts.append("Z")
        return " ".join(parts)

    for layer in layers:
        svg.append(f'  <g id="{layer["name"]}" fill="{layer["color"]}" fill-rule="evenodd">')
        for loop in layer["smoothLoops"]:
            flat_loop = [c for p in loop for c in p]
            svg.append(f'    <path d="{smooth_path(flat_loop, w)}"/>')
        for loop in layer["loops"]:
            flat_loop = [c for p in loop for c in p]
            svg.append(f'    <path d="{poly_path(flat_loop, w)}"/>')
        svg.append("  </g>")
    svg.append("</svg>")
    svg.append("")
    with open(OUT_SVG, "w", encoding="utf-8") as f:
        f.write("\n".join(svg))
    print("wrote", OUT_JSON, OUT_DART, OUT_SVG)


if __name__ == "__main__":
    main()
