// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Core library "prelude/match";

// Protocol enabling user-defined classes (such as `Core.Optional`) to be
// pattern-matched as sum types in `match`, `if let`, `while let`, and
// `let ... else`.
//
// `ViewType` is a `choice` type whose alternatives define the sum type's
// match alternatives and parameter shapes (including `None()` vs `None`).
// `MatchView` projects `self` into a value of `ViewType`.
interface Match {
  let ViewType: type;
  fn MatchView(self) -> ViewType;
}
