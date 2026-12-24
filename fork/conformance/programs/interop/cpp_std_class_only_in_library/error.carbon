// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "error";

import Cpp inline '''c++
#include <exception>
#include <thread>
''';

inline Cpp '''
inline std::exception* _Nonnull NewError() { static std::exception e; return &e; }
inline std::thread* _Nonnull NewThread() { static std::thread t; return &t; }
''';

fn Error() -> Cpp.std.exception* { return Cpp.NewError(); }
// This class is in an inline namespace of `std`.
fn Thread() -> Cpp.std.thread* { return Cpp.NewThread(); }
