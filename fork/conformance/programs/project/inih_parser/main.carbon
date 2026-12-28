// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   A/1234567890123456789012345678901234567890123456789=one
//   A/1234567890123456789012345678901234567890123456789=two
//   A/reject=x
//   B/tail=y;z
//   4 calls, first error on line 5

// Both callbacks get the same 49 bytes of the 50-byte key. The handler
// rejects line 5. Line 6 is malformed, but the first error stands and the
// parser still delivers the final value, which has no terminating newline.

import Inih library "parser";
import Cpp library "<cstdio>";
import Cpp library "<iostream>";
import Cpp inline '''c++
#include <cstdio>

FILE* OpenInput() {
  FILE* file = std::tmpfile();
  if (!file) return nullptr;
  const char input[] =
      "\\xEF\\xBB\\xBF[A]\\r\\n"
      "# ignored\\n"
      "12345678901234567890123456789012345678901234567890: one\\n"
      "  two ; comment\\n"
      "reject = x\\n"
      "[broken\\n"
      "[B]\\n"
      "tail=y;z";
  if (std::fputs(input, file) < 0 || std::fseek(file, 0, SEEK_SET) != 0) {
    std::fclose(file);
    return nullptr;
  }
  return file;
}
''';

class Trace {
  var calls: i32;

  impl as Inih.Handler {
    fn Handle(ref self, section: str, name: str, value: str) -> bool {
      ++self.calls;
      ((Cpp.std.cout << section) << "/") << name;
      ((Cpp.std.cout << "=") << value) << "\n";
      return name != "reject";
    }
  }
}

fn Run() -> i32 {
  let file: Core.Optional(Cpp.FILE*) = Cpp.OpenInput();
  if (not file.HasValue()) { return 1; }
  var trace: Trace = {.calls = 0};
  let status: Inih.ParseStatus = Inih.ParseFile(file.Get(), &trace);
  if (Cpp.fclose(file.Get()) != 0) { return 2; }
  match (status) {
    case .ErrorOnLine(line: i32) => {
      (Cpp.std.cout << trace.calls) << " calls, first error on line ";
      (Cpp.std.cout << line) << "\n";
    }
    default => { return 3; }
  }
  return 0;
}
