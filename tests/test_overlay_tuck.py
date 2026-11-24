import random

import pytest
from PyQt6.QtWidgets import QApplication

from followthelyrics import desktop
from followthelyrics.config import games
from followthelyrics.config import settings
from followthelyrics.overlay import window


class Clock:
    def __init__(self):
        self.now = 0.0

    def __call__(self):
        return self.now


@pytest.fixture
def overlay():
    app = QApplication.instance() or QApplication([])
    clock = Clock()
    o = window.Overlay(
        dict(settings.DEFAULTS, card=False),
        games.DEFAULT_PROFILES,
        desktop.current().windowing,
        clock=clock,
        rng=random.Random(3),
    )
    o.timer.stop()
    o.top_timer.stop()
    o.ticks = clock
    yield o
    o.close()
    app.processEvents()


def ticks(o, count=20):
    for _ in range(count):
        o.ticks.now += 0.1
        o.tick(0.1)


def test_window_leaves_the_screen_while_the_mod_shows_the_lyrics(overlay):
    overlay.show()
    overlay.in_game = True
    ticks(overlay)
    assert not overlay.isVisible()
    overlay.in_game = False
    ticks(overlay)
    assert overlay.isVisible()


def test_window_comes_back_for_a_message(overlay):
    overlay.show()
    overlay.in_game = True
    ticks(overlay)
    overlay.toast_until = overlay.ticks.now + 2.0
    ticks(overlay, 2)
    assert overlay.isVisible()
    ticks(overlay, 80)
    assert not overlay.isVisible()


def test_window_stays_outside_the_game(overlay):
    overlay.show()
    ticks(overlay)
    assert overlay.isVisible()


def test_window_never_shown_is_left_alone(overlay):
    overlay.in_game = True
    ticks(overlay)
    overlay.in_game = False
    ticks(overlay)
    assert not overlay.isVisible()
