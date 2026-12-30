// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "values";

class Owner(T: Core.Destroy) { var value: T; }
alias Entry = Owner(Core.Optional(i32));
