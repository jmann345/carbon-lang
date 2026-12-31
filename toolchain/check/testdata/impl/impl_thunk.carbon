// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/impl_thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/impl_thunk.carbon

// --- no_thunk_param_name_differs.carbon

library "[[@TEST_NAME]]";

interface I { fn F(x: Self); }

// This is OK, and does not require a thunk despite the parameter name differing.
class C {
  impl as I {
    fn F(not_x: C);
  }
}

// --- struct_conversion.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(x: {.a: (), .b: {}}) -> {.c: (), .d: {}};
}

impl () as I {
  //@dump-sem-ir-begin
  fn F(y: {.b: {}, .a: ()}) -> {.d: {}, .c: ()};
  //@dump-sem-ir-end
}

// --- inheritance_conversion.carbon

library "[[@TEST_NAME]]";

base class A {}
base class B { extend base: A; }
class C { extend base: B; }

interface X {
  fn F(ref self, other: Self*) -> Self*;
}

impl B as X {
  //@dump-sem-ir-begin
  fn F(ref self: A, other: A*) -> C*;
  //@dump-sem-ir-end
}

// --- inheritance_value_conversion.carbon

library "[[@TEST_NAME]]";

base class A {}
class B { extend base: A; }

interface X {
  fn F(self, other: Self);
}

impl B as X {
  //@dump-sem-ir-begin
  fn F(self: A, other: A);
  //@dump-sem-ir-end
}

// --- inheritance_value_conversion_pointer.carbon

library "[[@TEST_NAME]]";

base class A {}
base class B { extend base: A; }
class C { extend base: B; }

interface X {
  fn F(ref self, other: Self*) -> Self*;
}

impl B as X {
  //@dump-sem-ir-begin
  fn F(ref self: A, other: A*) -> C*;
  //@dump-sem-ir-end
}

// --- inheritance_value_conversion_pointer_addr.carbon

library "[[@TEST_NAME]]";

base class A {}
base class B { extend base: A; }
class C { extend base: B; }

interface X {
  fn F(ref self, other: Self*) -> Self*;
}

impl B as X {
  //@dump-sem-ir-begin
  fn F(ref self: A, other: A*) -> C*;
  //@dump-sem-ir-end
}

// --- inheritance_ref_conversion.carbon

library "[[@TEST_NAME]]";

base class A {}
base class B { extend base: A; }

interface X {
  fn F(self, ref other: Self);
}

impl B as X {
  //@dump-sem-ir-begin
  fn F(self: A, ref other: A);
  //@dump-sem-ir-end
}

// --- fail_ref_param_makes_new_object.carbon

library "[[@TEST_NAME]]";

class A {}
class B {
  impl as Core.ImplicitAs(A) {
    fn Convert(self) -> A;
  }
}

interface X {
  fn F(ref x: B);
}

impl A as X {
  // CHECK:STDERR:        ╭─┤ fail_ref_param_makes_new_object.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   fn F(ref x: B);
  // CHECK:STDERR:        ·   ───────┬───────
  // CHECK:STDERR:        ·          ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·             │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn F(ref x: A);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot bind reference of type `A` to expression of type `B`
  // CHECK:STDERR:        ·          │  ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ·          ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(ref x: A);
}

// --- form_parameter.carbon

interface I {
  let T: type;
  let Fm: Core.Form;
  fn F(x:? Fm, y: {.a: (), .b: ()});
}

class C {
  impl as I where .T = () and .Fm = form(ref ()) {
    //@dump-sem-ir-begin
    fn F(x:? form(ref ()), y: {.b: (), .a: ()});
    //@dump-sem-ir-end
  }
}

// --- fail_inheritance_value_conversion_copy_return.carbon

library "[[@TEST_NAME]]";

base class A {}
class B { extend base: A; }

interface X {
  fn F() -> Self;
}

impl A as X {
  //@dump-sem-ir-begin
  // CHECK:STDERR:        ╭─┤ fail_inheritance_value_conversion_copy_return.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   fn F() -> Self;
  // CHECK:STDERR:        ·   ───────┬───────
  // CHECK:STDERR:        ·          ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·             │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn F() -> B;
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: cannot copy value of type `A` [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F() -> B;
  //@dump-sem-ir-end
}

// --- fail_param_type_mismatch.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(a: Self);
}

class A {}
class B {}

impl A as I {
  // CHECK:STDERR:        ╭─┤ fail_param_type_mismatch.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   fn F(a: Self);
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·             │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn F(a: B);
  // CHECK:STDERR:        ·   ━━━━━┳━┯━━━
  // CHECK:STDERR:        ·        ┗━━━━┫ error: cannot implicitly convert expression of type `A` to `B`
  // CHECK:STDERR:        ·          │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·          ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(a: B);
}

// --- fail_return_mismatch.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F() -> Self;
}

class A {}
class B {}

impl A as I {
  // CHECK:STDERR:        ╭─┤ fail_return_mismatch.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   fn F() -> Self;
  // CHECK:STDERR:        ·   ───────┬───────
  // CHECK:STDERR:        ·          ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·             │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn F() -> B;
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: cannot implicitly convert expression of type `B` to `A`
  // CHECK:STDERR:        ·            ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F() -> B;
}

// --- return_empty_tuple_mismatch_allowed.carbon

library "[[@TEST_NAME]]";

interface I {
  fn HasReturn() -> Self;
  fn NoReturn();
  fn EmptyTupleReturn() -> ();
}

impl () as I {
  // OK, can `return HasReturn();` in thunk.
  fn HasReturn();

  // OK, exact match.
  fn NoReturn();

  // OK, same as `HasReturn`.
  fn EmptyTupleReturn();
}

// --- call_with_result_conversion.carbon

library "[[@TEST_NAME]]";

class A {}
class B {
  impl as Core.ImplicitAs(A) {
    fn Convert(self) -> A;
  }
}

interface I {
  fn SameResult(b: B) -> A;
  fn OtherResult(a: A) -> A;
  fn NoResult(b: B) -> ();
}

impl () as I {
  fn SameResult(a: A) -> A;
  fn OtherResult(a: A) -> B;
  fn NoResult(a: A);
}

// A direct call to a thunk is replaced with a call to the function of the impl,
// unless that has another type than the interface declares.
fn Call(a: A, b: B) {
  //@dump-sem-ir-begin
  ().(I.SameResult)(b);
  ().(I.OtherResult)(a);
  ().(I.NoResult)(b);
  //@dump-sem-ir-end
}

// --- call_with_val_result_conversion.carbon

library "[[@TEST_NAME]]";

class A {}
class B {
  impl as Core.ImplicitAs(A) {
    fn Convert(self) -> A;
  }
}

interface I {
  fn OtherResult(a: A) -> val A;
}

impl () as I {
  fn OtherResult(a: A) -> val B;
}

// The thunk can't convert a `val` result, so the caller converts the result of
// the function of the impl, and the call has the type that the interface
// declares.
fn Call(a: A) {
  //@dump-sem-ir-begin
  ().(I.OtherResult)(a);
  //@dump-sem-ir-end
}

// --- fail_val_result_not_convertible.carbon

library "[[@TEST_NAME]]";

class A {}
class B {}

interface I {
  fn F() -> val A;
}

// The result can't be converted. That is diagnosed once, here, and not again
// at each direct call.
impl () as I {
  // CHECK:STDERR:        ╭─┤ fail_val_result_not_convertible.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   fn F() -> val A;
  // CHECK:STDERR:        ·   ────────┬───────
  // CHECK:STDERR:        ·           ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·              │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn F() -> val B;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·      ┃        `<type component of form form(val B)>` to `A`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F() -> val B;
}

fn Call() {
  ().(I.F)();
  ().(I.F)();
}

// --- fail_return_empty_tuple_mismatch.carbon

library "[[@TEST_NAME]]";

interface I {
  fn NoReturn();
}

impl () as I {
  // TODO: The proposal says to reject this. But should we really do so?
  // CHECK:STDERR:        ╭─┤ fail_return_empty_tuple_mismatch.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   fn NoReturn();
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ previously declared with no return type
  // CHECK:STDERR:        ·             │ [FunctionRedeclReturnTypePreviousNoReturn]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn NoReturn() -> ();
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: function redeclaration differs because return type is `()`
  // CHECK:STDERR:        ·              ┃        [FunctionRedeclReturnTypeDiffers]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn NoReturn() -> ();
}

class C {}

impl C as I {
  // CHECK:STDERR:        ╭─┤ fail_return_empty_tuple_mismatch.carbon:[[@LINE+25]]:3
  // CHECK:STDERR:        │   fn NoReturn();
  // CHECK:STDERR:        ·   ───────┬──────
  // CHECK:STDERR:        ·          ╰──┤ previously declared with no return type
  // CHECK:STDERR:        ·             │ [FunctionRedeclReturnTypePreviousNoReturn]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn NoReturn() -> C;
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: function redeclaration differs because return type is `C`
  // CHECK:STDERR:        ·               ┃        [FunctionRedeclReturnTypeDiffers]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR: ->     ╭─┤ fail_param_type_incomplete.carbon
  // CHECK:STDERR:        · ┗━━┫ error: parameter has incomplete type `B` in function definition
  // CHECK:STDERR:        ·    ┃        [IncompleteTypeInFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ class B;
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │     fn F(c: C);
  // CHECK:STDERR:        ·     ─────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while building thunk calling this function [ThunkCallee]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn NoReturn() -> C;
}

// --- fail_param_type_incomplete.carbon

library "[[@TEST_NAME]]";

interface I(T: type) {
  fn F(a: T);
}

class B;

class C {
  impl as I(B) {
    // CHECK:STDERR:        ╭─┤ fail_param_type_incomplete.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │   fn F(a: T);
    // CHECK:STDERR:        ·   ─────┬─────
    // CHECK:STDERR:        ·        ╰──┤ while building thunk to match the signature of this function
    // CHECK:STDERR:        ·           │ [ThunkSignature]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     fn F(c: C);
    // CHECK:STDERR:        ·     ━━━━━┳━┯━━━
    // CHECK:STDERR:        ·          ┗━━━━┫ error: cannot implicitly convert expression of type `B` to `C`
    // CHECK:STDERR:        ·            │  ┃        [ConversionFailure]
    // CHECK:STDERR:        ·            ╰────┤ initializing function parameter [InCallToFunctionParam]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn F(c: C);
  }
}

// --- generic_function.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F[T: type](x: T*) -> T*;
}

impl () as I {
  //@dump-sem-ir-begin
  fn F[U: Core.Copy](x: U) -> U { return x; }
  //@dump-sem-ir-end
}

// --- generic_method.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F[T: type](self, x: T*) -> T*;
}

impl () as I {
  //@dump-sem-ir-begin
  fn F[U: Core.Copy](unused self: (), x: U) -> U { return x; }
  //@dump-sem-ir-end
}

// --- generic_interface.carbon

library "[[@TEST_NAME]]";

interface I(T: type) {
  fn F() -> {.a: T, .b: T};
}

impl () as I({}) {
  //@dump-sem-ir-begin
  fn F() -> {.b: {}, .a: {}};
  //@dump-sem-ir-end
}

// --- fail_copy_reference_result.carbon

library "[[@TEST_NAME]]";

// The interface promises a new object. Returning a reference from the
// implementation requires a copy even though the result types match.
class Locked { var p: ()*; }
interface Get { fn Read(ref self) -> Locked; }
class Holder { var item: Locked; }
impl Holder as Get {
  // CHECK:STDERR:        ╭─┤ fail_copy_reference_result.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ interface Get { fn Read(ref self) -> Locked; }
  // CHECK:STDERR:        ·                 ┬───────────────────────────
  // CHECK:STDERR:        ·                 ╰──┤ while building thunk to match the signature of this
  // CHECK:STDERR:        ·                    │ function
  // CHECK:STDERR:        ·                    │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(ref self) -> ref Locked { return self.item; }
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·      ┃        `<type component of form form(ref Locked)>`
  // CHECK:STDERR:        ·      ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(ref self) -> ref Locked { return self.item; }
}

// --- fail_var_parameter_reference_result.carbon

library "[[@TEST_NAME]]";

// The result category changes. A forwarding call would initialize the
// implementation's parameter by copying the caller's copy.
interface Get { fn Read(var p: ()*) -> (); }
impl () as Get {
  // CHECK:STDERR:        ╭─┤ fail_var_parameter_reference_result.carbon:[[@LINE+14]]:11
  // CHECK:STDERR:        │ interface Get { fn Read(var p: ()*) -> (); }
  // CHECK:STDERR:        ·                 ┬─────────────────────────
  // CHECK:STDERR:        ·                 ╰──┤ adapting to this signature would copy the argument into the
  // CHECK:STDERR:        ·                    │ `var` parameter
  // CHECK:STDERR:        ·                    │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(var p: ()*) -> ref ();
  // CHECK:STDERR:        ·           ┳━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·              ┃        the interface signature
  // CHECK:STDERR:        ·              ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(var p: ()*) -> ref ();
}

// --- fail_value_to_var_reference_result.carbon

library "[[@TEST_NAME]]";

