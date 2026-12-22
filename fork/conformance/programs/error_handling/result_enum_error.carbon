// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: COMPILE-FAIL a `Core.Result` cannot carry a choice without payloads
// EXPECT-EXIT: 42
//
// The error of a `Core.Result` is a choice that enumerates the causes, as
// `IoError` is in docs/design/error_handling.md, "Constructing results".

choice IoError { NotFound, AccessDenied }

fn Open(id: i32) -> Core.Result(i32, IoError) {
  if (id < 0) { return Core.Result(i32, IoError).Failure(IoError.NotFound); }
  return Core.Result(i32, IoError).Success(id);
}

fn Run() -> i32 {
  if (let .Failure(e: IoError) = Open(-5)) {
    if (let .NotFound = e) { return 42; }
  }
  return 1;
}
