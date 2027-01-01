#!/usr/bin/env python3
"""Virtual keyboard, mouse, tablet and touch pad for the seat test.

Creates four uinput devices and then obeys one command per line read from
the named pipe given as the only argument:

    move DX DY          move the mouse by this much (relative)
    at X Y W H          put the tablet pointer at X,Y on a W x H screen
    press BUTTON        left, right or middle button down (tablet)
    release BUTTON
    click BUTTON
    down KEY            KEY is a kernel key name without KEY_, e.g. LEFTALT
    up KEY
    tap KEY...          press and let go of each key in turn
    chord KEY...        hold the keys in order, then let go in reverse
    fingers DY [STEPS]  two fingers on the touch pad, moved DY units down the
                        pad (a unit is a twelfth of a millimetre), then lifted
    fingertap           one finger put down on the touch pad and lifted at once
    quit
"""
import sys
import time

from evdev import AbsInfo, UInput, ecodes as e

RANGE = 32767
BUTTONS = {"left": e.BTN_LEFT, "right": e.BTN_RIGHT, "middle": e.BTN_MIDDLE}

keyboard = UInput({e.EV_KEY: list(range(e.KEY_ESC, e.KEY_F12 + 1)) + [e.KEY_LEFTMETA]},
                  name="Win31DE test keyboard")
mouse = UInput({e.EV_KEY: list(BUTTONS.values()), e.EV_REL: [e.REL_X, e.REL_Y, e.REL_WHEEL]},
               name="Win31DE test mouse")
tablet = UInput({e.EV_KEY: list(BUTTONS.values()),
                 e.EV_ABS: [(e.ABS_X, AbsInfo(0, 0, RANGE, 0, 0, 0)),
                            (e.ABS_Y, AbsInfo(0, 0, RANGE, 0, 0, 0))]},
                name="Win31DE test tablet")
# A 100 x 67 mm pad that is pressed to click, as on a laptop.
PAD_W, PAD_H, PAD_RES = 1200, 800, 12
touchpad = UInput({e.EV_KEY: [e.BTN_LEFT, e.BTN_TOOL_FINGER, e.BTN_TOUCH, e.BTN_TOOL_DOUBLETAP,
                              e.BTN_TOOL_TRIPLETAP],
                   e.EV_ABS: [(e.ABS_X, AbsInfo(0, 0, PAD_W, 0, 0, PAD_RES)),
                              (e.ABS_Y, AbsInfo(0, 0, PAD_H, 0, 0, PAD_RES)),
                              (e.ABS_MT_SLOT, AbsInfo(0, 0, 4, 0, 0, 0)),
                              (e.ABS_MT_TRACKING_ID, AbsInfo(0, 0, 65535, 0, 0, 0)),
                              (e.ABS_MT_POSITION_X, AbsInfo(0, 0, PAD_W, 0, 0, PAD_RES)),
                              (e.ABS_MT_POSITION_Y, AbsInfo(0, 0, PAD_H, 0, 0, PAD_RES))]},
                  name="Win31DE test touchpad",
                  input_props=[e.INPUT_PROP_POINTER, e.INPUT_PROP_BUTTONPAD])
print("devices:", keyboard.device.path, mouse.device.path, tablet.device.path, touchpad.device.path, flush=True)
tracking = 0


def fingers_down(points):
    """Puts a finger down at each point; the first is also the single-touch position."""
    global tracking
    for slot, (x, y) in enumerate(points):
        tracking += 1
        touchpad.write(e.EV_ABS, e.ABS_MT_SLOT, slot)
        touchpad.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, tracking)
        touchpad.write(e.EV_ABS, e.ABS_MT_POSITION_X, x)
        touchpad.write(e.EV_ABS, e.ABS_MT_POSITION_Y, y)
    touchpad.write(e.EV_ABS, e.ABS_X, points[0][0])
    touchpad.write(e.EV_ABS, e.ABS_Y, points[0][1])
    touchpad.write(e.EV_KEY, e.BTN_TOUCH, 1)
    touchpad.write(e.EV_KEY, e.BTN_TOOL_DOUBLETAP if len(points) == 2 else e.BTN_TOOL_FINGER, 1)
    touchpad.syn()


