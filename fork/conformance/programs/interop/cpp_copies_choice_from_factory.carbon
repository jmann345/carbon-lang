// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ copies the choice without calling its Core.Copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   40
//   50
//   999
//   13
//   60
//   999
//   13
//   70
//   3
//
// The factory initializes 3 directly. Each copy must print 999 and add 10
// to its own value. The call into C++ is between 50 and 60, and the Carbon
// copy is between 60 and 70. The source must still hold 3 afterwards.
//
// In cpp_copies_choice_with_user_copy the first 999 comes from initializing
// k from K.A before entering C++. Check that test again with the repair.

import Core library "io";
import Cpp;

choice K {
  A,
  B(n: i32)
}

impl K as Core.Copy {
  fn Op(self) -> K {
    Core.Print(999);
    match (self) {
      case .B(n: i32) => { return K.B(n + 10); }
      default => { return K.B(7); }
    }
  }
}

fn Show(p: K*) {
  match (*p) {
    case .B(n: i32) => { Core.Print(n); }
    default => { Core.Print(0); }
  }
}

inline Cpp '''c++
inline void CopyAndShow(Carbon::K* p) {
  Carbon::K copy = *p;
  Carbon::Show(&copy);
}
''';

fn Run() -> i32 {
  Core.Print(40);
  var k: K = K.B(3);
  Core.Print(50);
  Cpp.CopyAndShow(&k);
  Core.Print(60);
  var c: K = k;
  Show(&c);
  Core.Print(70);
  Show(&k);
  return 0;
}
