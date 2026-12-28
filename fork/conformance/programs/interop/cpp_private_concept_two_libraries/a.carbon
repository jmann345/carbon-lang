// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp;

private interface Scored {}
private constraint Ranked { extend require impls Scored; }
impl i32 as Scored {}

inline Cpp '''c++
template <Carbon::Scored T>
[[gnu::noinline]] inline int Score(T) { return 1; }
template <Carbon::Ranked T>
[[gnu::noinline]] inline int Rank(T) { return 10; }

inline int ScoreInA() { return Score(1); }
inline int RankInA() { return Rank(1); }
''';

fn ScoreInA() -> i32 { return Cpp.ScoreInA(); }
fn RankInA() -> i32 { return Cpp.RankInA(); }
