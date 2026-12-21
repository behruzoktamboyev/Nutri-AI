#!/usr/bin/env python3
"""Build Video 1 (first launch) by seamlessly dissolving Act 4 into the exact
Manim zoom-flood PNG stream; pad Manim cold-start frames to exact 102 frames.
"""
from __future__ import annotations

import os
import shutil

import numpy as np
from PIL import Image

BASE = os.path.dirname(os.path.abspath(__file__))
SCENE_DIR = os.path.join(BASE, "frames")
MANIM_DIR = os.path.join(BASE, "manim_frames")
COMBINED_DIR = os.path.join(BASE, "combined_frames")

OVERLAP_START = 726  # 24.20s in the 25.0s Chromium showcase
OVERLAP_FRAMES = 12  # 0.40s optical bridge
MANIM_FRAMES = 102  # 3.40s @ 30fps
SCENE_FRAMES = 750  # 25.00s


def main():
    # Ensure Manim sequence has exact 102 frames (Manim emits 101 for 3.4s).
    frames = sorted(f for f in os.listdir(MANIM_DIR) if f.endswith(".png"))
    print("manim frames before pad:", len(frames))
    if len(frames) == MANIM_FRAMES - 1:
        src = os.path.join(MANIM_DIR, frames[-1])
        dst = os.path.join(MANIM_DIR, f"{MANIM_FRAMES - 1:04d}.png")
        shutil.copyfile(src, dst)
        frames = sorted(f for f in os.listdir(MANIM_DIR) if f.endswith(".png"))
    assert len(frames) == MANIM_FRAMES, f"expected {MANIM_FRAMES} manim frames, got {len(frames)}"

    # Verify BG color match on corners of boundary frames.
    last_scene = np.array(Image.open(os.path.join(SCENE_DIR, f"{SCENE_FRAMES - 1:04d}.png")).convert("RGB"))
    first_manim = np.array(Image.open(os.path.join(MANIM_DIR, "0000.png")).convert("RGB"))
    print("scene last corner:", last_scene[0, 0].tolist(), "manim first corner:", first_manim[0, 0].tolist())

    os.makedirs(COMBINED_DIR, exist_ok=True)
    for f in os.listdir(COMBINED_DIR):
        if f.endswith(".png"):
            os.remove(os.path.join(COMBINED_DIR, f))

    # Frames 0 .. OVERLAP_START-1 are pure Chromium showcase.
    for i in range(OVERLAP_START):
        shutil.copyfile(
            os.path.join(SCENE_DIR, f"{i:04d}.png"),
            os.path.join(COMBINED_DIR, f"{i:04d}.png"),
        )

    # Overlapping crossfade: final 0.40s of Act 4 -> first 0.40s of Manim.
    for i in range(OVERLAP_FRAMES):
        scene_img = Image.open(os.path.join(SCENE_DIR, f"{OVERLAP_START + i:04d}.png")).convert("RGB")
        manim_img = Image.open(os.path.join(MANIM_DIR, f"{i:04d}.png")).convert("RGB")
        p = (i + 1) / OVERLAP_FRAMES
        alpha = p * p * (3 - 2 * p)  # smoothstep
        blended = Image.blend(scene_img, manim_img, alpha)
        blended.save(os.path.join(COMBINED_DIR, f"{OVERLAP_START + i:04d}.png"))

    # Remaining Manim frames continue seamlessly.
    out_idx = OVERLAP_START + OVERLAP_FRAMES
    for i in range(OVERLAP_FRAMES, MANIM_FRAMES):
        shutil.copyfile(
            os.path.join(MANIM_DIR, f"{i:04d}.png"),
            os.path.join(COMBINED_DIR, f"{out_idx:04d}.png"),
        )
        out_idx += 1
    print("combined frames:", out_idx, "duration:", out_idx / 30.0)


if __name__ == "__main__":
    main()