// A value parameter in the interface still requires a copy into the
// implementation's `var` parameter when the result needs a thunk.
interface Get { fn Read(p: ()*) -> (); }
impl () as Get {
  // CHECK:STDERR:        ╭─┤ fail_value_to_var_reference_result.carbon:[[@LINE+14]]:11
  // CHECK:STDERR:        │ interface Get { fn Read(p: ()*) -> (); }
  // CHECK:STDERR:        ·                 ┬─────────────────────
  // CHECK:STDERR:        ·                 ╰──┤ adapting to this signature would copy the argument into the
  // CHECK:STDERR:        ·                    │ `var` parameter
  // CHECK:STDERR:        ·                    │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(var p: ()*) -> ref ();
  // CHECK:STDERR:        ·           ┳━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·              ┃        the interface signature
  // CHECK:STDERR:        ·              ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(var p: ()*) -> ref ();
}

// --- fail_var_parameter_reference_for_value_result.carbon

library "[[@TEST_NAME]]";

// Reading a value from the implementation's reference result also needs a
// forwarding call, which would copy the argument into the `var` parameter.
interface Get { fn Read(var p: ()*) -> val (); }
impl () as Get {
  // CHECK:STDERR:        ╭─┤ fail_var_parameter_reference_for_value_result.carbon:[[@LINE+14]]:11
  // CHECK:STDERR:        │ interface Get { fn Read(var p: ()*) -> val (); }
  // CHECK:STDERR:        ·                 ┬─────────────────────────────
  // CHECK:STDERR:        ·                 ╰──┤ adapting to this signature would copy the argument into the
  // CHECK:STDERR:        ·                    │ `var` parameter
  // CHECK:STDERR:        ·                    │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(var p: ()*) -> ref ();
  // CHECK:STDERR:        ·           ┳━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·              ┃        the interface signature
  // CHECK:STDERR:        ·              ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(var p: ()*) -> ref ();
}

// --- value_result_for_new_object.carbon

library "[[@TEST_NAME]]";

// The interface declares a new object and the impl returns a value. The thunk
// initializes the object by copying the value.
interface Make { fn Get(self) -> {.a: ()}; }
impl () as Make {
  fn Get(self) -> val {.a: ()} { return {.a = self}; }
}

// --- fail_value_result_for_new_object_not_copyable.carbon

library "[[@TEST_NAME]]";

class Locked {}

var l: Locked = {};

interface Make { fn Get(self) -> Locked; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_value_result_for_new_object_not_copyable.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ interface Make { fn Get(self) -> Locked; }
  // CHECK:STDERR:        ·                  ┬──────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ while building thunk to match the signature of this
  // CHECK:STDERR:        ·                     │ function
  // CHECK:STDERR:        ·                     │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get(unused self) -> val Locked { return l; }
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·      ┃        `<type component of form form(val Locked)>`
  // CHECK:STDERR:        ·      ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(unused self) -> val Locked { return l; }
}

// --- fail_var_parameter_value_for_new_object_result.carbon

library "[[@TEST_NAME]]";

