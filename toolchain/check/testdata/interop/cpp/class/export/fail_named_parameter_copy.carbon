// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/fail_named_parameter_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/fail_named_parameter_copy.carbon

// --- fail_named_parameter_copy.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Guard {
  int value;
  Guard() = default;
  Guard(const Guard&) = delete;
};
''';

class Ticket {
  var guard: Cpp.Guard;
  impl as Core.DestroyImpl { fn Op(ref self); }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_named_parameter_copy.carbon:[[@LINE+25]]:5
// CHECK:STDERR:        │   Guard(const Guard&) = delete;
// CHECK:STDERR:        ·   ┬
// CHECK:STDERR:        ·   ╰──┤ 'Guard' has been explicitly marked deleted here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   var guard: Cpp.Guard;
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ copy constructor of 'Ticket' is implicitly deleted because field
// CHECK:STDERR:        ·               │ 'guard' has a deleted copy constructor
// CHECK:STDERR:        ·               │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Take(Carbon::Ticket ticket) noexcept { return ticket.guard.value; }
// CHECK:STDERR:        ·     ━━┳━                ┬
// CHECK:STDERR:        ·       ┗━━━━━━━━━━━━━━━━━━━━┫ error: call to implicitly-deleted copy constructor
// CHECK:STDERR:        ·                         │  ┃        of 'Carbon::Ticket' (aka
// CHECK:STDERR:        ·                         │  ┃        'Carbon::Main::Ticket')
// CHECK:STDERR:        ·                         │  ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                         ╰────┤ passing argument to parameter 'ticket' here
// CHECK:STDERR:        ·                              │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Cpp.Take(ticket);
// CHECK:STDERR:        ·          ────────┬───────
// CHECK:STDERR:        ·                  ╰──┤ in thunk for C++ function used here [InCppThunk]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Take(Carbon::Ticket ticket) noexcept { return ticket.guard.value; }
''';

// A named object remains live in the caller. Copying it into the parameter
// would require the deleted copy constructor of its guard.
fn Pass(ref ticket: Ticket) -> i32 {
  return Cpp.Take(ticket);
}
