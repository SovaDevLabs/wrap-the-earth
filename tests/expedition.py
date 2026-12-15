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

# A queued back command after a focus change must not unpause the ship.
tap(365, 718)
ship = game.findChild(QObject, "orbit")
tap(353, 510)
wait(100)
game.setProperty("foreground", False)
elapsed = ship.property("elapsed")
game.back()
wait(150)
assert game.property("popup") == "pause"
assert not game.property("active") and ship.property("elapsed") == elapsed
game.setProperty("foreground", True)
assert game.property("popup") == "pause"
tap(358, 668)  # Restart the same mission.
ship = game.findChild(QObject, "orbit")
assert ship and not ship.property("started") and ship.property("shield")
tap(75, 72)

# Simulate stale calendar state in the isolated profile. No clock changes.
profile = game.property("profile")
campaign = profile.property("medals")
tap(177, 1178)
today = game.property("sessionDate")
rollover = game.findChild(QObject, "dailyRollover")
assert rollover and rollover.property("running")
game.setProperty("sessionDate", "2000-01-01")
profile.setProperty("dailyDate", "2000-01-01")
profile.setProperty("dailyMedals", "333")
rollover.setProperty("interval", 30)
wait(120)
assert game.property("sessionDate") == today
assert game.property("progress") == "000"
tap(372, 715)
assert game.property("mission") == 0

# Preserve an unfinished route at midnight, including its one-time bonus.
before = profile.property("coins")
game.setProperty("sessionDate", "2000-01-01")
profile.setProperty("dailyDate", "2000-01-01")
profile.setProperty("dailyMedals", "033")
mode = game.property("mode")
game.setProperty("foreground", False)
game.setProperty("foreground", True)
assert game.property("expired") and game.property("popup") == "pause"
assert game.property("mode") == mode and game.property("progress") == "033"
game.back()
game.done(2)
game.done(3)  # A duplicate finish must not grant coins twice.
result(0, 2)
assert profile.property("coins") == before + 80
tap(361, 792)
assert game.property("mission") == -1 and not game.property("expired")
assert game.property("progress") == "000" and profile.property("dailyDate") == today
assert profile.property("medals") == campaign
tap(177, 1178)
assert not rollover.property("running")
print("Passed background pause, restart, calendar rollover and one-time bonus isolation")

# Buy the two remaining modules. All three switches are free after purchase.
wallet = profile.property("coins")
tap(493, 55)
tap(547, 680)
tap(547, 883)
assert profile.property("gear") == 7 and profile.property("equipped") == 7
for target in (0, 7):
    for y in (478, 680, 883):
        tap(547, y)
    assert profile.property("equipped") == target
    assert profile.property("coins") == wallet - 75
tap(360, 1040)
tap(555, 1170)
assert not win.rootObject().findChild(QObject, "expedition")
tap(360, 535)
game = win.rootObject().findChild(QObject, "expedition")
assert game and game.property("progress") == campaign
assert game.property("profile").property("equipped") == 7
print("Passed all module switches and a round trip through Classic")
