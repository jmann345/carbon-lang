#!/usr/bin/env python3
"""Compare callback bytes and parse status for the default inih file API."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import hashlib
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PINS = {
    "ini.c": "817eb7cc6c7854dc0e619c6a9c79ec27e46256aeeba1e279f0b7f647d8ca9aba",
    "ini.h": "db3995229183d50d42cb675bf048f04525aed857fe3e4e39a54a1d7dd2f0f2e9",
    "LICENSE.txt": (
        "9ae3b39e83e9158e44b67733baa3bb2d84e80efdcfb14a5820210a42c7abdf7f"
    ),
}


def sample(label, data, status, *events):
    expected = bytearray()
    for section, name, value in events:
        for field in (section, name, value):
            expected.extend(b"%d:" % len(field) + field)
        expected.extend(b"\n")
    expected.extend(b"#%d/%d\n" % (status, len(events)))
    return label, data, bytes(expected)


def cases():
    def kv(k, v):
        return b"", k, v

    bom = b"\xef\xbb\xbf"
    for n in (1, 2, 3):
        key = b"k" if n == 3 else bom[:n] + b"k"
        yield sample(f"bom-{n}", bom[:n] + b"k=v", 0, kv(key, b"v"))
    yield sample("late-bom", b"\n" + bom + b"k=v", 0, kv(bom + b"k", b"v"))
    yield sample("nul-bom", bom[:2] + b"\0\xbfk=v\nq=w", 1, kv(b"q", b"w"))
    high = bytes(range(128, 256))
    yield sample("all-high", b"\xff=" + high + b" ; end", 0, kv(b"\xff", high))

    # UTF-8 can be split at either 49-byte limit or by the line buffer.
    mark = b"\xf0\x9f\x8c\x8d"
    for split in (1, 2, 3):
        section = b"s" * (49 - split) + mark
        key = b"k" * (49 - split) + mark
        data = b"[" + section + b"]\n" + key + b"=x\n  y"
        yield sample(
            f"utf-{split}",
            data,
            0,
            (section[:49], key[:49], b"x"),
            (section[:49], key[:49], b"y"),
        )
        value = b"a" * (197 - split) + mark
        yield sample(
            f"line-utf-{split}", b"k=" + value, 1, kv(b"k", value[:197])
        )

    # Body includes indentation. LF, CRLF and EOF consume different space.
    for size in (197, 198, 199, 200):
        for ending, suffix in (("lf", b"\n"), ("crlf", b"\r\n"), ("eof", b"")):
            data = b"k=v\n " + b"x" * (size - 1) + suffix
            status = 2 if size + len(suffix) > 199 else 0
            yield sample(
                f"cont-{size}-{ending}",
                data,
                status,
                kv(b"k", b"v"),
                kv(b"k", b"x" * min(size - 1, 198)),
            )

    # NUL hides bytes from strlen, including the newline in a discard chunk.
    end = kv(b"end", b"1")
    yield sample(
        "nul-first-read",
        b"k=A\0" + b"x" * 195 + b"end=1\n",
        0,
        kv(b"k", b"A"),
        end,
    )
    full = b"k=" + b"a" * 197
    first = kv(b"k", b"a" * 197)
    for n in (0, 13, 14, 15):
        data = full + b"x" * n + b"\0\nmid=2\nend=1\n"
        middle = [kv(b"mid", b"2")] if n == 14 else []
        yield sample(f"nul-discard-{n}", data, 1, first, *middle, end)
    yield sample(
        "skip-after-error", b"bad\n" + full + b"leak=2\nend=1", 1, first, end
    )
    yield sample(
        "reject-initial",
        b"reject=x\n  keep\nbad\nend=1",
        1,
        kv(b"reject", b"x"),
        kv(b"reject", b"keep"),
        end,
    )
    yield sample(
        "reject-cont",
        b"k=v\n  deny ; stop\n  keep\nend=1",
        2,
        kv(b"k", b"v"),
        kv(b"k", b"deny"),
        kv(b"k", b"keep"),
        end,
    )
    yield sample("empty-name", b"=x\n  end=1", 0, kv(b"", b"x"), end)


def build(driver, upstream, directory):
    def run(*args):
        subprocess.run([driver, *args], cwd=directory, check=True, timeout=180)

    if upstream is not None:
        for name, digest in PINS.items():
            data = (upstream / name).read_bytes()
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(f"Unexpected upstream {name}")
            (directory / name).write_bytes(data)
        shutil.copyfile(HERE / "trace_test.c", directory / "trace.c")
        run(
            "clang", "--", "-std=c11", "-O1", "ini.c", "trace.c", "-o", "native"
        )
        yield "native"

    shutil.copyfile(HERE / "trace_test.carbon", directory / "main.carbon")
    shutil.copyfile(HERE / "parser.carbon", directory / "parser.carbon")
    for mode in ("default", "none", "speed"):
        flags = [] if mode == "default" else ["--optimize=" + mode]
        for unit, other in (("parser", "main"), ("main", "parser")):
            run(
                "compile",
                "--verify-llvm-ir",
                *flags,
                "--output=" + unit + ".o",
                "--output-last-input-only",
                other + ".carbon",
                unit + ".carbon",
            )
        run("link", "--output=" + mode, "parser.o", "main.o")
        yield mode


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--carbon", required=True, type=Path)
    group = cli.add_mutually_exclusive_group(required=True)
    group.add_argument(
        "--upstream", type=Path, help="CI checkout of the pinned inih"
    )
    group.add_argument(
        "--carbon-only",
        action="store_true",
        help="Use just the expected traces",
    )
    cli.add_argument(
        "--memcheck",
        action="store_true",
        help="Run every parser case under Valgrind Memcheck",
    )
    args = cli.parse_args()
    os.environ["LC_ALL"] = "C"
    prefix = []
    if args.memcheck:
        valgrind = shutil.which("valgrind")
        if valgrind is None:
            cli.error("--memcheck needs valgrind on PATH")
        os.environ["DEBUGINFOD_URLS"] = ""
        # A clean parser run must still produce no stderr under Memcheck.
        prefix = [
            Path(valgrind).absolute(),
            "--tool=memcheck",
            "--quiet",
            "--leak-check=full",
            "--track-origins=yes",
            "--errors-for-leak-kinds=definite,indirect,possible",
            "--error-exitcode=93",
        ]
    inputs = list(cases())
    if len(inputs) != 33:
        raise ValueError("Expected all 33 callback cases.")
    failures = 0
    with tempfile.TemporaryDirectory(prefix="inih-events-") as tmp:
        work = Path(tmp).absolute()
        for mode in build(args.carbon.absolute(), args.upstream, work):
            bad = 0
            for name, data, expected in inputs:
                result = subprocess.run(
                    [*prefix, work / mode],
                    cwd=work,
                    input=data,
                    capture_output=True,
                    timeout=15,
                )
                if (
                    result.returncode
                    or result.stderr
                    or result.stdout != expected
                ):
                    bad += 1
                    print(
                        mode,
                        name,
                        "exit",
                        result.returncode,
                        "input",
                        repr(data),
                        "expected",
                        repr(expected),
                        "got",
                        repr(result.stdout),
                        "stderr",
                        repr(result.stderr),
                        flush=True,
                    )
            print(
                mode,
                len(inputs) - bad,
                "of",
                len(inputs),
                "matched",
                flush=True,
            )
            failures += bad
    raise SystemExit(bool(failures))


if __name__ == "__main__":
    main()
