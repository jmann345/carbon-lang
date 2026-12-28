// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/const/compound_member.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/const/compound_member.carbon

// --- fail_mutating_receiver.carbon
library "[[@TEST_NAME]]";

interface Writable { fn Write(ref self); }
class Row {}
impl Row as Writable { fn Write(ref self); }

// Lookup finds Write. A reference to const Row cannot bind to ref self.
// CHECK:STDERR:        ╭─┤ fail_mutating_receiver.carbon:[[@LINE+13]]:29
// CHECK:STDERR:        │ impl Row as Writable { fn Write(ref self); }
// CHECK:STDERR:        ·                                 ────┬───
// CHECK:STDERR:        ·                                     ╰──┤ initializing function parameter
// CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Change(p: const Row*) { (*p).(Writable.Write)(); }
// CHECK:STDERR:        ·                             ┳━
// CHECK:STDERR:        ·                             ┗━━┫ error: cannot implicitly convert expression of
// CHECK:STDERR:        ·                                ┃        type `const Row` to `Row`
// CHECK:STDERR:        ·                                ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Change(p: const Row*) { (*p).(Writable.Write)(); }

// --- fail_late_const_impl.carbon
library "[[@TEST_NAME]]";

interface Readable { fn Read(self) -> i32; }
class Row {}
impl Row as Readable { fn Read(self) -> i32; }

// CHECK:STDERR:        ╭─┤ fail_late_const_impl.carbon:[[@LINE+16]]:40
// CHECK:STDERR: ->     │ fn Read(p: const Row*) -> i32 { return (*p).(Readable.Read)(); }
// CHECK:STDERR:        ·                                        ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: found `impl` that would
// CHECK:STDERR:        ·                                           ┃        change the result of an
// CHECK:STDERR:        ·                                           ┃        earlier use of
// CHECK:STDERR:        ·                                           ┃        `const Row as Readable`,
// CHECK:STDERR:        ·                                           ┃        which found no `impl`
// CHECK:STDERR:        ·                                           ┃        [PoisonedImplLookupEmptyResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl const Row as Readable { fn Read(self) -> i32; }
// CHECK:STDERR:        · ──────────────┬─────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupEmptyResultNoteBadImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Read(p: const Row*) -> i32 { return (*p).(Readable.Read)(); }

// The more specific impl would have supplied the earlier Read.
impl const Row as Readable { fn Read(self) -> i32; }

// --- fail_forward_const_impl.carbon
library "[[@TEST_NAME]]";

interface Readable { fn Read(self) -> i32; }
class Row {}
impl Row as Readable { fn Read(self) -> i32; }
impl const Row as Readable;

// The direct answer is incomplete. Don't fall back to Row's impl.
// CHECK:STDERR:        ╭─┤ fail_forward_const_impl.carbon:[[@LINE+8]]:40
// CHECK:STDERR: ->     │ fn Read(p: const Row*) -> i32 { return (*p).(Readable.Read)(); }
// CHECK:STDERR:        ·                                        ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: accessing member from impl
// CHECK:STDERR:        ·                                           ┃        before it has a defined value
// CHECK:STDERR:        ·                                           ┃        [ImplAccessMemberBeforeSet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Read(p: const Row*) -> i32 { return (*p).(Readable.Read)(); }

impl const Row as Readable { fn Read(self) -> i32; }

// --- fail_pointee_constness.carbon
library "[[@TEST_NAME]]";

interface Readable { fn Read(self) -> i32; }
impl i32* as Readable { fn Read(self) -> i32; }

// CHECK:STDERR:        ╭─┤ fail_pointee_constness.carbon:[[@LINE+10]]:40
// CHECK:STDERR: ->     │ fn Read(p: const i32*) -> i32 { return p.(Readable.Read)(); }
// CHECK:STDERR:        ·                                        ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: cannot access member of
// CHECK:STDERR:        ·                                           ┃        interface `Readable` in type
// CHECK:STDERR:        ·                                           ┃        `const i32*` that does not
// CHECK:STDERR:        ·                                           ┃        implement that interface
// CHECK:STDERR:        ·                                           ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Read(p: const i32*) -> i32 { return p.(Readable.Read)(); }
