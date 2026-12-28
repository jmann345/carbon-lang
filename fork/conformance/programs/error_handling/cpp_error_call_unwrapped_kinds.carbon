// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   7
//   5
//   8
//   9
//
// A call that throws and did not ask ends in std::terminate after a message,
// although a C++ caller could catch the exception. Each case has its own
// process, which exits with 5 if Carbon returned, 7 if the exception went
// through Carbon, 9 from std::terminate, and 100 more after a message. All
// cases but 109 are printed. The last two ask: a destructor that throws at the
// end of a block is a failure, and one that throws during unwinding ends in
// std::terminate, by the rules of C++.

import Core library "io";
import Cpp;

fn Case(n: i32);

inline Cpp '''c++
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>

#include <cstdlib>
#include <exception>

inline int Free(int) { throw 1; }
struct Class {
  Class() noexcept {}
  Class(const Class&) { throw 1; }
  Class& operator=(const Class&) { throw 1; }
  int Method() const { throw 1; }
  operator int() const { throw 1; }
};
struct Bad { ~Bad() noexcept(false) { throw 2; } };
struct Base { virtual int Virtual() { return 0; } virtual ~Base() = default; };
inline void CallVirtual(Base& b) { try { b.Virtual(); } catch (...) { std::_Exit(7); } }
inline int Unwinding(int n) { Bad bad; if (n < 0) throw 1; return n; }
inline int InChild(int n) {
  int fd[2], status = 0, text = 0;
  if (pipe(fd) != 0) return -1;
  if (fork() == 0) {
    dup2(fd[1], 2);
    std::set_terminate([] { std::_Exit(9); });
    try { Carbon::Case(n); } catch (...) { std::_Exit(7); }
    std::_Exit(5);
  }
  wait(&status);
  ioctl(fd[0], FIONREAD, &text);
  return WIFEXITED(status) ? WEXITSTATUS(status) + (text ? 100 : 0) : -status;
}
''';

class Child {
  extend base: Cpp.Base;
  override fn Virtual(ref self) -> i32 { return Cpp.Free(1); }
}
fn Unwinding(n: i32) -> Core.Result(i32, Cpp.Exception) { return .Success(Cpp.Unwinding(n)?); }
fn Case(n: i32) {
  var c: Cpp.Class = Cpp.Class.Class();
  if (n == 0) { Cpp.Free(1); }
  if (n == 1) { c.Method(); }
  if (n == 2) { Core.Print(c); }
  if (n == 3) { var unused d: Cpp.Class = c; }
  if (n == 4) { c = Cpp.Class.Class(); }
  if (n == 5) { var unused b: Cpp.Bad = Cpp.Bad.Bad(); }
  if (n == 6) { var d: Child = {.base = Cpp.Base.Base()}; Cpp.CallVirtual(ref d); }
  if (n == 7) { Unwinding(1); }
  if (n == 8) { Unwinding(-1); }
}

fn Run() -> i32 {
  var i: i32 = 0;
  while (i < 9) {
    let code: i32 = Cpp.InChild(i);
    if (code != 109) { Core.Print(i); Core.Print(code); }
    i += 1;
  }
  return 0;
}
