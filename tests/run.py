"""Run public bit-vector tests through TinyCC and optimized checked Clang builds."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
goose = os.environ.get("GOOSE", "goose")
subprocess.run([goose, "run", "tests/main.goose", "--debug"], cwd=ROOT, check=True)
with tempfile.TemporaryDirectory() as tmp:
    source, binary = Path(tmp) / "test.c", Path(tmp) / "test"
    subprocess.run([goose, "--standalone", "--debug", "-O2", "-o", str(source), "tests/main.goose"], cwd=ROOT, check=True)
    subprocess.run(["clang", "-O3", "-march=native", "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                    str(source), "-lm", "-pthread", "-ldl", "-o", str(binary)], check=True)
    subprocess.run([str(binary)], check=True)
