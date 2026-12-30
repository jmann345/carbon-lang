#!/usr/bin/env python3
"""Check the pinned C++ INIReader examples and optionally the Carbon reader.

Use the Carbon driver's Clang and the same checkout as parser_test.py.
Use --reader on LP64 Linux to compare both complete Carbon examples.
"""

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

from parser_test import PINS as PARSER_PINS

HERE = Path(__file__).resolve().parent
# benhoyt/inih at 523093ea012a3591550a676f9d811557a1243ee0 (see LICENSE.md).
PINS = {
    **PARSER_PINS,
    "cpp/INIReader.h": (
        "7a597b8c60b432db518a0ff00e54b4d5f19f2c59dd634b67155cc04df4db2a84"
    ),
    "cpp/INIReader.cpp": (
        "a15b1d3414e39ddf25f0ae72ff72fa891fb2f39bab7d8acd9420366c21146673"
    ),
    "examples/INIReaderExample.cpp": (
        "4c70383935e86c15c211337e990a1efd050cbc97c9a757f6be60e0418ea3da19"
    ),
    "examples/INIReaderExampleErrors.cpp": (
        "0ba35b5a2a504155eace2ace8d4ccac60097469f072248154f3e647239faa436"
    ),
    "examples/cpptest.txt": (
        "801af84aae813c7ccd30e76aaa168f198c102e2c57c338dd9709c66dec72f749"
    ),
    "examples/cpptesterrors.txt": (
        "d85060db6d9ed33acdc3a1101974078847c6c14bbae3b4272134a98dafebc246"
    ),
    "examples/test.ini": (
        "41eacdf14015e89ad7db2134f09052d5b935cea65993298a5c1730c3f2dda3e0"
    ),
    "tests/name_only_after_error.ini": (
        "a61332751cf055e364322e8fa6332a7d0748cc53c932b87dd984a58b872ab5f6"
    ),
    "tests/normal.ini": (
        "1698dab99f3d161a6af374bc0073f6c0b7954ff53eec5fcc812aae5a4f210adf"
    ),
}
EXAMPLES = (
    ("INIReaderExample", "cpptest.txt"),
    ("INIReaderExampleErrors", "cpptesterrors.txt"),
)

# Build the reference clients only with the supplied INIReader headers.
# Write the exact source bytes, preserving C++ string escapes.
QUERY_REFERENCE = rb"""
// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Ask the pinned C++ reader directly. Lengths keep empty and multiline
// strings distinct. The presence bits before and after catch insertion by
// a lookup, and the two boolean defaults distinguish false from invalid.
#include <iostream>
#include <limits>
#include <string>
#include <string_view>

#include "INIReader.h"

namespace {

auto Field(std::string_view value) -> void {
  std::cout << value.size() << ':' << value;
}

auto Query(const INIReader& reader, const std::string& section,
           const std::string& name) -> void {
  Field(section);
  Field(name);
  std::cout << ' ' << reader.HasSection(section)
            << reader.HasValue(section, name) << ' ';
  Field(reader.Get(section, name, "missing"));
  Field(reader.GetString(section, name, "empty or missing"));
  std::cout << ' ' << reader.GetInteger(section, name, -17) << ' '
            << reader.GetUnsigned(section, name, 19) << ' '
            << reader.GetInteger64(section, name, -23) << ' '
            << reader.GetUnsigned64(section, name, 29) << ' '
            << reader.GetReal(section, name, -0.625) << ' '
            << reader.GetBoolean(section, name, false)
            << reader.GetBoolean(section, name, true) << ' '
            << reader.HasSection(section) << reader.HasValue(section, name)
            << '\n';
}

}  // namespace

auto main() -> int {
  INIReader reader("queries.ini");
  if (reader.ParseError() <= 0) {
    return 1;
  }
  std::cout.precision(std::numeric_limits<double>::max_digits10);
  std::cout << reader.ParseError() << ' ';
  Field(reader.ParseErrorMessage());
  std::cout << '\n';

  Query(reader, "", "");
  constexpr const char* names[] = {
      "YES",
      "false",
      "Duplicate",
      "blank",
      "near",
      "tiny",
      "exponent",
      "signedzero",
      "invalid",
      "hex",
      "max",
      "negative",
      "nan",
      "absent",
  };
  for (const char* name : names) {
    Query(reader, "mIxEd", name);
  }
  Query(reader, "Mixed2", "");
  Query(reader, "box=tail", "k");
  Query(reader, "BOX", "Tail=K");
  Query(reader, "header", "absent");
  Query(reader, "mix", "Duplicate");
  return std::cout.flush() ? 0 : 2;
}
""".removeprefix(b"\n")


