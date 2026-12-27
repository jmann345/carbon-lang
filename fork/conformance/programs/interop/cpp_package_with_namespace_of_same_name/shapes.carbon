// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Q library "shapes";

import library "parts";

class HasFirst { var first: First; }
class HasSecond { var second: Second; }
class HasInner { var inner: Q.Inner; }

fn MakeFirst(n: i32) -> HasFirst { return {.first = {.n = n}}; }
fn MakeSecond(n: i32) -> HasSecond { return {.second = {.n = n}}; }
fn MakeInner(n: i32) -> HasInner { return {.inner = {.n = n}}; }
