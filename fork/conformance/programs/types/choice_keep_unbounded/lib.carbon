// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

choice Opt(T: type) { Some(value: T), None }

fn Wrap[T: type](x: T) -> Opt(T) {
  return Opt(T).Some(x);
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}
