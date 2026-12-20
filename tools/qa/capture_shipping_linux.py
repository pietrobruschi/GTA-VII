#!/usr/bin/env python3
"""Exercise the extracted, unchanged Linux ZIP executable with real X11 keys."""
import ctypes
import ctypes.util
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
GAME = Path('/tmp/gta-final-distribution/GrandThesisAuto-Linux-x86_64/GrandThesisAuto.x86_64')
OUT = ROOT / 'artifacts/release_v1.0.0/shipping_graphical'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def window_id():
    text = subprocess.check_output(['xwininfo','-root','-tree'], text=True, errors='replace')
    matches = re.findall(r'(?m)^\s*(0x[0-9a-f]+)\s+"Grand Thesis Auto[^\n]*',text)
    return int(matches[-1],16) if matches else None


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    state = Path('/tmp/gta-shipping-graphical-state-v1.0.0')
    if state.exists():
        raise RuntimeError(f'Isolated state already exists: {state}')
    state.mkdir()
    env = os.environ.copy()
    for key, subdir in [('DATA','data'),('CONFIG','config'),('CACHE','cache')]:
        env[f'XDG_{key}_HOME']=str(state/subdir)
    log = (OUT/'shipping_run.log').open('w')
    with subprocess.Popen([str(GAME),'--quit-after','900'],cwd=GAME.parent,env=env,stdout=log,stderr=subprocess.STDOUT) as process:
        x11 = ctypes.CDLL(ctypes.util.find_library('X11'))
        xtst = ctypes.CDLL(ctypes.util.find_library('Xtst'))
        x11.XOpenDisplay.argtypes=[ctypes.c_char_p]
        x11.XOpenDisplay.restype=ctypes.c_void_p
        x11.XSetInputFocus.argtypes=[ctypes.c_void_p,ctypes.c_ulong,ctypes.c_int,ctypes.c_ulong]
        x11.XRaiseWindow.argtypes=[ctypes.c_void_p,ctypes.c_ulong]
        x11.XFlush.argtypes=[ctypes.c_void_p]
        x11.XKeysymToKeycode.argtypes=[ctypes.c_void_p,ctypes.c_ulong]
        x11.XKeysymToKeycode.restype=ctypes.c_uint
        xtst.XTestFakeKeyEvent.argtypes=[ctypes.c_void_p,ctypes.c_uint,ctypes.c_int,ctypes.c_ulong]
        display=x11.XOpenDisplay(None)
        if not display:
            raise RuntimeError('No X11 display')
        deadline=time.monotonic()+15
        wid=None
        while time.monotonic()<deadline and process.poll() is None:
            wid=window_id()
            if wid:
                break
            time.sleep(.25)
        if not wid:
            raise RuntimeError('Shipping window did not appear')
        x11.XRaiseWindow(display,wid)
        x11.XSetInputFocus(display,wid,2,0)
        x11.XFlush(display)
        time.sleep(1.0)
        def capture(name):
            path=OUT/(name+'.png')
            subprocess.check_call(['import','-window',hex(wid),'-silent',str(path)])
            return {'path':str(path.relative_to(ROOT)),'bytes':path.stat().st_size,'sha256':sha(path)}
        screens=[capture('01_shipping_menu')]
        def enter():
            code=x11.XKeysymToKeycode(display,0xff0d)
            xtst.XTestFakeKeyEvent(display,code,1,0)
            x11.XFlush(display)
            time.sleep(.12)
            xtst.XTestFakeKeyEvent(display,code,0,0)
            x11.XFlush(display)
        enter()
        time.sleep(.7)
        screens.append(capture('02_shipping_instructions'))
        enter()
        time.sleep(.7)
        screens.append(capture('03_shipping_wimbledon'))
        remaining=30
        try:
            exit_code=process.wait(timeout=remaining)
        except subprocess.TimeoutExpired:
            process.terminate()
            process.wait(timeout=5)
            raise RuntimeError('Shipping release did not obey --quit-after')
        x11.XCloseDisplay.argtypes=[ctypes.c_void_p]
        x11.XCloseDisplay(display)
    log.close()
    report={'binary':str(GAME),'binary_sha256':sha(GAME),'exit_code':exit_code,
            'display':os.environ.get('DISPLAY'),'screenshots':screens,
            'menu_instructions_splash_changed':len({s['sha256'] for s in screens})==3,
            'source_project_cwd_used':False}
    (OUT/'report.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))
    if exit_code or not report['menu_instructions_splash_changed']:
        sys.exit(1)


if __name__=='__main__':
    try:
        main()
    except (OSError,ValueError,RuntimeError,subprocess.CalledProcessError) as error:
        print(error,file=sys.stderr)
        sys.exit(1)
