// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a declaration of type Core.Result(S, Cpp.Exception) does not ask a C++ call for the error, and S is a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1007
//   -1
//
// C++ returns a Carbon class by value. Its Core.DestroyImpl runs once for the
// object, and not at all when the call throws. The class has no copy operation,
// so this is the explicit form.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
inline Carbon::Ticket Issue(int n) {
  if (n < 0) throw 1;
  return Carbon::Make(n);
}
''';

fn Report(n: i32) {
  let r: Core.Result(Ticket, Cpp.Exception) = Cpp.Issue(n);
  match (r) {
    case .Success(ticket: Ticket) => { Core.Print(ticket.id); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(7);
  Report(-7);
  return 0;
}
