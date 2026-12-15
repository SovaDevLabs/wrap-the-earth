"""Drive the QML game with real press, drag and release events in isolated storage."""
import os
import tempfile
from math import pi
from pathlib import Path

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "software"

from PyQt5.QtCore import QSettings, QUrl, Qt, QPoint, QObject
from PyQt5.QtGui import QGuiApplication
from PyQt5.QtQuick import QQuickView
from PyQt5.QtTest import QTest

sandbox = tempfile.TemporaryDirectory()
os.environ["XDG_CONFIG_HOME"] = sandbox.name
QSettings.setDefaultFormat(QSettings.IniFormat)
QSettings.setPath(QSettings.IniFormat, QSettings.UserScope, sandbox.name)
app = QGuiApplication([])
win = QQuickView()
win.setResizeMode(QQuickView.SizeRootObjectToView)
entry = Path(__file__).resolve().parents[1] / "app" / "qml" / "Main.qml"
win.setSource(QUrl.fromLocalFile(str(entry)))
win.resize(720, 1280)
win.show()
wait = QTest.qWait
wait(260)
game = win.rootObject().findChild(QObject, "game")
assert game is not None


def drag(x, y, distance):
    QTest.mousePress(win, Qt.LeftButton, Qt.NoModifier, QPoint(x, y))
    for j in range(1, 11):
        QTest.mouseMove(win, QPoint(x, int(y - distance * j / 10)), 15)
    QTest.mouseRelease(win, Qt.LeftButton, Qt.NoModifier, QPoint(x, y - distance))


def tap(x, y):
    QTest.mouseClick(win, Qt.LeftButton, Qt.NoModifier, QPoint(x, y))
    wait(120)


def play(factor):
    distance = round(2 * pi * game.property("r") * factor)
    drag(395, 1090, distance)
    assert game.property("phase") == "wrapping"
    for _ in range(65):
        wait(50)
        if game.property("phase") == "result":
            break
    assert game.property("phase") == "result"


def panel(name):
    assert game.property("panel") == name, (game.property("panel"), name)


def hearts(expected):
    label = game.findChild(QObject, "streakLives")
    assert label.property("visible")
    assert label.property("text").count("♥") == expected
    assert game.property("run").toVariant()["lives"] == expected


def relaunch():
    global game
    win.setSource(QUrl())
    wait(150)
    win.setSource(QUrl.fromLocalFile(str(entry)))
    win.resize(720, 1280)
    win.show()
    wait(250)
    game = win.rootObject().findChild(QObject, "game")
    assert game and not game.property("exploring")


# Existing players can always choose the original game on the first screen.
tap(538, 1178)
assert not game.property("exploring")

# Check both languages, gift collection, color purchase and a complete planet.
tap(650, 55)
panel("menu")
tap(230, 373)
assert not game.property("ru")
tap(490, 373)
assert game.property("ru")
tap(350, 480)
tap(605, 240)
panel("")
tap(56, 558)
panel("gift")
tap(357, 817)
panel("")
tap(61, 438)
panel("shop")
tap(357, 564)
panel("")
tap(240, 302)
panel("atlas")
tap(484, 721)
assert game.property("planet") == 5
play(1.185)
assert not game.property("won")
wait(300)
play(0.995)
assert game.property("won")
tap(360, 1180)
assert game.property("level") == 1
for _ in range(4):
    play(1.0001)
    assert game.property("won")
    tap(360, 1180)
panel("atlas")
tap(192, 540)
assert game.property("planet") == 2

# Buy a life, score a hit, pause, resume, lose four lives and start again.
tap(355, 415)
panel("upgrades")
tap(525, 477)
assert game.property("upgrades").toVariant()[0] == 1
tap(625, 253)
panel("")
tap(471, 311)
panel("series")
tap(361, 850)
panel("")
assert game.property("arcade")
hearts(4)
play(1.0)
wait(1600)
assert game.property("run").toVariant()["combo"] == 1
assert game.property("record")
tap(354, 389)
assert not game.property("arcade")
relaunch()
tap(473, 302)
tap(357, 835)
assert game.property("run").toVariant()["round"] == 2
assert game.property("record")
for remaining in [3, 2, 1, 0]:
    play(0.54)
    hearts(remaining)
    wait(1150)
    hearts(remaining)
assert game.property("gameOver")
assert game.property("record")
tap(511, 1197)
assert game.property("run").toVariant()["round"] == 1
assert not game.property("record")
hearts(4)

# Fast-forward the scoring animations to test all 40 independent records.
game.campaign()
records = {}
for planet in range(8):
    game.visit(planet)
    for level in range(5):
        game.selectLevel(level)
        error = 5 * planet + level
        expected = max(game.property("best"), (10000 - error) / 100)
        records[planet, level] = expected
        game.setProperty("turns", 1 + error / 10000)
        game.settle()
        assert game.property("won") and game.property("best") == expected
        game.selectLevel(level)
        game.setProperty("turns", .5)
        game.settle()
        assert not game.property("won") and game.property("best") == expected
relaunch()
for planet in range(8):
    game.visit(planet)
    assert game.property("highest") == 4
    for level in range(5):
        game.selectLevel(level)
        assert game.property("slot") == 5 * planet + level
        assert game.property("best") == records[planet, level]

# The coin bonus changes both the reward and the explanation in Options.
game.purchase(2)
game.setProperty("turns", 1)
game.settle()
assert game.property("earned") == 22
tap(650, 55)
panel("menu")
for x in [230, 490]:
    tap(x, 373)
    labels = [str(q.property("text")) for q in game.findChildren(QObject) if q.property("visible")]
    assert any("12" in label and "22" in label for label in labels)
print("Passed touch flow in both languages")
