// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/match_choice.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/match_choice.carbon

// Refutable patterns on a template-dependent choice value (TP-1 round 10,
// X-1). A generic choice applied to a template parameter is a class type in
// the definition (D-TP-11), and so is a choice declared in a class template;
// the scrutinee gate admits it as it admits a checked generic's choice, and
// `Core.Int(N)` for a template `N` as it admits a checked `Int(N)`. An
// alternative pattern's name is resolved in the definition
// (`PerformAlternativeAccess`, refutable_binding.cpp), so a payload-free
// alternative's arm compares discriminants as for a checked generic; the
// deferred access it replaced left a splice that stopped the compiler at
// pattern_match.cpp:1409. Operations on payloads of the template parameter's
// type run on instantiation. A scrutinee whose type is not known in the
// definition, such as the template parameter itself (proposal 2200's `match`
// on a dependent value, TR-13), stays a `semantics TODO`.

// --- fail_todo_designator_arm.carbon
library "[[@TEST_NAME]]";
// TODO: since TP-2 (W-374) `Opt(T)` is a deferred `call_action`, so a
// `match` on it reports the scrutinee TODO, as trunk did before TP-1's round
// 10 (fork work item W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

//@dump-sem-ir-begin
fn Conv[template T: type](unused t: T) -> i32 {
  let s: Opt(T) = Opt(T).None;
  // CHECK:STDERR:        ╭─┤ fail_todo_designator_arm.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Some(unused n: T) => { return 1; }
    case .None => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

fn Use() -> i32 {
  let one: i32 = 1;
  return Conv(one);
}

// --- fail_todo_designator_arm_exhaustive.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

// Both alternatives are covered, so no `default` arm is required.
fn Count[template T: type](s: Opt(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_designator_arm_exhaustive.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .None => { return 0; }
    case .Some(_: T) => { return 1; }
  }
  return -1;
}

fn Use(a: Opt(i32), b: Opt(bool)) -> i32 {
  return Count(a) + Count(b);
}

// --- class_template_choice.carbon
library "[[@TEST_NAME]]";

// A choice declared in a class template is template-dependent without
// D-TP-11; trunk stops at the same check for its `.B` arm.
class Outer(template T: type) {
  choice C {
    A(n: T),
    B
  }

  //@dump-sem-ir-begin
  fn Get(t: T, full: bool) -> i32 {
    var c: C = C.B;
    if (full) {
      c = C.A(t);
    }
    match (c) {
      case .B => { return 0; }
      case .A(_: T) => { return 1; }
    }
    return -1;
  }
  //@dump-sem-ir-end
}

fn Use() -> i32 {
  let x: i32 = 1;
  return Outer(i32).Get(x, true);
}

// --- fail_todo_value_param.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm (W-397).

choice V(N: i32) {
  A,
  B
}

fn Kind(template N: i32) -> i32 {
  let v: V(N) = V(N).B;
  // CHECK:STDERR:        ╭─┤ fail_todo_value_param.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (v) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (v) {
    case .A => { return 1; }
    case .B => { return 2; }
  }
  return -1;
}

fn Use() -> i32 {
  return Kind(3);
}

// --- fail_todo_nested_match.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Inner[template T: type](s: Opt(T), k: i32) -> i32 {
  match (k) {
    case 1 => {
      // CHECK:STDERR:        ╭─┤ fail_todo_nested_match.carbon:[[@LINE+7]]:13
      // CHECK:STDERR: ->     │       match (s) {
      // CHECK:STDERR:        ·             ━┳━
      // CHECK:STDERR:        ·              ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
      // CHECK:STDERR:        ·                 ┃        [SemanticsTodo]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      match (s) {
        case .None => { return 2; }
        default => { return 3; }
      }
    }
    default => { return 4; }
  }
}

fn Use(s: Opt(i64)) -> i32 {
  return Inner(s, 1);
}

// --- fail_todo_guard.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Big[template T: type](t: T) -> i32 {
  let s: Opt(T) = Opt(T).Some(t);
  // CHECK:STDERR:        ╭─┤ fail_todo_guard.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Some(n: T) if (n > 2) => { return 1; }
    case .Some(_: T) => { return 2; }
    case .None => { return 0; }
  }
  return -1;
}

fn Use() -> i32 {
  let a: i32 = 5;
  let b: i64 = 0;
  return Big(a) + Big(b);
}

// --- fail_todo_pattern_forms.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm, for pattern conditions and
// `let` ... `else` (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn HasValue[template T: type](s: Opt(T)) -> bool {
  // CHECK:STDERR:        ╭─┤ fail_todo_pattern_forms.carbon:[[@LINE+9]]:25
  // CHECK:STDERR: ->     │   if (let .Some(_: T) = s) {
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `refutable pattern binding on unsupported scrutinee type`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  if (let .Some(_: T) = s) {
    return true;
  }
  return false;
}

fn IsNone[template T: type](s: Opt(T)) -> bool {
  if (let .None = s) {
    return true;
  }
  return false;
}

fn Unwrap[template T: type](s: Opt(T), d: T) -> T {
  let .Some(n: T) = s else { return d; }
  return n;
}

fn Loop[template T: type](s: Opt(T)) -> i32 {
  while (let .Some(_: T) = s) {
    return 1;
  }
  return 0;
}

fn Use(s: Opt(i32), d: i32) -> i32 {
  if (HasValue(s) and not IsNone(s)) {
    return Unwrap(s, d) + Loop(s);
  }
  return d;
}

// --- fail_todo_int_scrutinee.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_designator_arm, for `Core.Int(N)` (W-397); `N` is
// not deduced through `Core.Int(N)` either (W-396), which the body's TODO
// hides.

fn Kind[template N: Core.IntLiteral](x: Core.Int(N)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_int_scrutinee.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case 1 => { return 1; }
    case -1 => { return 2; }
    case n: Core.Int(N) => { return (n as i32) + 10; }
  }
  return 0;
}

fn IsFour[template N: Core.IntLiteral](x: Core.Int(N)) -> bool {
  if (let 4 = x) {
    return true;
  }
  return false;
}

fn Use(a: i8, b: i64) -> i32 {
  if (IsFour(a)) {
    return Kind(a);
  }
  return Kind(b);
}

// --- fail_todo_unknown_alternative.carbon
library "[[@TEST_NAME]]";
// TODO: since TP-2 (W-374) the scrutinee TODO replaces the diagnostic this
// split pinned (fork work item W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

// Diagnosed in the definition, as for a checked generic, though no call
// instantiates the functions.
fn InMatch[template T: type](s: Opt(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_unknown_alternative.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Nope => { return 0; }
    default => { return 1; }
  }
}

fn InIfLet[template T: type](s: Opt(T)) -> i32 {
  if (let .Nope = s) {
    return 0;
  }
  return 1;
}

fn InLetElse[template T: type](s: Opt(T)) -> i32 {
  let .Nope = s else { return 0; }
  return 1;
}

// --- fail_unknown_alternative_class_template.carbon
library "[[@TEST_NAME]]";

// A choice declared in a class template declares its alternatives once for
// every specific, so an unknown name is diagnosed in the definition, as for a
// checked generic class, though nothing instantiates the class (TR-13). Trunk
// accepts the pattern condition and the `let` ... `else` here, and stops at
// pattern_match.cpp:1409 on the `match` arm.
class Outer(template T: type) {
  choice C {
    A(n: T),
    B
  }

