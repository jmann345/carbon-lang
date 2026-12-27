// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: LINK-FAIL the owner and importer use different names for the same impl of Wrap
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//
// Token supplies the implementation of the public interface function.

import Core library "io";
import library "owner";

fn Run() { Core.Print(Wrap(typeof(Token.(Op.Get))).(HasId.Id)()); }
