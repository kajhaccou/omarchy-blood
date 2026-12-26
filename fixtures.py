"""Differential tests against a private copy of the router."""
import argparse
import difflib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument("--reference-only", action="store_true")
options = parser.parse_args()
with tempfile.TemporaryDirectory() as root:
    directory = Path(root) / "bin"
    directory.mkdir()
    router = directory / "omarchy"
    shutil.copy(shutil.which("omarchy"), router)
    marker = Path(root) / "executed"
    env = dict(os.environ, LC_ALL="C", OMARCHY_PATH=root, OMARCHY_SYSTEM_BIN_DIR="",
               CATALOGUE_BIN=str(directory), MARKER=str(marker))

    def command(stem, header="", mode=0o755):
        path = directory / ("omarchy-" + stem)
        path.write_text('#!/bin/sh\n' + header + 'echo ran > "$MARKER"\nexit 97\n')
        path.chmod(mode)

    def check():
        def run(*argv):
            data = subprocess.check_output(argv, env=env, timeout=10)
            assert not marker.exists(), "A command was executed"
            assert data.endswith(b"\n")
            return data

        expected = run(router, "commands", "--json")
        if not options.reference_only:
            actual = run("./omarchy-commands-blood")
            if actual != expected:
                raise AssertionError("".join(difflib.unified_diff(
                    expected.decode().splitlines(True), actual.decode().splitlines(True))))
        return {row["binary"][8:]: row for row in json.loads(expected)["commands"]}

    assert check() == {}
    command("z-last", '# omarchy:group=a\n# omarchy:name=\n'
            '# omarchy:alias=discarded\n# omarchy:aliases= omarchy b | omarchy a || omarchy b \n'
            '# omarchy:examples=  one |  | two \n# omarchy:requires-sudo=true\n'
            '  # omarchy:summary="café"\\path\t✓\r\n')
    record = check()["z-last"]
    assert record["aliases"] == ["omarchy b"] * 2
    assert record["routes"] == ["omarchy a", "omarchy b", "omarchy z last"]
    assert record["examples"] == ["one", "two"] and record["requires_sudo"]
    assert record["summary"] == '"café"\\path ✓'
    command("hidden", "# omarchy:hidden=true\n")
    command("off", mode=0o644)
    (directory / "omarchy-dir").mkdir()
    command("bad", "# omarchy:summary broken\n# omarchy:unknown=x\n# omarchy:hidden=yes\n"
            "# omarchy:requires-sudo=False\n# first comment\n# second\n")
    command("empty-name-here", "true\n# omarchy:hidden=true\n")
    command("limit", "\n" * 78 + "# omarchy:summary=eighty\n# omarchy:hidden=true\n")
    command("sub", "# omarchy:subcommand=bad\n# omarchy:subcommand=a — first\n"
            "# omarchy:subcommand=b — second\n")
    command("tie", "# omarchy:group=a\n")
    rows = check()
    assert list(rows) == ["tie", "z-last", "bad", "empty-name-here", "limit", "sub"]
    assert rows["bad"]["summary"] == "first comment" and not rows["bad"]["requires_sudo"]
    assert rows["empty-name-here"]["summary"] == "Run the empty name here command"
    assert rows["limit"]["summary"] == "eighty"
    assert rows["sub"]["args"] == "a | b"
    command("sub", "# omarchy:args=changed\n# omarchy:subcommand=b — second\n")
    assert check()["sub"]["args"] == "changed"
    (directory / "omarchy-link").symlink_to("omarchy-sub")
    (directory / "omarchy-broken").symlink_to("missing")
    native = directory / "omarchy-native"
    native.write_bytes(b"\x7fELF\xff\x00\n# omarchy:hidden=true\n")
    native.chmod(0o755)
    rows = check()
    assert rows["native"]["summary"] == "Run the native command"
    assert rows["link"]["args"] == "changed" and "broken" not in rows
print("Fixtures passed", "(reference only)" if options.reference_only else "(byte comparison)")
