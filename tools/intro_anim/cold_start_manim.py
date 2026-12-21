"""Nutri AI — Cold-start Manim logo-write + solid vector zoom-flood.

Rendered WITHOUT -qh/-qm/-ql so the 1080x1920 9:16 settings below are honored.
"""
from __future__ import annotations

import os

import numpy as np
from manim import *
from manimpango import register_font

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
SVG_PATH = os.path.join(BASE_DIR, "brand", "nutri_logo.svg")
FONT_PATH = os.path.join(BASE_DIR, "fonts", "PlusJakartaSans.ttf")

BG_HEX = "#000000"
TILE_HEX = "#0C2C20"
LEAF_HEX = "#6BBB93"
WHITE_HEX = "#FFFFFF"
HERO_FLOOD_HEX = "#5DB389"

FOCAL_NORM = (0.6367, 0.5273)
SOLID_CORE_RADIUS_FRACTION = 35.0 / 512.0

# Timeline constants (seconds), total = 3.40 s = 102 frames @ 30 fps.
QUIET_END = 0.15
LOGO_WRITE_START = 0.15
LOGO_WRITE_END = 1.25
NAME_WRITE_START = 0.65
NAME_WRITE_END = 1.45
HOLD_END = 2.05
INHALE_END = 2.35
ZOOM_END = 3.25
END_SEC = 3.40

# Zoom sub-timings.
ZOOM_START = INHALE_END
ZOOM_DURATION = ZOOM_END - ZOOM_START  # 0.90
FLOOD_CIRCLE_START_U = 0.58
FLOOD_FULL_U = 0.86
FLOOD_EDGE_START_SEC = round(
    ZOOM_START + (FLOOD_CIRCLE_START_U + 0.44 * (FLOOD_FULL_U - FLOOD_CIRCLE_START_U)) * ZOOM_DURATION,
    3,
)
FLOOD_FULL_SEC = round(ZOOM_START + FLOOD_FULL_U * ZOOM_DURATION, 3)

config.pixel_width = 1080
config.pixel_height = 1920
config.frame_width = 9
config.frame_height = 16
config.frame_rate = 30
config.background_color = BG_HEX

register_font(FONT_PATH)


