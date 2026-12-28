// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-std=c++23
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/receiver_overload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/receiver_overload.carbon

// --- reader.h

struct Reader {
  int Pick(int) const;
  static int Pick(bool);
  template<typename T> int Width() const { return sizeof(T); }
  int Read(this const Reader&, int);
};

// --- receiver.carbon

library "[[@TEST_NAME]]";

import Cpp library "reader.h";

fn Valid(ref reader: Cpp.Reader, x: i32) {
  Cpp.Reader.Pick(true);
  reader.Pick(x);
  reader.Width(i32);
  reader.Read(x);
}

// --- fail_missing_receiver.carbon

library "[[@TEST_NAME]]";

import Cpp library "reader.h";

fn Missing(x: i32) {
  // The instance overload is an exact match. The static one needs a
  // conversion to bool, so the missing object must be diagnosed after ranking.
  // CHECK:STDERR:        ╭─┤ fail_missing_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.Reader.Pick(x);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: call to non-static member function without an object argument
  // CHECK:STDERR:        ·           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Reader.Pick(x);

  // Only a template argument remains when the object is missing.
  // CHECK:STDERR:        ╭─┤ fail_missing_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.Reader.Width(i32);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: call to non-static member function without an object argument
  // CHECK:STDERR:        ·           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Reader.Width(i32);

  // An explicit object parameter also requires a receiver.
  // CHECK:STDERR:        ╭─┤ fail_missing_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.Reader.Read(x);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: call to explicit member function without an object argument
  // CHECK:STDERR:        ·             ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Reader.Read(x);
}
