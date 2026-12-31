#!/usr/bin/env python3
"""Virtual keyboard, mouse and tablet for the seat test.

Creates three uinput devices and then obeys one command per line read from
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
print("devices:", keyboard.device.path, mouse.device.path, tablet.device.path, flush=True)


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
