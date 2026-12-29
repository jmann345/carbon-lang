// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

class Square { var side: i32; }

fn Perimeter(s: Square) -> i32;
fn DoubledPerimeter(s: Square) -> i32;
fn Scaled(s: Square, factor: i32) -> i32;
fn InClass(s: Square) -> i32;
fn InFunction(s: Square) -> i32;
fn Structural(s: Square) -> i32;