def fingers_to(points):
    for slot, (x, y) in enumerate(points):
        touchpad.write(e.EV_ABS, e.ABS_MT_SLOT, slot)
        touchpad.write(e.EV_ABS, e.ABS_MT_POSITION_X, x)
        touchpad.write(e.EV_ABS, e.ABS_MT_POSITION_Y, y)
    touchpad.write(e.EV_ABS, e.ABS_X, points[0][0])
    touchpad.write(e.EV_ABS, e.ABS_Y, points[0][1])
    touchpad.syn()


def fingers_up(count):
    for slot in range(count):
        touchpad.write(e.EV_ABS, e.ABS_MT_SLOT, slot)
        touchpad.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, -1)
    touchpad.write(e.EV_KEY, e.BTN_TOUCH, 0)
    touchpad.write(e.EV_KEY, e.BTN_TOOL_DOUBLETAP if count == 2 else e.BTN_TOOL_FINGER, 0)
    touchpad.syn()


def key(name, value):
    keyboard.write(e.EV_KEY, e.ecodes["KEY_" + name.upper()], value)
    keyboard.syn()
    time.sleep(0.03)


def button(name, value):
    tablet.write(e.EV_KEY, BUTTONS[name], value)
    tablet.syn()
    time.sleep(0.05)


while True:
    with open(sys.argv[1]) as pipe:
        for line in pipe:
            words = line.split()
            if not words:
                continue
            command, arguments = words[0], words[1:]
            if command == "quit":
                sys.exit(0)
            elif command == "move":
                dx, dy = int(arguments[0]), int(arguments[1])
                steps = max(abs(dx), abs(dy), 1)
                for i in range(steps):
                    mouse.write(e.EV_REL, e.REL_X, (dx * (i + 1)) // steps - (dx * i) // steps)
                    mouse.write(e.EV_REL, e.REL_Y, (dy * (i + 1)) // steps - (dy * i) // steps)
                    mouse.syn()
                    time.sleep(0.004)
            elif command == "at":
                x, y, w, h = (int(a) for a in arguments)
                # Aim at the middle of the pixel so rounding cannot land on its neighbour.
                tablet.write(e.EV_ABS, e.ABS_X, int((x + 0.5) * (RANGE + 1) / w))
                tablet.write(e.EV_ABS, e.ABS_Y, int((y + 0.5) * (RANGE + 1) / h))
                tablet.syn()
                time.sleep(0.05)
            elif command == "press":
                button(arguments[0], 1)
            elif command == "release":
                button(arguments[0], 0)
            elif command == "click":
                button(arguments[0], 1)
                button(arguments[0], 0)
            elif command == "dclick":
                for _ in range(2):
                    button(arguments[0], 1)
                    button(arguments[0], 0)
                    time.sleep(0.08)
            elif command == "wheel":
                # Notches of the wheel: positive is away from the hand.
                notches = int(arguments[0])
                for _ in range(abs(notches)):
                    mouse.write(e.EV_REL, e.REL_WHEEL, 1 if notches > 0 else -1)
                    mouse.syn()
                    time.sleep(0.05)
            elif command == "fingers":
                distance = int(arguments[0])
                steps = int(arguments[1]) if len(arguments) > 1 else max(abs(distance) // 4, 1)
                start = 200 if distance > 0 else 600
                fingers_down([(450, start), (700, start)])
                time.sleep(0.03)
                for i in range(1, steps + 1):
                    y = start + distance * i // steps
                    fingers_to([(450, y), (700, y)])
                    time.sleep(0.012)
                time.sleep(0.05)
                fingers_up(2)
                time.sleep(0.3)
            elif command == "fingertap":
                fingers_down([(600, 400)])
                time.sleep(0.04)
                fingers_up(1)
                time.sleep(0.4)
            elif command == "down":
                key(arguments[0], 1)
            elif command == "up":
                key(arguments[0], 0)
            elif command == "tap":
                for name in arguments:
                    key(name, 1)
                    key(name, 0)
            elif command == "chord":
                for name in arguments:
                    key(name, 1)
                for name in reversed(arguments):
                    key(name, 0)
            print("did:", line.strip(), flush=True)
