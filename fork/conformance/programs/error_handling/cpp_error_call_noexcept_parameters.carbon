// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: RUN-FAIL the call of a noexcept function whose default argument throws ends without the message
// EXPECT-EXIT: 0
//
// A noexcept function does not throw, but its caller makes the parameters, and
// a default argument can. The call did not ask, so it ends in std::terminate
// after a message. The handler exits with 0 if standard error, a pipe here,
// holds a message, and with 1 if not. Run returns 7 if the call came back.

import Core library "io";
import Cpp;

inline Cpp '''c++
#include <sys/ioctl.h>
#include <unistd.h>

#include <cstdlib>
#include <exception>

inline int fd[2];
inline void Arm() {
  if (pipe(fd) != 0 || dup2(fd[1], 2) != 2) std::_Exit(8);
  std::set_terminate([] {
    int text = 0;
    ioctl(fd[0], FIONREAD, &text);
    std::_Exit(text > 0 ? 0 : 1);
  });
}
inline int Bad() { throw 1; }
inline int Default(int n, int m = Bad()) noexcept { return n + m; }
''';

fn Run() -> i32 {
  Cpp.Arm();
  Cpp.Default(1);
  return 7;
}
