// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/partial/qualifier.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/partial/qualifier.carbon

// --- base.carbon
library "[[@TEST_NAME]]";

base class C { }

//@dump-sem-ir-begin
fn A(p: partial C);
//@dump-sem-ir-end

// --- abstract.carbon
library "[[@TEST_NAME]]";

abstract class C { }

//@dump-sem-ir-begin
fn A(p: partial C);
//@dump-sem-ir-end

// --- abstract_var.carbon
library "[[@TEST_NAME]]";

abstract class C { }

//@dump-sem-ir-begin
fn A(var p: partial C);
//@dump-sem-ir-end

// --- fail_partial_nondynamic.carbon
library "[[@TEST_NAME]]";

class C { }

//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ fail_partial_nondynamic.carbon:[[@LINE+6]]:9
// CHECK:STDERR: ->     │ fn G(p: partial C);
// CHECK:STDERR:        ·         ━━━━┳━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: `partial` applied to final type `C` [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial C);
//@dump-sem-ir-end

// --- fail_partial_final.carbon
library "[[@TEST_NAME]]";

base class Base { }
class Derived {
  extend base: Base;
}

//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ fail_partial_final.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ fn G(p: partial Derived);
// CHECK:STDERR:        ·         ━━━━━━━┳━━━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: `partial` applied to final type `Derived`
// CHECK:STDERR:        ·                   ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial Derived);
//@dump-sem-ir-end

// --- fail_partial_decl.carbon
library "[[@TEST_NAME]]";

class C;

// TODO: This diagnostic could be more specific - the type might be non-final,
// but since we only have a declaration, we don't know.
//@dump-sem-ir-begin
// applied to final type `C` [PartialOnFinal] CHECK:STDERR: fn G(p: partial C);
// CHECK:STDERR:        ╭─┤ fail_partial_decl.carbon:[[@LINE+6]]:9
// CHECK:STDERR: ->     │ fn G(p: partial C);
// CHECK:STDERR:        ·         ━━━━┳━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: `partial` applied to final type `C` [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial C);
//@dump-sem-ir-end

// --- fail_partial_tuple.carbon
library "[[@TEST_NAME]]";

class C;

//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ fail_partial_tuple.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ fn G(p: partial (C, C));
// CHECK:STDERR:        ·         ━━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: `partial` applied to final type `(C, C)`
// CHECK:STDERR:        ·                   ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial (C, C));
//@dump-sem-ir-end

// --- fail_partial_struct.carbon
library "[[@TEST_NAME]]";

class C;

//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ fail_partial_struct.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ fn G(p: partial {.x: C});
// CHECK:STDERR:        ·         ━━━━━━━┳━━━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: `partial` applied to final type `{.x: C}`
// CHECK:STDERR:        ·                   ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial {.x: C});
//@dump-sem-ir-end

// --- fail_partial_not_found.carbon
library "[[@TEST_NAME]]";

// One error is enough.
// CHECK:STDERR:        ╭─┤ fail_partial_not_found.carbon:[[@LINE+6]]:17
// CHECK:STDERR: ->     │ fn G(p: partial Undefined*);
// CHECK:STDERR:        ·                 ━━━━┳━━━━
// CHECK:STDERR:        ·                     ┗━━┫ error: name `Undefined` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: partial Undefined*);

// --- fail_duplicate.carbon
library "[[@TEST_NAME]]";

base class C { }

//@dump-sem-ir-begin
// CHECK:STDERR:        ╭─┤ fail_duplicate.carbon:[[@LINE+7]]:9
// CHECK:STDERR: ->     │ fn F(p: partial (partial C));
// CHECK:STDERR:        ·         ━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: `partial` applied to final type `partial C`
// CHECK:STDERR:        ·                     ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(p: partial (partial C));
//@dump-sem-ir-end

// --- fail_convert_to_nonpartial.carbon
library "[[@TEST_NAME]]";

base class C { }

fn G(p: partial C*) -> C* {
  // CHECK:STDERR:        ╭─┤ fail_convert_to_nonpartial.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   return p;
  // CHECK:STDERR:        ·   ━┳━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot implicitly convert expression of type `partial C*` to `C*`
  // CHECK:STDERR:        ·       ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return p;
}

// --- fail_derive_from_partial.carbon
library "[[@TEST_NAME]]";