  fn InMatch(c: C) -> i32 {
    match (c) {
      // CHECK:STDERR:        ╭─┤ fail_unknown_alternative_class_template.carbon:[[@LINE+7]]:12
      // CHECK:STDERR: ->     │       case .Nope => { return 0; }
      // CHECK:STDERR:        ·            ━━┳━━
      // CHECK:STDERR:        ·              ┗━━┫ error: member name `Nope` not found in `C`
      // CHECK:STDERR:        ·                 ┃        [MemberNameNotFoundInSpecificScope]
      // CHECK:STDERR:        ╰────
      // CHECK:STDERR:
      case .Nope => { return 0; }
      default => { return 1; }
    }
  }

  fn InIfLet(c: C) -> i32 {
    // CHECK:STDERR:        ╭─┤ fail_unknown_alternative_class_template.carbon:[[@LINE+7]]:13
    // CHECK:STDERR: ->     │     if (let .Nope = c) {
    // CHECK:STDERR:        ·             ━━┳━━
    // CHECK:STDERR:        ·               ┗━━┫ error: member name `Nope` not found in `C`
    // CHECK:STDERR:        ·                  ┃        [MemberNameNotFoundInSpecificScope]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    if (let .Nope = c) {
      return 0;
    }
    return 1;
  }

  fn InLetElse(c: C) -> i32 {
    // CHECK:STDERR:        ╭─┤ fail_unknown_alternative_class_template.carbon:[[@LINE+7]]:9
    // CHECK:STDERR: ->     │     let .Nope = c else { return 0; }
    // CHECK:STDERR:        ·         ━━┳━━
    // CHECK:STDERR:        ·           ┗━━┫ error: member name `Nope` not found in `C`
    // CHECK:STDERR:        ·              ┃        [MemberNameNotFoundInSpecificScope]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    let .Nope = c else { return 0; }
    return 1;
  }
}

// --- fail_todo_nonexhaustive.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Conv[template T: type](s: Opt(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_nonexhaustive.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .None => { return 0; }
  }
  return 1;
}

// --- fail_todo_never_matches.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Conv[template T: type](s: Opt(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_never_matches.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .None => { return 0; }
    case .Some(_: T) => { return 1; }
    case .None => { return 2; }
  }
  return 3;
}

// --- fail_todo_int_never_matches.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative, for `Core.Int(N)` (W-397).

fn Kind[template N: Core.IntLiteral](x: Core.Int(N)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_int_never_matches.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case 1 => { return 1; }
    case 1 => { return 2; }
    default => { return 0; }
  }
}

// --- fail_todo_int_literal_out_of_range_on_instantiation.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative, for `Core.Int(N)` (W-397).

fn Kind[template N: Core.IntLiteral](x: Core.Int(N)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_int_literal_out_of_range_on_instantiation.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case 300 => { return 1; }
    default => { return 0; }
  }
}

fn Use(a: i8) -> i32 {
  return Kind(a);
}

// --- fail_todo_payload_literal_on_instantiation.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Conv[template T: type](t: T) -> i32 {
  let s: Opt(T) = Opt(T).Some(t);
  // CHECK:STDERR:        ╭─┤ fail_todo_payload_literal_on_instantiation.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Some(1) => { return 1; }
    default => { return 0; }
  }
}

fn Use() -> i32 {
  return Conv(true);
}

// --- fail_todo_guard_on_instantiation.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Conv[template T: type](t: T) -> i32 {
  let s: Opt(T) = Opt(T).Some(t);
  // CHECK:STDERR:        ╭─┤ fail_todo_guard_on_instantiation.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Some(n: T) if (n.Valid()) => { return 1; }
    default => { return 0; }
  }
}

fn Use() -> i32 {
  let a: i32 = 3;
  return Conv(a);
}

// --- fail_todo_payload_not_trivial_on_instantiation.carbon
library "[[@TEST_NAME]]";
// TODO: as fail_todo_unknown_alternative (W-397).

choice Opt(T: type) {
  Some(value: T),
  None
}

class P {
  var x: i32;
}

fn Conv[template T: type](t: T) -> i32 {
  let s: Opt(T) = Opt(T).Some(t);
  // CHECK:STDERR:        ╭─┤ fail_todo_payload_not_trivial_on_instantiation.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case .Some(_: T) => { return 1; }
    case .None => { return 0; }
  }
  return -1;
}

fn Use() -> i32 {
  let p: P = {.x = 3};
  return Conv(p);
}

// --- fail_todo_scrutinee_template_type.carbon
library "[[@TEST_NAME]]";

// Proposal 2200's `match` on a dependent value (TR-13, DD-1 fixture X10).
fn Kind[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_scrutinee_template_type.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (x) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (x) {
    case _: i32 => { return 32; }
    default => { return 0; }
  }
}

fn Use() -> i32 {
  return Kind(1 as i32);
}

// --- fail_todo_scrutinee_template_tuple.carbon
library "[[@TEST_NAME]]";

fn Kind[template T: type](t: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_scrutinee_template_tuple.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match ((t, 1)) {
  // CHECK:STDERR:        ·         ━━━━┳━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·                ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match ((t, 1)) {
    case (_: T, 1) => { return 1; }
    default => { return 0; }
  }
}

// --- fail_todo_case_template_constant.carbon
library "[[@TEST_NAME]]";

// A case expression whose value is a template parameter is not a constant
// integer in the definition, as for a checked parameter.
fn Is(template K: i32, x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_todo_case_template_constant.carbon:[[@LINE+9]]:5
    // CHECK:STDERR: ->     │     case K => { return 1; }
    // CHECK:STDERR:        ·     ━━┳━
    // CHECK:STDERR:        · ┏━━━━━┛
    // CHECK:STDERR:        · ┃ error: semantics TODO:
    // CHECK:STDERR:        · ┃        `match case expression pattern that is not a constant integer or `bool``
    // CHECK:STDERR:        · ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case K => { return 1; }
    default => { return 0; }
  }
}

// --- fail_todo_scrutinee_deferred_call.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Make[T: type](t: T) -> Opt(T) {
  return Opt(T).Some(t);
}

