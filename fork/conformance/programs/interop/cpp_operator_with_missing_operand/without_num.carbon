// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
inline int Add(const Carbon::X* x) { return *x + *x; }
inline bool Equal(const Carbon::X* x) { return *x == *x; }
inline int AddOne(const Carbon::X* x) { return *x + 1; }

// The operator for `bool` gives a `Num`. Without it, `true` would be an `int`.
template <class T> concept AddsBool = requires(T& t) { t + true; };
// A null pointer and a list in braces can also be for `HasNum`.
template <class T> concept AddsNull = requires(T& t) { t + nullptr; };
template <class T> concept AddsBraces = requires(T& t) { t += {1}; };
inline int HasBool() { return AddsBool<Carbon::X>; }
inline int HasNull() { return AddsNull<Carbon::X>; }
inline int HasBraces() { return AddsBraces<Carbon::X>; }
''';

fn AddX(x: X*) -> i32 { return Cpp.Add(x); }
fn EqualX(x: X*) -> bool { return Cpp.Equal(x); }
fn AddInt(x: X*) -> i32 { return Cpp.AddOne(x); }
fn CanAddBool() -> i32 { return Cpp.HasBool(); }
fn CanAddNull() -> i32 { return Cpp.HasNull(); }
fn CanAddBraces() -> i32 { return Cpp.HasBraces(); }
