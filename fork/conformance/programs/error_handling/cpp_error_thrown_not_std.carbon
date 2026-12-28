// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   int 42
//   text literal
//   string an owned string that is longer than the inline buffer
//   pointer 1
//   nullptr
//   enum 3
//
// Anything can be thrown. A value that is not a std::exception is a failure too
// and reaches C++ again with its own type. The pointer is the same pointer.

import Core library "io";
import Cpp;
fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <string>
enum class Code { Bad = 3 };
inline int target = 0;
inline int Raise(int kind) {
  switch (kind) {
    case 0: throw 42;
    case 1: throw "literal";
    case 2: throw std::string("an owned string that is longer than the inline buffer");
    case 3: throw &target;
    case 4: throw nullptr;
    case 5: throw Code::Bad;
  }
  return kind;
}
inline void Show(int kind) {
  auto r = Carbon::Catch(kind);
  if (r) return;
  try { r.error().rethrow(); }
  catch (int n) { std::printf("int %d\n", n); }
  catch (decltype(nullptr)) { std::puts("nullptr"); }
  catch (const char* text) { std::printf("text %s\n", text); }
  catch (const std::string& text) { std::printf("string %s\n", text.c_str()); }
  catch (int* pointer) { std::printf("pointer %d\n", pointer == &target); }
  catch (Code code) { std::printf("enum %d\n", static_cast<int>(code)); }
}
inline void ShowAll() { for (int kind = 0; kind != 6; ++kind) Show(kind); }
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}

fn Run() -> i32 {
  Cpp.ShowAll();
  return 0;
}
