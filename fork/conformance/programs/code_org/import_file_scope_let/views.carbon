// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "views";

export import library "objects";

// The values of another file, in a value of this one.
let whole: (C, i32) = pair;
let nested: ((C, i32), C) = (pair, alone);
