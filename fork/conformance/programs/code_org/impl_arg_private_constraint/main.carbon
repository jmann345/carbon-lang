// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: LINK-FAIL the owner and importer use different names for the same impl of Wrap
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//
// Make exposes a specialization whose argument is a private named constraint.

import Core library "io";
import library "owner";

fn Run() { Core.Print(typeof(Make()).(HasId.Id)()); }
