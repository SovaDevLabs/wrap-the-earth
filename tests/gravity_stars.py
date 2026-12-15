"""Regression tests for the two gesture missions, including their visible HUD."""
import os
from pathlib import Path

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "software"
from PyQt5.QtCore import QUrl, Qt, QPoint, QPointF
from PyQt5.QtGui import QGuiApplication
from PyQt5.QtQuick import QQuickItem, QQuickView
from PyQt5.QtTest import QTest

app = QGuiApplication([])
view = QQuickView()
qml = Path(__file__).resolve().parents[1] / "app" / "qml"
wait = QTest.qWait
scores = []
sounds = []


def load(name):
    view.setSource(QUrl.fromLocalFile(str(qml / name)))
    view.show()
    wait(60)
    root = view.rootObject()
    scores.clear()
    sounds.clear()
    root.solved.connect(scores.append)
    root.effect.connect(sounds.append)
    return root


def label(text):
    return any(child.property("text") == text for child in game.childItems())


def tap(point):
    QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, point)


def press(point):
    QTest.mousePress(view, Qt.LeftButton, Qt.NoModifier, point)


def drag(point):
    QTest.mouseMove(view, point, 10)


def lift(point):
    QTest.mouseRelease(view, Qt.LeftButton, Qt.NoModifier, point)


game = load("Gravity.qml")
get = game.property
guide = game.findChild(QQuickItem, "gravityGuide")
assert guide
# A paused drag must not launch when the interrupted gesture ends.
press(QPoint(94, 232))
drag(QPoint(92, 324))
game.setProperty("paused", True)
lift(QPoint(92, 324))
game.setProperty("paused", False)
assert get("phase") == "ready" and get("attempts") == 0

for stage in range(8):
    game.setProperty("stage", stage)
    game.setProperty("enhanced", bool(stage % 2))
    if not get("guided"):
        tap(QPoint(288, 390))
    assert guide.isVisible()
    # Read the actual hint geometry, independently of the physics test vectors.
    start = guide.mapToItem(game, QPointF()).toPoint()
    finish = guide.mapToItem(game, QPointF(guide.property("reach"), 0)).toPoint()
    assert label("Attempt  1")
    press(start)
    drag(finish)
    lift(finish)
    assert get("phase") == "fly"
    if stage == 0:
        wait(100)
        game.setProperty("paused", True)
        before = (get("px"), get("py"))
        wait(150)
        assert before == (get("px"), get("py"))
        game.setProperty("paused", False)
    for _ in range(150):
        if get("phase") != "fly":
            break
        wait(16)
    assert get("phase") == "won" and get("attempts") == 1, stage
    assert scores == [3] * (stage + 1)

game.setProperty("stage", 0)
press(QPoint(94, 232))
lift(QPoint(92, 324))
tap(QPoint(280, 390))
assert get("phase") == "ready" and label("Attempt  2")
wait(800)
assert len(scores) == 8

game = load("Stars.qml")
get = game.property
game.setProperty("enhanced", True)


def star(i):
    return QPoint(*get("chart").toVariant()["points"][i])


# Moving into an illegal start produces one warning, not one per event.
press(QPoint(250, 173))
drag(star(1))
drag(star(1) + QPoint(1, 1))
lift(star(1))
assert sounds == ["miss"] and get("badStar") == 1
wait(650)
game.setProperty("paused", True)
wait(750)
assert get("badStar") == 1
game.setProperty("paused", False)
wait(750)
assert get("badStar") == -1

# Dragging back along a used connection is scored like a repeat tap.
game.reset()
press(star(0))
drag(star(1))
lift(star(0))
assert get("mistake") and get("badStar") == 0 and label("1 / 6")
for i in [2, 0, 3, 2, 4]:
    tap(star(i))
assert scores == [2] and label("6 / 6")

game.reset()
for i in [0, 1, 2]:
    tap(star(i))
assert get("danger") and label("2 / 6")
tap(star(4))
assert get("trapped") and label("3 / 6")
tap(QPoint(283, 390))
assert get("rewound") and label("2 / 6")
tap(QPoint(50, 390))
assert label("1 / 6")
press(star(1))
game.setProperty("paused", True)
lift(star(2))
tap(QPoint(50, 390))
assert label("1 / 6")
game.setProperty("paused", False)
game.reset()
scores.clear()
for stage in range(8):
    game.setProperty("stage", stage)
    total = get("total")
    for step in range(total + 1):
        tap(QPoint(283, 390))
        idx = get("suggested")
        assert idx >= 0
        tap(star(idx))
        assert label(f"{step} / {total}")
    assert get("complete") and scores == [1] * (stage + 1)
print("Passed Gravity and Constellation gestures, hint geometry, HUD, scoring and pause")
