// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "account";

import Cpp inline '''c++
struct Account { int balance; };
''';

inline Cpp '''
inline Account* _Nonnull NewAccount() { static Account a{5}; return &a; }
''';

fn Open() -> Cpp.Account* { return Cpp.NewAccount(); }
fn Deposit(a: Cpp.Account*, n: i32) { a->balance += n; }
fn Balance(a: Cpp.Account*) -> i32 { return a->balance; }

interface Label { fn Get() -> i32; }
impl forall [T: type] T as Label { fn Get() -> i32 { return 1; } }
impl Cpp.Account as Label { fn Get() -> i32 { return 2; } }
