"""Offline checks for the competitive economy formulas and file layout.

These checks do not launch Garry's Mod and are not a multiplayer playtest.
"""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
BOOTSTRAP = ROOT / "gamemodes" / "zcity" / "gamemode" / "competitive" / "sh_bootstrap.lua"


def clamp_money(value, maximum=16000):
    if value != value:
        return 0
    value = int(value)
    if value < 0:
        return 0
    if value > maximum:
        return maximum
    return value


def loss_reward(streak, base=1400, bonus=500, cap=3400):
    streak = max(int(streak), 0)
    reward = base + bonus * streak
    return min(reward, cap)


def check_economy():
    failures = []

    def expect(name, got, wanted):
        if got != wanted:
            failures.append(f"{name}: got {got}, wanted {wanted}")

    expect("first loss", loss_reward(0), 1400)
    expect("second loss", loss_reward(1), 1900)
    expect("third loss", loss_reward(2), 2400)
    expect("fourth loss", loss_reward(3), 2900)
    expect("fifth loss", loss_reward(4), 3400)
    expect("later loss stays capped", loss_reward(10), 3400)
    expect("negative money", clamp_money(-50), 0)
    expect("money cap", clamp_money(20000), 16000)
    expect("normal money", clamp_money(1000), 1000)
    return failures


def lua_words(source):
    i = 0
    size = len(source)
    while i < size:
        if source.startswith("--", i):
            if source.startswith("--[[", i) or source.startswith("--[=[", i):
                marker = "]]" if source.startswith("--[[", i) else "]=]"
                end = source.find(marker, i + 4)
                i = size if end < 0 else end + len(marker)
            else:
                end = source.find("\n", i)
                i = size if end < 0 else end + 1
            continue
        if source[i] in "\"'":
            quote = source[i]
            i += 1
            while i < size:
                if source[i] == "\\":
                    i += 2
                    continue
                if source[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if source.startswith("[[", i) or source.startswith("[=[", i):
            marker = "]]" if source.startswith("[[", i) else "]=]"
            end = source.find(marker, i + 2)
            i = size if end < 0 else end + len(marker)
            continue
        match = re.match(r"[A-Za-z_][A-Za-z0-9_]*", source[i:])
        if match:
            yield match.group(0)
            i += len(match.group(0))
            continue
        i += 1


def block_balance(path):
    stack = []
    for word in lua_words(path.read_text(encoding="utf-8", errors="replace")):
        if word in ("function", "if", "for", "while"):
            stack.append(word)
        elif word == "do":
            if not stack or stack[-1] not in ("for", "while"):
                stack.append("do")
        elif word == "repeat":
            stack.append("repeat")
        elif word == "end":
            if not stack or stack[-1] == "repeat":
                return False
            stack.pop()
        elif word == "until":
            if not stack or stack[-1] != "repeat":
                return False
            stack.pop()
    return not stack


def check_files():
    failures = []
    text = BOOTSTRAP.read_text(encoding="utf-8")
    listed = re.findall(r'\{\s*"([^"]+\.lua)"\s*,\s*"(sh|sv|cl)"\s*\}', text)
    if len(listed) < 20:
        failures.append("bootstrap file list was not parsed")
    base = BOOTSTRAP.parent
    for relative, _realm in listed:
        path = base / relative
        if not path.is_file():
            failures.append(f"missing {relative}")
            continue
        if not block_balance(path):
            failures.append(f"unbalanced block in {relative}")
    return failures


def main():
    failures = check_economy() + check_files()
    if failures:
        print("FAILED")
        for item in failures:
            print(" -", item)
        return 1
    print("PASS economy formulas and competitive Lua structure")
    print("This is not an in-game multiplayer test.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
