// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/parse/testdata/variadics/pack_expansion_expr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/parse/testdata/variadics/pack_expansion_expr.carbon

// --- call_args.carbon

fn F() {
  G(... each x);
  G(1, ... each x, 2);
}

// --- tuple_literal.carbon

fn F() {
  let t: auto = (... each x);
  let u: auto = (1, ... each x);
  let v: auto = (... each x, ... each y,);
}

// --- expand.carbon

fn F() {
  G(...expand t);
}

// --- fail_missing_operand.carbon

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_missing_operand.carbon:[[@LINE+6]]:8
  // CHECK:STDERR: ->     │   G(...);
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: expected expression [ExpectedExpr]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(...);
}

// --- and_or.carbon

fn F() {
  let b: bool = ...and G(each x);
  let c: bool = ...or G(each x);
}

// --- and_or_precedence.carbon

fn F() {
  // An operand of `and`, whose own operand can be a comparison.
  let b: bool = x and ...and each y > 0 and z;
}

// --- and_or_statement.carbon

fn F() {
  ...and G(each x);
  ...or G(each x);
}

// --- fail_and_or_operand_of_arithmetic.carbon

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_and_or_operand_of_arithmetic.carbon:[[@LINE+8]]:21
  // CHECK:STDERR: ->     │   let b: bool = 1 + ...and each y;
  // CHECK:STDERR:        ·                     ┳━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: parentheses are required around this `...and`
  // CHECK:STDERR:        ·                        ┃        expansion
  // CHECK:STDERR:        ·                        ┃        [PackExpansionReduceRequiresParentheses]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let b: bool = 1 + ...and each y;
}

// --- fail_and_or_mixed.carbon

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_and_or_mixed.carbon:[[@LINE+8]]:31
  // CHECK:STDERR: ->     │   let b: bool = ...and each y or z;
  // CHECK:STDERR:        ·                               ┳━
  // CHECK:STDERR:        ·                               ┗━━┫ error: parentheses are required to
  // CHECK:STDERR:        ·                                  ┃        disambiguate operator precedence
  // CHECK:STDERR:        ·                                  ┃        [OperatorRequiresParentheses]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let b: bool = ...and each y or z;
}

