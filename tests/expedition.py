"""Travel from Earth to Mars through real QML pointer events. No user data."""
import os
import tempfile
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
wait = QTest.qWait


def start():
    win.setSource(QUrl.fromLocalFile(str(entry)))
    win.resize(720, 1280)
    win.show()
    wait(260)
    flight = win.rootObject().findChild(QObject, "expedition")
    assert flight
    return flight


def tap(x, y):
    QTest.mouseClick(win, Qt.LeftButton, Qt.NoModifier, QPoint(x, y))
    wait(55)


def result(slot, stars):
    for _ in range(120):
        if game.property("popup") == "result":
            break
        wait(20)
    assert game.property("popup") == "result"
    assert int(game.property("progress")[slot]) == stars


game = start()
assert game.property("total") == 0
tap(646, 56)
tap(222, 472)
assert not game.property("ru")
tap(490, 472)
assert game.property("ru")
tap(360, 903)
tap(330, 865)
assert game.property("mode") == 1
QTest.mousePress(win, Qt.LeftButton, Qt.NoModifier, QPoint(204, 700))
QTest.mouseMove(win, QPoint(200, 884), 90)
QTest.mouseRelease(win, Qt.LeftButton, Qt.NoModifier, QPoint(200, 884))
result(1, 3)
tap(360, 790)
assert game.property("mode") == 2
for x, y in [(172, 38), (288, 139), (172, 224), (172, 38),
             (56, 139), (172, 224), (172, 307)]:
    tap(16 + 2*x, 236 + 2*y)
result(2, 3)
assert game.property("reach") == 1
tap(360, 792)
assert game.property("place") == 1
assert game.property("mission") == -1

# Buy a shield with the two perfect scores. Check that it survives relaunch.
tap(494, 55)
assert game.property("popup") == "hangar"
tap(548, 486)
tap(361, 1040)
wait(660)
win.setSource(QUrl())
wait(200)
game = start()
assert game.property("place") == 1 and game.property("total") == 6
tap(75, 384)
assert game.property("place") == 0
tap(365, 718)
ship = game.findChild(QObject, "orbit")
assert ship and ship.property("shield")
tap(353, 510)
wait(250)
tap(640, 65)
assert game.property("popup") == "pause"
elapsed = ship.property("elapsed")
wait(240)
assert ship.property("elapsed") == elapsed
tap(360, 543)
assert not game.property("popup")
path = ship.property("path").toVariant()
for i in range(1200):
    if ship.property("done"):
        break
    cursor = ship.property("cursor")
    if cursor < len(path["events"]):
        note = path["events"][cursor]
        if note["at"] - ship.property("elapsed") < 450 and note["lane"] != ship.property("lane"):
            tap(358, 555)
    wait(20)
result(0, 3)
assert ship.property("collected") == 10
tap(494, 918)
tap(177, 1178)
assert game.property("daily") and game.property("progress") == "000"
assert game.property("total") == 9
tap(372, 715)
assert game.property("mission") == 0
tap(75, 72)
assert game.property("mission") == -1
assert game.property("daily")
tap(163, 1170)
assert game.property("progress").startswith("333")
print("Passed all three missions, unlocking Mars, equipment, relaunch, pause and daily isolation")