class ColdStartReveal(Scene):
    def construct(self):
        # Solid circular hero-flood plane behind the logo (hidden until rush).
        flood_circle = Circle(
            radius=0.001,
            fill_color=HERO_FLOOD_HEX,
            fill_opacity=0,
            stroke_width=0,
        ).move_to(ORIGIN)
        self.add(flood_circle)

        # ---- Quiet open 0.00..0.15s (pure BG_HEX) ----
        self.wait(QUIET_END)

        # ---- Real vector logo + wordmark ----
        logo = SVGMobject(SVG_PATH, use_svg_cache=False)
        logo.set_stroke(width=0)
        logo.set_fill(opacity=1)
        logo.set(width=2.35)
        logo.move_to(UP * 0.55)

        wordmark = Text(
            "Nutri AI",
            font="Plus Jakarta Sans",
            font_size=74,
            weight=BOLD,
            color=WHITE_HEX,
        )
        if wordmark.width > 5.0:
            wordmark.scale(5.0 / wordmark.width)
        wordmark.move_to(DOWN * 1.22)
        wordmark.set_stroke(width=0)

        # Focal point inside the thickest solid leaf interior.
        focal = logo.get_center() + np.array(
            [
                (FOCAL_NORM[0] - 0.5) * logo.width,
                (0.5 - FOCAL_NORM[1]) * logo.height,
                0.0,
            ]
        )
        flood_circle.move_to(focal)

        # Logo writes 0.15..1.25; wordmark starts at 0.65 (0.50s delay) for 0.80s.
        self.play(
            AnimationGroup(
                DrawBorderThenFill(
                    logo,
                    run_time=LOGO_WRITE_END - LOGO_WRITE_START,
                    rate_func=rate_functions.ease_out_cubic,
                    stroke_width=2,
                    stroke_color=LEAF_HEX,
                ),
                Succession(
                    Wait(NAME_WRITE_START - LOGO_WRITE_START),
                    Write(
                        wordmark,
                        run_time=NAME_WRITE_END - NAME_WRITE_START,
                        rate_func=rate_functions.ease_out_cubic,
                    ),
                ),
            ),
            run_time=NAME_WRITE_END - LOGO_WRITE_START,
        )

        # Solid, stroke-free logo before any scaling.
        for member in logo.family_members_with_points():
            member.set_stroke(width=0)
            member.set_fill(opacity=1)
        wordmark.set_stroke(width=0)

        # ---- Calm brand hold 1.45..2.05s ----
        self.wait(HOLD_END - NAME_WRITE_END)

        # ---- Anticipation inhale + text clear 2.05..2.35s ----
        self.play(
            logo.animate(rate_func=smooth).scale(0.88, about_point=logo.get_center()),
            wordmark.animate(rate_func=smooth).shift(DOWN * 0.12).set_opacity(0),
            run_time=INHALE_END - HOLD_END,
        )
        self.remove(wordmark)

        # Recompute focal for the 0.88x inhale state.
        focal = logo.get_center() + np.array(
            [
                (FOCAL_NORM[0] - 0.5) * logo.width,
                (0.5 - FOCAL_NORM[1]) * logo.height,
                0.0,
            ]
        )
        flood_circle.move_to(focal)

        max_corner_dist = max(
            float(np.linalg.norm(np.array([x, y, 0.0]) - focal))
            for x in (-4.5, 4.5)
            for y in (-8.0, 8.0)
        )
        required_peak = (max_corner_dist / (2.35 * SOLID_CORE_RADIUS_FRACTION)) * 1.15
        peak_zoom = max(45.0, required_peak)

        # Capture the solid 0.88x logo geometry for deterministic updater scaling.
        zoom_base = logo.copy()
        base_members = [m.points.copy() for m in zoom_base.family_members_with_points()]
        live_members = list(logo.family_members_with_points())
        tracker = ValueTracker(0.0)

        def rush_progress(u: float) -> float:
            u = max(0.0, min(1.0, u))
            return (u ** 3.2) / 1.0

        def update_logo(_mob):
            u = tracker.get_value()
            # Base is already 0.88x; scale absolutely from 0.88x to peak zoom.
            absolute_scale = 0.88 + (peak_zoom - 0.88) * rush_progress(u)
            factor = absolute_scale / 0.88
            for sm, base in zip(live_members, base_members):
                pts = base.copy()
                pts[:, 0] = focal[0] + (base[:, 0] - focal[0]) * factor
                pts[:, 1] = focal[1] + (base[:, 1] - focal[1]) * factor
                sm.points = pts

        def update_flood_circle(mob):
            u = tracker.get_value()
            if u <= FLOOD_CIRCLE_START_U:
                mob.set_fill(opacity=0)
                mob.set_width(0.001)
                mob.move_to(focal)
                return
            fp = max(0.0, min(1.0, (u - FLOOD_CIRCLE_START_U) / (FLOOD_FULL_U - FLOOD_CIRCLE_START_U)))
            fe = fp * fp * (3 - 2 * fp)
            radius = max(0.001, max_corner_dist * 1.08 * fe)
            mob.set_fill(opacity=1)
            mob.set_width(2 * radius)
            mob.move_to(focal)

        flood_full = Rectangle(
            width=12,
            height=20,
            fill_color=HERO_FLOOD_HEX,
            fill_opacity=0,
            stroke_width=0,
        ).move_to(ORIGIN)

        def update_flood_full(mob):
            u = tracker.get_value()
            mob.set_fill(opacity=1.0 if u >= FLOOD_FULL_U else 0.0)

        logo.add_updater(update_logo)
        flood_circle.add_updater(update_flood_circle)
        flood_full.add_updater(update_flood_full)
        self.add(flood_full)

        # ---- Solid exponential zoom into the app 2.35..3.25s ----
        self.play(
            tracker.animate.set_value(1.0),
            run_time=ZOOM_DURATION,
            rate_func=linear,
        )

        # ---- Peak solid splash hold 3.25..3.40s ----
        self.wait(END_SEC - ZOOM_END)
