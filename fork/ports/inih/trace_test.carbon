// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Inih library "parser";
import Cpp library "<cstdio>";
import Cpp library "<iostream>";
import Cpp inline '''c++
#include <cstdio>
FILE* Input() { return stdin; }
''';

fn Field(bytes: str) {
  ((Cpp.std.cout << bytes.Size()) << ":") << bytes;
}

class Capture {
  var calls: i32;

  impl as Inih.Handler {
    fn Handle(ref self, section: str, name: str, value: str) -> bool {
      ++self.calls;
      Field(section);
      Field(name);
      Field(value);
      Cpp.std.cout << "\n";
      return name != "reject" and value != "deny";
    }
  }
}

fn Run() -> i32 {
  let input: Core.Optional(Cpp.FILE*) = Cpp.Input();
  if (not input.HasValue()) { return 1; }
  var capture: Capture = {.calls = 0};
  let status: Inih.ParseStatus = Inih.ParseFile(input.Get(), &capture);
  var code: i32 = 0;
  match (status) {
    case .Ok => {}
    case .ErrorOnLine(line: i32) => { code = line; }
    case .CannotRead => { code = -3; }
    case .CannotOpen => { code = -1; }
  }
  ((Cpp.std.cout << "#") << code) << "/";
  (Cpp.std.cout << capture.calls) << "\n";
  return 0;
}