// Copying the implementation's value result into a new object also needs a
// forwarding call, which would copy the argument into the `var` parameter.
interface Make { fn Get(var p: ()*) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_parameter_value_for_new_object_result.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ interface Make { fn Get(var p: ()*) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬──────────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get(var p: ()*) -> val {.a: ()};
  // CHECK:STDERR:        ·          ┳━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·             ┃        the interface signature
  // CHECK:STDERR:        ·             ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(var p: ()*) -> val {.a: ()};
}

// --- fail_var_in_tuple_pattern_reference_result.carbon

library "[[@TEST_NAME]]";

// Each element of a tuple or struct pattern is a parameter of the call, so the
// same holds for a `var` among them.
interface Make { fn Get((p: ()*, var q: ()*)) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_in_tuple_pattern_reference_result.carbon:[[@LINE+14]]:19
  // CHECK:STDERR:        │ interface Make { fn Get((p: ()*, var q: ()*)) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬────────────────────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get((p: ()*, var q: ()*)) -> ref {.a: ()};
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot adapt an implementation with a `var`
  // CHECK:STDERR:        ·                      ┃        parameter to the interface signature
  // CHECK:STDERR:        ·                      ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get((p: ()*, var q: ()*)) -> ref {.a: ()};
}

// --- fail_var_in_struct_pattern_reference_result.carbon

library "[[@TEST_NAME]]";

interface Make { fn Get({.p = p: ()*, .q = {var r: ()*}}) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_in_struct_pattern_reference_result.carbon:[[@LINE+15]]:30
  // CHECK:STDERR:        │ interface Make { fn Get({.p = p: ()*, .q = {var r: ()*}}) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬────────────────────────────────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get({.p = p: ()*, .q = {var r: ()*}}) -> ref {.a: ()};
  // CHECK:STDERR:        ·                              ┳━━━━━━━━━
  // CHECK:STDERR:        ·                              ┗━━┫ error: cannot adapt an implementation with a
  // CHECK:STDERR:        ·                                 ┃        `var` parameter to the interface
  // CHECK:STDERR:        ·                                 ┃        signature
  // CHECK:STDERR:        ·                                 ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get({.p = p: ()*, .q = {var r: ()*}}) -> ref {.a: ()};
}

// --- fail_var_nested_in_patterns_value_result.carbon

library "[[@TEST_NAME]]";

interface Make { fn Get({.p = (p: ()*, {.q = q: ()*})}) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_nested_in_patterns_value_result.carbon:[[@LINE+15]]:31
  // CHECK:STDERR:        │ interface Make { fn Get({.p = (p: ()*, {.q = q: ()*})}) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬──────────────────────────────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get({.p = (p: ()*, {.q = var q: ()*})}) -> val {.a: ()};
  // CHECK:STDERR:        ·                               ┳━━━━━━━━━
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot adapt an implementation with a
  // CHECK:STDERR:        ·                                  ┃        `var` parameter to the interface
  // CHECK:STDERR:        ·                                  ┃        signature
  // CHECK:STDERR:        ·                                  ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get({.p = (p: ()*, {.q = var q: ()*})}) -> val {.a: ()};
}

// --- fail_var_aggregate_pattern_reference_result.carbon

library "[[@TEST_NAME]]";

interface Make { fn Get(var (p: ()*, q: ()*)) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_aggregate_pattern_reference_result.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ interface Make { fn Get(var (p: ()*, q: ()*)) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬────────────────────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get(var (p: ()*, q: ()*)) -> ref {.a: ()};
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·             ┃        the interface signature
  // CHECK:STDERR:        ·             ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(var (p: ()*, q: ()*)) -> ref {.a: ()};
}

// --- fail_var_parameter_with_default_reference_result.carbon

library "[[@TEST_NAME]]";

interface Make { fn Get(p: ()) -> {.a: ()}; }
impl () as Make {
  // CHECK:STDERR:        ╭─┤ fail_var_parameter_with_default_reference_result.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │ interface Make { fn Get(p: ()) -> {.a: ()}; }
  // CHECK:STDERR:        ·                  ┬─────────────────────────
  // CHECK:STDERR:        ·                  ╰──┤ adapting to this signature would copy the argument into
  // CHECK:STDERR:        ·                     │ the `var` parameter
  // CHECK:STDERR:        ·                     │ [ImplThunkVarParamHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Get(var p: () = ()) -> ref {.a: ()};
  // CHECK:STDERR:        ·          ┳━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot adapt an implementation with a `var` parameter to
  // CHECK:STDERR:        ·             ┃        the interface signature
  // CHECK:STDERR:        ·             ┃        [ImplThunkVarParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(var p: () = ()) -> ref {.a: ()};
}

// --- fail_value_result_for_reference.carbon

library "[[@TEST_NAME]]";

// A value can't stand in for a reference: the interface's caller may write
// through it.
interface Get { fn Read(ref self) -> ref (); }
class Box { var n: (); }
impl Box as Get {
  // CHECK:STDERR:        ╭─┤ fail_value_result_for_reference.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ interface Get { fn Read(ref self) -> ref (); }
  // CHECK:STDERR:        ·                 ──────────┬─────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the interface's function returns a reference here
  // CHECK:STDERR:        ·                              │ [ImplReturnsNonReferenceInterface]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(ref self) -> val () { return self.n; }
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: implementation must return a reference, as the interface declares
  // CHECK:STDERR:        ·       ┃        [ImplReturnsNonReference]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(ref self) -> val () { return self.n; }
}

// --- fail_new_object_result_for_reference.carbon

library "[[@TEST_NAME]]";

interface Get { fn Read(ref self) -> ref (); }
class Box { var n: (); }
impl Box as Get {
  // CHECK:STDERR:        ╭─┤ fail_new_object_result_for_reference.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ interface Get { fn Read(ref self) -> ref (); }
  // CHECK:STDERR:        ·                 ──────────┬─────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the interface's function returns a reference here
  // CHECK:STDERR:        ·                              │ [ImplReturnsNonReferenceInterface]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(unused ref self) -> () { return (); }
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: implementation must return a reference, as the interface declares
  // CHECK:STDERR:        ·       ┃        [ImplReturnsNonReference]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(unused ref self) -> () { return (); }
}

// --- fail_generic_value_result_for_reference.carbon

library "[[@TEST_NAME]]";

// Reported once for the impl, not once for each use of it.
interface Get(T: type) { fn Read(ref self) -> ref T; }
class Box(T: type) { var n: T; }
impl forall [T: type] Box(T) as Get(T) {
  // CHECK:STDERR:        ╭─┤ fail_generic_value_result_for_reference.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ interface Get(T: type) { fn Read(ref self) -> ref T; }
  // CHECK:STDERR:        ·                          ─┬─────────────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the interface's function returns a reference here
  // CHECK:STDERR:        ·                              │ [ImplReturnsNonReferenceInterface]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Read(ref self) -> val T { return self.n; }
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: implementation must return a reference, as the interface declares
  // CHECK:STDERR:        ·       ┃        [ImplReturnsNonReference]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Read(ref self) -> val T { return self.n; }
}

fn Use(ref a: Box(()), ref b: Box({})) {
  a.(Get(()).Read)();
  b.(Get({}).Read)();
}

// --- fail_todo_deduced_reference_result.carbon

library "[[@TEST_NAME]]";

// A deduced return type is not supported for an impl member yet. That is the
// only error: the impl does return a reference.
interface Make { fn Get(ref self) -> ref (); }
class Box { var n: (); }
impl Box as Make {
  // CHECK:STDERR:        ╭─┤ fail_todo_deduced_reference_result.carbon:[[@LINE+8]]:20
  // CHECK:STDERR: ->     │   fn Get(ref self) -> ref auto { return self.n; }
  // CHECK:STDERR:        ·                    ┳━━━━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·                       ┃        `deduced return type for `impl` member`
  // CHECK:STDERR:        ·                       ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(ref self) -> ref auto { return self.n; }
}

// CHECK:STDOUT: --- struct_conversion.carbon = $struct_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.a.b.391: type = struct_type {.a: %empty_tuple.type, .b: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %struct_type.c.d.15a: type = struct_type {.c: %empty_tuple.type, .d: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.b.a.40c: type = struct_type {.b: %empty_struct_type, .a: %empty_tuple.type} [concrete]
// CHECK:STDOUT:   %pattern_type.231: type = pattern_type %struct_type.b.a.40c [concrete]
// CHECK:STDOUT:   %y.param_patt: %pattern_type.231 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.231 = wrapper_binding_pattern y, %y.param_patt [concrete]
// CHECK:STDOUT:   %struct_type.d.c.b36: type = struct_type {.d: %empty_struct_type, .c: %empty_tuple.type} [concrete]
// CHECK:STDOUT:   %.4b1: Core.Form = init_form %struct_type.d.c.b36 [concrete]
// CHECK:STDOUT:   %pattern_type.844: type = pattern_type %struct_type.d.c.b36 [concrete]
// CHECK:STDOUT:   %return.param_patt.4a9: %pattern_type.844 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.706: %pattern_type.844 = return_slot_pattern %return.param_patt.4a9, %struct_type.d.c.b36 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.1: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_48.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.2: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_48.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %struct: %struct_type.c.d.15a = struct_value (%empty_tuple, %empty_struct) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @empty_tuple.type.as.I.impl: %.loc8_7.2 as %I.ref {
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_48.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_48.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1] {
// CHECK:STDOUT:     %y.param_patt: %pattern_type.231 = value_param_pattern [concrete = constants.%y.param_patt]
// CHECK:STDOUT:     %y.patt: %pattern_type.231 = wrapper_binding_pattern y, %y.param_patt [concrete = constants.%y.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.844 = out_param_pattern [concrete = constants.%return.param_patt.4a9]
// CHECK:STDOUT:     %return.patt: %pattern_type.844 = return_slot_pattern %return.param_patt, %struct_type.d.c [concrete = constants.%return.patt.706]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_38.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc10_38.2: type = converted %.loc10_38.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     %.loc10_46.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc10_46.2: type = converted %.loc10_46.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %struct_type.d.c: type = struct_type {.d: %empty_struct_type, .c: %empty_tuple.type} [concrete = constants.%struct_type.d.c.b36]
// CHECK:STDOUT:     %.loc10_47: Core.Form = init_form %struct_type.d.c [concrete = constants.%.4b1]
// CHECK:STDOUT:     %y.param: %struct_type.b.a.40c = value_param call_param0
// CHECK:STDOUT:     %.loc10_26: type = splice_block %struct_type.b.a [concrete = constants.%struct_type.b.a.40c] {
// CHECK:STDOUT:       %.loc10_17.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:       %.loc10_17.2: type = converted %.loc10_17.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:       %.loc10_25.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:       %.loc10_25.2: type = converted %.loc10_25.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:       %struct_type.b.a: type = struct_type {.b: %empty_struct_type, .a: %empty_tuple.type} [concrete = constants.%struct_type.b.a.40c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y: %struct_type.b.a.40c = wrapper_binding y, %y.param
// CHECK:STDOUT:     %return.param: ref %struct_type.d.c.b36 = out_param call_param1
// CHECK:STDOUT:     %return: ref %struct_type.d.c.b36 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_48.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_48.2 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %empty_tuple.type.as.I.impl.F.decl.loc10_48.1
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @empty_tuple.type.as.I.impl.F.loc10_48.1(%y.param: %struct_type.b.a.40c) -> out %return.param: %struct_type.d.c.b36;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @empty_tuple.type.as.I.impl.F.loc10_48.2(%x.param: %struct_type.a.b.391) -> out %return.param: %struct_type.c.d.15a [thunk @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_48.1 for @I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.F(constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = name_ref F, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_48.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1]
// CHECK:STDOUT:   %.loc10_48.1: ref %struct_type.d.c.b36 = temporary_storage
// CHECK:STDOUT:   %.loc10_48.2: %empty_struct_type = struct_access %x.param, element1
// CHECK:STDOUT:   %.loc10_48.3: %empty_tuple.type = struct_access %x.param, element0
// CHECK:STDOUT:   %struct: %struct_type.b.a.40c = struct_value (%.loc10_48.2, %.loc10_48.3)
// CHECK:STDOUT:   %.loc10_48.4: %struct_type.b.a.40c = converted %x.param, %struct
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.call: init %struct_type.d.c.b36 to %.loc10_48.1 = call %F.ref(%.loc10_48.4)
// CHECK:STDOUT:   %.loc10_48.5: ref %struct_type.d.c.b36 = temporary %.loc10_48.1, %empty_tuple.type.as.I.impl.F.call
// CHECK:STDOUT:   %.loc10_48.6: ref %empty_tuple.type = struct_access %.loc10_48.5, element1
// CHECK:STDOUT:   %.loc10_48.7: ref %empty_tuple.type = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc10_48.8: init %empty_tuple.type to %.loc10_48.7 = tuple_init () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_48.9: init %empty_tuple.type = converted %.loc10_48.6, %.loc10_48.8 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_48.10: init %empty_tuple.type to %.loc10_48.7 = in_place_init %.loc10_48.9 [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %.loc10_48.11: ref %empty_struct_type = struct_access %.loc10_48.5, element0
// CHECK:STDOUT:   %.loc10_48.12: ref %empty_struct_type = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc10_48.13: init %empty_struct_type to %.loc10_48.12 = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_48.14: init %empty_struct_type = converted %.loc10_48.11, %.loc10_48.13 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_48.15: init %empty_struct_type to %.loc10_48.12 = in_place_init %.loc10_48.14 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_48.16: init %struct_type.c.d.15a to %return.param = struct_init (%.loc10_48.10, %.loc10_48.15) [concrete = constants.%struct]
// CHECK:STDOUT:   %.loc10_48.17: init %struct_type.c.d.15a = converted %empty_tuple.type.as.I.impl.F.call, %.loc10_48.16 [concrete = constants.%struct]
// CHECK:STDOUT:   return %.loc10_48.17 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_48.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_48.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_48.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_48.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_48.3(%self.param: ref %struct_type.d.c.b36) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_48.3(%self.param: ref %struct_type.d.c.b36) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- inheritance_conversion.carbon = $inheritance_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @B.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.8fb: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.e64: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.8fb [concrete]
// CHECK:STDOUT:   %ptr.d43: type = ptr_type %A [concrete]
// CHECK:STDOUT:   %pattern_type.8a5: type = pattern_type %ptr.d43 [concrete]
// CHECK:STDOUT:   %other.param_patt.7dd: %pattern_type.8a5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.125: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt.7dd [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %.8fa: Core.Form = init_form %ptr.6b6 [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %return.param_patt.ada: %pattern_type.fcb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.783: %pattern_type.fcb = return_slot_pattern %return.param_patt.ada, %ptr.6b6 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.1: type = fn_type @B.as.X.impl.F.loc14_37.1 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.1: %B.as.X.impl.F.type.e62214.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %B, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %ptr.432: type = ptr_type %B [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.2: type = fn_type @B.as.X.impl.F.loc14_37.2 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.2: %B.as.X.impl.F.type.e62214.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.7ca: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.432, (%Copy.impl_witness.7ca) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.416: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.0ee: type = fn_type_with_self_type %Copy.WithSelf.Op.type.416, %Copy.facet [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.874: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.462: %ptr.as.Copy.impl.Op.type.874 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.462, @ptr.as.Copy.impl.Op(%B) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.X.impl: %B.ref as %X.ref {
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.1: %B.as.X.impl.F.type.e62214.1 = fn_decl @B.as.X.impl.F.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = ref_param_pattern [concrete = constants.%self.param_patt.8fb]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.e64]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.8a5 = value_param_pattern [concrete = constants.%other.param_patt.7dd]
// CHECK:STDOUT:     %other.patt: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.125]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fcb = out_param_pattern [concrete = constants.%return.param_patt.ada]
// CHECK:STDOUT:     %return.patt: %pattern_type.fcb = return_slot_pattern %return.param_patt, %ptr.loc14_36 [concrete = constants.%return.patt.783]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc14_36: type = ptr_type %C.ref [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %.loc14_36: Core.Form = init_form %ptr.loc14_36 [concrete = constants.%.8fa]
// CHECK:STDOUT:     %self.param: ref %A = ref_param call_param0
// CHECK:STDOUT:     %A.ref.loc14_18: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %self: ref %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %ptr.d43 = value_param call_param1
// CHECK:STDOUT:     %.loc14_29: type = splice_block %ptr.loc14_29 [concrete = constants.%ptr.d43] {
// CHECK:STDOUT:       %A.ref.loc14_28: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %ptr.loc14_29: type = ptr_type %A.ref.loc14_28 [concrete = constants.%ptr.d43]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %other: %ptr.d43 = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref %ptr.6b6 = out_param call_param2
// CHECK:STDOUT:     %return: ref %ptr.6b6 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.2: %B.as.X.impl.F.type.e62214.2 = fn_decl @B.as.X.impl.F.loc14_37.2 [concrete = constants.%B.as.X.impl.F.d505bd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT:   .C = <poisoned>
// CHECK:STDOUT:   .F = %B.as.X.impl.F.decl.loc14_37.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.1(%self.param: ref %A, %other.param: %ptr.d43) -> out %return.param: %ptr.6b6;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.2(%self.param: ref %B, %other.param: %ptr.432) -> out %return.param: %ptr.432 [thunk @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %B.as.X.impl.F.type.e62214.1 = name_ref F, @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1]
// CHECK:STDOUT:   %B.as.X.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:   %.loc14_37.1: ref %A = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc14_37.2: ref %A = converted %self.param, %.loc14_37.1
// CHECK:STDOUT:   %.loc14_37.3: ref %B = deref %other.param
// CHECK:STDOUT:   %.loc14_37.4: ref %A = class_element_access %.loc14_37.3, element0
// CHECK:STDOUT:   %addr.loc14_37.1: %ptr.d43 = addr_of %.loc14_37.4
// CHECK:STDOUT:   %.loc14_37.5: %ptr.d43 = converted %other.param, %addr.loc14_37.1
// CHECK:STDOUT:   %B.as.X.impl.F.call: init %ptr.6b6 = call %B.as.X.impl.F.bound(%.loc14_37.2, %.loc14_37.5)
// CHECK:STDOUT:   %.loc14_37.6: %ptr.6b6 = value_of_initializer %B.as.X.impl.F.call
// CHECK:STDOUT:   %.loc14_37.7: %ptr.6b6 = converted %B.as.X.impl.F.call, %.loc14_37.6
// CHECK:STDOUT:   %.loc14_37.8: ref %C = deref %.loc14_37.7
// CHECK:STDOUT:   %.loc14_37.9: ref %B = class_element_access %.loc14_37.8, element0
// CHECK:STDOUT:   %addr.loc14_37.2: %ptr.432 = addr_of %.loc14_37.9
// CHECK:STDOUT:   %.loc14_37.10: %ptr.432 = converted %B.as.X.impl.F.call, %addr.loc14_37.2
// CHECK:STDOUT:   %impl.elem0: %.0ee = impl_witness_access constants.%Copy.impl_witness.7ca, element0 [concrete = constants.%ptr.as.Copy.impl.Op.462]
// CHECK:STDOUT:   %bound_method.loc14_37.1: <bound method> = bound_method %.loc14_37.10, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%B) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_37.2: <bound method> = bound_method %.loc14_37.10, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.432 = call %bound_method.loc14_37.2(%.loc14_37.10)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- inheritance_value_conversion.carbon = $inheritance_value_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @B.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.04e: %pattern_type.9ef = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.7cd: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.04e [concrete]
// CHECK:STDOUT:   %other.param_patt.484: %pattern_type.9ef = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.daf: %pattern_type.9ef = wrapper_binding_pattern other, %other.param_patt.484 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.1: type = fn_type @B.as.X.impl.F.loc13_26.1 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.1: %B.as.X.impl.F.type.e62214.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %B, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.2: type = fn_type @B.as.X.impl.F.loc13_26.2 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.2: %B.as.X.impl.F.type.e62214.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.X.impl: %B.ref as %X.ref {
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc13_26.1: %B.as.X.impl.F.type.e62214.1 = fn_decl @B.as.X.impl.F.loc13_26.1 [concrete = constants.%B.as.X.impl.F.d505bd.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = value_param_pattern [concrete = constants.%self.param_patt.04e]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.7cd]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.9ef = value_param_pattern [concrete = constants.%other.param_patt.484]
// CHECK:STDOUT:     %other.patt: %pattern_type.9ef = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.daf]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %A = value_param call_param0
// CHECK:STDOUT:     %A.ref.loc13_14: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %self: %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %A = value_param call_param1
// CHECK:STDOUT:     %A.ref.loc13_24: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %other: %A = wrapper_binding other, %other.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc13_26.2: %B.as.X.impl.F.type.e62214.2 = fn_decl @B.as.X.impl.F.loc13_26.2 [concrete = constants.%B.as.X.impl.F.d505bd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT:   .F = %B.as.X.impl.F.decl.loc13_26.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc13_26.1(%self.param: %A, %other.param: %A);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc13_26.2(%self.param: %B, %other.param: %B) [thunk @B.as.X.impl.%B.as.X.impl.F.decl.loc13_26.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %B.as.X.impl.F.type.e62214.1 = name_ref F, @B.as.X.impl.%B.as.X.impl.F.decl.loc13_26.1 [concrete = constants.%B.as.X.impl.F.d505bd.1]
// CHECK:STDOUT:   %B.as.X.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:   %.loc13_26.1: ref %A = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc13_26.2: ref %A = converted %self.param, %.loc13_26.1
// CHECK:STDOUT:   %.loc13_26.3: %A = acquire_value %.loc13_26.2
// CHECK:STDOUT:   %.loc13_26.4: ref %A = class_element_access %other.param, element0
// CHECK:STDOUT:   %.loc13_26.5: ref %A = converted %other.param, %.loc13_26.4
// CHECK:STDOUT:   %.loc13_26.6: %A = acquire_value %.loc13_26.5
// CHECK:STDOUT:   %B.as.X.impl.F.call: init %empty_tuple.type = call %B.as.X.impl.F.bound(%.loc13_26.3, %.loc13_26.6)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- inheritance_value_conversion_pointer.carbon = $inheritance_value_conversion_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @B.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.8fb: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.e64: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.8fb [concrete]
// CHECK:STDOUT:   %ptr.d43: type = ptr_type %A [concrete]
// CHECK:STDOUT:   %pattern_type.8a5: type = pattern_type %ptr.d43 [concrete]
// CHECK:STDOUT:   %other.param_patt.7dd: %pattern_type.8a5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.125: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt.7dd [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %.8fa: Core.Form = init_form %ptr.6b6 [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %return.param_patt.ada: %pattern_type.fcb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.783: %pattern_type.fcb = return_slot_pattern %return.param_patt.ada, %ptr.6b6 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.1: type = fn_type @B.as.X.impl.F.loc14_37.1 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.1: %B.as.X.impl.F.type.e62214.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %B, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %ptr.432: type = ptr_type %B [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.2: type = fn_type @B.as.X.impl.F.loc14_37.2 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.2: %B.as.X.impl.F.type.e62214.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.7ca: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.432, (%Copy.impl_witness.7ca) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.416: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.0ee: type = fn_type_with_self_type %Copy.WithSelf.Op.type.416, %Copy.facet [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.874: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.462: %ptr.as.Copy.impl.Op.type.874 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.462, @ptr.as.Copy.impl.Op(%B) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.X.impl: %B.ref as %X.ref {
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.1: %B.as.X.impl.F.type.e62214.1 = fn_decl @B.as.X.impl.F.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = ref_param_pattern [concrete = constants.%self.param_patt.8fb]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.e64]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.8a5 = value_param_pattern [concrete = constants.%other.param_patt.7dd]
// CHECK:STDOUT:     %other.patt: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.125]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fcb = out_param_pattern [concrete = constants.%return.param_patt.ada]
// CHECK:STDOUT:     %return.patt: %pattern_type.fcb = return_slot_pattern %return.param_patt, %ptr.loc14_36 [concrete = constants.%return.patt.783]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc14_36: type = ptr_type %C.ref [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %.loc14_36: Core.Form = init_form %ptr.loc14_36 [concrete = constants.%.8fa]
// CHECK:STDOUT:     %self.param: ref %A = ref_param call_param0
// CHECK:STDOUT:     %A.ref.loc14_18: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %self: ref %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %ptr.d43 = value_param call_param1
// CHECK:STDOUT:     %.loc14_29: type = splice_block %ptr.loc14_29 [concrete = constants.%ptr.d43] {
// CHECK:STDOUT:       %A.ref.loc14_28: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %ptr.loc14_29: type = ptr_type %A.ref.loc14_28 [concrete = constants.%ptr.d43]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %other: %ptr.d43 = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref %ptr.6b6 = out_param call_param2
// CHECK:STDOUT:     %return: ref %ptr.6b6 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.2: %B.as.X.impl.F.type.e62214.2 = fn_decl @B.as.X.impl.F.loc14_37.2 [concrete = constants.%B.as.X.impl.F.d505bd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT:   .C = <poisoned>
// CHECK:STDOUT:   .F = %B.as.X.impl.F.decl.loc14_37.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.1(%self.param: ref %A, %other.param: %ptr.d43) -> out %return.param: %ptr.6b6;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.2(%self.param: ref %B, %other.param: %ptr.432) -> out %return.param: %ptr.432 [thunk @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %B.as.X.impl.F.type.e62214.1 = name_ref F, @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1]
// CHECK:STDOUT:   %B.as.X.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:   %.loc14_37.1: ref %A = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc14_37.2: ref %A = converted %self.param, %.loc14_37.1
// CHECK:STDOUT:   %.loc14_37.3: ref %B = deref %other.param
// CHECK:STDOUT:   %.loc14_37.4: ref %A = class_element_access %.loc14_37.3, element0
// CHECK:STDOUT:   %addr.loc14_37.1: %ptr.d43 = addr_of %.loc14_37.4
// CHECK:STDOUT:   %.loc14_37.5: %ptr.d43 = converted %other.param, %addr.loc14_37.1
// CHECK:STDOUT:   %B.as.X.impl.F.call: init %ptr.6b6 = call %B.as.X.impl.F.bound(%.loc14_37.2, %.loc14_37.5)
// CHECK:STDOUT:   %.loc14_37.6: %ptr.6b6 = value_of_initializer %B.as.X.impl.F.call
// CHECK:STDOUT:   %.loc14_37.7: %ptr.6b6 = converted %B.as.X.impl.F.call, %.loc14_37.6
// CHECK:STDOUT:   %.loc14_37.8: ref %C = deref %.loc14_37.7
// CHECK:STDOUT:   %.loc14_37.9: ref %B = class_element_access %.loc14_37.8, element0
// CHECK:STDOUT:   %addr.loc14_37.2: %ptr.432 = addr_of %.loc14_37.9
// CHECK:STDOUT:   %.loc14_37.10: %ptr.432 = converted %B.as.X.impl.F.call, %addr.loc14_37.2
// CHECK:STDOUT:   %impl.elem0: %.0ee = impl_witness_access constants.%Copy.impl_witness.7ca, element0 [concrete = constants.%ptr.as.Copy.impl.Op.462]
// CHECK:STDOUT:   %bound_method.loc14_37.1: <bound method> = bound_method %.loc14_37.10, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%B) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_37.2: <bound method> = bound_method %.loc14_37.10, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.432 = call %bound_method.loc14_37.2(%.loc14_37.10)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- inheritance_value_conversion_pointer_addr.carbon = $inheritance_value_conversion_pointer_addr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @B.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.8fb: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.e64: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.8fb [concrete]
// CHECK:STDOUT:   %ptr.d43: type = ptr_type %A [concrete]
// CHECK:STDOUT:   %pattern_type.8a5: type = pattern_type %ptr.d43 [concrete]
// CHECK:STDOUT:   %other.param_patt.7dd: %pattern_type.8a5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.125: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt.7dd [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %.8fa: Core.Form = init_form %ptr.6b6 [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %return.param_patt.ada: %pattern_type.fcb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.783: %pattern_type.fcb = return_slot_pattern %return.param_patt.ada, %ptr.6b6 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.1: type = fn_type @B.as.X.impl.F.loc14_37.1 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.1: %B.as.X.impl.F.type.e62214.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %B, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %ptr.432: type = ptr_type %B [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.2: type = fn_type @B.as.X.impl.F.loc14_37.2 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.2: %B.as.X.impl.F.type.e62214.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.7ca: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.432, (%Copy.impl_witness.7ca) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.416: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.0ee: type = fn_type_with_self_type %Copy.WithSelf.Op.type.416, %Copy.facet [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.874: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%B) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.462: %ptr.as.Copy.impl.Op.type.874 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.462, @ptr.as.Copy.impl.Op(%B) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.X.impl: %B.ref as %X.ref {
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.1: %B.as.X.impl.F.type.e62214.1 = fn_decl @B.as.X.impl.F.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = ref_param_pattern [concrete = constants.%self.param_patt.8fb]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.e64]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.8a5 = value_param_pattern [concrete = constants.%other.param_patt.7dd]
// CHECK:STDOUT:     %other.patt: %pattern_type.8a5 = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.125]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.fcb = out_param_pattern [concrete = constants.%return.param_patt.ada]
// CHECK:STDOUT:     %return.patt: %pattern_type.fcb = return_slot_pattern %return.param_patt, %ptr.loc14_36 [concrete = constants.%return.patt.783]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %ptr.loc14_36: type = ptr_type %C.ref [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     %.loc14_36: Core.Form = init_form %ptr.loc14_36 [concrete = constants.%.8fa]
// CHECK:STDOUT:     %self.param: ref %A = ref_param call_param0
// CHECK:STDOUT:     %A.ref.loc14_18: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %self: ref %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: %ptr.d43 = value_param call_param1
// CHECK:STDOUT:     %.loc14_29: type = splice_block %ptr.loc14_29 [concrete = constants.%ptr.d43] {
// CHECK:STDOUT:       %A.ref.loc14_28: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %ptr.loc14_29: type = ptr_type %A.ref.loc14_28 [concrete = constants.%ptr.d43]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %other: %ptr.d43 = wrapper_binding other, %other.param
// CHECK:STDOUT:     %return.param: ref %ptr.6b6 = out_param call_param2
// CHECK:STDOUT:     %return: ref %ptr.6b6 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc14_37.2: %B.as.X.impl.F.type.e62214.2 = fn_decl @B.as.X.impl.F.loc14_37.2 [concrete = constants.%B.as.X.impl.F.d505bd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT:   .C = <poisoned>
// CHECK:STDOUT:   .F = %B.as.X.impl.F.decl.loc14_37.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.1(%self.param: ref %A, %other.param: %ptr.d43) -> out %return.param: %ptr.6b6;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc14_37.2(%self.param: ref %B, %other.param: %ptr.432) -> out %return.param: %ptr.432 [thunk @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %B.as.X.impl.F.type.e62214.1 = name_ref F, @B.as.X.impl.%B.as.X.impl.F.decl.loc14_37.1 [concrete = constants.%B.as.X.impl.F.d505bd.1]
// CHECK:STDOUT:   %B.as.X.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:   %.loc14_37.1: ref %A = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc14_37.2: ref %A = converted %self.param, %.loc14_37.1
// CHECK:STDOUT:   %.loc14_37.3: ref %B = deref %other.param
// CHECK:STDOUT:   %.loc14_37.4: ref %A = class_element_access %.loc14_37.3, element0
// CHECK:STDOUT:   %addr.loc14_37.1: %ptr.d43 = addr_of %.loc14_37.4
// CHECK:STDOUT:   %.loc14_37.5: %ptr.d43 = converted %other.param, %addr.loc14_37.1
// CHECK:STDOUT:   %B.as.X.impl.F.call: init %ptr.6b6 = call %B.as.X.impl.F.bound(%.loc14_37.2, %.loc14_37.5)
// CHECK:STDOUT:   %.loc14_37.6: %ptr.6b6 = value_of_initializer %B.as.X.impl.F.call
// CHECK:STDOUT:   %.loc14_37.7: %ptr.6b6 = converted %B.as.X.impl.F.call, %.loc14_37.6
// CHECK:STDOUT:   %.loc14_37.8: ref %C = deref %.loc14_37.7
// CHECK:STDOUT:   %.loc14_37.9: ref %B = class_element_access %.loc14_37.8, element0
// CHECK:STDOUT:   %addr.loc14_37.2: %ptr.432 = addr_of %.loc14_37.9
// CHECK:STDOUT:   %.loc14_37.10: %ptr.432 = converted %B.as.X.impl.F.call, %addr.loc14_37.2
// CHECK:STDOUT:   %impl.elem0: %.0ee = impl_witness_access constants.%Copy.impl_witness.7ca, element0 [concrete = constants.%ptr.as.Copy.impl.Op.462]
// CHECK:STDOUT:   %bound_method.loc14_37.1: <bound method> = bound_method %.loc14_37.10, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%B) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_37.2: <bound method> = bound_method %.loc14_37.10, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.432 = call %bound_method.loc14_37.2(%.loc14_37.10)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- inheritance_ref_conversion.carbon = $inheritance_ref_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @B.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.04e: %pattern_type.9ef = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.7cd: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.04e [concrete]
// CHECK:STDOUT:   %other.param_patt.c59: %pattern_type.9ef = ref_param_pattern [concrete]
// CHECK:STDOUT:   %other.patt.9a7: %pattern_type.9ef = wrapper_binding_pattern other, %other.param_patt.c59 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.1: type = fn_type @B.as.X.impl.F.loc13_30.1 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.1: %B.as.X.impl.F.type.e62214.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %B, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.type.e62214.2: type = fn_type @B.as.X.impl.F.loc13_30.2 [concrete]
// CHECK:STDOUT:   %B.as.X.impl.F.d505bd.2: %B.as.X.impl.F.type.e62214.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.X.impl: %B.ref as %X.ref {
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc13_30.1: %B.as.X.impl.F.type.e62214.1 = fn_decl @B.as.X.impl.F.loc13_30.1 [concrete = constants.%B.as.X.impl.F.d505bd.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = value_param_pattern [concrete = constants.%self.param_patt.04e]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.7cd]
// CHECK:STDOUT:     %other.param_patt: %pattern_type.9ef = ref_param_pattern [concrete = constants.%other.param_patt.c59]
// CHECK:STDOUT:     %other.patt: %pattern_type.9ef = wrapper_binding_pattern other, %other.param_patt [concrete = constants.%other.patt.9a7]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: %A = value_param call_param0
// CHECK:STDOUT:     %A.ref.loc13_14: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %self: %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %other.param: ref %A = ref_param call_param1
// CHECK:STDOUT:     %A.ref.loc13_28: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %other: ref %A = wrapper_binding other, %other.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %B.as.X.impl.F.decl.loc13_30.2: %B.as.X.impl.F.type.e62214.2 = fn_decl @B.as.X.impl.F.loc13_30.2 [concrete = constants.%B.as.X.impl.F.d505bd.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT:   .F = %B.as.X.impl.F.decl.loc13_30.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc13_30.1(%self.param: %A, %other.param: ref %A);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.X.impl.F.loc13_30.2(%self.param: %B, %other.param: ref %B) [thunk @B.as.X.impl.%B.as.X.impl.F.decl.loc13_30.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %B.as.X.impl.F.type.e62214.1 = name_ref F, @B.as.X.impl.%B.as.X.impl.F.decl.loc13_30.1 [concrete = constants.%B.as.X.impl.F.d505bd.1]
// CHECK:STDOUT:   %B.as.X.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:   %.loc13_30.1: ref %A = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc13_30.2: ref %A = converted %self.param, %.loc13_30.1
// CHECK:STDOUT:   %.loc13_30.3: %A = acquire_value %.loc13_30.2
// CHECK:STDOUT:   %.loc13_30.4: ref %A = class_element_access %other.param, element0
// CHECK:STDOUT:   %.loc13_30.5: ref %A = converted %other.param, %.loc13_30.4
// CHECK:STDOUT:   %B.as.X.impl.F.call: init %empty_tuple.type = call %B.as.X.impl.F.bound(%.loc13_30.3, %.loc13_30.5)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- form_parameter.carbon = $form_parameter
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %empty_tuple.type, .b: %empty_tuple.type} [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.9f9: Core.Form = ref_form %empty_tuple.type [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @C.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %x.param_patt.363cc0.1: %pattern_type.cb1 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.666361.1: %pattern_type.cb1 = wrapper_binding_pattern x, %x.param_patt.363cc0.1 [concrete]
// CHECK:STDOUT:   %struct_type.b.a: type = struct_type {.b: %empty_tuple.type, .a: %empty_tuple.type} [concrete]
// CHECK:STDOUT:   %pattern_type.120: type = pattern_type %struct_type.b.a [concrete]
// CHECK:STDOUT:   %y.param_patt.618: %pattern_type.120 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.47a: %pattern_type.120 = wrapper_binding_pattern y, %y.param_patt.618 [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F.type.cf7ff7.1: type = fn_type @C.as.I.impl.F.loc11_48.1 [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F.4ae9d2.1: %C.as.I.impl.F.type.cf7ff7.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet.d12: %I.type = facet_value %C, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F.type.cf7ff7.2: type = fn_type @C.as.I.impl.F.loc11_48.2 [concrete]
// CHECK:STDOUT:   %C.as.I.impl.F.4ae9d2.2: %C.as.I.impl.F.type.cf7ff7.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @C.as.I.impl: %Self.ref as %I.ref {
// CHECK:STDOUT:   %C.as.I.impl.F.decl.loc11_48.1: %C.as.I.impl.F.type.cf7ff7.1 = fn_decl @C.as.I.impl.F.loc11_48.1 [concrete = constants.%C.as.I.impl.F.4ae9d2.1] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.cb1 = ref_param_pattern [concrete = constants.%x.param_patt.363cc0.1]
// CHECK:STDOUT:     %x.patt: %pattern_type.cb1 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.666361.1]
// CHECK:STDOUT:     %y.param_patt: %pattern_type.120 = value_param_pattern [concrete = constants.%y.param_patt.618]
// CHECK:STDOUT:     %y.patt: %pattern_type.120 = wrapper_binding_pattern y, %y.param_patt [concrete = constants.%y.patt.47a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %x.param: ref %empty_tuple.type = ref_param call_param0
// CHECK:STDOUT:     %.loc11_19.1: Core.Form = splice_block %.loc11_19.2 [concrete = constants.%.9f9] {
// CHECK:STDOUT:       %.loc11_24.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:       %.loc11_24.2: type = converted %.loc11_24.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:       %.loc11_19.2: Core.Form = ref_form %.loc11_24.2 [concrete = constants.%.9f9]
// CHECK:STDOUT:       %.loc11_19.3: type = type_component_of %.loc11_19.2 [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: ref %empty_tuple.type = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: %struct_type.b.a = value_param call_param1
// CHECK:STDOUT:     %.loc11_46: type = splice_block %struct_type.b.a [concrete = constants.%struct_type.b.a] {
// CHECK:STDOUT:       %.loc11_37.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:       %.loc11_37.2: type = converted %.loc11_37.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:       %.loc11_45.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:       %.loc11_45.2: type = converted %.loc11_45.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:       %struct_type.b.a: type = struct_type {.b: %empty_tuple.type, .a: %empty_tuple.type} [concrete = constants.%struct_type.b.a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y: %struct_type.b.a = wrapper_binding y, %y.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.as.I.impl.F.decl.loc11_48.2: %C.as.I.impl.F.type.cf7ff7.2 = fn_decl @C.as.I.impl.F.loc11_48.2 [concrete = constants.%C.as.I.impl.F.4ae9d2.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %C.as.I.impl.F.decl.loc11_48.1
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT:   .I = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.as.I.impl.F.loc11_48.1(%x.param: ref %empty_tuple.type, %y.param: %struct_type.b.a);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.as.I.impl.F.loc11_48.2(%x.param: ref %empty_tuple.type, %y.param: %struct_type.a.b) [thunk @C.as.I.impl.%C.as.I.impl.F.decl.loc11_48.1 for @I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.F(constants.%I.facet.d12)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %C.as.I.impl.F.type.cf7ff7.1 = name_ref F, @C.as.I.impl.%C.as.I.impl.F.decl.loc11_48.1 [concrete = constants.%C.as.I.impl.F.4ae9d2.1]
// CHECK:STDOUT:   %.loc11_48.1: %empty_tuple.type = struct_access %y.param, element1
// CHECK:STDOUT:   %.loc11_48.2: %empty_tuple.type = struct_access %y.param, element0
// CHECK:STDOUT:   %struct: %struct_type.b.a = struct_value (%.loc11_48.1, %.loc11_48.2)
// CHECK:STDOUT:   %.loc11_48.3: %struct_type.b.a = converted %y.param, %struct
// CHECK:STDOUT:   %C.as.I.impl.F.call: init %empty_tuple.type = call %F.ref(%x.param, %.loc11_48.3)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_inheritance_value_conversion_copy_return.carbon = $fail_inheritance_value_conversion_copy_return
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %X.type: type = facet_type <@X> [concrete]
// CHECK:STDOUT:   %X.impl_witness: <witness> = impl_witness @A.as.X.impl.%X.impl_witness_table [concrete]
// CHECK:STDOUT:   %.d83: Core.Form = init_form %B [concrete]
// CHECK:STDOUT:   %pattern_type.e39: type = pattern_type %B [concrete]
// CHECK:STDOUT:   %return.param_patt.934: %pattern_type.e39 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.911: %pattern_type.e39 = return_slot_pattern %return.param_patt.934, %B [concrete]
// CHECK:STDOUT:   %A.as.X.impl.F.type.662aa6.1: type = fn_type @A.as.X.impl.F.loc24_14.1 [concrete]
// CHECK:STDOUT:   %A.as.X.impl.F.46204b.1: %A.as.X.impl.F.type.662aa6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %X.facet: %X.type = facet_value %A, (%X.impl_witness) [concrete]
// CHECK:STDOUT:   %A.as.X.impl.F.type.662aa6.2: type = fn_type @A.as.X.impl.F.loc24_14.2 [concrete]
// CHECK:STDOUT:   %A.as.X.impl.F.46204b.2: %A.as.X.impl.F.type.662aa6.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @A.as.X.impl: %A.ref as %X.ref {
// CHECK:STDOUT:   %A.as.X.impl.F.decl.loc24_14.1: %A.as.X.impl.F.type.662aa6.1 = fn_decl @A.as.X.impl.F.loc24_14.1 [concrete = constants.%A.as.X.impl.F.46204b.1] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e39 = out_param_pattern [concrete = constants.%return.param_patt.934]
// CHECK:STDOUT:     %return.patt: %pattern_type.e39 = return_slot_pattern %return.param_patt, %B.ref [concrete = constants.%return.patt.911]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %B.ref: type = name_ref B, file.%B.decl [concrete = constants.%B]
// CHECK:STDOUT:     %.loc24: Core.Form = init_form %B.ref [concrete = constants.%.d83]
// CHECK:STDOUT:     %return.param: ref %B = out_param call_param0
// CHECK:STDOUT:     %return: ref %B = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %A.as.X.impl.F.decl.loc24_14.2: %A.as.X.impl.F.type.662aa6.2 = fn_decl @A.as.X.impl.F.loc24_14.2 [concrete = constants.%A.as.X.impl.F.46204b.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .B = <poisoned>
// CHECK:STDOUT:   .F = %A.as.X.impl.F.decl.loc24_14.1
// CHECK:STDOUT:   extend %X.ref
// CHECK:STDOUT:   witness = %X.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A.as.X.impl.F.loc24_14.1() -> out %return.param: %B;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A.as.X.impl.F.loc24_14.2() -> out %return.param: %A [thunk @A.as.X.impl.%A.as.X.impl.F.decl.loc24_14.1 for @X.WithSelf.%X.WithSelf.F.decl, @X.WithSelf.F(constants.%X.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %A.as.X.impl.F.type.662aa6.1 = name_ref F, @A.as.X.impl.%A.as.X.impl.F.decl.loc24_14.1 [concrete = constants.%A.as.X.impl.F.46204b.1]
// CHECK:STDOUT:   %.loc24_14.1: ref %B = temporary_storage
// CHECK:STDOUT:   %A.as.X.impl.F.call: init %B to %.loc24_14.1 = call %F.ref()
// CHECK:STDOUT:   %.loc24_14.2: ref %B = temporary %.loc24_14.1, %A.as.X.impl.F.call
// CHECK:STDOUT:   %.loc24_14.3: ref %A = class_element_access %.loc24_14.2, element0
// CHECK:STDOUT:   %.loc24_14.4: ref %A = converted %A.as.X.impl.F.call, %.loc24_14.3
// CHECK:STDOUT:   %.loc24_14.5: %A = acquire_value %.loc24_14.4
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_14.1(%self.param: ref %A) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_14.1(%self.param: ref %A) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_14.2(%self.param: ref %B) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_14.2(%self.param: ref %B) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- call_with_result_conversion.carbon = $call_with_result_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.79a: type = facet_type <@ImplicitAs, @ImplicitAs(%A)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness: <witness> = impl_witness @B.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert.type: type = fn_type @B.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert: %B.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.79a = facet_value %B, (%ImplicitAs.impl_witness) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.331: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%A, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.c21: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.SameResult.decl [concrete]
// CHECK:STDOUT:   %assoc1: %I.assoc_type = assoc_entity element1, @I.WithSelf.%I.WithSelf.OtherResult.decl [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %assoc2: %I.assoc_type = assoc_entity element2, @I.WithSelf.%I.WithSelf.NoResult.decl [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.SameResult.type.f22a98.1: type = fn_type @empty_tuple.type.as.I.impl.SameResult.loc18_27.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.SameResult.2876b5.1: %empty_tuple.type.as.I.impl.SameResult.type.f22a98.1 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.NoResult.type.e7b422.1: type = fn_type @empty_tuple.type.as.I.impl.NoResult.loc20_20.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.NoResult.0151ed.1: %empty_tuple.type.as.I.impl.NoResult.type.e7b422.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %I.WithSelf.SameResult.type.1ff: type = fn_type @I.WithSelf.SameResult, @I.WithSelf(%I.facet) [concrete]
// CHECK:STDOUT:   %I.WithSelf.OtherResult.type.516: type = fn_type @I.WithSelf.OtherResult, @I.WithSelf(%I.facet) [concrete]
// CHECK:STDOUT:   %I.WithSelf.NoResult.type.687: type = fn_type @I.WithSelf.NoResult, @I.WithSelf(%I.facet) [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.SameResult.type.f22a98.2: type = fn_type @empty_tuple.type.as.I.impl.SameResult.loc18_27.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.SameResult.2876b5.2: %empty_tuple.type.as.I.impl.SameResult.type.f22a98.2 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.2: type = fn_type @empty_tuple.type.as.I.impl.OtherResult.loc19_28.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.b7f662.2: %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.NoResult.type.e7b422.2: type = fn_type @empty_tuple.type.as.I.impl.NoResult.loc20_20.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.NoResult.0151ed.2: %empty_tuple.type.as.I.impl.NoResult.type.e7b422.2 = struct_value () [concrete]
// CHECK:STDOUT:   %.f96: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.331, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %.741: type = fn_type_with_self_type %I.WithSelf.SameResult.type.1ff, %I.facet [concrete]
// CHECK:STDOUT:   %.fed: type = fn_type_with_self_type %I.WithSelf.OtherResult.type.516, %I.facet [concrete]
// CHECK:STDOUT:   %.c99: type = fn_type_with_self_type %I.WithSelf.NoResult.type.687, %I.facet [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %A, %b.param: %B) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc27_4: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %I.ref.loc27: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   %SameResult.ref.loc27_8: %I.assoc_type = name_ref SameResult, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.c21]
// CHECK:STDOUT:   %I.facet.loc27: %I.type = facet_value constants.%empty_tuple.type, (constants.%I.impl_witness) [concrete = constants.%I.facet]
// CHECK:STDOUT:   %.loc27_5: %I.type = converted %.loc27_4, %I.facet.loc27 [concrete = constants.%I.facet]
// CHECK:STDOUT:   %impl.elem0.loc27_5: %.741 = impl_witness_access constants.%I.impl_witness, element0 [concrete = constants.%empty_tuple.type.as.I.impl.SameResult.2876b5.2]
// CHECK:STDOUT:   %b.ref.loc27: %B = name_ref b, %b
// CHECK:STDOUT:   %.loc27_22.1: ref %A = temporary_storage
// CHECK:STDOUT:   %SameResult.ref.loc27_22: %empty_tuple.type.as.I.impl.SameResult.type.f22a98.1 = name_ref SameResult, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.SameResult.decl.loc18_27.1 [concrete = constants.%empty_tuple.type.as.I.impl.SameResult.2876b5.1]
// CHECK:STDOUT:   %.loc27_22.2: ref %A = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc27_21: %.f96 = impl_witness_access constants.%ImplicitAs.impl_witness, element0 [concrete = constants.%B.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc27: <bound method> = bound_method %b.ref.loc27, %impl.elem0.loc27_21
// CHECK:STDOUT:   %.loc27_21.1: ref %A = temporary_storage
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert.call.loc27: init %A to %.loc27_21.1 = call %bound_method.loc27(%b.ref.loc27)
// CHECK:STDOUT:   %.loc27_21.2: init %A = converted %b.ref.loc27, %B.as.ImplicitAs.impl.Convert.call.loc27
// CHECK:STDOUT:   %.loc27_21.3: ref %A = temporary %.loc27_21.1, %.loc27_21.2
// CHECK:STDOUT:   %.loc27_21.4: %A = acquire_value %.loc27_21.3
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.SameResult.call: init %A to %.loc27_22.2 = call %SameResult.ref.loc27_22(%.loc27_21.4)
// CHECK:STDOUT:   %.loc27_22.3: ref %A = temporary %.loc27_22.2, %empty_tuple.type.as.I.impl.SameResult.call
// CHECK:STDOUT:   %.loc28_4: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %I.ref.loc28: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   %OtherResult.ref: %I.assoc_type = name_ref OtherResult, @I.WithSelf.%assoc1 [concrete = constants.%assoc1]
// CHECK:STDOUT:   %I.facet.loc28: %I.type = facet_value constants.%empty_tuple.type, (constants.%I.impl_witness) [concrete = constants.%I.facet]
// CHECK:STDOUT:   %.loc28_5: %I.type = converted %.loc28_4, %I.facet.loc28 [concrete = constants.%I.facet]
// CHECK:STDOUT:   %impl.elem1: %.fed = impl_witness_access constants.%I.impl_witness, element1 [concrete = constants.%empty_tuple.type.as.I.impl.OtherResult.b7f662.2]
// CHECK:STDOUT:   %a.ref: %A = name_ref a, %a
// CHECK:STDOUT:   %.loc28_23.1: ref %A = temporary_storage
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.call: init %A to %.loc28_23.1 = call %impl.elem1(%a.ref)
// CHECK:STDOUT:   %.loc28_23.2: ref %A = temporary %.loc28_23.1, %empty_tuple.type.as.I.impl.OtherResult.call
// CHECK:STDOUT:   %.loc29_4: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %I.ref.loc29: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   %NoResult.ref.loc29_8: %I.assoc_type = name_ref NoResult, @I.WithSelf.%assoc2 [concrete = constants.%assoc2]
// CHECK:STDOUT:   %I.facet.loc29: %I.type = facet_value constants.%empty_tuple.type, (constants.%I.impl_witness) [concrete = constants.%I.facet]
// CHECK:STDOUT:   %.loc29_5: %I.type = converted %.loc29_4, %I.facet.loc29 [concrete = constants.%I.facet]
// CHECK:STDOUT:   %impl.elem2: %.c99 = impl_witness_access constants.%I.impl_witness, element2 [concrete = constants.%empty_tuple.type.as.I.impl.NoResult.0151ed.2]
// CHECK:STDOUT:   %b.ref.loc29: %B = name_ref b, %b
// CHECK:STDOUT:   %NoResult.ref.loc29_20: %empty_tuple.type.as.I.impl.NoResult.type.e7b422.1 = name_ref NoResult, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.NoResult.decl.loc20_20.1 [concrete = constants.%empty_tuple.type.as.I.impl.NoResult.0151ed.1]
// CHECK:STDOUT:   %impl.elem0.loc29: %.f96 = impl_witness_access constants.%ImplicitAs.impl_witness, element0 [concrete = constants.%B.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method.loc29: <bound method> = bound_method %b.ref.loc29, %impl.elem0.loc29
// CHECK:STDOUT:   %.loc29_19.1: ref %A = temporary_storage
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert.call.loc29: init %A to %.loc29_19.1 = call %bound_method.loc29(%b.ref.loc29)
// CHECK:STDOUT:   %.loc29_19.2: init %A = converted %b.ref.loc29, %B.as.ImplicitAs.impl.Convert.call.loc29
// CHECK:STDOUT:   %.loc29_19.3: ref %A = temporary %.loc29_19.1, %.loc29_19.2
// CHECK:STDOUT:   %.loc29_19.4: %A = acquire_value %.loc29_19.3
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.NoResult.call: init %empty_tuple.type = call %NoResult.ref.loc29_20(%.loc29_19.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- call_with_val_result_conversion.carbon = $call_with_val_result_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.79a: type = facet_type <@ImplicitAs, @ImplicitAs(%A)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness: <witness> = impl_witness @B.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert.type: type = fn_type @B.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert: %B.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.79a = facet_value %B, (%ImplicitAs.impl_witness) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.331: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%A, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.5e4: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.OtherResult.decl [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.1: type = fn_type @empty_tuple.type.as.I.impl.OtherResult.loc16_32.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.b7f662.1: %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %I.WithSelf.OtherResult.type.516: type = fn_type @I.WithSelf.OtherResult, @I.WithSelf(%I.facet) [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.2: type = fn_type @empty_tuple.type.as.I.impl.OtherResult.loc16_32.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.b7f662.2: %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.2 = struct_value () [concrete]
// CHECK:STDOUT:   %.f96: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.331, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %.fed: type = fn_type_with_self_type %I.WithSelf.OtherResult.type.516, %I.facet [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%a.param: %A) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc24_4: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:   %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   %OtherResult.ref.loc24_8: %I.assoc_type = name_ref OtherResult, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.5e4]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value constants.%empty_tuple.type, (constants.%I.impl_witness) [concrete = constants.%I.facet]
// CHECK:STDOUT:   %.loc24_5: %I.type = converted %.loc24_4, %I.facet [concrete = constants.%I.facet]
// CHECK:STDOUT:   %impl.elem0.loc24_5: %.fed = impl_witness_access constants.%I.impl_witness, element0 [concrete = constants.%empty_tuple.type.as.I.impl.OtherResult.b7f662.2]
// CHECK:STDOUT:   %a.ref: %A = name_ref a, %a
// CHECK:STDOUT:   %OtherResult.ref.loc24_23: %empty_tuple.type.as.I.impl.OtherResult.type.0488b3.1 = name_ref OtherResult, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.OtherResult.decl.loc16_32.1 [concrete = constants.%empty_tuple.type.as.I.impl.OtherResult.b7f662.1]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.OtherResult.call: %B = call %OtherResult.ref.loc24_23(%a.ref)
// CHECK:STDOUT:   %impl.elem0.loc24_23: %.f96 = impl_witness_access constants.%ImplicitAs.impl_witness, element0 [concrete = constants.%B.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %empty_tuple.type.as.I.impl.OtherResult.call, %impl.elem0.loc24_23
// CHECK:STDOUT:   %.loc24_23.1: ref %A = temporary_storage
// CHECK:STDOUT:   %B.as.ImplicitAs.impl.Convert.call: init %A to %.loc24_23.1 = call %bound_method(%empty_tuple.type.as.I.impl.OtherResult.call)
// CHECK:STDOUT:   %.loc24_23.2: init %A = converted %empty_tuple.type.as.I.impl.OtherResult.call, %B.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc24_23.3: ref %A = temporary %.loc24_23.1, %.loc24_23.2
// CHECK:STDOUT:   %.loc24_23.4: %A = acquire_value %.loc24_23.3
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_function.carbon = $generic_function
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %U.patt.d0f: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.ceb: %Copy.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %U.as_type.501: type = facet_access_type %U.ceb [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %x.param_patt.749: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e3b: %pattern_type.e86ed7.2 = wrapper_binding_pattern x, %x.param_patt.749 [symbolic]
// CHECK:STDOUT:   %.a4cf31.2: Core.Form = init_form %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %return.param_patt.ae471b.2: %pattern_type.e86ed7.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3af: %pattern_type.e86ed7.2 = return_slot_pattern %return.param_patt.ae471b.2, %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.1: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_33.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %pattern_type.a60: type = pattern_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %x.param_patt.9f3: %pattern_type.a60 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.bc6: %pattern_type.a60 = wrapper_binding_pattern x, %x.param_patt.9f3 [symbolic]
// CHECK:STDOUT:   %.134: Core.Form = init_form %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1f: %pattern_type.a60 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6de: %pattern_type.a60 = return_slot_pattern %return.param_patt.c1f, %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.2: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_33.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.19d148.1: <witness> = require_complete_type %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %require_complete.482: <witness> = require_complete_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765302.2: <witness> = lookup_impl_witness %U.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.3: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%U.ceb) [symbolic]
// CHECK:STDOUT:   %.5449ea.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.3, %U.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd688.2: %.5449ea.2 = impl_witness_access %Copy.lookup_impl_witness.765302.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4edf9.2: <specific function> = specific_impl_function %impl.elem0.cfd688.2, @Copy.WithSelf.Op(%U.ceb) [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.4f0, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.specific_fn: <specific function> = specific_function %empty_tuple.type.as.I.impl.F.cbe415.1, @empty_tuple.type.as.I.impl.F.loc10_33.1(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @empty_tuple.type.as.I.impl: %.loc8_7.2 as %I.ref {
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_33.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_33.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1] {
// CHECK:STDOUT:     %U.patt.loc10_9.1: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_9.2 (constants.%U.patt.d0f)]
// CHECK:STDOUT:     %x.param_patt.loc10_23.1: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc10_23.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:     %x.patt.loc10_23.1: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc10_23.1 [symbolic = %x.patt.loc10_23.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:     %return.param_patt.loc10_31.1: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc10_31.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:     %return.patt.loc10_28.1: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc10_31.1, %.loc10_31.3 [symbolic = %return.patt.loc10_28.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %U.ref.loc10_31: %Copy.type = name_ref U, %U.loc10_9.2 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:     %U.as_type.loc10_31: type = facet_access_type %U.ref.loc10_31 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     %.loc10_31.3: type = converted %U.ref.loc10_31, %U.as_type.loc10_31 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     %.loc10_31.4: Core.Form = init_form %.loc10_31.3 [symbolic = %.loc10_31.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:     %.loc10_15: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc10_9.2: %Copy.type = symbolic_binding U, 0 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:     %x.param: @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = value_param call_param0
// CHECK:STDOUT:     %.loc10_25.1: type = splice_block %.loc10_25.2 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)] {
// CHECK:STDOUT:       %U.ref.loc10_25: %Copy.type = name_ref U, %U.loc10_9.2 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:       %U.as_type.loc10_25.2: type = facet_access_type %U.ref.loc10_25 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:       %.loc10_25.2: type = converted %U.ref.loc10_25, %U.as_type.loc10_25.2 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = out_param call_param1
// CHECK:STDOUT:     %return: ref @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_33.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_33.2 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %empty_tuple.type.as.I.impl.F.decl.loc10_33.1
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @empty_tuple.type.as.I.impl.F.loc10_33.1(%U.loc10_9.2: %Copy.type) {
// CHECK:STDOUT:   %U.patt.loc10_9.2: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_9.2 (constants.%U.patt.d0f)]
// CHECK:STDOUT:   %U.loc10_9.1: %Copy.type = symbolic_binding U, 0 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:   %U.as_type.loc10_25.1: type = facet_access_type %U.loc10_9.1 [symbolic = %U.as_type.loc10_25.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %U.as_type.loc10_25.1 [symbolic = %pattern_type (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %x.param_patt.loc10_23.2: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc10_23.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:   %x.patt.loc10_23.2: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc10_23.2 [symbolic = %x.patt.loc10_23.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:   %.loc10_31.2: Core.Form = init_form %U.as_type.loc10_25.1 [symbolic = %.loc10_31.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:   %return.param_patt.loc10_31.2: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc10_31.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:   %return.patt.loc10_28.2: @empty_tuple.type.as.I.impl.F.loc10_33.1.%pattern_type (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc10_31.2, %U.as_type.loc10_25.1 [symbolic = %return.patt.loc10_28.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %U.as_type.loc10_25.1 [symbolic = %require_complete (constants.%require_complete.19d148.1)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%U.loc10_9.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.3)]
// CHECK:STDOUT:   %.loc10_42: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %U.loc10_9.1 [symbolic = %.loc10_42 (constants.%.5449ea.2)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %U.loc10_9.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765302.2)]
// CHECK:STDOUT:   %impl.elem0.loc10_42.2: @empty_tuple.type.as.I.impl.F.loc10_33.1.%.loc10_42 (%.5449ea.2) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_42.2 (constants.%impl.elem0.cfd688.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_42.2: <specific function> = specific_impl_function %impl.elem0.loc10_42.2, @Copy.WithSelf.Op(%U.loc10_9.1) [symbolic = %specific_impl_fn.loc10_42.2 (constants.%specific_impl_fn.a4edf9.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501)) -> out %return.param: @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = name_ref x, %x
// CHECK:STDOUT:     %impl.elem0.loc10_42.1: @empty_tuple.type.as.I.impl.F.loc10_33.1.%.loc10_42 (%.5449ea.2) = impl_witness_access constants.%Copy.lookup_impl_witness.765302.2, element0 [symbolic = %impl.elem0.loc10_42.2 (constants.%impl.elem0.cfd688.2)]
// CHECK:STDOUT:     %bound_method.loc10_42.1: <bound method> = bound_method %x.ref, %impl.elem0.loc10_42.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_42.1: <specific function> = specific_impl_function %impl.elem0.loc10_42.1, @Copy.WithSelf.Op(constants.%U.ceb) [symbolic = %specific_impl_fn.loc10_42.2 (constants.%specific_impl_fn.a4edf9.2)]
// CHECK:STDOUT:     %bound_method.loc10_42.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc10_42.1
// CHECK:STDOUT:     %.loc10_31.1: ref @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @empty_tuple.type.as.I.impl.F.loc10_33.1.%U.as_type.loc10_25.1 (%U.as_type.501) to %.loc10_31.1 = call %bound_method.loc10_42.2(%x.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @empty_tuple.type.as.I.impl.F.loc10_33.2(%T.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet.loc10_33.3: %Copy.type = facet_value %ptr, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc10_33.3 (constants.%Copy.facet)]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.specific_fn.loc10_33.2: <specific function> = specific_function constants.%empty_tuple.type.as.I.impl.F.cbe415.1, @empty_tuple.type.as.I.impl.F.loc10_33.1(%Copy.facet.loc10_33.3) [symbolic = %empty_tuple.type.as.I.impl.F.specific_fn.loc10_33.2 (constants.%empty_tuple.type.as.I.impl.F.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @empty_tuple.type.as.I.impl.F.loc10_33.2.%ptr (%ptr.4f0)) -> out %return.param: @empty_tuple.type.as.I.impl.F.loc10_33.2.%ptr (%ptr.4f0) [thunk @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_33.1 for @I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.F(constants.%I.facet, constants.%T.d9f)] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %F.ref: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = name_ref F, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_33.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1]
// CHECK:STDOUT:     %Copy.facet.loc10_33.1: %Copy.type = facet_value constants.%ptr.4f0, (constants.%Copy.lookup_impl_witness.959) [symbolic = %Copy.facet.loc10_33.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc10_33.1: %Copy.type = converted constants.%ptr.4f0, %Copy.facet.loc10_33.1 [symbolic = %Copy.facet.loc10_33.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %Copy.facet.loc10_33.2: %Copy.type = facet_value constants.%ptr.4f0, (constants.%Copy.lookup_impl_witness.959) [symbolic = %Copy.facet.loc10_33.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc10_33.2: %Copy.type = converted constants.%ptr.4f0, %Copy.facet.loc10_33.2 [symbolic = %Copy.facet.loc10_33.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %empty_tuple.type.as.I.impl.F.specific_fn.loc10_33.1: <specific function> = specific_function %F.ref, @empty_tuple.type.as.I.impl.F.loc10_33.1(constants.%Copy.facet) [symbolic = %empty_tuple.type.as.I.impl.F.specific_fn.loc10_33.2 (constants.%empty_tuple.type.as.I.impl.F.specific_fn)]
// CHECK:STDOUT:     %empty_tuple.type.as.I.impl.F.call: init @empty_tuple.type.as.I.impl.F.loc10_33.2.%ptr (%ptr.4f0) = call %empty_tuple.type.as.I.impl.F.specific_fn.loc10_33.1(%x.param)
// CHECK:STDOUT:     return %empty_tuple.type.as.I.impl.F.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_33.1(constants.%U.ceb) {
// CHECK:STDOUT:   %U.patt.loc10_9.2 => constants.%U.patt.d0f
// CHECK:STDOUT:   %U.loc10_9.1 => constants.%U.ceb
// CHECK:STDOUT:   %U.as_type.loc10_25.1 => constants.%U.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %x.param_patt.loc10_23.2 => constants.%x.param_patt.749
// CHECK:STDOUT:   %x.patt.loc10_23.2 => constants.%x.patt.e3b
// CHECK:STDOUT:   %.loc10_31.2 => constants.%.a4cf31.2
// CHECK:STDOUT:   %return.param_patt.loc10_31.2 => constants.%return.param_patt.ae471b.2
// CHECK:STDOUT:   %return.patt.loc10_28.2 => constants.%return.patt.3af
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_33.2(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.1 => constants.%T.d9f
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a60
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.9f3
// CHECK:STDOUT:   %x.patt.2 => constants.%x.patt.bc6
// CHECK:STDOUT:   %return.param_patt => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt => constants.%return.patt.6de
// CHECK:STDOUT:   %.loc5 => constants.%.134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_33.1(constants.%Copy.facet) {
// CHECK:STDOUT:   %U.patt.loc10_9.2 => constants.%U.patt.d0f
// CHECK:STDOUT:   %U.loc10_9.1 => constants.%Copy.facet
// CHECK:STDOUT:   %U.as_type.loc10_25.1 => constants.%ptr.4f0
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a60
// CHECK:STDOUT:   %x.param_patt.loc10_23.2 => constants.%x.param_patt.9f3
// CHECK:STDOUT:   %x.patt.loc10_23.2 => constants.%x.patt.bc6
// CHECK:STDOUT:   %.loc10_31.2 => constants.%.134
// CHECK:STDOUT:   %return.param_patt.loc10_31.2 => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt.loc10_28.2 => constants.%return.patt.6de
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.482
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.810
// CHECK:STDOUT:   %.loc10_42 => constants.%.ab9
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.959
// CHECK:STDOUT:   %impl.elem0.loc10_42.2 => constants.%impl.elem0.2d4
// CHECK:STDOUT:   %specific_impl_fn.loc10_42.2 => constants.%specific_impl_fn.e53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_method.carbon = $generic_method
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.966: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %U.patt.d0f: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.ceb: %Copy.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.cb1: type = pattern_type %empty_tuple.type [concrete]
// CHECK:STDOUT:   %self.param_patt.154: %pattern_type.cb1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.462: %pattern_type.cb1 = wrapper_binding_pattern self, %self.param_patt.154 [concrete]
// CHECK:STDOUT:   %U.as_type.501: type = facet_access_type %U.ceb [symbolic]
// CHECK:STDOUT:   %pattern_type.e86ed7.2: type = pattern_type %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %x.param_patt.749: %pattern_type.e86ed7.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.e3b: %pattern_type.e86ed7.2 = wrapper_binding_pattern x, %x.param_patt.749 [symbolic]
// CHECK:STDOUT:   %.a4cf31.2: Core.Form = init_form %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %return.param_patt.ae471b.2: %pattern_type.e86ed7.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3af: %pattern_type.e86ed7.2 = return_slot_pattern %return.param_patt.ae471b.2, %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.1: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_50.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %pattern_type.a60: type = pattern_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %x.param_patt.9f3: %pattern_type.a60 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.bc6: %pattern_type.a60 = wrapper_binding_pattern x, %x.param_patt.9f3 [symbolic]
// CHECK:STDOUT:   %.134: Core.Form = init_form %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %return.param_patt.c1f: %pattern_type.a60 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.6de: %pattern_type.a60 = return_slot_pattern %return.param_patt.c1f, %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.d3da7a.2: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_50.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.cbe415.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.19d148.1: <witness> = require_complete_type %U.as_type.501 [symbolic]
// CHECK:STDOUT:   %require_complete.482: <witness> = require_complete_type %ptr.4f0 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.765302.2: <witness> = lookup_impl_witness %U.ceb, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.19c6e5.3: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%U.ceb) [symbolic]
// CHECK:STDOUT:   %.5449ea.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.19c6e5.3, %U.ceb [symbolic]
// CHECK:STDOUT:   %impl.elem0.cfd688.2: %.5449ea.2 = impl_witness_access %Copy.lookup_impl_witness.765302.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a4edf9.2: <specific function> = specific_impl_function %impl.elem0.cfd688.2, @Copy.WithSelf.Op(%U.ceb) [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.959: <witness> = lookup_impl_witness %ptr.4f0, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.4f0, (%Copy.lookup_impl_witness.959) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.specific_fn: <specific function> = specific_function %empty_tuple.type.as.I.impl.F.cbe415.1, @empty_tuple.type.as.I.impl.F.loc10_50.1(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.810: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.ab9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.810, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.2d4: %.ab9 = impl_witness_access %Copy.lookup_impl_witness.959, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.e53: <specific function> = specific_impl_function %impl.elem0.2d4, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @empty_tuple.type.as.I.impl: %.loc8_7.2 as %I.ref {
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_50.1: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_50.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1] {
// CHECK:STDOUT:     %U.patt.loc10_9.1: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_9.2 (constants.%U.patt.d0f)]
// CHECK:STDOUT:     %self.param_patt: %pattern_type.cb1 = value_param_pattern [concrete = constants.%self.param_patt.154]
// CHECK:STDOUT:     %self.patt: %pattern_type.cb1 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.462]
// CHECK:STDOUT:     %x.param_patt.loc10_40.1: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc10_40.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:     %x.patt.loc10_40.1: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc10_40.1 [symbolic = %x.patt.loc10_40.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:     %return.param_patt.loc10_48.1: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc10_48.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:     %return.patt.loc10_45.1: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc10_48.1, %.loc10_48.3 [symbolic = %return.patt.loc10_45.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %U.ref.loc10_48: %Copy.type = name_ref U, %U.loc10_9.2 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:     %U.as_type.loc10_48: type = facet_access_type %U.ref.loc10_48 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     %.loc10_48.3: type = converted %U.ref.loc10_48, %U.as_type.loc10_48 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     %.loc10_48.4: Core.Form = init_form %.loc10_48.3 [symbolic = %.loc10_48.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:     %.loc10_15: type = splice_block %Copy.ref [concrete = constants.%Copy.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc10_9.2: %Copy.type = symbolic_binding U, 0 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:     %self.param: %empty_tuple.type = value_param call_param0
// CHECK:STDOUT:     %.loc10_36.1: type = splice_block %.loc10_36.3 [concrete = constants.%empty_tuple.type] {
// CHECK:STDOUT:       %.loc10_36.2: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:       %.loc10_36.3: type = converted %.loc10_36.2, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: %empty_tuple.type = wrapper_binding self, %self.param
// CHECK:STDOUT:     %x.param: @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = value_param call_param1
// CHECK:STDOUT:     %.loc10_42.1: type = splice_block %.loc10_42.2 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)] {
// CHECK:STDOUT:       %U.ref.loc10_42: %Copy.type = name_ref U, %U.loc10_9.2 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:       %U.as_type.loc10_42.2: type = facet_access_type %U.ref.loc10_42 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:       %.loc10_42.2: type = converted %U.ref.loc10_42, %U.as_type.loc10_42.2 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %x: @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = out_param call_param2
// CHECK:STDOUT:     %return: ref @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_50.2: %empty_tuple.type.as.I.impl.F.type.d3da7a.2 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_50.2 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %empty_tuple.type.as.I.impl.F.decl.loc10_50.1
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @empty_tuple.type.as.I.impl.F.loc10_50.1(%U.loc10_9.2: %Copy.type) {
// CHECK:STDOUT:   %U.patt.loc10_9.2: %pattern_type.966 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc10_9.2 (constants.%U.patt.d0f)]
// CHECK:STDOUT:   %U.loc10_9.1: %Copy.type = symbolic_binding U, 0 [symbolic = %U.loc10_9.1 (constants.%U.ceb)]
// CHECK:STDOUT:   %U.as_type.loc10_42.1: type = facet_access_type %U.loc10_9.1 [symbolic = %U.as_type.loc10_42.1 (constants.%U.as_type.501)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %U.as_type.loc10_42.1 [symbolic = %pattern_type (constants.%pattern_type.e86ed7.2)]
// CHECK:STDOUT:   %x.param_patt.loc10_40.2: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = value_param_pattern [symbolic = %x.param_patt.loc10_40.2 (constants.%x.param_patt.749)]
// CHECK:STDOUT:   %x.patt.loc10_40.2: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = wrapper_binding_pattern x, %x.param_patt.loc10_40.2 [symbolic = %x.patt.loc10_40.2 (constants.%x.patt.e3b)]
// CHECK:STDOUT:   %.loc10_48.2: Core.Form = init_form %U.as_type.loc10_42.1 [symbolic = %.loc10_48.2 (constants.%.a4cf31.2)]
// CHECK:STDOUT:   %return.param_patt.loc10_48.2: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = out_param_pattern [symbolic = %return.param_patt.loc10_48.2 (constants.%return.param_patt.ae471b.2)]
// CHECK:STDOUT:   %return.patt.loc10_45.2: @empty_tuple.type.as.I.impl.F.loc10_50.1.%pattern_type (%pattern_type.e86ed7.2) = return_slot_pattern %return.param_patt.loc10_48.2, %U.as_type.loc10_42.1 [symbolic = %return.patt.loc10_45.2 (constants.%return.patt.3af)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %U.as_type.loc10_42.1 [symbolic = %require_complete (constants.%require_complete.19d148.1)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%U.loc10_9.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.19c6e5.3)]
// CHECK:STDOUT:   %.loc10_59: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %U.loc10_9.1 [symbolic = %.loc10_59 (constants.%.5449ea.2)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %U.loc10_9.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.765302.2)]
// CHECK:STDOUT:   %impl.elem0.loc10_59.2: @empty_tuple.type.as.I.impl.F.loc10_50.1.%.loc10_59 (%.5449ea.2) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_59.2 (constants.%impl.elem0.cfd688.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_59.2: <specific function> = specific_impl_function %impl.elem0.loc10_59.2, @Copy.WithSelf.Op(%U.loc10_9.1) [symbolic = %specific_impl_fn.loc10_59.2 (constants.%specific_impl_fn.a4edf9.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: %empty_tuple.type, %x.param: @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501)) -> out %return.param: @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = name_ref x, %x
// CHECK:STDOUT:     %impl.elem0.loc10_59.1: @empty_tuple.type.as.I.impl.F.loc10_50.1.%.loc10_59 (%.5449ea.2) = impl_witness_access constants.%Copy.lookup_impl_witness.765302.2, element0 [symbolic = %impl.elem0.loc10_59.2 (constants.%impl.elem0.cfd688.2)]
// CHECK:STDOUT:     %bound_method.loc10_59.1: <bound method> = bound_method %x.ref, %impl.elem0.loc10_59.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_59.1: <specific function> = specific_impl_function %impl.elem0.loc10_59.1, @Copy.WithSelf.Op(constants.%U.ceb) [symbolic = %specific_impl_fn.loc10_59.2 (constants.%specific_impl_fn.a4edf9.2)]
// CHECK:STDOUT:     %bound_method.loc10_59.2: <bound method> = bound_method %x.ref, %specific_impl_fn.loc10_59.1
// CHECK:STDOUT:     %.loc10_48.1: ref @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @empty_tuple.type.as.I.impl.F.loc10_50.1.%U.as_type.loc10_42.1 (%U.as_type.501) to %.loc10_48.1 = call %bound_method.loc10_59.2(%x.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @empty_tuple.type.as.I.impl.F.loc10_50.2(%T.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %ptr, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.959)]
// CHECK:STDOUT:   %Copy.facet.loc10_50.3: %Copy.type = facet_value %ptr, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc10_50.3 (constants.%Copy.facet)]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.specific_fn.loc10_50.2: <specific function> = specific_function constants.%empty_tuple.type.as.I.impl.F.cbe415.1, @empty_tuple.type.as.I.impl.F.loc10_50.1(%Copy.facet.loc10_50.3) [symbolic = %empty_tuple.type.as.I.impl.F.specific_fn.loc10_50.2 (constants.%empty_tuple.type.as.I.impl.F.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: %empty_tuple.type, %x.param: @empty_tuple.type.as.I.impl.F.loc10_50.2.%ptr (%ptr.4f0)) -> out %return.param: @empty_tuple.type.as.I.impl.F.loc10_50.2.%ptr (%ptr.4f0) [thunk @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_50.1 for @I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.F(constants.%I.facet, constants.%T.d9f)] {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %F.ref: %empty_tuple.type.as.I.impl.F.type.d3da7a.1 = name_ref F, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_50.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.cbe415.1]
// CHECK:STDOUT:     %empty_tuple.type.as.I.impl.F.bound: <bound method> = bound_method %self.param, %F.ref
// CHECK:STDOUT:     %Copy.facet.loc10_50.1: %Copy.type = facet_value constants.%ptr.4f0, (constants.%Copy.lookup_impl_witness.959) [symbolic = %Copy.facet.loc10_50.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc10_50.1: %Copy.type = converted constants.%ptr.4f0, %Copy.facet.loc10_50.1 [symbolic = %Copy.facet.loc10_50.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %Copy.facet.loc10_50.2: %Copy.type = facet_value constants.%ptr.4f0, (constants.%Copy.lookup_impl_witness.959) [symbolic = %Copy.facet.loc10_50.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc10_50.2: %Copy.type = converted constants.%ptr.4f0, %Copy.facet.loc10_50.2 [symbolic = %Copy.facet.loc10_50.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %empty_tuple.type.as.I.impl.F.specific_fn.loc10_50.1: <specific function> = specific_function %F.ref, @empty_tuple.type.as.I.impl.F.loc10_50.1(constants.%Copy.facet) [symbolic = %empty_tuple.type.as.I.impl.F.specific_fn.loc10_50.2 (constants.%empty_tuple.type.as.I.impl.F.specific_fn)]
// CHECK:STDOUT:     %bound_method: <bound method> = bound_method %self.param, %empty_tuple.type.as.I.impl.F.specific_fn.loc10_50.1
// CHECK:STDOUT:     %empty_tuple.type.as.I.impl.F.call: init @empty_tuple.type.as.I.impl.F.loc10_50.2.%ptr (%ptr.4f0) = call %bound_method(%self.param, %x.param)
// CHECK:STDOUT:     return %empty_tuple.type.as.I.impl.F.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_50.1(constants.%U.ceb) {
// CHECK:STDOUT:   %U.patt.loc10_9.2 => constants.%U.patt.d0f
// CHECK:STDOUT:   %U.loc10_9.1 => constants.%U.ceb
// CHECK:STDOUT:   %U.as_type.loc10_42.1 => constants.%U.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e86ed7.2
// CHECK:STDOUT:   %x.param_patt.loc10_40.2 => constants.%x.param_patt.749
// CHECK:STDOUT:   %x.patt.loc10_40.2 => constants.%x.patt.e3b
// CHECK:STDOUT:   %.loc10_48.2 => constants.%.a4cf31.2
// CHECK:STDOUT:   %return.param_patt.loc10_48.2 => constants.%return.param_patt.ae471b.2
// CHECK:STDOUT:   %return.patt.loc10_45.2 => constants.%return.patt.3af
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_50.2(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.1 => constants.%T.d9f
// CHECK:STDOUT:   %ptr => constants.%ptr.4f0
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a60
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.9f3
// CHECK:STDOUT:   %x.patt.2 => constants.%x.patt.bc6
// CHECK:STDOUT:   %return.param_patt => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt => constants.%return.patt.6de
// CHECK:STDOUT:   %.loc5 => constants.%.134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @empty_tuple.type.as.I.impl.F.loc10_50.1(constants.%Copy.facet) {
// CHECK:STDOUT:   %U.patt.loc10_9.2 => constants.%U.patt.d0f
// CHECK:STDOUT:   %U.loc10_9.1 => constants.%Copy.facet
// CHECK:STDOUT:   %U.as_type.loc10_42.1 => constants.%ptr.4f0
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a60
// CHECK:STDOUT:   %x.param_patt.loc10_40.2 => constants.%x.param_patt.9f3
// CHECK:STDOUT:   %x.patt.loc10_40.2 => constants.%x.patt.bc6
// CHECK:STDOUT:   %.loc10_48.2 => constants.%.134
// CHECK:STDOUT:   %return.param_patt.loc10_48.2 => constants.%return.param_patt.c1f
// CHECK:STDOUT:   %return.patt.loc10_45.2 => constants.%return.patt.6de
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.482
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.810
// CHECK:STDOUT:   %.loc10_59 => constants.%.ab9
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.959
// CHECK:STDOUT:   %impl.elem0.loc10_59.2 => constants.%impl.elem0.2d4
// CHECK:STDOUT:   %specific_impl_fn.loc10_59.2 => constants.%specific_impl_fn.e53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_interface.carbon = $generic_interface
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %I.type.67b: type = facet_type <@I, @I(%empty_struct_type)> [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @empty_tuple.type.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.b.a.1b0: type = struct_type {.b: %empty_struct_type, .a: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %.3fc: Core.Form = init_form %struct_type.b.a.1b0 [concrete]
// CHECK:STDOUT:   %pattern_type.914: type = pattern_type %struct_type.b.a.1b0 [concrete]
// CHECK:STDOUT:   %return.param_patt.2c3: %pattern_type.914 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.5c9: %pattern_type.914 = return_slot_pattern %return.param_patt.2c3, %struct_type.b.a.1b0 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.58c44d.1: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_29.1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.611479.1: %empty_tuple.type.as.I.impl.F.type.58c44d.1 = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet: %I.type.67b = facet_value %empty_tuple.type, (%I.impl_witness) [concrete]
// CHECK:STDOUT:   %struct_type.a.b.f95: type = struct_type {.a: %empty_struct_type, .b: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.type.58c44d.2: type = fn_type @empty_tuple.type.as.I.impl.F.loc10_29.2 [concrete]
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.611479.2: %empty_tuple.type.as.I.impl.F.type.58c44d.2 = struct_value () [concrete]
// CHECK:STDOUT:   %struct: %struct_type.a.b.f95 = struct_value (%empty_struct, %empty_struct) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @empty_tuple.type.as.I.impl: %.loc8_7.2 as %I.type {
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_29.1: %empty_tuple.type.as.I.impl.F.type.58c44d.1 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_29.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.611479.1] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.914 = out_param_pattern [concrete = constants.%return.param_patt.2c3]
// CHECK:STDOUT:     %return.patt: %pattern_type.914 = return_slot_pattern %return.param_patt, %struct_type.b.a [concrete = constants.%return.patt.5c9]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_19.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc10_19.2: type = converted %.loc10_19.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     %.loc10_27.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc10_27.2: type = converted %.loc10_27.1, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     %struct_type.b.a: type = struct_type {.b: %empty_struct_type, .a: %empty_struct_type} [concrete = constants.%struct_type.b.a.1b0]
// CHECK:STDOUT:     %.loc10_28: Core.Form = init_form %struct_type.b.a [concrete = constants.%.3fc]
// CHECK:STDOUT:     %return.param: ref %struct_type.b.a.1b0 = out_param call_param0
// CHECK:STDOUT:     %return: ref %struct_type.b.a.1b0 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.decl.loc10_29.2: %empty_tuple.type.as.I.impl.F.type.58c44d.2 = fn_decl @empty_tuple.type.as.I.impl.F.loc10_29.2 [concrete = constants.%empty_tuple.type.as.I.impl.F.611479.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .F = %empty_tuple.type.as.I.impl.F.decl.loc10_29.1
// CHECK:STDOUT:   extend %I.type
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @empty_tuple.type.as.I.impl.F.loc10_29.1() -> out %return.param: %struct_type.b.a.1b0;
// CHECK:STDOUT:
// CHECK:STDOUT: fn @empty_tuple.type.as.I.impl.F.loc10_29.2() -> out %return.param: %struct_type.a.b.f95 [thunk @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_29.1 for @I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.F(constants.%empty_struct_type, constants.%I.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %empty_tuple.type.as.I.impl.F.type.58c44d.1 = name_ref F, @empty_tuple.type.as.I.impl.%empty_tuple.type.as.I.impl.F.decl.loc10_29.1 [concrete = constants.%empty_tuple.type.as.I.impl.F.611479.1]
// CHECK:STDOUT:   %.loc10_29.1: ref %struct_type.b.a.1b0 = temporary_storage
// CHECK:STDOUT:   %empty_tuple.type.as.I.impl.F.call: init %struct_type.b.a.1b0 to %.loc10_29.1 = call %F.ref()
// CHECK:STDOUT:   %.loc10_29.2: ref %struct_type.b.a.1b0 = temporary %.loc10_29.1, %empty_tuple.type.as.I.impl.F.call
// CHECK:STDOUT:   %.loc10_29.3: ref %empty_struct_type = struct_access %.loc10_29.2, element1
// CHECK:STDOUT:   %.loc10_29.4: ref %empty_struct_type = struct_access %return.param, element0
// CHECK:STDOUT:   %.loc10_29.5: init %empty_struct_type to %.loc10_29.4 = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.6: init %empty_struct_type = converted %.loc10_29.3, %.loc10_29.5 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.7: init %empty_struct_type to %.loc10_29.4 = in_place_init %.loc10_29.6 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.8: ref %empty_struct_type = struct_access %.loc10_29.2, element0
// CHECK:STDOUT:   %.loc10_29.9: ref %empty_struct_type = struct_access %return.param, element1
// CHECK:STDOUT:   %.loc10_29.10: init %empty_struct_type to %.loc10_29.9 = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.11: init %empty_struct_type = converted %.loc10_29.8, %.loc10_29.10 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.12: init %empty_struct_type to %.loc10_29.9 = in_place_init %.loc10_29.11 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc10_29.13: init %struct_type.a.b.f95 to %return.param = struct_init (%.loc10_29.7, %.loc10_29.12) [concrete = constants.%struct]
// CHECK:STDOUT:   %.loc10_29.14: init %struct_type.a.b.f95 = converted %empty_tuple.type.as.I.impl.F.call, %.loc10_29.13 [concrete = constants.%struct]
// CHECK:STDOUT:   return %.loc10_29.14 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_29.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_29.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_29.2(%self.param: ref %struct_type.b.a.1b0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10_29.2(%self.param: ref %struct_type.b.a.1b0) = "no_op";
// CHECK:STDOUT:
