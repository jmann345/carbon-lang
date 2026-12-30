// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";
import Cpp inline '''c++
#ifndef TOK
#define TOK
struct alignas(16) Tag { int Seven() const { return 7; } };
inline int Read(const Tag& t, int n) { return n + t.Seven(); }
union alignas(8) U {};
inline int ReadU(const U&, int n) { return n; }
#endif
''';
class Box { var t: Cpp.Tag; var n: i32; fn Sum(ref self: Self) -> i32 { return Cpp.Read(self.t, self.n); } }
fn Make() -> Box { return {.t = {}, .n = 4}; }
fn MakeTag() -> Cpp.Tag { return {}; }
fn Use(t: Cpp.Tag, n: i32) -> i32 { return Cpp.Read(t, n); }
class Gen(T: type) { var t: Cpp.Tag; var v: T; }
alias Tok = Cpp.Tag;
alias Hole = Cpp.U;
fn UseU(u: Cpp.U, n: i32) -> i32 { return Cpp.ReadU(u, n); }
