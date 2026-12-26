"""Compare complete ordered COMPREPLY arrays and Bash return codes."""
from pathlib import Path
import os
import subprocess
import sys
import tempfile

def check(*words):
    def run(script):
        return subprocess.check_output(["bash", "query.sh", script, "1", *words], timeout=10)
    expected, actual = map(run, sys.argv[1:])
    if actual != expected:
        raise AssertionError((words, expected, actual))
    return expected.split(b"\0")[2:-1]

for words in [("",), ("s",), ("mo",), ("snapshot", ""), ("snapshot", "r"),
              ("models", ""), ("models", "u"), ("models", "use", ""),
              ("commands", "--"), ("commands", "--all", "--"), ("install", ""),
              ("plugin", ""), ("screenshot", ""), ("reboot", ""), ("nosuch", "")]:
    replies = check(*words)
    if not words[-1] and len(words) <= 2 and words[0] in ("", "models", "snapshot"):
        assert replies
        print("omarchy", *words, len(replies), "suggestions")
print("15 installed completion cases passed")

for words in [("",), ("s",), ("mo",), ("snapshot", ""), ("snapshot", "r"),
              ("models", ""), ("models", "u")]:
    expected = check(*words)
    actual = subprocess.check_output(["./scan", *words]).splitlines()
    assert expected == actual, (words, expected, actual)
    mapped = subprocess.check_output(["bash", "query.sh", "standalone.bash", "1", *words])
    assert mapped.split(b"\0")[2:-1] == expected
print("Standalone Blood passed 7 ordered comparisons")

with tempfile.TemporaryDirectory() as root:
    directory = Path(root)
    os.environ["PATH"] = root + ":" + os.environ["PATH"]
    marker = directory / "executed"
    def command(name, header="", mode=0o755):
        path = directory / name
        path.write_text(f"#!/bin/bash\n{header}\ntouch {marker}\nexit 97\n")
        path.chmod(mode)
    command("omarchy")
    command("omarchy-test-alpha", "# omarchy:group=new\n# omarchy:name=one two\n"
            "# omarchy:aliases=omarchy other | omarchy alias\n# omarchy:args=on | off")
    command("omarchy-test-beta", "true\n# omarchy:hidden=true")
    command("omarchy-test-no", mode=0o644)
    command("omarchy-test-z", "# omarchy:name=\n# omarchy:alias=omarchy alt")
    (directory / "omarchy-test-link").symlink_to("omarchy-test-z")
    (directory / "omarchy-test-broken").symlink_to("missing")
    assert check("test", "") == [b"alpha", b"link", b"z"]
    assert b"other" in check("")
    assert check("new", "one", "") == [b"two"]
    assert check("alias", "") == [b"on", b"off"]
    command("omarchy-test-alpha", "# omarchy:hidden=true")
    assert b"alpha" not in check("test", "")
    assert not marker.exists()
print("Synthetic cases passed")
