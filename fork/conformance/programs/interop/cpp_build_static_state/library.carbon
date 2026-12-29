// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp;

fn AddOne(n: i32) -> i32 { return n + 1; }

inline Cpp '''c++
static auto lambda = [] {
  static int calls = 0;
  return ++calls;
};
inline int Lambda() { return lambda(); }

static struct {
  int Next() {
    static int calls = 0;
    return ++calls;
  }
} unnamed;
inline int Unnamed() { return unnamed.Next(); }

int start = 9;
static int variable = start;
static int registered = ++variable;
inline int Variable() { return ++variable; }

inline int Seed() { return 7; }
thread_local int per_thread = Seed();
inline int Thread() { return ++per_thread; }

inline int CallCarbon() { return Carbon::AddOne(5); }
''';

fn GetLambda() -> i32 { return Cpp.Lambda(); }
fn GetUnnamed() -> i32 { return Cpp.Unnamed(); }
fn GetVariable() -> i32 { return Cpp.Variable(); }
fn GetThread() -> i32 { return Cpp.Thread(); }
fn GetCarbon() -> i32 { return Cpp.CallCarbon(); }
