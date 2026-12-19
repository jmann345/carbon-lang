// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/templates.md, "Functions with template parameters", quote
// EXPECT-STDOUT:
//   42
// QUOTE: `GetTemplate(h)` deduces `T` as `i32` from `Holder(T)` again, as `GetChecked(h)` does
// Pins the deduction of a template parameter through a class's arguments
// (the fork notes after the overview's `Convert` example): `Holder(T)` in the
// parameter's type is a deferred call, as upstream forms it, and deduction
// reads through it, so `GetTemplate(h)` deduces `T` as `i32` like
// `GetChecked(h)`, and the program prints 21 + 21 (pinned here; `Fork CI`
// does not run fixtures, and the conformance program
// generics/templates_deduce_class_args.carbon runs the same shape). The
// `Holder(T)*` and `Vec(N)` forms are pinned by the toolchain's
// generic/template/deduce_class_args.carbon.

import Core library "io";

class Holder(T: type) {
  var item: T;
}

fn GetChecked[T: Core.Copy](h: Holder(T)) -> T {
  return h.item;
}

fn GetTemplate[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Run() -> i32 {
  let h: Holder(i32) = {.item = 21};
  Core.Print(GetChecked(h) + GetTemplate(h));
  return 0;
}
