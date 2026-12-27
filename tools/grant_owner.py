#!/usr/bin/env python3
"""Grant ranks and OP to the owner via RCON, then re-apply when the owner joins."""
import socket
import struct
import subprocess
import time

HOST = "127.0.0.1"
PORT = 25575
PASSWORD = "CraftArabiaRcon2026"
OWNER = "TheISDucK_YT"
LOG = "server.out"
REPORT = "setup-report.txt"

GROUPS = [
    ("owner", "100", "&c&lOWNER &r", ["*"], []),
    ("admin", "90", "&c&lADMIN &r", ["essentials.*", "worldedit.*", "worldguard.*", "coreprotect.*", "griefprevention.admin"], ["mod"]),
    ("mod", "80", "&9&lMOD &r", ["essentials.kick", "essentials.ban", "essentials.tempban", "essentials.mute", "essentials.vanish", "essentials.tp", "essentials.fly", "coreprotect.inspect", "coreprotect.rollback"], ["helper"]),
    ("helper", "70", "&b&lHELPER &r", ["essentials.kick", "essentials.vanish", "essentials.tp", "coreprotect.inspect"], ["default"]),
    ("builder", "60", "&e&lBUILDER &r", ["worldedit.*", "essentials.fly", "essentials.gamemode", "essentials.tp"], ["default"]),
    ("vip", "50", "&a&lVIP &r", ["essentials.fly", "essentials.hat", "essentials.back", "essentials.kit"], ["default"]),
]


def pack(rid, ptype, body):
    payload = struct.pack("<ii", rid, ptype) + body.encode("utf-8") + b"\x00\x00"
    return struct.pack("<i", len(payload)) + payload


class Rcon:
    def __init__(self):
        self.sock = socket.create_connection((HOST, PORT), timeout=10)
        self.sock.settimeout(5)
        self.rid = 0

    def _read(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise RuntimeError("rcon closed")
            buf += chunk
        return buf

    def _packet(self):
        (size,) = struct.unpack("<i", self._read(4))
        payload = self._read(size)
        rid, ptype = struct.unpack("<ii", payload[:8])
        return rid, ptype, payload[8:-2].decode("utf-8", "replace")

    def login(self):
        self.sock.sendall(pack(1, 3, PASSWORD))
        for _ in range(3):
            rid, ptype, _ = self._packet()
            if rid == -1:
                raise RuntimeError("rcon auth failed")
            if ptype == 2:
                return
        raise RuntimeError("rcon auth timeout")

    def cmd(self, command):
        self.rid += 1
        rid = self.rid
        self.sock.sendall(pack(rid, 2, command))
        out = ""
        while True:
            try:
                r, _, body = self._packet()
            except socket.timeout:
                break
            if r == rid:
                out += body
                break
        return out.strip()


def connect():
    deadline = time.time() + 180
    last = None
    while time.time() < deadline:
        try:
            r = Rcon()
            r.login()
            return r
        except Exception as exc:
            last = exc
            time.sleep(3)
    raise RuntimeError("could not connect to rcon: %s" % last)


def apply_all(r):
    lines = []

    def run(command):
        clean = ""
        for _ in range(8):
            out = r.cmd(command)
            clean = out.replace("\n", " ").strip()
            if "waiting for it to finish" in clean:
                time.sleep(1.0)
                continue
            break
        time.sleep(0.35)
        lines.append("> %s\n  %s" % (command, clean))
        return clean

    for name, weight, prefix, perms, parents in GROUPS:
        run("lp creategroup %s" % name)
        run("lp group %s meta setprefix %s %s" % (name, weight, prefix))
        for perm in perms:
            run("lp group %s permission set %s" % (name, perm))
        for parent in parents:
            run("lp group %s parent add %s" % (name, parent))
    run("lp group default meta setprefix 10 &7PLAYER &r")
    run("lp user %s parent set owner" % OWNER)
    run("lp user %s permission set *" % OWNER)
    run("op %s" % OWNER)
    run("lp user %s info" % OWNER)
    return lines


def write_report(lines):
    try:
        ops = open("ops.json", encoding="utf-8").read()
    except OSError:
        ops = "(missing)"
    text = time.strftime("%Y-%m-%d %H:%M:%S UTC", time.gmtime()) + "\n" + "\n".join(lines) + "\n\nops.json:\n" + ops + "\n"
    with open(REPORT, "w", encoding="utf-8") as f:
        f.write(text)

    def git(*args):
        return subprocess.run(["git", *args], capture_output=True, text=True)

    git("add", REPORT)
    git("-c", "user.name=github-actions[bot]", "-c", "user.email=41898282+github-actions[bot]@users.noreply.github.com", "commit", "-m", "Update setup report [skip ci]")
    for _ in range(5):
        git("pull", "--rebase", "origin", "main")
        res = git("push", "origin", "HEAD:main")
        if res.returncode == 0:
            return
        time.sleep(5)


def join_count():
    try:
        with open(LOG, encoding="utf-8", errors="replace") as f:
            return sum(1 for line in f if (OWNER + " joined the game") in line)
    except OSError:
        return 0


def main():
    r = connect()
    while True:
        try:
            lines = apply_all(r)
            print("\n".join(lines), flush=True)
            write_report(lines)
            break
        except Exception as exc:
            print("apply failed, retry:", exc, flush=True)
            time.sleep(5)
            try:
                r = connect()
            except Exception:
                pass
    seen = join_count()
    while True:
        time.sleep(5)
        n = join_count()
        if n > seen:
            seen = n
            time.sleep(3)
            try:
                lines = apply_all(r)
                print("\n".join(lines), flush=True)
                write_report(lines)
            except Exception as exc:
                print("reapply failed:", exc, flush=True)
                try:
                    r = connect()
                except Exception:
                    pass


if __name__ == "__main__":
    main()