base class C { }

class Derived {
  // CHECK:STDERR:        ╭─┤ fail_derive_from_partial.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: partial C;
  // CHECK:STDERR:        ·                ┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `partial C`; base type must
  // CHECK:STDERR:        ·                   ┃        be an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: partial C;
}

// --- partial_generic.carbon
library "[[@TEST_NAME]]";

// Only a specific tells whether the inner type is an extensible class.
interface I {
  let Any: type;
  let Destroyable: Core.Destroy;
}

fn Checked[T: type](p: partial T*);
fn CheckedFacet[T: I](p: partial T*, q: partial T.Any*,
                      r: partial T.Destroyable*);
fn Template[template T: type](p: partial T*, q: partial (T.U as type)*);

// --- partial_final_in_specific.carbon
library "[[@TEST_NAME]]";

// A specific can give the inner type a type that `partial` can't be written on.
fn AddPartial[T: type](p: T*) -> partial T* { return p; }

class Final {}
base class Base {}

fn Call(p: Final*, q: (Final, Final)*, r: (partial Base)*, s: Base*) {
  //@dump-sem-ir-begin
  AddPartial(p);
  AddPartial(q);
  AddPartial(r);
  AddPartial(s);
  //@dump-sem-ir-end
}

// --- qualifier_order.carbon
library "[[@TEST_NAME]]";

fn AddPartial[T: type](p: T*) -> partial T* { return p; }

base class Base {
  var n: {};
}
base class Derived {
  extend base: Base;
}

// Each type has only one order of qualifiers, the one that can be written.
fn PartialOfConst(p: const Base*) -> const (partial Base)* {
  return AddPartial(p);
}
fn PartialOfPartial(p: partial Base*) -> partial Base* {
  return AddPartial(AddPartial(p));
}
fn BaseOfConst(p: const (partial Derived)*) -> const (partial Base)* {
  return &p->base;
}

// --- fail_partial_symbolic.carbon
library "[[@TEST_NAME]]";

// These are not extensible classes in any specific.
class Final(T: type) {}
// CHECK:STDERR:        ╭─┤ fail_partial_symbolic.carbon:[[@LINE+7]]:24
// CHECK:STDERR: ->     │ fn Pointer[T: type](p: partial (T*)*);
// CHECK:STDERR:        ·                        ━━━━━━┳━━━━━
// CHECK:STDERR:        ·                              ┗━━┫ error: `partial` applied to final type `T*`
// CHECK:STDERR:        ·                                 ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Pointer[T: type](p: partial (T*)*);
// CHECK:STDERR:        ╭─┤ fail_partial_symbolic.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ fn Const[T: type](p: partial (const T)*);
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: `partial` applied to final type `const T`
// CHECK:STDERR:        ·                               ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Const[T: type](p: partial (const T)*);
// CHECK:STDERR:        ╭─┤ fail_partial_symbolic.carbon:[[@LINE+7]]:24
// CHECK:STDERR: ->     │ fn Partial[T: type](p: partial (partial T)*);
// CHECK:STDERR:        ·                        ━━┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: `partial` applied to final type `partial T`
// CHECK:STDERR:        ·                             ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Partial[T: type](p: partial (partial T)*);
// CHECK:STDERR:        ╭─┤ fail_partial_symbolic.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ fn Class[T: type](p: partial Final(T)*);
// CHECK:STDERR:        ·                      ━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        ·                           ┗━━┫ error: `partial` applied to final type `Final(T)`
// CHECK:STDERR:        ·                              ┃        [PartialOnFinal]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Class[T: type](p: partial Final(T)*);

