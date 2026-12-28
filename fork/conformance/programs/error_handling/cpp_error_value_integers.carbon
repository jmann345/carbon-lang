// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -128
//   255
//   -32768
//   65535
//   4294967295
//   -9223372036854775808
//   18446744073709551615
//   0
//   -128
//   -1
//
// Integers of each size arrive with their extreme values (late_throw has an
// i32). Report(2) stops at the call that throws.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
#include <cstdio>
#include <string>
template <typename T>
T Give(bool fail, T value) { if (fail) throw 1; return value; }
inline int8_t I8(bool f) { return Give<int8_t>(f, INT8_MIN); }
inline uint8_t U8(bool f) { return Give<uint8_t>(f, UINT8_MAX); }
inline int16_t I16(bool f) { return Give<int16_t>(f, INT16_MIN); }
inline uint16_t U16(bool f) { return Give<uint16_t>(f, UINT16_MAX); }
inline uint32_t U32(bool f) { return Give<uint32_t>(f, UINT32_MAX); }
inline int64_t I64(bool f) { return Give<int64_t>(f, INT64_MIN); }
inline uint64_t U64(bool f) { return Give<uint64_t>(f, UINT64_MAX); }
template <typename T>
void Show(T value) { puts(std::to_string(value).c_str()); }
''';

fn All(bad: i32) -> Core.Result((), Cpp.Exception) {
  Cpp.Show(Cpp.I8(bad == 1)?);
  Cpp.Show(Cpp.U8(bad == 2)?);
  Cpp.Show(Cpp.I16(bad == 3)?);
  Cpp.Show(Cpp.U16(bad == 4)?);
  Cpp.Show(Cpp.U32(bad == 5)?);
  Cpp.Show(Cpp.I64(bad == 6)?);
  Cpp.Show(Cpp.U64(bad == 7)?);
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(bad: i32) {
  match (All(bad)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(0);
  Report(2);
  return 0;
}
