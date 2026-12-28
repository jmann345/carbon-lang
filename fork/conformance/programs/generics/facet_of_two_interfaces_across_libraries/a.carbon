// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
interface HasId { fn Id() -> i32; }
interface A {}
interface B {}
class Wrap(T: A & B) {}
class X {}
impl X as A {}
impl X as B {}
impl Wrap(X) as HasId { fn Id() -> i32 { return 4; } }