def prepare(upstream, work):
    # Preserve relative includes and input paths. Upstream's cpptest.sh writes
    # the expected files, so build and run the examples without that script.
    for name, digest in PINS.items():
        data = (upstream / name).read_bytes()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected upstream {name}")
        target = work / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)


def run_example(binary, examples, prefix=()):
    return subprocess.run(
        [*prefix, binary],
        cwd=examples,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        timeout=15,
    )


def check(binary, examples, expected, prefix=(), *, language="C++"):
    label = f"{language} {binary.name}"
    if prefix:
        label += " under Memcheck"
    result = run_example(binary, examples, prefix)
    if result.returncode or result.stderr or result.stdout != expected:
        raise ValueError(
            f"{label} exited {result.returncode}\n"
            f"expected {expected!r}\n"
            f"received {result.stdout[:1024]!r}\n"
            f"stderr {result.stderr[:4096]!r}"
        )
    print(f"{label} matched {len(expected)} bytes", flush=True)


def variants():
    # Give both unchanged example programs the same extra inputs. The
    # checked-in example, outputs and relative filenames remain intact.
    for label, version, trillion, pi, active in (
        ("prefix", "-0x2Atail", "18446744073709551614x", "-1.25e+2kg", "oFf"),
        ("octal", "0755ms", "-0123rest", "0x1.8p+2tail", "nO"),
        ("range", "18446744073709551616", "-9223372036854775809", "inf", "0"),
        ("invalid", "+bad", "text", ".units", "yes!"),
    ):
        yield (
            label,
            (
                f"[protocol]\nversion={version}\n[user]\ntrillion={trillion}\n"
                f"pi={pi}\nactive={active}\n"
            ).encode("ascii"),
        )
    yield "missing", b"=root\n[user2]\nonly=other\n[empty]\n[box=tail]\nk=1\n"
    # After the bad header the reader must still find the subsequent values.
    # Section order differs from combined map key order for user and user2.
    yield (
        "recovery",
        (
            b"[user2]\nkey=x\n[protocol]\nversion=09rest\n[broken\n"
            b"[user]\ntrillion=+1234567890123s\npi=0.125s\nactive=fAlSe\n"
            b"name=Alice\nname=Bob\nemail=\n"
        ),
    )


def reference_output(binary, cwd, prefix, label):
    result = run_example(binary, cwd)
    if result.returncode or result.stderr or not result.stdout:
        raise ValueError(
            f"C++ {label} exited {result.returncode}\n"
            f"stderr {result.stderr[:4096]!r}"
        )
    if prefix:
        check(binary, cwd, result.stdout, prefix, language=f"C++ {label}")
    return result.stdout


def reference_variants(work, prefix):
    binary = work / "INIReaderExample"
    for label, data in variants():
        cwd = work / label / "examples"
        cwd.mkdir(parents=True)
        (cwd / "test.ini").write_bytes(data)
        expected = reference_output(binary, cwd, prefix, label)
        yield f"Carbon {label}", cwd, expected


