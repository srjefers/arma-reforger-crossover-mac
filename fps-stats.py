#!/usr/bin/env python3
"""fps-stats.py — summarises the -logStats lines of an Arma Reforger console.log.

Usage:
  ./fps-stats.py                 # the most recent session of the bottle in config.sh
  ./fps-stats.py PATH            # a console.log or a logs_<date> folder
  ./fps-stats.py -v [PATH]       # also list every sample
  ./fps-stats.py --from 17:40:00 --to 17:45:00 [PATH]

Each -logStats sample covers the interval before it (10 s with -logStats 10000) and they all last
the same, so the arithmetic mean of their FPS equals total frames / total time.

A sample is marked as "loading" and left out of the clean figures if a world load happened in its
interval or if its worst frame lasted 1 s or more (loading screens, shader compilation).
"""
import argparse
import glob
import os
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def bottle_logs():
    """The game's log folder in the bottle named in config.sh."""
    conf = os.path.join(HERE, "config.sh")
    bottle = None
    if os.path.isfile(conf):
        with open(conf) as f:
            for line in f:
                m = re.match(r'\s*BOTTLE="(.*)"\s*$', line)
                if m:
                    bottle = m.group(1)
    if not bottle:
        sys.exit("Cannot tell which bottle to use: BOTTLE is missing in config.sh. Pass the path of a console.log.")
    return os.path.expanduser(
        "~/Library/Application Support/CrossOver/Bottles/" + bottle +
        "/drive_c/users/crossover/Documents/My Games/ArmaReforger/logs"
    )


TS = r"^(\d\d):(\d\d):(\d\d)\.(\d+)"
RE_FPS = re.compile(
    TS + r".*?FPS: ([\d.]+), frame time \(avg: ([\d.]+) ms, min: ([\d.]+) ms, max: ([\d.]+) ms, "
    r"mean: ([\d.]+) ms, median: ([\d.]+) ms\), Mem: (\d+) kB, Player: (\d+), AI: (\d+)"
)
RE_WORLD = re.compile(TS + r".*Entities load '([^']+)'")
RE_CLI = re.compile(r"CLI Params:.*-logStats (\d+)")
RE_BACKBUF = re.compile(r"Back buffer width x height: (\d+)x(\d+)")
STALL_MS = 1000.0


def secs(m):
    return int(m.group(1)) * 3600 + int(m.group(2)) * 60 + int(m.group(3)) + float("0." + m.group(4))


def hms(t):
    t = int(t)
    return "%02d:%02d:%02d" % (t // 3600, t // 60 % 60, t % 60)


def parse_hms(s):
    h, m, sec = s.split(":")
    return int(h) * 3600 + int(m) * 60 + float(sec)


def find_log(path):
    if path is None:
        logs = bottle_logs()
        dirs = sorted(glob.glob(os.path.join(logs, "logs_*")))
        if not dirs:
            sys.exit("No logs_* folders in " + logs)
        path = dirs[-1]
    if os.path.isdir(path):
        path = os.path.join(path, "console.log")
    if not os.path.isfile(path):
        sys.exit("Not found: " + path)
    return path


def short_world(w):
    return w.split("/")[-1].replace(".ent", "")


def summarize(samples):
    fps = [s["fps"] for s in samples]
    return {
        "n": len(samples),
        "avg": statistics.mean(fps),
        "min": min(fps),
        "max": max(fps),
        "med_frame": statistics.median(s["median"] for s in samples),
        "worst": max(s["max"] for s in samples),
    }


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("path", nargs="?", help="a console.log or a logs_<date> folder")
    ap.add_argument("-v", action="store_true", help="list every sample")
    ap.add_argument("--from", dest="since", metavar="HH:MM:SS", help="drop earlier samples")
    ap.add_argument("--to", dest="until", metavar="HH:MM:SS", help="drop later samples")
    a = ap.parse_args()

    path = find_log(a.path)
    interval = 10.0
    backbuf = []
    world, world_t = "(start)", None
    loads = []  # (t, world)
    samples = []
    with open(path, errors="replace") as f:
        for line in f:
            m = RE_CLI.search(line)
            if m:
                interval = int(m.group(1)) / 1000.0
            m = RE_BACKBUF.search(line)
            if m:
                res = "%sx%s" % (m.group(1), m.group(2))
                if not backbuf or backbuf[-1] != res:
                    backbuf.append(res)
            m = RE_WORLD.search(line)
            if m:
                w = short_world(m.group(5))
                t = secs(m)
                if w != world or world_t is None or t - world_t > 5:
                    loads.append((t, w))
                world, world_t = w, t
                continue
            m = RE_FPS.search(line)
            if m:
                t = secs(m)
                s = {
                    "t": t,
                    "fps": float(m.group(5)),
                    "avg": float(m.group(6)),
                    "max": float(m.group(8)),
                    "median": float(m.group(10)),
                    "mem_kb": int(m.group(11)),
                    "ai": int(m.group(13)),
                    "world": world,
                }
                s["load"] = any(t - interval <= lt <= t for lt, _ in loads) or s["max"] >= STALL_MS
                samples.append(s)

    if a.since:
        samples = [s for s in samples if s["t"] >= parse_hms(a.since)]
    if a.until:
        samples = [s for s in samples if s["t"] <= parse_hms(a.until)]

    home = os.path.expanduser("~")
    shown = "~" + path[len(home):] if path.startswith(home + os.sep) else path
    print("Log:     " + shown)
    print("Window:  " + (", ".join(backbuf) if backbuf else "?") + " (back buffer)")
    print("Samples: %d, one every %g s" % (len(samples), interval))
    if not samples:
        print("No -logStats lines in the requested range.")
        return

    if a.v:
        print()
        print("time      FPS    median   worst frame  AI   world")
        for s in samples:
            print("%s  %5.1f  %5.1f ms  %9.1f ms  %3d  %s%s" % (
                hms(s["t"]), s["fps"], s["median"], s["max"], s["ai"], s["world"],
                "  [loading]" if s["load"] else ""))

    print()
    print("%-22s %8s %8s %8s %8s %10s %11s" % (
        "world", "samples", "avg FPS", "min FPS", "max FPS", "med frame", "worst frame"))
    order = []
    for s in samples:
        if s["world"] not in order:
            order.append(s["world"])
    for w in order:
        clean = [s for s in samples if s["world"] == w and not s["load"]]
        excl = sum(1 for s in samples if s["world"] == w and s["load"])
        if not clean:
            print("%-22s %8s  (loading samples only: %d)" % (w, 0, excl))
            continue
        r = summarize(clean)
        print("%-22s %8d %8.1f %8.1f %8.1f %7.1f ms %8.1f ms%s" % (
            w, r["n"], r["avg"], r["min"], r["max"], r["med_frame"], r["worst"],
            "   (+%d loading samples excluded)" % excl if excl else ""))
    print()
    print("avg FPS = mean of the samples; min FPS = the worst %g s sample;" % interval)
    print("med frame = median of the sample medians; worst frame = the slowest frame in the stretch.")


if __name__ == "__main__":
    main()
