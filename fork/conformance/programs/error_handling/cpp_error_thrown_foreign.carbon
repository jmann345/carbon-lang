// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   failure
//   cleaned 1
//   no C++ object 1
//
// An exception that another language runtime raises has no C++ exception object.
// It is still a failure in Carbon, is cleaned up once, and has an empty
// std::exception_ptr, so C++ cannot rethrow it (error_handling.md, "Exporting
// fallible Carbon functions").

import Core library "io";
import Cpp;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <exception>

#include <unwind.h>
inline int cleaned = 0;
inline _Unwind_Exception foreign;
inline int Raise(int) {
  foreign.exception_class = 0x544553544c414e47;  // "TESTLANG"
  foreign.exception_cleanup = [](_Unwind_Reason_Code, _Unwind_Exception*) { ++cleaned; };
  _Unwind_RaiseException(&foreign);
  std::puts("not caught");
  return 0;
}
inline void Test() {
  auto r = Carbon::Catch(1);
  std::puts(r ? "success" : "failure");
  std::printf("cleaned %d\n", cleaned);
  if (!r) std::printf("no C++ object %d\n", r.error().ptr() == nullptr);
}
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}

fn Run() -> i32 {
  Cpp.Test();
  return 0;
}
