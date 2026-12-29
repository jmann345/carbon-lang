// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

choice Opt(T: Core.Copy & Core.Destroy) { Some(value: T), None }

fn Wrap[T: Core.Copy & Core.Destroy](x: T) -> Opt(T) {
  return Opt(T).Some(x);
}

fn Keep[T: Core.Copy & Core.Destroy](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}
