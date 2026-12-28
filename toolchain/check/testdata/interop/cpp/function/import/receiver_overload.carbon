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

struct Other {};
struct Reader {
  static int One(int);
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
  reader.One(x);
  reader.(Cpp.Reader.Pick)(true);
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

// --- fail_unrelated_receiver.carbon

library "[[@TEST_NAME]]";

import Cpp library "reader.h";

fn Unrelated(ref reader: Cpp.Reader, other: Cpp.Other, n: i32) {
  // A static-only set cannot bind an instance, even of its own class.
  // CHECK:STDERR:        ╭─┤ fail_unrelated_receiver.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   reader.(Cpp.Reader.One)(n);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: member name of type `<type of Cpp.One>` in compound member access
  // CHECK:STDERR:        ·      ┃        is not an instance member or an interface member
  // CHECK:STDERR:        ·      ┃        [CompoundMemberAccessDoesNotUseBase]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  reader.(Cpp.Reader.One)(n);
  // CHECK:STDERR:        ╭─┤ fail_unrelated_receiver.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   other.(Cpp.Reader.One)(n);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: member name of type `<type of Cpp.One>` in compound member access
  // CHECK:STDERR:        ·      ┃        is not an instance member or an interface member
  // CHECK:STDERR:        ·      ┃        [CompoundMemberAccessDoesNotUseBase]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  other.(Cpp.Reader.One)(n);

  // A mixed set can bind an instance. A static winner still needs a
  // member of the supplied class or one of its bases.
  // CHECK:STDERR:        ╭─┤ fail_unrelated_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   other.(Cpp.Reader.Pick)(true);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━┳━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: 'Reader::Pick' is not a member of class 'const Other'
  // CHECK:STDERR:        ·                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  other.(Cpp.Reader.Pick)(true);
  // CHECK:STDERR:        ╭─┤ fail_unrelated_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   n.(Cpp.Reader.Pick)(true);
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: 'Reader::Pick' is not a member of class 'int'
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  n.(Cpp.Reader.Pick)(true);

  // An integer cannot bind an implicit object parameter.
  // CHECK:STDERR:        ╭─┤ fail_unrelated_receiver.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   n.(Cpp.Reader.Width)(i32);
  // CHECK:STDERR:        ·   ━━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: no matching function for call to 'Width'
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  n.(Cpp.Reader.Width)(i32);
}
