// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   4
//
// In a template, `ref *p as C` names the object that `p` points to, if that is a
// `C` already, also if `C` adapts a tuple or a struct. A `ref` parameter changes
// that object and not a copy.

import Core library "io";

class Single { adapt (i32,); }
class Fields { adapt {.a: i32, .b: i32}; }

fn AddToSingle(ref single: Single) { (single as (i32,)).0 += 1; }
fn AddToFields(ref fields: Fields) { (fields as {.a: i32, .b: i32}).b += 1; }

fn PassSingle[template T: type](p: T*) { AddToSingle(ref *p as Single); }
fn PassFields[template T: type](p: T*) { AddToFields(ref *p as Fields); }

fn Run() {
  let tuple: (i32,) = (1,);
  var single: Single = tuple as Single;
  PassSingle(&single);
  Core.Print((single as (i32,)).0);
  let structure: {.a: i32, .b: i32} = {.a = 0, .b = 3};
  var fields: Fields = structure as Fields;
  PassFields(&fields);
  Core.Print((fields as {.a: i32, .b: i32}).b);
}
