// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_binary_edge_cases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_binary_edge_cases.carbon

// --- fail_error_impl.carbon
library "error_impl";

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

match_first {
  // CHECK:STDERR:        ╭─┤ fail_error_impl.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ match_first {
  // CHECK:STDERR:        · ──────┬──────
  // CHECK:STDERR:        ·       ╰──┤ the `match_first` block can be modified as `final` instead
  // CHECK:STDERR:        ·          │ [FinalImplInMatchFirstNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   final impl Meters as Core.AddWith(Meters) where .Result = Meters {
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: `final impl` in `match_first` block
  // CHECK:STDERR:        ·                                     ┃        [FinalImplInMatchFirst]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  final impl Meters as Core.AddWith(Meters) where .Result = Meters {
    fn Op(self, other: Meters) -> Meters {
      return Meters.Make(self.value + other.value);
    }
  }
}

// --- fail_import_error_impl.carbon
library "[[@TEST_NAME]]";

import library "error_impl";
import Cpp;

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  // CHECK:STDERR:        ╭─┤ fail_import_error_impl.carbon:[[@LINE+16]]:13
  // CHECK:STDERR: ->     │   return (a + a).value;
  // CHECK:STDERR:        ·           ━ ┳ ━
  // CHECK:STDERR:        ·             ┗━━┫ error: overload resolution selected deleted operator '+': C++
  // CHECK:STDERR:        ·                ┃        can't call this operator of a Carbon impl
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_error_impl.carbon
  // CHECK:STDERR:        │   final impl Meters as Core.AddWith(Meters) where .Result = Meters {
  // CHECK:STDERR:        ·                                                                    ┬
  // CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────────────╯
  // CHECK:STDERR:        · │ candidate function [with T0 = Carbon::Main::Meters, T1 = Carbon::Main::Meters,
  // CHECK:STDERR:        · │ Ts = <>] has been explicitly deleted
  // CHECK:STDERR:        · │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (a + a).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp();
}

// --- non_copyable_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Res {
  int v;
  explicit Res(int v) : v(v) {}
  Res(const Res&) = delete;
  ~Res() { v = -1; }
};
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Res) where .Result = Meters {
  fn Op(self, r: Cpp.Res) -> Meters { return Meters.Make(self.value + r.v); }
}

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Res r(12);
  return (a + r).value + (a + Res(0)).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp();
}
