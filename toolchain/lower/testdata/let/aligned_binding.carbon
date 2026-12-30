// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE

// The value representation determines which type the binding stores.
// An integer and a one-element tuple store the wide value directly.
// The pair stores a pointer, even though the integer it refers to needs
// stronger alignment.

// --- wide_values.carbon

library "[[@TEST_NAME]]";

alias Wide = Core.Int(257);

fn Seed() -> Wide { return 17; }

let fixed: Wide = 23;
let scalar: Wide = Seed();
let single: (Wide,) = (Seed(),);
let pair: (Wide, i32) = (Seed(), 11);

fn ReadFixed() -> Wide { return fixed; }
fn ReadScalar() -> Wide { return scalar; }
fn ReadSingle() -> Wide { return single.0; }
fn ReadPair() -> Wide { return pair.0; }

// --- import_wide.carbon

library "[[@TEST_NAME]]";

import library "wide_values";

fn ReadImported() -> Wide { return scalar; }
fn ReadImportedSingle() -> Wide { return single.0; }
fn ReadImportedPair() -> Wide { return pair.0; }
