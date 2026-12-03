#!/usr/bin/env python3

"""Integration test for the installed Carbon CMake package."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import os
import shutil
import subprocess
import tarfile
import textwrap
import unittest
from pathlib import Path

from bazel_tools.tools.python.runfiles import runfiles

EXPECTED_CMAKE_MODULES = (
    "CMakeCarbonCompiler.cmake.in",
    "CMakeCarbonInformation.cmake",
    "CMakeDetermineCarbonCompiler.cmake",
    "CMakeTestCarbonCompiler.cmake",
    "CarbonConfig.cmake",
    "CarbonTargets.cmake",
)

EXAMPLE_FILES = (
    "CMakeLists.txt",
    "Makefile",
    "test.sh",
    "hello/hello.carbon",
    "widget/widget.carbon",
    "widget/widget.impl.carbon",
    "widget/main.carbon",
    "mixed/main.carbon",
    "mixed/twice.h",
    "mixed/twice.cpp",
)

EXPECTED_EXAMPLE_OUTPUT = (
    "built by CMake-integrated Carbon\n"
    "widget package built by CMake-integrated Carbon\n"
    "7\n"
    "built by a drop-in Clang build-system example\n"
    "42\n"
)


class CMakeIntegrationTest(unittest.TestCase):
    tmpdir: Path
    toolchain_dir: Path
    example_src: Path
    env: dict[str, str]

    @classmethod
    def setUpClass(cls) -> None:
        cls.tmpdir = Path(os.environ["TEST_TMPDIR"]) / "cmake_integration"
        cls.tmpdir.mkdir(parents=True, exist_ok=True)

        tar_path = Path(os.environ["CARBON_TOOLCHAIN_TAR"]).resolve()
        unpack_dir = cls.tmpdir / "toolchain"
        unpack_dir.mkdir(parents=True, exist_ok=True)
        with tarfile.open(tar_path, "r") as tf:
            tf.extractall(unpack_dir, filter="tar")

        candidates = sorted(unpack_dir.glob("carbon_toolchain-*"))
        if len(candidates) != 1:
            raise AssertionError(
                f"Expected one unpacked toolchain directory under "
                f"{unpack_dir}, found: {candidates}"
            )
        cls.toolchain_dir = candidates[0]

        # Copy examples/cmake into an isolated directory outside the repository
        # to prove it relies solely on the installed CMake package.
        rf = runfiles.Create()
        if rf is None:
            raise AssertionError("Failed to initialize Bazel runfiles")
        cls.example_src = cls.tmpdir / "isolated_example"
        for rel in EXAMPLE_FILES:
            src_location = rf.Rlocation(f"carbon/examples/cmake/{rel}")
            if src_location is None:
                raise AssertionError(f"Missing runfile: examples/cmake/{rel}")
            dst = cls.example_src / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src_location, dst)
        os.chmod(cls.example_src / "test.sh", 0o755)

        # Share a writable XDG cache across subtests so on-demand runtimes are
        # compiled once and reused by subsequent links.
        xdg_cache = cls.tmpdir / "xdg_cache"
        xdg_cache.mkdir(parents=True, exist_ok=True)
        cls.env = os.environ.copy()
        cls.env["XDG_CACHE_HOME"] = str(xdg_cache)
        cls.env.pop("CARBON_TOOLCHAIN", None)
        cls.env.pop("CARBON", None)

    def _run(
        self,
        cmd: list[str | Path],
        *,
        env: dict[str, str] | None = None,
    ) -> subprocess.CompletedProcess[str]:
        run_env = self.env if env is None else env
        proc = subprocess.run(
            [str(part) for part in cmd],
            env=run_env,
            check=False,
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            self.fail(
                f"Command failed (exit {proc.returncode}): {cmd}\n"
                f"--- stdout ---\n{proc.stdout}\n"
                f"--- stderr ---\n{proc.stderr}\n"
            )
        return proc

    def test_installed_cmake_modules_present(self) -> None:
        cmake_dir = self.toolchain_dir / "lib/carbon/cmake"
        self.assertTrue(cmake_dir.is_dir(), f"Missing directory: {cmake_dir}")
        for module in EXPECTED_CMAKE_MODULES:
            self.assertTrue(
                (cmake_dir / module).is_file(),
                f"Missing installed CMake module: {cmake_dir / module}",
            )

    def test_find_package_prefix_path_builds_and_runs_example(self) -> None:
        cmake = shutil.which("cmake")
        self.assertIsNotNone(cmake, "cmake executable not found on PATH")
        assert cmake is not None

        build_dir = self.tmpdir / "build_prefix_path"
        self._run(
            [
                cmake,
                "-S",
                self.example_src,
                "-B",
                build_dir,
                f"-DCMAKE_PREFIX_PATH={self.toolchain_dir}",
            ]
        )
        self._run([cmake, "--build", build_dir])

        combined = ""
        for target in ("hello", "widget_main", "mixed"):
            run = self._run([build_dir / target])
            combined += run.stdout
        self.assertEqual(combined, EXPECTED_EXAMPLE_OUTPUT)

    def test_find_package_after_project_languages_none(self) -> None:
        cmake = shutil.which("cmake")
        self.assertIsNotNone(cmake, "cmake executable not found on PATH")
        assert cmake is not None

        standalone_src = self.tmpdir / "standalone_src"
        standalone_src.mkdir(parents=True, exist_ok=True)
        (standalone_src / "main.carbon").write_text(
            textwrap.dedent(
                """\
                import Core library "io";
                fn Run() -> i32 {
                  Core.Print(123);
                  return 0;
                }
                """
            )
        )
        (standalone_src / "CMakeLists.txt").write_text(
            textwrap.dedent(
                """\
                cmake_minimum_required(VERSION 3.28)
                project(carbon_config_standalone LANGUAGES NONE)
                find_package(Carbon CONFIG REQUIRED)
                set(_marker "${Carbon_INSTALL_ROOT}/carbon_install.txt")
                if(NOT Carbon_FOUND OR NOT EXISTS "${_marker}")
                  message(FATAL_ERROR "Missing Carbon_INSTALL_ROOT")
                endif()
                if(NOT EXISTS "${Carbon_COMPILER}")
                  message(FATAL_ERROR "Missing Carbon_COMPILER")
                endif()
                if(NOT EXISTS "${Carbon_CXX_COMPILER}")
                  message(FATAL_ERROR "Missing Carbon_CXX_COMPILER")
                endif()
                enable_language(Carbon)
                add_executable(standalone main.carbon)
                """
            )
        )

        build_dir = self.tmpdir / "standalone_build"
        self._run(
            [
                cmake,
                "-S",
                standalone_src,
                "-B",
                build_dir,
                f"-DCarbon_ROOT={self.toolchain_dir}",
            ]
        )
        self._run([cmake, "--build", build_dir])

        run = self._run([build_dir / "standalone"])
        self.assertEqual(run.stdout, "123\n")

    def test_example_test_sh(self) -> None:
        env = self.env.copy()
        env["CARBON_TOOLCHAIN"] = str(self.toolchain_dir)
        run = self._run(
            [
                self.example_src / "test.sh",
                "--build-dir",
                self.tmpdir / "test_sh_build",
            ],
            env=env,
        )
        self.assertEqual(run.stdout, EXPECTED_EXAMPLE_OUTPUT)


if __name__ == "__main__":
    unittest.main()
