"""Check the rendered Orbit hearts as well as the game state on Qt 5."""
import os
from pathlib import Path

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "software"
from PyQt5.QtCore import QObject, QPoint, QSize, Qt, QUrl
from PyQt5.QtGui import QGuiApplication
from PyQt5.QtQuick import QQuickView
from PyQt5.QtTest import QTest

app = QGuiApplication([])
view = QQuickView()
source = QUrl.fromLocalFile(str(Path(__file__).resolve().parents[1] / "app/qml/Orbit.qml"))
wait = QTest.qWait


def load(stage, shield):
    view.setSource(QUrl())
    view.setSource(source)
    view.show()
    board = view.rootObject()
    board.setProperty("stage", stage)
    board.setProperty("enhanced", shield)
    board.setProperty("ru", not shield)
    return board


def switch(board):
    lane = board.property("lane")
    QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(160, 165))
    assert board.property("lane") == 1 - lane


def hud(board, lives, shield):
    assert board.property("lives") == lives
    assert board.findChild(QObject, "orbitLives").property("text") == f"{lives}/3"
    assert board.findChild(QObject, "orbitShield").property("visible") == shield
    wait(40)
    frame = board.grabToImage(QSize(344, 414))
    for _ in range(50):
        wait(10)
        if not frame.image().isNull():
            break
    screen = frame.image()
    assert not screen.isNull()
    # Do not rely on Label.color. Ubuntu Touch can render a red emoji
    # regardless of the color requested by a text item.
    for i in range(3):
        x0 = 271 + 22*i
        reds = 0
        for y in range(348, 367):
            for x in range(x0, x0 + 19):
                pixel = screen.pixelColor(x, y)
                if pixel.alpha() > 150 and pixel.red() > 210 and pixel.green() < 155:
                    reds += 1
        assert (reds > 100 if i < lives else reds == 0), (i, lives, reds)


for shield in [False, True]:
    board = load(0, shield)
    hud(board, 3, shield)
    events = board.property("path").toVariant()["events"]
    failures = []
    board.failed.connect(lambda: failures.append(True))
    switch(board)
    for i in range(3 + int(shield)):
        event = events[i]
        if board.property("lane") == event["lane"]:
            switch(board)
        board.setProperty("elapsed", event["at"] + 20)
        board.setProperty("paused", True)
        lives = 3 + int(shield) - i - 1
        assert board.property("discharging") == (shield and i == 0)
        assert board.property("damaged") == (not shield or i > 0)
        hud(board, lives, False)
        assert board.property("cursor") == i + 1
        assert board.property("collected") == 0
        assert len(failures) == int(lives == 0)
        board.setProperty("paused", False)
    assert board.property("done")
    board.setProperty("elapsed", events[5]["at"])
    assert board.property("lives") == 0 and len(failures) == 1
    hud(load(0, shield), 3, shield)

print("Passed rendered heart counts, shield, damage, game over and restart")

# A late tap changes the requested lane before the ship reaches it.
# Simulate one slow frame across the first crossing in both directions.
for stage in range(8):
    for start_lane in (0, 1):
        for lead in (9, 87, 88, 160):
            board = load(stage, False)
            event = board.property("path").toVariant()["events"][0]
            switch(board)
            if not start_lane:
                switch(board)
            board.setProperty("elapsed", event["at"] - lead)
            switch(board)
            board.setProperty("elapsed", event["at"] + 210)
            track = start_lane if lead < 87.5 else 1 - start_lane
            hit = track != event["lane"]
            assert board.property("cursor") == 1
            assert board.property("lives") == 3 - int(hit)
            assert board.property("collected") == int(not hit)

# All events passed during a stall still count, including shield depletion.
board = load(0, True)
switch(board)
switch(board)
board.setProperty("elapsed", 3200)
assert board.property("cursor") == 2 and board.property("lives") == 2
assert not board.property("shield")
assert board.property("damaged") and not board.property("discharging")
print("Passed late switches on all eight courses and skipped frames")