// CHECK:STDOUT: --- base.carbon = $base
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %A.type: type = fn_type @A [concrete]
// CHECK:STDOUT:   %A: %A.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %A.decl: %A.type = fn_decl @A [concrete = constants.%A] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.331 = value_param call_param0
// CHECK:STDOUT:     %.loc6_9.1: type = splice_block %.loc6_9.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc6_9.2: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A(%p.param: %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- abstract.carbon = $abstract
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %A.type: type = fn_type @A [concrete]
// CHECK:STDOUT:   %A: %A.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %A.decl: %A.type = fn_decl @A [concrete = constants.%A] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.331 = value_param call_param0
// CHECK:STDOUT:     %.loc6_9.1: type = splice_block %.loc6_9.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc6_9.2: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A(%p.param: %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- abstract_var.carbon = $abstract_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = ref_binding_pattern p [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = var_param_pattern %p.patt [concrete]
// CHECK:STDOUT:   %A.type: type = fn_type @A [concrete]
// CHECK:STDOUT:   %A: %A.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %A.decl: %A.type = fn_decl @A [concrete = constants.%A] {
// CHECK:STDOUT:     %p.patt: %pattern_type = ref_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     %p.param_patt: %pattern_type = var_param_pattern %p.patt [concrete = constants.%p.param_patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: ref %.331 = ref_param call_param0
// CHECK:STDOUT:     %.loc6_13.1: type = splice_block %.loc6_13.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc6_13.2: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: ref %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A(%p.param: ref %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_partial_nondynamic.carbon = $fail_partial_nondynamic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.331 = value_param call_param0
// CHECK:STDOUT:     %.loc12_9.1: type = splice_block %.loc12_9.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc12_9.2: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_partial_final.carbon = $fail_partial_final
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %.546: type = partial_type %Derived [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.546 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.546 = value_param call_param0
// CHECK:STDOUT:     %.loc16_9.1: type = splice_block %.loc16_9.2 [concrete = constants.%.546] {
// CHECK:STDOUT:       %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:       %.loc16_9.2: type = partial_type %Derived.ref [concrete = constants.%.546]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.546 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %.546);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_partial_decl.carbon = $fail_partial_decl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.331 = value_param call_param0
// CHECK:STDOUT:     %.loc15_9.1: type = splice_block %.loc15_9.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc15_9.2: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_partial_tuple.carbon = $fail_partial_tuple
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.315 = tuple_value (%C, %C) [concrete]
// CHECK:STDOUT:   %tuple.type.748: type = tuple_type (%C, %C) [concrete]
// CHECK:STDOUT:   %.8dc: type = partial_type %tuple.type.748 [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.8dc [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.8dc = value_param call_param0
// CHECK:STDOUT:     %.loc13_9.1: type = splice_block %.loc13_9.3 [concrete = constants.%.8dc] {
// CHECK:STDOUT:       %C.ref.loc13_18: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %C.ref.loc13_21: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc13_22: %tuple.type.315 = tuple_literal (%C.ref.loc13_18, %C.ref.loc13_21) [concrete = constants.%tuple]
// CHECK:STDOUT:       %.loc13_9.2: type = converted %.loc13_22, constants.%tuple.type.748 [concrete = constants.%tuple.type.748]
// CHECK:STDOUT:       %.loc13_9.3: type = partial_type %.loc13_9.2 [concrete = constants.%.8dc]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.8dc = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %.8dc);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_partial_struct.carbon = $fail_partial_struct
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %struct_type.x: type = struct_type {.x: %C} [concrete]
// CHECK:STDOUT:   %.91f: type = partial_type %struct_type.x [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.91f [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.91f = value_param call_param0
// CHECK:STDOUT:     %.loc13_9.1: type = splice_block %.loc13_9.2 [concrete = constants.%.91f] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %struct_type.x: type = struct_type {.x: %C} [concrete = constants.%struct_type.x]
// CHECK:STDOUT:       %.loc13_9.2: type = partial_type %struct_type.x [concrete = constants.%.91f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.91f = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %.91f);
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_duplicate.carbon = $fail_duplicate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.331: type = partial_type %C [concrete]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.331 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %.331 = value_param call_param0
// CHECK:STDOUT:     %.loc13_9.1: type = splice_block %.loc13_9.2 [concrete = constants.%.331] {
// CHECK:STDOUT:       %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:       %.loc13_18: type = partial_type %C.ref [concrete = constants.%.331]
// CHECK:STDOUT:       %.loc13_9.2: type = partial_type %.loc13_18 [concrete = constants.%.331]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %.331 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %.331);
// CHECK:STDOUT:
// CHECK:STDOUT: --- partial_final_in_specific.carbon = $partial_final_in_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %AddPartial.type: type = fn_type @AddPartial [concrete]
// CHECK:STDOUT:   %AddPartial: %AddPartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %Final: type = class_type @Final [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %ptr.3a3: type = ptr_type %Final [concrete]
// CHECK:STDOUT:   %tuple.type.f3a: type = tuple_type (%Final, %Final) [concrete]
// CHECK:STDOUT:   %ptr.7ae: type = ptr_type %tuple.type.f3a [concrete]
// CHECK:STDOUT:   %.edf: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %ptr.a87: type = ptr_type %.edf [concrete]
// CHECK:STDOUT:   %ptr.cd2: type = ptr_type %Base [concrete]
// CHECK:STDOUT:   %.240: type = partial_type %Final [concrete]
// CHECK:STDOUT:   %ptr.219: type = ptr_type %.240 [concrete]
// CHECK:STDOUT:   %AddPartial.specific_fn.53c: <specific function> = specific_function %AddPartial, @AddPartial(%Final) [concrete]
// CHECK:STDOUT:   %.b8f: type = partial_type %tuple.type.f3a [concrete]
// CHECK:STDOUT:   %ptr.86c: type = ptr_type %.b8f [concrete]
// CHECK:STDOUT:   %AddPartial.specific_fn.fc1: <specific function> = specific_function %AddPartial, @AddPartial(%tuple.type.f3a) [concrete]
// CHECK:STDOUT:   %AddPartial.specific_fn.a51: <specific function> = specific_function %AddPartial, @AddPartial(%.edf) [concrete]
// CHECK:STDOUT:   %AddPartial.specific_fn.589: <specific function> = specific_function %AddPartial, @AddPartial(%Base) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%p.param: %ptr.3a3, %q.param: %ptr.7ae, %r.param: %ptr.a87, %s.param: %ptr.cd2) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %AddPartial.ref.loc11: %AddPartial.type = name_ref AddPartial, file.%AddPartial.decl [concrete = constants.%AddPartial]
// CHECK:STDOUT:   %p.ref: %ptr.3a3 = name_ref p, %p
// CHECK:STDOUT:   %AddPartial.specific_fn.loc11: <specific function> = specific_function %AddPartial.ref.loc11, @AddPartial(constants.%Final) [concrete = constants.%AddPartial.specific_fn.53c]
// CHECK:STDOUT:   %AddPartial.call.loc11: init %ptr.219 = call %AddPartial.specific_fn.loc11(%p.ref)
// CHECK:STDOUT:   %AddPartial.ref.loc12: %AddPartial.type = name_ref AddPartial, file.%AddPartial.decl [concrete = constants.%AddPartial]
// CHECK:STDOUT:   %q.ref: %ptr.7ae = name_ref q, %q
// CHECK:STDOUT:   %AddPartial.specific_fn.loc12: <specific function> = specific_function %AddPartial.ref.loc12, @AddPartial(constants.%tuple.type.f3a) [concrete = constants.%AddPartial.specific_fn.fc1]
// CHECK:STDOUT:   %AddPartial.call.loc12: init %ptr.86c = call %AddPartial.specific_fn.loc12(%q.ref)
// CHECK:STDOUT:   %AddPartial.ref.loc13: %AddPartial.type = name_ref AddPartial, file.%AddPartial.decl [concrete = constants.%AddPartial]
// CHECK:STDOUT:   %r.ref: %ptr.a87 = name_ref r, %r
// CHECK:STDOUT:   %AddPartial.specific_fn.loc13: <specific function> = specific_function %AddPartial.ref.loc13, @AddPartial(constants.%.edf) [concrete = constants.%AddPartial.specific_fn.a51]
// CHECK:STDOUT:   %AddPartial.call.loc13: init %ptr.a87 = call %AddPartial.specific_fn.loc13(%r.ref)
// CHECK:STDOUT:   %AddPartial.ref.loc14: %AddPartial.type = name_ref AddPartial, file.%AddPartial.decl [concrete = constants.%AddPartial]
// CHECK:STDOUT:   %s.ref: %ptr.cd2 = name_ref s, %s
// CHECK:STDOUT:   %AddPartial.specific_fn.loc14: <specific function> = specific_function %AddPartial.ref.loc14, @AddPartial(constants.%Base) [concrete = constants.%AddPartial.specific_fn.589]
// CHECK:STDOUT:   %AddPartial.call.loc14: init %ptr.a87 = call %AddPartial.specific_fn.loc14(%s.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
