#!/usr/bin/env python3
import glob
import os
import subprocess
import time

def find_lis2hh12():
    for d in glob.glob("/sys/bus/iio/devices/iio:device*"):
        nf = os.path.join(d, "name")
        if os.path.exists(nf) and open(nf).read().strip() == "lis2hh12":
            return d
    return None

def main():
    dev = find_lis2hh12()
    if not dev:
        raise SystemExit("lis2hh12 not found")

    def read_axis(axis):
        return int(open(os.path.join(dev, f"in_accel_{axis}_raw")).read().strip())

    current = None
    last_cand = None
    count = 0

    while True:
        try:
            x = read_axis("x")
            y = read_axis("y")
            ax, ay = abs(x), abs(y)
            cand = None
            if max(ax, ay) > 8000:
                if ay > ax * 1.4:
                    cand = "normal" if y < 0 else "inverted"
                elif ax > ay * 1.4:
                    cand = "right" if x > 0 else "left"
            if cand and cand != current:
                if cand == last_cand:
                    count += 1
                else:
                    last_cand = cand
                    count = 1
                if count >= 2:
                    subprocess.run(["/usr/local/bin/t385-rotate", cand])
                    current = cand
                    count = 0
        except Exception:
            pass
        time.sleep(0.6)

if __name__ == "__main__":
    main()
