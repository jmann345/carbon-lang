// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ can copy the wrapper without running its copy or the operations on its choice field
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   50
//   104
//   -5
//   60
//   -4
//   -3
//
// Some copies 3 to 4. The C++ local calls W's copy, which copies the
// active payload to 5. Its drop precedes the return to Carbon. The
// original wrapper still owns 4, and the source still owns 3.

import Core library "io";
import Cpp;

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + (self as i32));
      return ((self as i32) + 1) as Self;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(n: i32) -> Token { return (n + 0) as Token; }

choice Opt(T: type) { Some(value: T), None }

class W {
  var o: Opt(Token);
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(50);
      return {.o = self.o};
    }
  }
}

inline Cpp '''c++
inline void Dup(const Carbon::W& w) {
  Carbon::W b = w;
  (void)b;
}
''';

fn Run() {
  var s: Token = Make(3);
  var w: W = {.o = Opt(Token).Some(s)};
  Cpp.Dup(w);
  Core.Print(60);
}
