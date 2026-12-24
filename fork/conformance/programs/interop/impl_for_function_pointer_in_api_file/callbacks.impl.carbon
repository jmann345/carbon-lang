// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "callbacks";

import Core library "io";
import Cpp;

fn PrintId() {
  Core.Print(Wrap(Cpp.Callback).(HasId.Id)());
}
