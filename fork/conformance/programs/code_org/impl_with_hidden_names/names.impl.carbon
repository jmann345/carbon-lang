// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "names";

import Core library "io";
import Cpp inline '''
using Callback = void (*)(int);
template <typename T> struct Box {};
void Function();
''';

interface HasKey { let Key: type; }
impl forall [T: type] T as HasKey where .Key = () {}
class Local {}

impl Wrap(HasElement where .Element = .Self.(HasKey.Key)) as HasId {
  fn Id() -> i32 { return 2; }
}
impl Wrap(HasElement where .Element == Local) as HasId {
  fn Id() -> i32 { return 3; }
}
impl Wrap(Cpp.Callback) as HasId {
  fn Id() -> i32 { return 4; }
}
impl Constant(Cpp.Box) as HasId {
  fn Id() -> i32 { return 5; }
}
impl Constant(Cpp.Function) as HasId {
  fn Id() -> i32 { return 6; }
}

fn PrintIds() {
  Core.Print(Local.(HasId.Id)());
  Core.Print(Wrap(HasElement where .Element = .Self.(HasKey.Key)).(HasId.Id)());
  Core.Print(Wrap(HasElement where .Element == Local).(HasId.Id)());
  Core.Print(Wrap(Cpp.Callback).(HasId.Id)());
  Core.Print(Constant(Cpp.Box).(HasId.Id)());
  Core.Print(Constant(Cpp.Function).(HasId.Id)());
}
