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
//   /k=197 bytes
//   /end=2
//   2 calls, first error on line 1

// Both callbacks get the same 49 bytes of the 50-byte key. The handler
// rejects line 5. Line 6 is malformed, but the first error stands and the
// header clears the previous key. The indented key in B has no final newline.

import Inih library "parser";
import Cpp library "<cstdio>";
import Cpp library "<iostream>";
import Cpp library "<string>";
import Cpp inline '''c++
#include <cstdio>
#include <string>

FILE* OpenInput(bool long_line) {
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
      "  tail=y;z";
  // Only the first 199 bytes fit. The discarded suffix looks like a key.
  int written = long_line
                    ? std::fprintf(file, "k=%0197dignored=1\\nend=2\\n", 1)
                    : std::fputs(input, file);
  if (written < 0 || std::fseek(file, 0, SEEK_SET) != 0) {
    std::fclose(file);
    return nullptr;
  }
  return file;
}

std::string Missing() { return ""; }
std::string Empty() {
#ifdef _WIN32
  return "NUL";
#else
  return "/dev/null";
#endif
}

// On Linux fopen on a directory succeeds and the first read fails.
bool CanOpenDirectory() {
#ifdef __linux__
  return true;
#else
  return false;
#endif
}
std::string Directory() { return "."; }
''';

class Trace {
  var calls: i32;

  impl as Inih.Handler {
    fn Handle(ref self, section: str, name: str, value: str) -> bool {
      ++self.calls;
      ((Cpp.std.cout << section) << "/") << name;
      if (name == "k" and value.Size() == 197 and value[196] == '1') {
        Cpp.std.cout << "=197 bytes\n";
      } else {
        ((Cpp.std.cout << "=") << value) << "\n";
      }
      return name != "reject";
    }
  }
}

fn CheckStream(long_line: bool) -> i32 {
  let file: Core.Optional(Cpp.FILE*) = Cpp.OpenInput(long_line);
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

fn Run() -> i32 {
  if (CheckStream(false) != 0) { return 1; }
  if (CheckStream(true) != 0) { return 2; }
  var trace: Trace = {.calls = 0};
  match (Inih.Parse(Cpp.Missing(), &trace)) {
    case .CannotOpen => {}
    default => { return 3; }
  }
  match (Inih.Parse(Cpp.Empty(), &trace)) {
    case .Ok => {}
    default => { return 4; }
  }
  if (Cpp.CanOpenDirectory()) {
    match (Inih.Parse(Cpp.Directory(), &trace)) {
      case .CannotRead => {}
      default => { return 5; }
    }
  }
  return trace.calls;
}
