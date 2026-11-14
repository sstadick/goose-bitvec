"""Run checked bit-vector tests and checkfree caller/diagnostic regressions."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
goose = os.environ.get("GOOSE", "goose")
with tempfile.TemporaryDirectory() as tmp:
    source, binary = Path(tmp) / "test.c", Path(tmp) / "test"
    for entry in ("tests/main.goose", "tests/checkfree.goose"):
        subprocess.run([goose, "run", entry, "--debug"], cwd=ROOT, check=True)
        subprocess.run([goose, "--standalone", "--debug", "-O2", "-o", str(source), entry], cwd=ROOT, check=True)
        subprocess.run(["clang", "-O3", "-march=native", "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                        str(source), "-lm", "-pthread", "-ldl", "-o", str(binary)], check=True)
        subprocess.run([str(binary)], check=True)

# Retained checks in callbacks must be rejected through unannotated callees,
# with a diagnostic identifying both the call chain and the original access.
rejected = "tests/checkfree_rejected.goose"
for flags in ([], ["--debug"]):
    result = subprocess.run([goose, "check", rejected, "--diagnostics", "json", *flags],
                            cwd=ROOT, text=True, capture_output=True)
    assert result.returncode != 0, "checkfree accepted an unproven callback access"
    diagnostics = json.loads(result.stdout)
    assert any(d["severity"] == "error"
               and all(part in d["message"] for part in
                       ("checkfree fn checked_gather", "calls gather", "calls bitvec::ones", "keeps a bounds check"))
               and d["file"] == rejected
               and "values[i]" in (ROOT / rejected).read_text().splitlines()[d["line"] - 1]
               for d in diagnostics), result.stdout + result.stderr

result = subprocess.run([goose, "check", "tests/checkfree.goose", "--no-bce", "--diagnostics", "json"],
                        cwd=ROOT, text=True, capture_output=True, check=True)
assert any(d["severity"] == "warning" and "checkfree is not verified under --no-bce" in d["message"]
           for d in json.loads(result.stdout)), result.stdout + result.stderr
print("PASS: checkfree callback rejection and --no-bce warning")