// The call is deferred, so the scrutinee's type is not known in the
// definition.
fn Conv[template T: type](t: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_scrutinee_deferred_call.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (Make(t)) {
  // CHECK:STDERR:        ·         ━━━━┳━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·                ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (Make(t)) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

// --- fail_todo_scrutinee_dependent_member.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

class Holder(T: type) {
  var o: Opt(T);
}

fn Conv[template T: type](h: Holder(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_scrutinee_dependent_member.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (h.o) {
  // CHECK:STDERR:        ·         ━━┳━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (h.o) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

// --- fail_todo_pattern_form_deferred_call.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Make[T: type](t: T) -> Opt(T) {
  return Opt(T).Some(t);
}

fn Conv[template T: type](t: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_pattern_form_deferred_call.carbon:[[@LINE+9]]:19
  // CHECK:STDERR: ->     │   if (let .None = Make(t)) {
  // CHECK:STDERR:        ·                   ━━━┳━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `refutable pattern binding on unsupported scrutinee type`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  if (let .None = Make(t)) {
    return 0;
  }
  return 1;
}

// --- fail_todo_qualified_alternative.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

// The qualified spelling is a deferred member access in a template, so the
// case expression is not known to name an alternative in the definition.
fn Conv[template T: type](s: Opt(T)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_qualified_alternative.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   match (s) {
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `match on unsupported scrutinee type`
  // CHECK:STDERR:        ·             ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (s) {
    case Opt(T).None => { return 0; }
    default => { return 1; }
  }
}

// CHECK:STDOUT: --- fail_todo_designator_arm.carbon = $fail_todo_designator_arm
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.2: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.4: type = pattern_type %T.67db0b.2 [template]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.51d1c4.4 = value_param_pattern [template]
// CHECK:STDOUT:   %t.patt: %pattern_type.51d1c4.4 = wrapper_binding_pattern t, %t.param_patt [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Conv(<unexpected>.inst{{[0-9A-F]+}}.loc12_19: type) {
// CHECK:STDOUT:   %T.patt.loc12_19.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc12_19.2 (constants.%T.patt.a4c109.2)]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template = %T (constants.%T.67db0b.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T [template = %pattern_type (constants.%pattern_type.51d1c4.4)]
// CHECK:STDOUT:   %t.param_patt.loc12_35.2: @Conv.%pattern_type (%pattern_type.51d1c4.4) = value_param_pattern [template = %t.param_patt.loc12_35.2 (constants.%t.param_patt)]
// CHECK:STDOUT:   %t.patt.loc12_35.2: @Conv.%pattern_type (%pattern_type.51d1c4.4) = wrapper_binding_pattern t, %t.param_patt.loc12_35.2 [template = %t.patt.loc12_35.2 (constants.%t.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @Conv.%T (%T.67db0b.2)) -> out %return.param: %i32;
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Conv(constants.%T.67db0b.2) {
// CHECK:STDOUT:   %T.patt.loc12_19.2 => constants.%T.patt.a4c109.2
// CHECK:STDOUT:   %T => constants.%T.67db0b.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.4
// CHECK:STDOUT:   %t.param_patt.loc12_35.2 => constants.%t.param_patt
// CHECK:STDOUT:   %t.patt.loc12_35.2 => constants.%t.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- class_template_choice.carbon = $class_template_choice
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Outer.651: type = class_type @Outer, @Outer(%T.67db0b.1) [template]
// CHECK:STDOUT:   %C.72f: type = class_type @C, @C(%T.67db0b.1) [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67db0b.1) [template]
// CHECK:STDOUT:   %.964: type = custom_layout_type {size=0, align=0, .A@0: %tuple.type.026} [template]
// CHECK:STDOUT:   %pattern_type.645: type = pattern_type %C.72f [template]
// CHECK:STDOUT:   %C.A.type.9cf: type = fn_type @C.A, @C(%T.67db0b.1) [template]
// CHECK:STDOUT:   %C.A.423: %C.A.type.9cf = struct_value () [template]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.218: <witness> = require_complete_type %C.72f [template]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.fce: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.291: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.9a7, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.178: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.291) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.11c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.178) [concrete]
// CHECK:STDOUT:   %.dc9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.11c, %ImplicitAs.facet.178 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b0e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.b0c(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b0e = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bb8: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.1a7: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a6a: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e [concrete]
// CHECK:STDOUT:   %bound_method.be1: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %t.param_patt.513: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %t.patt.c64: %pattern_type.51d1c4.1 = wrapper_binding_pattern t, %t.param_patt.513 [template]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %full.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %full.patt: %pattern_type.831 = wrapper_binding_pattern full, %full.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Outer.Get.type.3b2: type = fn_type @Outer.Get, @Outer(%T.67db0b.1) [template]
// CHECK:STDOUT:   %Outer.Get.402: %Outer.Get.type.3b2 = struct_value () [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %c.patt.874: %pattern_type.645 = ref_binding_pattern c [template]
// CHECK:STDOUT:   %.220: <instruction> = convert_to_value_action @C.%.loc9_3.4, %C.72f [template]
// CHECK:STDOUT:   %.ca4f09.2: %C.72f = splice_inst %.220 [template]
// CHECK:STDOUT:   %c.var_patt.929: %pattern_type.645 = var_pattern %c.patt.874 [template]
// CHECK:STDOUT:   %.46d: type = type_of_inst @Outer.Get.%B [template]
// CHECK:STDOUT:   %.558: %.46d = splice_inst @Outer.Get.%B [template]
// CHECK:STDOUT:   %.2af: %C.72f = splice_inst @Outer.Get.%.loc13_5.11 [template]
// CHECK:STDOUT:   %.fdd: type = type_of_inst @Outer.Get.%A [template]
// CHECK:STDOUT:   %.598: %.fdd = splice_inst @Outer.Get.%A [template]
// CHECK:STDOUT:   %.cde: type = type_of_inst @Outer.Get.%.loc15_16.3 [template]
// CHECK:STDOUT:   %.a15: %.cde = splice_inst @Outer.Get.%.loc15_16.3 [template]
// CHECK:STDOUT:   %.a73: type = type_of_inst @Outer.Get.%.loc15_9.5 [template]
// CHECK:STDOUT:   %.96e: %.a73 = splice_inst @Outer.Get.%.loc15_9.5 [template]
// CHECK:STDOUT:   %require_complete.cda: <witness> = require_complete_type %.a73 [template]
// CHECK:STDOUT:   %.eab: %.a73 = splice_inst @Outer.Get.%.loc15_9.8 [template]
// CHECK:STDOUT:   %.386: %empty_tuple.type = splice_inst @Outer.Get.%.loc15_9.10 [template]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.74c: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.b7e: %UInt.as.EqWith.impl.Equal.type.74c = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.077: <witness> = impl_witness imports.%EqWith.impl_witness_table.a6f, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.152: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.077) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.557: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.152) [concrete]
// CHECK:STDOUT:   %.02f: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.557, %EqWith.facet.152 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.215: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.dc4(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.34f: %UInt.as.EqWith.impl.Equal.type.215 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.786: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.34f [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.2e7: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.34f, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.f21: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.2e7 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.778: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8ee: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.778, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e85 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.52d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %.f23973.1: %empty_tuple.type = splice_inst @Outer.Get.%.loc13_5.13 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.85fd23.1: type = type_of_inst @Outer.Get.%.loc13_5.15 [template]
// CHECK:STDOUT:   %.49bb44.1: %.85fd23.1 = splice_inst @Outer.Get.%.loc13_5.15 [template]
// CHECK:STDOUT:   %.9db21d.1: %empty_tuple.type = splice_inst @Outer.Get.%.loc13_5.18 [template]
// CHECK:STDOUT:   %_.patt.ee9: %pattern_type.51d1c4.1 = value_binding_pattern _ [template]
// CHECK:STDOUT:   %pattern_type.b26: type = pattern_type %tuple.type.026 [template]
// CHECK:STDOUT:   %.0bf: %pattern_type.b26 = tuple_pattern (%_.patt.ee9) [template]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.dea: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.34f [concrete]
// CHECK:STDOUT:   %bound_method.e04: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.2e7 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.6ca: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %.f23973.2: %empty_tuple.type = splice_inst @Outer.Get.%.loc13_5.20 [template]
// CHECK:STDOUT:   %.85fd23.2: type = type_of_inst @Outer.Get.%.loc13_5.22 [template]
// CHECK:STDOUT:   %.49bb44.2: %.85fd23.2 = splice_inst @Outer.Get.%.loc13_5.22 [template]
// CHECK:STDOUT:   %.9db21d.2: %empty_tuple.type = splice_inst @Outer.Get.%.loc13_5.25 [template]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.ed9: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.ca8: type = fn_type_with_self_type %Negate.WithSelf.Op.type.ed9, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4b6: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c73 [concrete]
// CHECK:STDOUT:   %bound_method.9ee: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT:   %.f23973.3: %empty_tuple.type = splice_inst @Outer.Get.%.loc13_5.27 [template]
// CHECK:STDOUT:   %.85fd23.3: type = type_of_inst @Outer.Get.%.loc13_5.29 [template]
// CHECK:STDOUT:   %.49bb44.3: %.85fd23.3 = splice_inst @Outer.Get.%.loc13_5.29 [template]
// CHECK:STDOUT:   %C.11a: type = class_type @C, @C(%i32) [concrete]
// CHECK:STDOUT:   %Outer.Get.type.dcb: type = fn_type @Outer.Get, @Outer(%i32) [concrete]
// CHECK:STDOUT:   %Outer.Get.397: %Outer.Get.type.dcb = struct_value () [concrete]
// CHECK:STDOUT:   %t.param_patt.fd7: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.928: %pattern_type.d94 = wrapper_binding_pattern t, %t.param_patt.fd7 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.92f: type = custom_layout_type {size=4, align=4, .A@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.59c: type = struct_type {.discriminant: %u1, .payload: %.92f} [concrete]
// CHECK:STDOUT:   %complete_type.5e9: <witness> = complete_type_witness %struct_type.discriminant.payload.59c [concrete]
// CHECK:STDOUT:   %C.A.type.c43: type = fn_type @C.A, @C(%i32) [concrete]
// CHECK:STDOUT:   %C.A.8c4: %C.A.type.c43 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.19d171.1: %.92f = uninitialized_value [concrete]
// CHECK:STDOUT:   %C.val.a45: %C.11a = struct_value (%int_1.5c2, %uninit.19d171.1) [concrete]
// CHECK:STDOUT:   %pattern_type.f28: type = pattern_type %C.11a [concrete]
// CHECK:STDOUT:   %c.patt.7f2: %pattern_type.f28 = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt.3ff: %pattern_type.f28 = var_pattern %c.patt.7f2 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0c4: %C.11a = splice_block %B.ref [concrete = %C.val.a45] {
// CHECK:STDOUT:       %.94c: %C.11a = specific_constant @C.%B, @C(%i32) [concrete = %C.val.a45]
// CHECK:STDOUT:       %B.ref: %C.11a = name_ref B, %.94c [concrete = %C.val.a45]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.40e: %Copy.type = facet_value %C.11a, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d7b: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.40e) [concrete]
// CHECK:STDOUT:   %.e5c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d7b, %Copy.facet.40e [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %C.val.a45, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.075: init %C.11a = splice_block %Copy.WithSelf.Op.call [concrete = %C.val.a45] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %impl.elem0.8d8: %.e5c = impl_witness_access %custom_witness.579, element0 [concrete = %Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:       %bound_method.12f: <bound method> = bound_method %C.val.a45, %impl.elem0.8d8 [concrete = %Copy.WithSelf.Op.bound]
// CHECK:STDOUT:       %.87eb0d.4: ref %C.11a = specific_inst @Outer.Get.%c.var, @Outer.Get(%i32)
// CHECK:STDOUT:       %Copy.WithSelf.Op.call: init %C.11a to %.87eb0d.4 = call %bound_method.12f(%C.val.a45) [concrete = %C.val.a45]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4e2: %C.A.type.c43 = splice_block %A.ref [concrete = %C.A.8c4] {
// CHECK:STDOUT:       %.eaf: %C.A.type.c43 = specific_constant generated.%C.A.decl, @C(%i32) [concrete = %C.A.8c4]
// CHECK:STDOUT:       %A.ref: %C.A.type.c43 = name_ref A, %.eaf [concrete = %C.A.8c4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.82a: init %C.11a = splice_block %C.A.call {
// CHECK:STDOUT:       %.eef: %i32 = specific_inst @Outer.Get.%t.ref, @Outer.Get(%i32)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.4f8: ref %C.11a = splice_block %.e72 {
// CHECK:STDOUT:         %.2bd8: ref %C.11a = specific_inst @Outer.Get.%c.ref.loc15, @Outer.Get(%i32)
// CHECK:STDOUT:         %.e72: ref %C.11a = assign_storage %.2bd8
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %C.A.call: init %C.11a to %.4f8 = call %C.A.specific_fn.1955d5.2(%.eef)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6e3: ref %C.11a = splice_block %.2bd8 {
// CHECK:STDOUT:       assign %.4f8, %.82a
// CHECK:STDOUT:       finish_assign %.2bd8, %.4f8
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7aa: ref %C.11a = splice_block %.6e3 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3abb9b.2: %C.11a = splice_block %.3614f6.1 [concrete = %C.val.a45] {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.6f4: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dc5: %T.as_type.as.DestroyImpl.impl.Op.type.6f4 = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_5.8 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.462: %SubobjectDestroy.type = facet_value %C.11a, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.dbe: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.462) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a8f87d.1: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.51809e.1: init %empty_tuple.type = splice_block %SelfDestruct.call.68e7c1.3 {
// CHECK:STDOUT:       %.87eb0d.3: ref %C.11a = specific_inst @Outer.Get.%c.var, @Outer.Get(%i32)
// CHECK:STDOUT:       %Destroy.facet.a8f87d.6: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.5: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.6 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %Destroy.facet.a8f87d.7: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.6: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.7 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.68e7c1.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.d864bc.4(%.87eb0d.3)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %_.patt.126: %pattern_type.d94 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %.ad6e: %pattern_type.6e0 = tuple_pattern (%_.patt.126) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.51809e.2: init %empty_tuple.type = splice_block %SelfDestruct.call.68e7c1.2 {
// CHECK:STDOUT:       %.87eb0d.2: ref %C.11a = specific_inst @Outer.Get.%c.var, @Outer.Get(%i32)
// CHECK:STDOUT:       %Destroy.facet.a8f87d.4: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.3: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.4 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %Destroy.facet.a8f87d.5: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.4: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.5 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.68e7c1.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.d864bc.3(%.87eb0d.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.5: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.16: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.6: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.17: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.51809e.3: init %empty_tuple.type = splice_block %SelfDestruct.call.68e7c1.1 {
// CHECK:STDOUT:       %.87eb0d.1: ref %C.11a = specific_inst @Outer.Get.%c.var, @Outer.Get(%i32)
// CHECK:STDOUT:       %Destroy.facet.a8f87d.2: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.1: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.2 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %Destroy.facet.a8f87d.3: %Destroy.type = facet_value %C.11a, (%DestroyImpl.impl_witness.dbe, %custom_witness.d60edf.8) [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       %.1ec91b.2: %Destroy.type = converted %C.11a, %Destroy.facet.a8f87d.3 [concrete = %Destroy.facet.a8f87d.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.68e7c1.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.d864bc.2(%.87eb0d.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.814: @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.280) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.b0c.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.fce)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.9a7 = impl_witness_table (%Core.import_ref.814), @Core.IntLiteral.as.ImplicitAs.impl.b0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.f50: @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.74c) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.dc4.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.b7e)]
// CHECK:STDOUT:   %Core.import_ref.fff = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.a6f = impl_witness_table (%Core.import_ref.f50, %Core.import_ref.fff), @UInt.as.EqWith.impl.dc4 [concrete]
// CHECK:STDOUT:   %Core.import_ref.0ad: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.71e) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.4a8)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0ad), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.cfa: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.cfa), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.9f8: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.6f4) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dc5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.9f8), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %C.A.decl: @C.%C.A.type (%C.A.type.9cf) = fn_decl @C.A [template = @C.%C.A (constants.%C.A.423)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Outer(%T.loc5_23.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Outer.Get.type: type = fn_type @Outer.Get, @Outer(%T.loc5_23.1) [template = %Outer.Get.type (constants.%Outer.Get.type.3b2)]
// CHECK:STDOUT:   %Outer.Get: @Outer.%Outer.Get.type (%Outer.Get.type.3b2) = struct_value () [template = %Outer.Get (constants.%Outer.Get.402)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %Outer.Get.decl: @Outer.%Outer.Get.type (%Outer.Get.type.3b2) = fn_decl @Outer.Get [template = @Outer.%Outer.Get (constants.%Outer.Get.402)] {
// CHECK:STDOUT:       %t.param_patt.loc12_11.1: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = value_param_pattern [template = %t.param_patt.loc12_11.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:       %t.patt.loc12_11.1: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc12_11.1 [template = %t.patt.loc12_11.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:       %full.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%full.param_patt]
// CHECK:STDOUT:       %full.patt: %pattern_type.831 = wrapper_binding_pattern full, %full.param_patt [concrete = constants.%full.patt]
// CHECK:STDOUT:       %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:       %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %.loc12_31: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:       %t.param: @Outer.Get.%T (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:       %.loc12_13.1: type = splice_block %T.ref.loc12 [template = %T (constants.%T.67db0b.1)] {
// CHECK:STDOUT:         %.loc12_13.2: type = specific_constant @Outer.%T.loc5_23.2, @Outer(constants.%T.67db0b.1) [template = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:         %T.ref.loc12: type = name_ref T, %.loc12_13.2 [template = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %t: @Outer.Get.%T (%T.67db0b.1) = wrapper_binding t, %t.param
// CHECK:STDOUT:       %full.param: bool = value_param call_param1
// CHECK:STDOUT:       %.loc12_22: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %full: bool = wrapper_binding full, %full.param
// CHECK:STDOUT:       %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:       %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Outer.651
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Get = %Outer.Get.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Outer.Get(@Outer.%T.loc5_23.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type.loc12: type = pattern_type %T [template = %pattern_type.loc12 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %t.param_patt.loc12_11.2: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = value_param_pattern [template = %t.param_patt.loc12_11.2 (constants.%t.param_patt.513)]
// CHECK:STDOUT:   %t.patt.loc12_11.2: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = wrapper_binding_pattern t, %t.param_patt.loc12_11.2 [template = %t.patt.loc12_11.2 (constants.%t.patt.c64)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %T [template = %require_complete.loc12 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %C: type = class_type @C, @C(%T) [template = %C (constants.%C.72f)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %C [template = %require_complete.loc13 (constants.%require_complete.218)]
// CHECK:STDOUT:   %pattern_type.loc13: type = pattern_type %C [template = %pattern_type.loc13 (constants.%pattern_type.645)]
// CHECK:STDOUT:   %c.patt.loc13_10.2: @Outer.Get.%pattern_type.loc13 (%pattern_type.645) = ref_binding_pattern c [template = %c.patt.loc13_10.2 (constants.%c.patt.874)]
// CHECK:STDOUT:   %c.var_patt.loc13_5.2: @Outer.Get.%pattern_type.loc13 (%pattern_type.645) = var_pattern %c.patt.loc13_10.2 [template = %c.var_patt.loc13_5.2 (constants.%c.var_patt.929)]
// CHECK:STDOUT:   %B: <instruction> = access_member_action %C.ref.loc13_16, B [template]
// CHECK:STDOUT:   %.loc13_17.3: type = type_of_inst %B [template = %.loc13_17.3 (constants.%.46d)]
// CHECK:STDOUT:   %.loc13_17.4: @Outer.Get.%.loc13_17.3 (%.46d) = splice_inst %B [template = %.loc13_17.4 (constants.%.558)]
// CHECK:STDOUT:   %.loc13_5.11: <instruction> = initialize_action %.loc13_17.2, %C, %c.var, none, false [template]
// CHECK:STDOUT:   %.loc13_5.12: @Outer.Get.%C (%C.72f) = splice_inst %.loc13_5.11 [template = %.loc13_5.12 (constants.%.2af)]
// CHECK:STDOUT:   %A: <instruction> = access_member_action %C.ref.loc15, A [template]
// CHECK:STDOUT:   %.loc15_12.3: type = type_of_inst %A [template = %.loc15_12.3 (constants.%.fdd)]
// CHECK:STDOUT:   %.loc15_12.4: @Outer.Get.%.loc15_12.3 (%.fdd) = splice_inst %A [template = %.loc15_12.4 (constants.%.598)]
// CHECK:STDOUT:   %.loc15_16.3: <instruction> = call_action (%.loc15_12.2, %t.ref), false [template]
// CHECK:STDOUT:   %.loc15_16.4: type = type_of_inst %.loc15_16.3 [template = %.loc15_16.4 (constants.%.cde)]
// CHECK:STDOUT:   %.loc15_16.5: @Outer.Get.%.loc15_16.4 (%.cde) = splice_inst %.loc15_16.3 [template = %.loc15_16.5 (constants.%.a15)]
// CHECK:STDOUT:   %.loc15_9.5: <instruction> = assign_action %c.ref.loc15, %.loc15_16.2 [template]
// CHECK:STDOUT:   %.loc15_9.6: type = type_of_inst %.loc15_9.5 [template = %.loc15_9.6 (constants.%.a73)]
// CHECK:STDOUT:   %.loc15_9.7: @Outer.Get.%.loc15_9.6 (%.a73) = splice_inst %.loc15_9.5 [template = %.loc15_9.7 (constants.%.96e)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %.loc15_9.6 [template = %require_complete.loc15 (constants.%require_complete.cda)]
// CHECK:STDOUT:   %.loc15_9.8: <instruction> = convert_to_category_action %.loc15_9.2, discarded [template]
// CHECK:STDOUT:   %.loc15_9.9: @Outer.Get.%.loc15_9.6 (%.a73) = splice_inst %.loc15_9.8 [template = %.loc15_9.9 (constants.%.eab)]
// CHECK:STDOUT:   %.loc15_9.10: <instruction> = destroy_temporaries_action (%.loc15_9.8, %.loc15_16.3, %A), invalid [template]
// CHECK:STDOUT:   %.loc15_9.11: %empty_tuple.type = splice_inst %.loc15_9.10 [template = %.loc15_9.11 (constants.%.386)]
// CHECK:STDOUT:   %.loc18_12.3: <instruction> = convert_to_value_action @C.%.loc9_3.4, %C [template = %.loc18_12.3 (constants.%.220)]
// CHECK:STDOUT:   %.loc18_12.4: @Outer.Get.%C (%C.72f) = splice_inst %.loc18_12.3 [template = %.loc18_12.4 (constants.%.ca4f09.2)]
// CHECK:STDOUT:   %.loc13_5.13: <instruction> = destroy_temporaries_action (%.loc13_5.11, %B), invalid [template]
// CHECK:STDOUT:   %.loc13_5.14: %empty_tuple.type = splice_inst %.loc13_5.13 [template = %.loc13_5.14 (constants.%.f23973.1)]
// CHECK:STDOUT:   %.loc13_5.15: <instruction> = call_action (constants.%SelfDestruct, %c.var), true [template]
// CHECK:STDOUT:   %.loc13_5.16: type = type_of_inst %.loc13_5.15 [template = %.loc13_5.16 (constants.%.85fd23.1)]
// CHECK:STDOUT:   %.loc13_5.17: @Outer.Get.%.loc13_5.16 (%.85fd23.1) = splice_inst %.loc13_5.15 [template = %.loc13_5.17 (constants.%.49bb44.1)]
// CHECK:STDOUT:   %.loc13_5.18: <instruction> = destroy_temporaries_action (%.loc13_5.15), invalid [template]
// CHECK:STDOUT:   %.loc13_5.19: %empty_tuple.type = splice_inst %.loc13_5.18 [template = %.loc13_5.19 (constants.%.9db21d.1)]
// CHECK:STDOUT:   %_.patt.loc19_16.2: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = value_binding_pattern _ [template = %_.patt.loc19_16.2 (constants.%_.patt.ee9)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T) [template = %tuple.type (constants.%tuple.type.026)]
// CHECK:STDOUT:   %pattern_type.loc19: type = pattern_type %tuple.type [template = %pattern_type.loc19 (constants.%pattern_type.b26)]
// CHECK:STDOUT:   %.loc19_16.2: @Outer.Get.%pattern_type.loc19 (%pattern_type.b26) = tuple_pattern (%_.patt.loc19_16.2) [template = %.loc19_16.2 (constants.%.0bf)]
// CHECK:STDOUT:   %.loc19_21.10: type = custom_layout_type {size=0, align=0, .A@0: @Outer.Get.%tuple.type (%tuple.type.026)} [template = %.loc19_21.10 (constants.%.964)]
// CHECK:STDOUT:   %.loc13_5.20: <instruction> = destroy_temporaries_action (%.loc13_5.11, %B), invalid [template]
// CHECK:STDOUT:   %.loc13_5.21: %empty_tuple.type = splice_inst %.loc13_5.20 [template = %.loc13_5.21 (constants.%.f23973.2)]
// CHECK:STDOUT:   %.loc13_5.22: <instruction> = call_action (constants.%SelfDestruct, %c.var), true [template]
// CHECK:STDOUT:   %.loc13_5.23: type = type_of_inst %.loc13_5.22 [template = %.loc13_5.23 (constants.%.85fd23.2)]
// CHECK:STDOUT:   %.loc13_5.24: @Outer.Get.%.loc13_5.23 (%.85fd23.2) = splice_inst %.loc13_5.22 [template = %.loc13_5.24 (constants.%.49bb44.2)]
// CHECK:STDOUT:   %.loc13_5.25: <instruction> = destroy_temporaries_action (%.loc13_5.22), invalid [template]
// CHECK:STDOUT:   %.loc13_5.26: %empty_tuple.type = splice_inst %.loc13_5.25 [template = %.loc13_5.26 (constants.%.9db21d.2)]
// CHECK:STDOUT:   %.loc13_5.27: <instruction> = destroy_temporaries_action (%.loc13_5.11, %B), invalid [template]
// CHECK:STDOUT:   %.loc13_5.28: %empty_tuple.type = splice_inst %.loc13_5.27 [template = %.loc13_5.28 (constants.%.f23973.3)]
// CHECK:STDOUT:   %.loc13_5.29: <instruction> = call_action (constants.%SelfDestruct, %c.var), true [template]
// CHECK:STDOUT:   %.loc13_5.30: type = type_of_inst %.loc13_5.29 [template = %.loc13_5.30 (constants.%.85fd23.3)]
// CHECK:STDOUT:   %.loc13_5.31: @Outer.Get.%.loc13_5.30 (%.85fd23.3) = splice_inst %.loc13_5.29 [template = %.loc13_5.31 (constants.%.49bb44.3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @Outer.Get.%T (%T.67db0b.1), %full.param: bool) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.var: ref @Outer.Get.%C (%C.72f) = var_storage %c.var_patt.loc13_5.1
// CHECK:STDOUT:     %.loc13_16: type = specific_constant @Outer.%C.decl, @Outer(constants.%T.67db0b.1) [template = %C (constants.%C.72f)]
// CHECK:STDOUT:     %C.ref.loc13_16: type = name_ref C, %.loc13_16 [template = %C (constants.%C.72f)]
// CHECK:STDOUT:     %.loc13_17.1: type = type_of_inst %B [template = %.loc13_17.3 (constants.%.46d)]
// CHECK:STDOUT:     %.loc13_17.2: @Outer.Get.%.loc13_17.3 (%.46d) = splice_inst %B [template = %.loc13_17.4 (constants.%.558)]
// CHECK:STDOUT:     %.loc13_5.1: @Outer.Get.%C (%C.72f) = splice_inst %.loc13_5.11 [template = %.loc13_5.12 (constants.%.2af)]
// CHECK:STDOUT:     assign %c.var, %.loc13_5.1
// CHECK:STDOUT:     %.loc13_12.1: type = splice_block %C.ref.loc13_12 [template = %C (constants.%C.72f)] {
// CHECK:STDOUT:       %.loc13_12.2: type = specific_constant @Outer.%C.decl, @Outer(constants.%T.67db0b.1) [template = %C (constants.%C.72f)]
// CHECK:STDOUT:       %C.ref.loc13_12: type = name_ref C, %.loc13_12.2 [template = %C (constants.%C.72f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: ref @Outer.Get.%C (%C.72f) = wrapper_binding c, %c.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %c.patt.loc13_10.1: @Outer.Get.%pattern_type.loc13 (%pattern_type.645) = ref_binding_pattern c [template = %c.patt.loc13_10.2 (constants.%c.patt.874)]
// CHECK:STDOUT:       %c.var_patt.loc13_5.1: @Outer.Get.%pattern_type.loc13 (%pattern_type.645) = var_pattern %c.patt.loc13_10.1 [template = %c.var_patt.loc13_5.2 (constants.%c.var_patt.929)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %full.ref: bool = name_ref full, %full
// CHECK:STDOUT:     if %full.ref br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.then:
// CHECK:STDOUT:     %c.ref.loc15: ref @Outer.Get.%C (%C.72f) = name_ref c, %c
// CHECK:STDOUT:     %.loc15_11: type = specific_constant @Outer.%C.decl, @Outer(constants.%T.67db0b.1) [template = %C (constants.%C.72f)]
// CHECK:STDOUT:     %C.ref.loc15: type = name_ref C, %.loc15_11 [template = %C (constants.%C.72f)]
// CHECK:STDOUT:     %.loc15_12.1: type = type_of_inst %A [template = %.loc15_12.3 (constants.%.fdd)]
// CHECK:STDOUT:     %.loc15_12.2: @Outer.Get.%.loc15_12.3 (%.fdd) = splice_inst %A [template = %.loc15_12.4 (constants.%.598)]
// CHECK:STDOUT:     %t.ref: @Outer.Get.%T (%T.67db0b.1) = name_ref t, %t
// CHECK:STDOUT:     %.loc15_16.1: type = type_of_inst %.loc15_16.3 [template = %.loc15_16.4 (constants.%.cde)]
// CHECK:STDOUT:     %.loc15_16.2: @Outer.Get.%.loc15_16.4 (%.cde) = splice_inst %.loc15_16.3 [template = %.loc15_16.5 (constants.%.a15)]
// CHECK:STDOUT:     %.loc15_9.1: type = type_of_inst %.loc15_9.5 [template = %.loc15_9.6 (constants.%.a73)]
// CHECK:STDOUT:     %.loc15_9.2: @Outer.Get.%.loc15_9.6 (%.a73) = splice_inst %.loc15_9.5 [template = %.loc15_9.7 (constants.%.96e)]
// CHECK:STDOUT:     %.loc15_9.3: @Outer.Get.%.loc15_9.6 (%.a73) = splice_inst %.loc15_9.8 [template = %.loc15_9.9 (constants.%.eab)]
// CHECK:STDOUT:     %.loc15_9.4: %empty_tuple.type = splice_inst %.loc15_9.10 [template = %.loc15_9.11 (constants.%.386)]
// CHECK:STDOUT:     br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT:   !if.else:
// CHECK:STDOUT:     %c.ref.loc17: ref @Outer.Get.%C (%C.72f) = name_ref c, %c
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %expr_patt: @Outer.Get.%pattern_type.loc13 (%pattern_type.645) = expr_pattern %B.ref [concrete] in {
// CHECK:STDOUT:         %.loc18_12.2: @Outer.Get.%C (%C.72f) = specific_constant @C.%B, @C(constants.%T.67db0b.1) [template = %.loc18_12.4 (constants.%.ca4f09.2)]
// CHECK:STDOUT:         %B.ref: @Outer.Get.%C (%C.72f) = name_ref B, %.loc18_12.2 [template = %.loc18_12.4 (constants.%.ca4f09.2)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc18_12.1: @Outer.Get.%C (%C.72f) = splice_block %B.ref [template = %.loc18_12.4 (constants.%.ca4f09.2)] {
// CHECK:STDOUT:       %.loc18_12.2: @Outer.Get.%C (%C.72f) = specific_constant @C.%B, @C(constants.%T.67db0b.1) [template = %.loc18_12.4 (constants.%.ca4f09.2)]
// CHECK:STDOUT:       %B.ref: @Outer.Get.%C (%C.72f) = name_ref B, %.loc18_12.2 [template = %.loc18_12.4 (constants.%.ca4f09.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_1.loc18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc18_15.1: %.dc9 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e]
// CHECK:STDOUT:     %bound_method.loc18_15.1: <bound method> = bound_method %int_1.loc18, %impl.elem0.loc18_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a6a]
// CHECK:STDOUT:     %specific_fn.loc18_15.1: <specific function> = specific_function %impl.elem0.loc18_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac]
// CHECK:STDOUT:     %bound_method.loc18_15.2: <bound method> = bound_method %int_1.loc18, %specific_fn.loc18_15.1 [concrete = constants.%bound_method.be1]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_15: init %u1 = call %bound_method.loc18_15.2(%int_1.loc18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc18_15.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_15 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc18_15.2: %u1 = converted %int_1.loc18, %.loc18_15.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc18_15.3: ref %u1 = class_element_access %c.ref.loc17, element0
// CHECK:STDOUT:     %impl.elem0.loc18_15.2: %.02f = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.34f]
// CHECK:STDOUT:     %bound_method.loc18_15.3: <bound method> = bound_method %.loc18_15.2, %impl.elem0.loc18_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.786]
// CHECK:STDOUT:     %specific_fn.loc18_15.2: <specific function> = specific_function %impl.elem0.loc18_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.2e7]
// CHECK:STDOUT:     %bound_method.loc18_15.4: <bound method> = bound_method %.loc18_15.2, %specific_fn.loc18_15.2 [concrete = constants.%bound_method.f21]
// CHECK:STDOUT:     %.loc18_15.4: %u1 = acquire_value %.loc18_15.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_15.4(%.loc18_15.2, %.loc18_15.4)
// CHECK:STDOUT:     %.loc18_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:     %.loc18_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_15.5
// CHECK:STDOUT:     if %.loc18_15.6 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc18:
// CHECK:STDOUT:     %int_0.loc18: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc18_28: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:     %bound_method.loc18_28.1: <bound method> = bound_method %int_0.loc18, %impl.elem0.loc18_28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.e84]
// CHECK:STDOUT:     %specific_fn.loc18_28: <specific function> = specific_function %impl.elem0.loc18_28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:     %bound_method.loc18_28.2: <bound method> = bound_method %int_0.loc18, %specific_fn.loc18_28 [concrete = constants.%bound_method.52d]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_28: init %i32 = call %bound_method.loc18_28.2(%int_0.loc18) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc18_28: init %i32 = converted %int_0.loc18, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_28 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc13_5.2: %empty_tuple.type = splice_inst %.loc13_5.13 [template = %.loc13_5.14 (constants.%.f23973.1)]
// CHECK:STDOUT:     %.loc13_5.3: type = type_of_inst %.loc13_5.15 [template = %.loc13_5.16 (constants.%.85fd23.1)]
// CHECK:STDOUT:     %.loc13_5.4: @Outer.Get.%.loc13_5.16 (%.85fd23.1) = splice_inst %.loc13_5.15 [template = %.loc13_5.17 (constants.%.49bb44.1)]
// CHECK:STDOUT:     return %.loc18_28
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc18:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt.loc19_16.1: @Outer.Get.%pattern_type.loc12 (%pattern_type.51d1c4.1) = value_binding_pattern _ [template = %_.patt.loc19_16.2 (constants.%_.patt.ee9)]
// CHECK:STDOUT:       %.loc19_16.1: @Outer.Get.%pattern_type.loc19 (%pattern_type.b26) = tuple_pattern (%_.patt.loc19_16.1) [template = %.loc19_16.2 (constants.%.0bf)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_0.loc19: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc19_21.1: %.dc9 = impl_witness_access constants.%ImplicitAs.impl_witness.291, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d7e]
// CHECK:STDOUT:     %bound_method.loc19_21.1: <bound method> = bound_method %int_0.loc19, %impl.elem0.loc19_21.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bb8]
// CHECK:STDOUT:     %specific_fn.loc19_21.1: <specific function> = specific_function %impl.elem0.loc19_21.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3ac]
// CHECK:STDOUT:     %bound_method.loc19_21.2: <bound method> = bound_method %int_0.loc19, %specific_fn.loc19_21.1 [concrete = constants.%bound_method.1a7]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_21: init %u1 = call %bound_method.loc19_21.2(%int_0.loc19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc19_21.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_21 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc19_21.2: %u1 = converted %int_0.loc19, %.loc19_21.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc19_21.3: ref %u1 = class_element_access %c.ref.loc17, element0
// CHECK:STDOUT:     %impl.elem0.loc19_21.2: %.02f = impl_witness_access constants.%EqWith.impl_witness.077, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.34f]
// CHECK:STDOUT:     %bound_method.loc19_21.3: <bound method> = bound_method %.loc19_21.2, %impl.elem0.loc19_21.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.dea]
// CHECK:STDOUT:     %specific_fn.loc19_21.2: <specific function> = specific_function %impl.elem0.loc19_21.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.2e7]
// CHECK:STDOUT:     %bound_method.loc19_21.4: <bound method> = bound_method %.loc19_21.2, %specific_fn.loc19_21.2 [concrete = constants.%bound_method.e04]
// CHECK:STDOUT:     %.loc19_21.4: %u1 = acquire_value %.loc19_21.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc19: init bool = call %bound_method.loc19_21.4(%.loc19_21.2, %.loc19_21.4)
// CHECK:STDOUT:     %.loc19_21.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc19
// CHECK:STDOUT:     %.loc19_21.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc19, %.loc19_21.5
// CHECK:STDOUT:     if %.loc19_21.6 br !match.case.then.loc19 else br !match.case.else.loc19
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc19:
// CHECK:STDOUT:     %.loc19_21.7: ref @Outer.Get.%.loc19_21.10 (%.964) = class_element_access %c.ref.loc17, element1
// CHECK:STDOUT:     %.loc19_21.8: ref @Outer.Get.%tuple.type (%tuple.type.026) = class_element_access %.loc19_21.7, element0
// CHECK:STDOUT:     %tuple.elem0: ref @Outer.Get.%T (%T.67db0b.1) = tuple_access %.loc19_21.8, element0
// CHECK:STDOUT:     %.loc19_21.9: @Outer.Get.%T (%T.67db0b.1) = acquire_value %tuple.elem0
// CHECK:STDOUT:     %.loc19_18.1: type = splice_block %T.ref.loc19 [template = %T (constants.%T.67db0b.1)] {
// CHECK:STDOUT:       %.loc19_18.2: type = specific_constant @Outer.%T.loc5_23.2, @Outer(constants.%T.67db0b.1) [template = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:       %T.ref.loc19: type = name_ref T, %.loc19_18.2 [template = %T (constants.%T.67db0b.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %_: @Outer.Get.%T (%T.67db0b.1) = wrapper_binding _, %.loc19_21.9
// CHECK:STDOUT:     %int_1.loc19: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc19_34: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:     %bound_method.loc19_34.1: <bound method> = bound_method %int_1.loc19, %impl.elem0.loc19_34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.323]
// CHECK:STDOUT:     %specific_fn.loc19_34: <specific function> = specific_function %impl.elem0.loc19_34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:     %bound_method.loc19_34.2: <bound method> = bound_method %int_1.loc19, %specific_fn.loc19_34 [concrete = constants.%bound_method.6ca]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_34: init %i32 = call %bound_method.loc19_34.2(%int_1.loc19) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc19_34: init %i32 = converted %int_1.loc19, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_34 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc13_5.5: %empty_tuple.type = splice_inst %.loc13_5.20 [template = %.loc13_5.21 (constants.%.f23973.2)]
// CHECK:STDOUT:     %.loc13_5.6: type = type_of_inst %.loc13_5.22 [template = %.loc13_5.23 (constants.%.85fd23.2)]
// CHECK:STDOUT:     %.loc13_5.7: @Outer.Get.%.loc13_5.23 (%.85fd23.2) = splice_inst %.loc13_5.22 [template = %.loc13_5.24 (constants.%.49bb44.2)]
// CHECK:STDOUT:     return %.loc19_34
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc19:
// CHECK:STDOUT:     br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.done:
// CHECK:STDOUT:     %int_1.loc21: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem1: %.ca8 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:     %bound_method.loc21_12: <bound method> = bound_method %int_1.loc21, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc21_12(%int_1.loc21) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %impl.elem0.loc21: %.8ee = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c73]
// CHECK:STDOUT:     %bound_method.loc21_14.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.4b6]
// CHECK:STDOUT:     %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.54a]
// CHECK:STDOUT:     %bound_method.loc21_14.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc21 [concrete = constants.%bound_method.9ee]
// CHECK:STDOUT:     %.loc21_12.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %.loc21_12.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc21_12.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_14.2(%.loc21_12.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     %.loc21_14: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     %.loc13_5.8: %empty_tuple.type = splice_inst %.loc13_5.27 [template = %.loc13_5.28 (constants.%.f23973.3)]
// CHECK:STDOUT:     %.loc13_5.9: type = type_of_inst %.loc13_5.29 [template = %.loc13_5.30 (constants.%.85fd23.3)]
// CHECK:STDOUT:     %.loc13_5.10: @Outer.Get.%.loc13_5.30 (%.85fd23.3) = splice_inst %.loc13_5.29 [template = %.loc13_5.31 (constants.%.49bb44.3)]
// CHECK:STDOUT:     return %.loc21_14
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.6(%self.param: ref %.92f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.7(%self.param: ref %struct_type.discriminant.payload.59c) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_5.8(%self.param: ref %C.11a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc5_23.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc5_23.1 => constants.%T.67db0b.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %C => constants.%C.72f
// CHECK:STDOUT:   %Outer.Get.type => constants.%Outer.Get.type.3b2
// CHECK:STDOUT:   %Outer.Get => constants.%Outer.Get.402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer.Get(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type.loc12 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %t.param_patt.loc12_11.2 => constants.%t.param_patt.513
// CHECK:STDOUT:   %t.patt.loc12_11.2 => constants.%t.patt.c64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_23.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc5_23.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %C => constants.%C.11a
// CHECK:STDOUT:   %Outer.Get.type => constants.%Outer.Get.type.dcb
// CHECK:STDOUT:   %Outer.Get => constants.%Outer.Get.397
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer.Get(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc12 => constants.%pattern_type.d94
// CHECK:STDOUT:   %t.param_patt.loc12_11.2 => constants.%t.param_patt.fd7
// CHECK:STDOUT:   %t.patt.loc12_11.2 => constants.%t.patt.928
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.f8a
// CHECK:STDOUT:   %C => constants.%C.11a
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.5e9
// CHECK:STDOUT:   %pattern_type.loc13 => constants.%pattern_type.f28
// CHECK:STDOUT:   %c.patt.loc13_10.2 => constants.%c.patt.7f2
// CHECK:STDOUT:   %c.var_patt.loc13_5.2 => constants.%c.var_patt.3ff
// CHECK:STDOUT:   %B => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc13_17.3 => constants.%C.11a
// CHECK:STDOUT:   %.loc13_17.4 => constants.%C.val.a45
// CHECK:STDOUT:   %.loc13_5.11 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc13_5.12 => constants.%C.val.a45
// CHECK:STDOUT:   %A => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc15_12.3 => constants.%C.A.type.c43
// CHECK:STDOUT:   %.loc15_12.4 => constants.%C.A.8c4
// CHECK:STDOUT:   %.loc15_16.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc15_16.4 => constants.%C.11a
// CHECK:STDOUT:   %.loc15_16.5 => <not constant>
// CHECK:STDOUT:   %.loc15_9.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc15_9.6 => constants.%C.11a
// CHECK:STDOUT:   %.loc15_9.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.5e9
// CHECK:STDOUT:   %.loc15_9.8 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc15_9.9 => <not constant>
// CHECK:STDOUT:   %.loc15_9.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc15_9.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc18_12.3 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc18_12.4 => constants.%C.val.a45
// CHECK:STDOUT:   %.loc13_5.13 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc13_5.14 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc13_5.15 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc13_5.16 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc13_5.17 => <not constant>
// CHECK:STDOUT:   %.loc13_5.18 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc13_5.19 => constants.%empty_tuple
// CHECK:STDOUT:   %_.patt.loc19_16.2 => constants.%_.patt.126
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %pattern_type.loc19 => constants.%pattern_type.6e0
// CHECK:STDOUT:   %.loc19_16.2 => constants.%.ad6e
// CHECK:STDOUT:   %.loc19_21.10 => constants.%.92f
// CHECK:STDOUT:   %.loc13_5.20 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc13_5.21 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc13_5.22 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc13_5.23 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc13_5.24 => <not constant>
// CHECK:STDOUT:   %.loc13_5.25 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc13_5.26 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc13_5.27 => constants.%inst.splice_block.426619.16
// CHECK:STDOUT:   %.loc13_5.28 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc13_5.29 => constants.%inst.splice_block.426619.17
// CHECK:STDOUT:   %.loc13_5.30 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc13_5.31 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
