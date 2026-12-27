// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   16
//   7
//
// Library "a" declares `Maker.Make`; library "b" has a generic that calls it.
// This file names `Maker.Make` without completing its parameter or result
// types, before and after instantiating the generic twice, so the call has to
// replace the inexact declaration with the exact one.

library "main";

import Core library "io";
import library "a";
import library "b";

fn Take[T: type](unused t: T) {}

fn Run() -> i32 {
  Take(Maker.Make);
  Core.Print(CallMake(1 as i32, 5));
  Take(Maker.Make);
  Core.Print(CallMake(true, 2));
  Take(Maker.Make);
  return 0;
}
