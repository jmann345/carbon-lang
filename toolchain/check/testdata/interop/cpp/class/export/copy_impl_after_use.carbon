// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE

// C++ passes an object of a class with a `Core.Copy` impl by address. So the
// `impl` has to come before the first use of the complete class in C++.

// --- fail_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

class C { var n: i32; }

inline Cpp '''
int Take(Carbon::C c) { return c.n; }
''';

impl C as Core.Copy { fn Op(self) -> Self; }

// --- fail_field.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Inner { var n: i32; }
class Adapter { adapt Inner; }
class Outer { var adapters: array(Adapter, 2); }

inline Cpp '''
int Take(Carbon::Outer outer) { return 0; }
''';

impl Inner as Core.Copy { fn Op(self) -> Self; }

// --- fail_specific.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Generic(T: type) { var t: T; }
class Mark { var n: i32; }
class HasMark { var member: Generic(Mark); }

inline Cpp '''
int Take(Carbon::HasMark object) { return object.member.t.n; }
''';

impl Generic(Mark) as Core.Copy { fn Op(self) -> Self; }

// --- fail_blanket.carbon

library "[[@TEST_NAME]]";

import Cpp;

interface Copied {}
class C { var n: i32; }
impl C as Copied {}

inline Cpp '''
int Take(Carbon::C c) { return c.n; }
''';

impl forall [T: Copied] T as Core.Copy { fn Op(self) -> Self; }

// --- other_specific.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Generic(T: type) { var t: T; }
class HasInt { var member: Generic(i32); }

inline Cpp '''
int Take(Carbon::HasInt object) { return object.member.t; }
''';

// This doesn't copy a `HasInt`.
class Mark { var n: i32; }
impl Generic(Mark) as Core.Copy { fn Op(self) -> Self; }

// --- before_use.carbon

library "[[@TEST_NAME]]";

import Cpp;

class InClass {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self; }
}
class Declared { var n: i32; }
impl Declared as Core.Copy;

inline Cpp '''
int Take(Carbon::InClass a, Carbon::Declared b) { return a.n + b.n; }
''';

impl Declared as Core.Copy { fn Op(self) -> Self; }
