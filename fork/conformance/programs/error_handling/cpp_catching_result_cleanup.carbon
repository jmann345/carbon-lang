// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++20 --cpp-exceptions=catch
// KNOWN-FAIL: OUTPUT-MISMATCH a successful catching call destroys the ControlFlow payload but skips the C++ result and the copy in Result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   60
//   -1
//   -1
//   -1
//   70
//   -1
//   61
//   -1
//   -1
//   71
//
// The let in F keeps three objects until scope exit. They are the K
// returned from C++ and the copies in Result and ControlFlow. In G the
// first K belongs to R's return statement and dies before G prints 61.

import Core library "io";
import Cpp;

choice K { A, B }
impl K as Core.DestroyImpl {
  fn Op(unused ref self) { Core.Print(-1); }
}

fn GetA() -> K { return K.A; }

inline Cpp '''c++
inline Carbon::K make(int n) {
  if (n == 0) throw 1;
  return Carbon::GetA();
}
''';

fn R() -> Core.Result(K, i32) {
  return Core.Result(K, i32).Success(GetA());
}

fn F() -> Core.Result((), Cpp.Exception) {
  let unused c: K = Cpp.make(1)?;
  Core.Print(60);
  return Core.Result((), Cpp.Exception).Success(());
}

fn G() -> Core.Result((), i32) {
  let unused c: K = R()?;
  Core.Print(61);
  return Core.Result((), i32).Success(());
}

fn Run() {
  F();
  Core.Print(70);
  G();
  Core.Print(71);
}