def check_reader(driver, work, prefix):
    examples = work / "examples"
    extra = list(reference_variants(work, prefix))
    cases = {
        "reader_example": (examples / "cpptest.txt").read_bytes(),
        "reader_errors": (examples / "cpptesterrors.txt").read_bytes(),
        "reader_cases_test": b"",
    }
    # The first error is on line 11. Parsing continues through a valid entry
    # and a second error. Keep this fixture separate from the upstream inputs.
    (examples / "reader-cases.ini").write_bytes(
        b"""[MiXeD]
Name=
NAME=Alpha
  Beta
name=GammaDeltaEpsilon
blank=
=unnamed
[header]
[Mixed2]
key=sibling
[broken
saved=after first error
bad
[Typed]
truth=tRuE
yes=YeS
on=oN
one=1
falsehood=FaLsE
no=No
off=oFf
zero=0
almost=1x
invalid=+junk
blank=
"""
    )

    def run(*args):
        subprocess.run(
            [driver, *args],
            cwd=HERE,
            stdin=subprocess.DEVNULL,
            check=True,
            timeout=180,
        )

    # Each client asks all the getters about the same values. An invalid
    # header precedes the repeated section, and a second error follows it.
    (examples / "queries.ini").write_bytes(
        b"""=+0x10tail
[Mixed]
yes=
false=fAlSe
duplicate=1
blank= ; comment
near=1.0000000000000002s
tiny=4.9406564584124654e-324
exponent=-3.25e+oops
signedzero=-0
invalid=+
[broken
[miXed]
YeS=On
DuPlIcAtE=
duplicate=YES
  false
hex=0x
max=18446744073709551615
negative=-1
nan=NaN(payload)
bad again
[Mixed2]
=12
[box=tail]
k=42
[header]
"""
    )
    source = work / "reader_queries_test.cpp"
    source.write_bytes(QUERY_REFERENCE)
    reference = work / "query-reference"
    run(
        "clang",
        "--",
        "--driver-mode=g++",
        "-std=c++17",
        "-O2",
        "-x",
        "c++",
        f"-I{work / 'cpp'}",
        source,
        work / "cpp/INIReader.cpp",
        work / "ini.c",
        "-o",
        reference,
    )
    cases["reader_queries_test"] = reference_output(
        reference, examples, prefix, "queries"
    )

    libraries = ("parser", "reader")
    inputs = {name: (*libraries, name) for name in cases}
    cases["reader_method_test"] = b""
    inputs["reader_method_test"] = (
        *libraries,
        "reader_settings_test",
        "reader_method_test",
    )

    # Compile each library once per mode, with the first program that uses it.
    # Each compilation sees just one entry point.
    compile_inputs = {}
    for units in inputs.values():
        for unit in units:
            compile_inputs.setdefault(unit, units)

    for mode in ("default", "none", "speed"):
        flags = [] if mode == "default" else ["--optimize=" + mode]
        for unit, units in compile_inputs.items():
            run(
                "compile",
                "--verify-llvm-ir",
                f"--clang-arg=-I{HERE}",
                *flags,
                f"--output={work / unit}.o",
                "--output-last-input-only",
                *(f"{other}.carbon" for other in units if other != unit),
                f"{unit}.carbon",
            )
        for name, expected in cases.items():
            binary = work / f"{name}-{mode}"
            run(
                "link",
                f"--output={binary}",
                *(work / f"{unit}.o" for unit in inputs[name]),
            )
            runs = [("Carbon", examples, expected)]
            if name == "reader_example":
                runs.extend(extra)
            for label, cwd, output in runs:
                check(binary, cwd, output, language=label)
                if prefix:
                    check(binary, cwd, output, prefix, language=label)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--carbon", required=True, type=Path, help="Carbon driver")
    cli.add_argument(
        "--upstream", required=True, type=Path, help="Pinned inih checkout"
    )
    cli.add_argument(
        "--reader",
        action="store_true",
        help="Also build and test the Carbon reader on Linux",
    )
    cli.add_argument(
        "--memcheck",
        action="store_true",
        help="Repeat each selected check under Valgrind Memcheck",
    )
    args = cli.parse_args()
    # The error example opens this absolute path to test a missing file.
    if os.path.lexists("/file_that_does_not_exist.ini"):
        cli.error("The missing-file fixture already exists on this host")
    driver = args.carbon.absolute()
    os.environ.update(LC_ALL="C", DEBUGINFOD_URLS="")
    prefix = []
    if args.memcheck:
        valgrind = shutil.which("valgrind")
        if valgrind is None:
            cli.error("--memcheck needs valgrind on PATH")
        prefix = [
            Path(valgrind).absolute(),
            "--tool=memcheck",
            "--quiet",
            "--leak-check=full",
            "--track-origins=yes",
            "--errors-for-leak-kinds=definite,indirect,possible",
            "--error-exitcode=93",
        ]

    with tempfile.TemporaryDirectory(prefix="inih-reader-") as tmp:
        work = Path(tmp).absolute()
        prepare(args.upstream, work)
        examples = work / "examples"
        for name, baseline in EXAMPLES:
            binary = work / name
            expected = (examples / baseline).read_bytes()
            # Like upstream's g++ invocation, compile ini.c as C++ too.
            subprocess.run(
                [
                    driver,
                    "clang",
                    "--",
                    "--driver-mode=g++",
                    "-std=c++17",
                    "-O2",
                    "-x",
                    "c++",
                    f"{name}.cpp",
                    "../cpp/INIReader.cpp",
                    "../ini.c",
                    "-o",
                    binary,
                ],
                cwd=examples,
                stdin=subprocess.DEVNULL,
                check=True,
                timeout=180,
            )
            check(binary, examples, expected)
            if prefix:
                check(binary, examples, expected, prefix)
        if args.reader:
            check_reader(driver, work, prefix)


if __name__ == "__main__":
    main()