// CHECK:STDOUT: - filename: call_args.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │     ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │   │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │   │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │   ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ ╭─CallExpr ')'
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   │ │     ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   ├─IntLiteral '1'
// CHECK:STDOUT:   │ │   ├─TupleLiteralComma ','
// CHECK:STDOUT:   │ │   │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │   │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │   │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │   ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │   ├─TupleLiteralComma ','
// CHECK:STDOUT:   │ │   ├─IntLiteral '2'
// CHECK:STDOUT:   │ │ ╭─CallExpr ')'
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: tuple_literal.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 't'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─AutoTypeLiteral 'auto'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─TupleLiteralStart '('
// CHECK:STDOUT:   │ │ │ │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ ├─TupleLiteral ')'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'u'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─AutoTypeLiteral 'auto'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─TupleLiteralStart '('
// CHECK:STDOUT:   │ │ │ ├─IntLiteral '1'
// CHECK:STDOUT:   │ │ │ ├─TupleLiteralComma ','
// CHECK:STDOUT:   │ │ │ │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ ├─TupleLiteral ')'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'v'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─AutoTypeLiteral 'auto'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─TupleLiteralStart '('
// CHECK:STDOUT:   │ │ │ │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ │ ├─TupleLiteralComma ','
// CHECK:STDOUT:   │ │ │ │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'y'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ │ ├─TupleLiteralComma ','
// CHECK:STDOUT:   │ │ ├─TupleLiteral ')'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: expand.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │     ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │   │ │ ╭─IdentifierNameExpr 't'
// CHECK:STDOUT:   │ │   │ ├─PrefixOperatorExpand 'expand'
// CHECK:STDOUT:   │ │   ├─PackExpansionExpr '...'
// CHECK:STDOUT:   │ │ ╭─CallExpr ')'
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: fail_missing_operand.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │     ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   │ ╭─PackExpansionStart '...'
// CHECK:STDOUT:   │ │   │ ├─InvalidParse ')' has_error
// CHECK:STDOUT:   │ │   ├─PackExpansionExpr '...' has_error
// CHECK:STDOUT:   │ │ ╭─CallExpr ')' has_error
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: and_or.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'b'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─BoolTypeLiteral 'bool'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─PackExpansionAndStart '...'
// CHECK:STDOUT:   │ │ │ │   ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │ │ │ ╭─CallExprStart '('
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─CallExpr ')'
// CHECK:STDOUT:   │ │ ├─PackExpansionAndExpr '...'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'c'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─BoolTypeLiteral 'bool'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─PackExpansionOrStart '...'
// CHECK:STDOUT:   │ │ │ │   ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │ │ │ ╭─CallExprStart '('
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─CallExpr ')'
// CHECK:STDOUT:   │ │ ├─PackExpansionOrExpr '...'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: and_or_precedence.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'b'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─BoolTypeLiteral 'bool'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │       ╭─IdentifierNameExpr 'x'
// CHECK:STDOUT:   │ │ │     ╭─ShortCircuitOperandAnd 'and'
// CHECK:STDOUT:   │ │ │     │ ╭─PackExpansionAndStart '...'
// CHECK:STDOUT:   │ │ │     │ │   ╭─IdentifierNameNotBeforeSignature 'y'
// CHECK:STDOUT:   │ │ │     │ │ ╭─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │     │ │ ├─IntLiteral '0'
// CHECK:STDOUT:   │ │ │     │ ├─InfixOperatorGreater '>'
// CHECK:STDOUT:   │ │ │     ├─PackExpansionAndExpr '...'
// CHECK:STDOUT:   │ │ │   ╭─ShortCircuitOperatorAnd 'and'
// CHECK:STDOUT:   │ │ │ ╭─ShortCircuitOperandAnd 'and'
// CHECK:STDOUT:   │ │ │ ├─IdentifierNameExpr 'z'
// CHECK:STDOUT:   │ │ ├─ShortCircuitOperatorAnd 'and'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: and_or_statement.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │   ╭─PackExpansionAndStart '...'
// CHECK:STDOUT:   │ │   │   ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   │ ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │   │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │   ├─CallExpr ')'
// CHECK:STDOUT:   │ │ ╭─PackExpansionAndExpr '...'
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   │ │   ╭─PackExpansionOrStart '...'
// CHECK:STDOUT:   │ │   │   ╭─IdentifierNameExpr 'G'
// CHECK:STDOUT:   │ │   │ ╭─CallExprStart '('
// CHECK:STDOUT:   │ │   │ │ ╭─IdentifierNameNotBeforeSignature 'x'
// CHECK:STDOUT:   │ │   │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │   ├─CallExpr ')'
// CHECK:STDOUT:   │ │ ╭─PackExpansionOrExpr '...'
// CHECK:STDOUT:   │ ├─ExprStatement ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: fail_and_or_operand_of_arithmetic.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'b'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─BoolTypeLiteral 'bool'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │ ╭─IntLiteral '1'
// CHECK:STDOUT:   │ │ │ │ ╭─PackExpansionAndStart '...'
// CHECK:STDOUT:   │ │ │ │ │ ╭─IdentifierNameNotBeforeSignature 'y'
// CHECK:STDOUT:   │ │ │ │ ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │ ├─PackExpansionAndExpr '...'
// CHECK:STDOUT:   │ │ ├─InfixOperatorPlus '+'
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
// CHECK:STDOUT: - filename: fail_and_or_mixed.carbon
// CHECK:STDOUT:   ╭─FileStart ''
// CHECK:STDOUT:   │   ╭─FunctionIntroducer 'fn'
// CHECK:STDOUT:   │   ├─IdentifierNameMaybeBeforeSignature 'F'
// CHECK:STDOUT:   │   │ ╭─ExplicitParamListStart '('
// CHECK:STDOUT:   │   ├─ExplicitParamList ')'
// CHECK:STDOUT:   │ ╭─FunctionDefinitionStart '{'
// CHECK:STDOUT:   │ │ ╭─LetIntroducer 'let'
// CHECK:STDOUT:   │ │ │ ╭─IdentifierNameNotBeforeSignature 'b'
// CHECK:STDOUT:   │ │ │ ├─BindingPatternTypeStart ':'
// CHECK:STDOUT:   │ │ │ ├─BoolTypeLiteral 'bool'
// CHECK:STDOUT:   │ │ ├─LetBindingPattern ':'
// CHECK:STDOUT:   │ │ ├─LetInitializer '='
// CHECK:STDOUT:   │ │ │     ╭─PackExpansionAndStart '...'
// CHECK:STDOUT:   │ │ │     │ ╭─IdentifierNameNotBeforeSignature 'y'
// CHECK:STDOUT:   │ │ │     ├─EachNameExpr 'each'
// CHECK:STDOUT:   │ │ │   ╭─PackExpansionAndExpr '...'
// CHECK:STDOUT:   │ │ │ ╭─ShortCircuitOperandOr 'or' has_error
// CHECK:STDOUT:   │ │ │ ├─IdentifierNameExpr 'z'
// CHECK:STDOUT:   │ │ ├─ShortCircuitOperatorOr 'or' has_error
// CHECK:STDOUT:   │ ├─LetDecl ';'
// CHECK:STDOUT:   ├─FunctionDefinition '}'
// CHECK:STDOUT:   ├─FileEnd ''
// CHECK:STDOUT:   (root)
