// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/parse/testdata/match/fail_alternative_pattern_unclosed.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/parse/testdata/match/fail_alternative_pattern_unclosed.carbon

// Error recovery inside an alternative pattern's payload list rides the
// shared pattern-list machinery; the alternative pattern wrapper node still
// closes with an error.
fn F(x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_alternative_pattern_unclosed.carbon:[[@LINE+25]]:18
    // CHECK:STDERR: ->     │     case .Success(value: i32 => { return 1; }
    // CHECK:STDERR:        ·                  ┳             ┬
    // CHECK:STDERR:        ·                  ┗━━━━━━━━━━━━━━━━┫ error: opening symbol without a
    // CHECK:STDERR:        ·                                │  ┃        corresponding closing symbol
    // CHECK:STDERR:        ·                                │  ┃        [UnmatchedOpening]
    // CHECK:STDERR:        ·                                ╰────┤ possibly missing `)` here
    // CHECK:STDERR:        ·                                     │ [PossiblyMissingBracketHere]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_alternative_pattern_unclosed.carbon:[[@LINE+15]]:29
    // CHECK:STDERR: ->     │     case .Success(value: i32 => { return 1; }
    // CHECK:STDERR:        ·                             ┳
    // CHECK:STDERR:        ·                             ┗━━┫ error: expected `,` or `)`
    // CHECK:STDERR:        ·                                ┃        [UnexpectedTokenAfterListElement]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR:        ╭─┤ fail_alternative_pattern_unclosed.carbon:[[@LINE+8]]:32
    // CHECK:STDERR: ->     │     case .Success(value: i32 => { return 1; }
    // CHECK:STDERR:        ·                                ┳
    // CHECK:STDERR:        ·                                ┗━━┫ error: expected `=>` introducing statement
    // CHECK:STDERR:        ·                                   ┃        block
    // CHECK:STDERR:        ·                                   ┃        [ExpectedMatchCaseArrow]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Success(value: i32 => { return 1; }
    default => { return 0; }
  }
  return -1;
}

// CHECK:STDOUT: - filename: fail_alternative_pattern_unclosed.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │   │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │   │ │ ├─IntTypeLiteral 'i32'
// CHECK:STDOUT:   │   │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │   │ ╭─IntTypeLiteral 'i32'
// CHECK:STDOUT:   │   ├─ReturnType '->'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │   ╭─MatchIntroducer 'match'
// CHECK:STDOUT:   │ │   │ ╭─MatchConditionStart '('
// CHECK:STDOUT:   │ │   │ ├─IdentifierNameExpr 'x'
// CHECK:STDOUT:   │ │   ├─MatchCondition ')'
// CHECK:STDOUT:   │ │ ╭─MatchStatementStart '{'
// CHECK:STDOUT:   │ │ │     ╭─MatchCaseIntroducer 'case'
// CHECK:STDOUT:   │ │ │     │ ╭─AlternativePatternStart '.'
// CHECK:STDOUT:   │ │ │     │ ├─IdentifierNameNotBeforeSignature 'Success'
// CHECK:STDOUT:   │ │ │     │ │ ╭─TuplePatternStart '('
// CHECK:STDOUT:   │ │ │     │ │ │ ╭─IdentifierNameNotBeforeSignature 'value'
// CHECK:STDOUT:   │ │ │     │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │     │ │ │ ├─IntTypeLiteral 'i32'
// CHECK:STDOUT:   │ │ │     │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ │     │ ├─ParenPattern ')' has_error
// CHECK:STDOUT:   │ │ │     ├─AlternativePattern '.'
// CHECK:STDOUT:   │ │ │   ╭─MatchCase '{' has_error
// CHECK:STDOUT:   │ │ │ ╭─MatchHandlerStart '{' has_error
// CHECK:STDOUT:   │ │ ├─MatchHandler '{' has_error
// CHECK:STDOUT:   │ │ │     ╭─MatchDefaultIntroducer 'default'
// CHECK:STDOUT:   │ │ │   ╭─MatchDefault '=>'
// CHECK:STDOUT:   │ │ │ ╭─MatchHandlerStart '{'
// CHECK:STDOUT:   │ │ │ │ ╭─ReturnStatementStart 'return'
// CHECK:STDOUT:   │ │ │ │ ├─IntLiteral '0'
// CHECK:STDOUT:   │ │ │ ├─ReturnStatement ';'
// CHECK:STDOUT:   │ │ ├─MatchHandler '}'
// CHECK:STDOUT:   │ ├─MatchStatement '}'
// CHECK:STDOUT:   │ │ ╭─ReturnStatementStart 'return'
// CHECK:STDOUT:   │ │ │ ╭─IntLiteral '1'
// CHECK:STDOUT:   │ │ ├─PrefixOperatorMinus '-'
// CHECK:STDOUT:   │ ├─ReturnStatement ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
