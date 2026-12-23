// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -1
//   502
//   9
//   -2
//   -9
//
// The payload that `?` passes to `FromBreak` can refer to a temporary of the
// operand, here with the address of the error that `Fail` returned. So the
// early return destroys that temporary after the call. It destroys the finished
// part of the result before the call, because the result of `FromBreak` takes
// its place. In C++ the temporaries of the operand would come first.

import Core library "io";
import Cpp inline '''c++
extern "C" int printf(const char*, ...);
struct Error {
  explicit Error(int code) : code(code) { printf("%d\\n", code); }
  Error(const Error&) = delete;
  ~Error() {
    printf("%d\\n", -code);
    code = 0;
  }
  int code;
};
inline Error MakeError(int code) { return Error(code); }
inline const Error* _Nonnull AddressOf(const Error& error) { return &error; }
''';

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

class Failure {
  var error: Cpp.Error;
}
impl Failure as Core.Try
    where .ContinueType = i32 and .BreakType = const Cpp.Error* {
  fn Branch(self) -> Core.ControlFlow(i32, const Cpp.Error*) {
    return Core.ControlFlow(i32, const Cpp.Error*)
        .Break(Cpp.AddressOf(self.error));
  }
  fn FromBreak(b: const Cpp.Error*) -> Self;
}
fn Fail(code: i32) -> Failure { return {.error = Cpp.MakeError(code)}; }

class Outcome {
  var object: Object;
  var k: i32;
}
impl Outcome as Core.Try
    where .ContinueType = i32 and .BreakType = const Cpp.Error* {
  fn Branch(self) -> Core.ControlFlow(i32, const Cpp.Error*);
  fn FromBreak(b: const Cpp.Error*) -> Self {
    let code: i32 = b->code;
    Core.Print(500 + code);
    return {.object = Make(9), .k = 0};
  }
}

fn F() -> Outcome { return {.object = Make(1), .k = Fail(2)?}; }

fn Run() -> i32 {
  F();
  return 0;
}
