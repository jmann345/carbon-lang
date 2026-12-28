// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   right 2
//   root 3
//   ambiguous 4
//   hidden 5
//
// The catch rules of C++ hold after Carbon had the exception: a second base and a
// virtual base match with the adjusted address, and an ambiguous base and a
// private std::exception do not match.

import Core library "io";
import Cpp;
fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);
inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
struct Left { long pad = 1; virtual ~Left() = default; };
struct Right { int id = 2; virtual ~Right() = default; };
struct TwoBases : Left, Right {};
struct Root { int id = 3; virtual ~Root() = default; };
struct SideA : virtual Root {}; struct SideB : virtual Root {};
struct Diamond : SideA, SideB {};
struct CopyA : Root {}; struct CopyB : Root {};
struct Ambiguous : CopyA, CopyB { int own = 4; };
struct Hidden : private std::exception { int own = 5; };
inline int Raise(int kind) {
  switch (kind) {
    case 0: throw TwoBases();
    case 1: throw Diamond();
    case 2: throw Ambiguous();
    case 3: throw Hidden();
  }
  return kind;
}
inline void Show(int kind) {
  auto r = Carbon::Catch(kind);
  if (r) return;
  try { r.error().rethrow(); }
  catch (const Right& e) { std::printf("right %d\n", e.id); }
  catch (const Root& e) { std::printf("root %d\n", e.id); }
  catch (const std::exception&) { std::puts("std::exception"); }
  catch (const Ambiguous& e) { std::printf("ambiguous %d\n", e.own); }
  catch (const Hidden& e) { std::printf("hidden %d\n", e.own); }
}
inline void ShowAll() { for (int kind = 0; kind != 4; ++kind) Show(kind); }
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}
fn Run() -> i32 {
  Cpp.ShowAll();
  return 0;
}
