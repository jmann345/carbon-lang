// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Cpp;

private interface Scored {}
private constraint Ranked { extend require impls Scored; }
impl i32 as Scored {}

inline Cpp '''c++
template <Carbon::Scored T>
[[gnu::noinline]] inline int Score(T) { return 2; }
template <Carbon::Ranked T>
[[gnu::noinline]] inline int Rank(T) { return 20; }

inline int ScoreInB() { return Score(1); }
inline int RankInB() { return Rank(1); }
''';

fn ScoreInB() -> i32 { return Cpp.ScoreInB(); }
fn RankInB() -> i32 { return Cpp.RankInB(); }
