# SPDX-License-Identifier: AGPL-3.0-only
"""Read limits via the user's existing tools. Only selected numeric fields leave this process."""

import concurrent.futures
import datetime
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

home = Path.home()
root = Path(__file__).resolve().parent
os.environ["PATH"] = (
    f"{home}/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin"
)


def run(argv, data, timeout=18):
    p = subprocess.Popen(
        argv, stdin=-1, stdout=-1, stderr=subprocess.DEVNULL, cwd="/tmp", text=True
    )
    try:
        return p.communicate(data, timeout=timeout)[0]
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()


def codex():
    messages = [
        {
            "id": 1,
            "method": "initialize",
            "params": {"clientInfo": {"name": "quotabar", "version": "1.0"}},
        },
        {"method": "initialized"},
        {"id": 2, "method": "account/rateLimits/read", "params": {}},
    ]
    p = subprocess.Popen(
        ["codex", "app-server"],
        stdin=-1,
        stdout=-1,
        stderr=subprocess.DEVNULL,
        cwd="/tmp",
        text=True,
    )
    import threading

    timer = threading.Timer(18, p.kill)
    timer.start()
    try:
        for msg in messages:
            p.stdin.write(json.dumps(msg) + "\n")
            p.stdin.flush()
            if "id" not in msg:
                continue
            while True:
                reply = json.loads(p.stdout.readline())
                if reply.get("id") == msg["id"]:
                    break
        d = reply["result"]["rateLimits"]
        rows = []
        for period in ("primary", "secondary"):
            w = d.get(period)
            if not w:
                continue
            n = w["windowDurationMins"]
            label = {10080: "Settimana", 300: "Sessione · 5 ore", 1440: "Giorno"}.get(
                n, f"{n} min"
            )
            rows.append(
                {"label": label, "pct": w["usedPercent"], "reset": w.get("resetsAt")}
            )
        if not rows:
            raise ValueError()
        balance = (d.get("credits") or {}).get("balance")
        return {
            "plan": (d.get("planType") or "").capitalize(),
            "rows": rows,
            "stamp": time.time(),
            "credits": float(balance) if balance is not None else None,
        }
    finally:
        timer.cancel()
        p.terminate()
        try:
            p.wait(timeout=2)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()


def cached_command():
    # Support installations where Claude Code starts ccstatusline via npx.
    for package in (home / ".npm/_npx").glob("*/node_modules/ccstatusline"):
        try:
            info = json.loads((package / "package.json").read_text())
        except (OSError, ValueError):
            continue
        if info.get("name") == "ccstatusline" and info.get("version") == "2.2.34":
            return ["node", str(package / "dist/ccstatusline.js")]
    raise FileNotFoundError("Install ccstatusline on PATH")


def claude():
    # Use the status-line tool already configured for this account. Never read credentials.
    native = shutil.which("ccstatusline")
    cmd = [native] if native else cached_command()
    fake = {
        "session_id": "quota-bar",
        "model": {"id": "claude", "display_name": "Claude"},
        "cwd": "/tmp",
        "workspace": {"current_dir": "/tmp"},
        "transcript_path": "/dev/null",
    }
    result = run(cmd + ["--config", str(root / "usage.json")], json.dumps(fake) + "\n")
    m = re.search(r"Weekly:\s*([\d.]+)%", result)
    if not m:
        raise ValueError()
    paths = sorted(
        (home / ".cache/ccstatusline").glob("usage-*.json"),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    matches = []
    for path in paths:
        try:
            cache = json.loads(path.read_text())
        except (OSError, ValueError):
            continue
        if (
            cache.get("weeklyUsage") is not None
            and abs(cache["weeklyUsage"] - float(m[1])) <= 0.06
        ):
            matches.append((cache, path.stat().st_mtime))
    if len(matches) != 1:
        # Do not mix account-specific reset times or balances.
        return {
            "plan": "",
            "rows": [{"label": "Settimana", "pct": float(m[1]), "reset": None}],
            "stamp": time.time(),
        }
    d, stamp = matches[0]

    def parse(key):
        x = d.get(key + "ResetAt")
        return (
            datetime.datetime.fromisoformat(x.replace("Z", "+00:00")).timestamp()
            if x
            else None
        )

    rows = []
    for key, label in [
        ("session", "Sessione · 5 ore"),
        ("weekly", "Settimana"),
        ("fable", "Settimana · Fable"),
    ]:
        val = d.get(key + "Usage")
        if val is not None and (key != "fable" or parse(key)):
            rows.append({"label": label, "pct": val, "reset": parse(key)})
    try:
        auth = json.loads(run(["claude", "auth", "status", "--json"], "", 6))
        plan = (auth.get("subscriptionType") or "").capitalize()
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        AttributeError,
        subprocess.SubprocessError,
    ):
        plan = ""
    return {"plan": plan, "rows": rows, "stamp": stamp}


if __name__ == "__main__":
    with concurrent.futures.ThreadPoolExecutor() as pool:
        jobs = {n: pool.submit(fn) for n, fn in [("claude", claude), ("codex", codex)]}
        data = {}
        for n, job in jobs.items():
            try:
                data[n] = job.result()
            except (
                OSError,
                ValueError,
                KeyError,
                TypeError,
                AttributeError,
                subprocess.SubprocessError,
            ):
                data[n] = None
        print(json.dumps(data))
