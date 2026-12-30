// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "types";

base class Dynamic { var n: i32; virtual fn Id(unused self) -> i32 { return 1; } }
class Final { extend base: Dynamic; }
class OfDynamic { adapt Dynamic; }
class Box(T: Core.Destroy) { var v: T; }
class OfBox(T: Core.Destroy) { adapt Box(T); }
class Slot(T: Core.Destroy) { var full: bool; var v: Core.MaybeUnformed(T); }
choice Maybe(T: Core.Copy & Core.Destroy) { None, Some(x: T) }

interface RequiresMovable { require impls Core.Movable; }
impl Final as RequiresMovable {}

fn Replace[T: Core.Copy & Core.Movable](ref dst: T, src: T) { dst = src; }
fn Bounded[T: Core.Movable](unused p: Box(T)*) -> i32 { return 1; }
