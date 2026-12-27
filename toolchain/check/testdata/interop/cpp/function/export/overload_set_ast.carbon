// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-cpp-ast --target=x86_64-linux-gnu
// SET-CHECK-SUBSET
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set_ast.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/overload_set_ast.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Main external-linkage

// The C++ AST an exported Carbon `overload fn` set produces: C++ name lookup
// receives one declaration per member under the shared name — two
// `FunctionDecl`s in `namespace Carbon`, or two `CXXMethodDecl`s of the
// exported class, lvalue-ref-qualified (`&`) for `ref self` members — each an
// inline function whose body calls the member's own Carbon thunk
// (also named `F`, two same-named declarations told apart by their parameter
// types and by the asm labels `_CF:overload<N>:cpp_thunk...`). The sibling
// `overload_set.carbon` pins the Carbon side's selections; this file pins what
// Clang is handed.

// --- overload_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
// CHECK:STDOUT: |   |-FunctionDecl {{0x[a-f0-9]+}} <overload_set.carbon:[[@LINE-1]]:37> col:37 used F 'int (long)' inline internal-linkage
// CHECK:STDOUT: |   | |-ParmVarDecl {{0x[a-f0-9]+}} <col:37> col:37 used 'long'
// CHECK:STDOUT: |   | |-CompoundStmt {{0x[a-f0-9]+}} <col:37>
// CHECK:STDOUT: |   | | |-DeclStmt {{0x[a-f0-9]+}} <col:37>
// CHECK:STDOUT: |   | | | `-VarDecl {{0x[a-f0-9]+}} <col:37> col:37 used return_storage 'int' nrvo
// CHECK:STDOUT: |   | | |-CallExpr {{0x[a-f0-9]+}} <col:37> 'void'
// CHECK:STDOUT: |   | | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'void (*)(long, const int &)' <FunctionToPointerDecay>
// CHECK:STDOUT: |   | | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'void (long, const int &)' Function {{0x[a-f0-9]+}} 'F' 'void (long, const int &)'
// CHECK:STDOUT: |   | | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'long' <LValueToRValue>
// CHECK:STDOUT: |   | | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'long' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'long'
// CHECK:STDOUT: |   | | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'const int' lvalue <NoOp>
// CHECK:STDOUT: |   | | |   `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |   | | `-ReturnStmt {{0x[a-f0-9]+}} <col:37> nrvo_candidate(Var {{0x[a-f0-9]+}} 'return_storage' 'int')
// CHECK:STDOUT: |   | |   `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'int' <LValueToRValue>
// CHECK:STDOUT: |   | |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |   | |-AsmLabelAttr {{0x[a-f0-9]+}} <<invalid sloc>> "_CF:overload0.Main:cpp_callback"
// CHECK:STDOUT: |   | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |   | `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |   `-FunctionDecl {{0x[a-f0-9]+}} <line:110:38> col:38 used F 'int (bool)' inline internal-linkage
// CHECK:STDOUT: |     |-ParmVarDecl {{0x[a-f0-9]+}} <col:38> col:38 used 'bool'
// CHECK:STDOUT: |     |-CompoundStmt {{0x[a-f0-9]+}} <col:38>
// CHECK:STDOUT: |     | |-DeclStmt {{0x[a-f0-9]+}} <col:38>
// CHECK:STDOUT: |     | | `-VarDecl {{0x[a-f0-9]+}} <col:38> col:38 used return_storage 'int' nrvo
// CHECK:STDOUT: |     | |-CallExpr {{0x[a-f0-9]+}} <col:38> 'void'
// CHECK:STDOUT: |     | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:38> 'void (*)(const bool &, const int &)' <FunctionToPointerDecay>
// CHECK:STDOUT: |     | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:38> 'void (const bool &, const int &)' Function {{0x[a-f0-9]+}} 'F' 'void (const bool &, const int &)'
// CHECK:STDOUT: |     | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:38> 'const bool' lvalue <NoOp>
// CHECK:STDOUT: |     | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:38> 'bool' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'bool'
// CHECK:STDOUT: |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:38> 'const int' lvalue <NoOp>
// CHECK:STDOUT: |     | |   `-DeclRefExpr {{0x[a-f0-9]+}} <col:38> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |     | `-ReturnStmt {{0x[a-f0-9]+}} <col:38> nrvo_candidate(Var {{0x[a-f0-9]+}} 'return_storage' 'int')
// CHECK:STDOUT: |     |   `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:38> 'int' <LValueToRValue>
// CHECK:STDOUT: |     |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:38> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |     |-AsmLabelAttr {{0x[a-f0-9]+}} <<invalid sloc>> "_CF:overload1.Main:cpp_callback"
// CHECK:STDOUT: |     |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |     `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> referenced Carbon external-linkage
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:113:1, col:49> col:12 in overload_set.carbon hidden used CallBool 'int ()' inline external-linkage
// CHECK:STDOUT: | `-CompoundStmt {{0x[a-f0-9]+}} <col:23, col:49>
// CHECK:STDOUT: |   `-ReturnStmt {{0x[a-f0-9]+}} <col:25, col:46>
// CHECK:STDOUT: |     `-CallExpr {{0x[a-f0-9]+}} <col:32, col:46> 'int'
// CHECK:STDOUT: |       |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:32, col:40> 'int (*)(bool)' <FunctionToPointerDecay>
// CHECK:STDOUT: |       | `-DeclRefExpr {{0x[a-f0-9]+}} <col:32, col:40> 'int (bool)' lvalue Function {{0x[a-f0-9]+}} 'F' 'int (bool)'
// CHECK:STDOUT: |       |   `-NestedNameSpecifier Namespace {{0x[a-f0-9]+}} 'Carbon'
// CHECK:STDOUT: |       `-CXXBoolLiteralExpr {{0x[a-f0-9]+}} <col:42> 'bool' true
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:114:1, line:116:1> line:114:12 in overload_set.carbon hidden used CallWithInt64 'int ()' inline external-linkage
// CHECK:STDOUT: | `-CompoundStmt {{0x[a-f0-9]+}} <col:28, line:116:1>
// CHECK:STDOUT: |   `-ReturnStmt {{0x[a-f0-9]+}} <line:115:3, col:50>
// CHECK:STDOUT: |     `-CallExpr {{0x[a-f0-9]+}} <col:10, col:50> 'int'
// CHECK:STDOUT: |       |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:10, col:18> 'int (*)(long)' <FunctionToPointerDecay>
// CHECK:STDOUT: |       | `-DeclRefExpr {{0x[a-f0-9]+}} <col:10, col:18> 'int (long)' lvalue Function {{0x[a-f0-9]+}} 'F' 'int (long)'
// CHECK:STDOUT: |       |   `-NestedNameSpecifier Namespace {{0x[a-f0-9]+}} 'Carbon'
// CHECK:STDOUT: |       `-CXXStaticCastExpr {{0x[a-f0-9]+}} <col:20, col:49> 'long' static_cast<long> <NoOp>
// CHECK:STDOUT: |         `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:48> 'long' <IntegralCast> part_of_explicit_cast
// CHECK:STDOUT: |           `-IntegerLiteral {{0x[a-f0-9]+}} <col:48> 'int' 7
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:113:12> col:12 in overload_set.carbon hidden CallBool__carbon_thunk 'int () noexcept' inline internal-linkage
// CHECK:STDOUT: | |-CXXTryStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | | `-ReturnStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |   `-CallExpr {{0x[a-f0-9]+}} <col:12> 'int'
// CHECK:STDOUT: | | |     `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'int (*)()' <FunctionToPointerDecay>
// CHECK:STDOUT: | | |       `-DeclRefExpr {{0x[a-f0-9]+}} <col:12> 'int ()' Function {{0x[a-f0-9]+}} 'CallBool' 'int ()'
// CHECK:STDOUT: | | `-CXXCatchStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |   |-<<<NULL>>>
// CHECK:STDOUT: | |   `-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |     |-CallExpr {{0x[a-f0-9]+}} <col:12> 'long'
// CHECK:STDOUT: | |     | |-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 2
// CHECK:STDOUT: | |     | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const void *' <BitCast>
// CHECK:STDOUT: | |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const char *' <ArrayToPointerDecay>
// CHECK:STDOUT: | |     | |   `-StringLiteral {{0x[a-f0-9]+}} <col:12> 'const char[75]' lvalue "carbon: C++ exception escaped into Carbon through `CallBool`; terminating\n"
// CHECK:STDOUT: | |     |   `-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 74
// CHECK:STDOUT: | |     `-CXXThrowExpr {{0x[a-f0-9]+}} <col:12> 'void'
// CHECK:STDOUT: | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: | |-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:12> Implicit "_Z8CallBoolv.carbon_thunk."
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:12> col:12 in overload_set.carbon hidden 'int'
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:12> col:12 in overload_set.carbon hidden 'const void *'
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:12> Implicit "write"
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:114:12> col:12 in overload_set.carbon hidden CallWithInt64__carbon_thunk 'int () noexcept' inline internal-linkage
// CHECK:STDOUT: | |-CXXTryStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | | `-ReturnStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |   `-CallExpr {{0x[a-f0-9]+}} <col:12> 'int'
// CHECK:STDOUT: | | |     `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'int (*)()' <FunctionToPointerDecay>
// CHECK:STDOUT: | | |       `-DeclRefExpr {{0x[a-f0-9]+}} <col:12> 'int ()' Function {{0x[a-f0-9]+}} 'CallWithInt64' 'int ()'
// CHECK:STDOUT: | | `-CXXCatchStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |   |-<<<NULL>>>
// CHECK:STDOUT: | |   `-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |     |-CallExpr {{0x[a-f0-9]+}} <col:12> 'long'
// CHECK:STDOUT: | |     | |-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 2
// CHECK:STDOUT: | |     | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const void *' <BitCast>
// CHECK:STDOUT: | |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const char *' <ArrayToPointerDecay>
// CHECK:STDOUT: | |     | |   `-StringLiteral {{0x[a-f0-9]+}} <col:12> 'const char[80]' lvalue "carbon: C++ exception escaped into Carbon through `CallWithInt64`; terminating\n"
// CHECK:STDOUT: | |     |   `-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 79
// CHECK:STDOUT: | |     `-CXXThrowExpr {{0x[a-f0-9]+}} <col:12> 'void'
// CHECK:STDOUT: | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: | |-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:12> Implicit "_Z13CallWithInt64v.carbon_thunk."
// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <line:119:65> col:65 in overload_set.carbon implicit overload_set.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Main external-linkage
overload fn F(unused b: bool) -> i32 { return 2; }

inline Cpp '''
inline int CallBool() { return Carbon::F(true); }
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
''';

fn Use() -> i32 { return Cpp.CallBool() + Cpp.CallWithInt64(); }

// --- method_set.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Acc {
// CHECK:STDOUT: |   `-CXXRecordDecl {{0x[a-f0-9]+}} <method_set.carbon:[[@LINE-1]]:11> col:11 class Acc definition external-linkage
// CHECK:STDOUT: |     |-DefinitionData pass_in_registers aggregate standard_layout trivially_copyable pod trivial literal has_mutable_fields can_const_default_init
// CHECK:STDOUT: |     | |-DefaultConstructor exists trivial
// CHECK:STDOUT: |     | |-CopyConstructor simple trivial has_const_param implicit_has_const_param
// CHECK:STDOUT: |     | |-MoveConstructor exists simple trivial
// CHECK:STDOUT: |     | |-CopyAssignment simple trivial has_const_param implicit_has_const_param
// CHECK:STDOUT: |     | |-MoveAssignment exists simple trivial
// CHECK:STDOUT: |     | `-Destructor simple irrelevant trivial
// CHECK:STDOUT: |     |-FinalAttr {{0x[a-f0-9]+}} <col:11> final
// CHECK:STDOUT: |     |-FieldDecl {{0x[a-f0-9]+}} <line:130:12> col:12 total 'int' mutable
// CHECK:STDOUT: |     |-CXXMethodDecl {{0x[a-f0-9]+}} <line:131:20> col:20 used Make 'Carbon::Main::Acc ()' static inline internal-linkage
// CHECK:STDOUT: |     | |-CompoundStmt {{0x[a-f0-9]+}} <col:20>
// CHECK:STDOUT: |     | | |-DeclStmt {{0x[a-f0-9]+}} <col:20>
// CHECK:STDOUT: |     | | | `-VarDecl {{0x[a-f0-9]+}} <col:20> col:20 used return_storage 'Carbon::Main::Acc' nrvo
// CHECK:STDOUT: |     | | |-CallExpr {{0x[a-f0-9]+}} <col:20> 'void'
// CHECK:STDOUT: |     | | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:20> 'void (*)(const Carbon::Main::Acc &)' <FunctionToPointerDecay>
// CHECK:STDOUT: |     | | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:20> 'void (const Carbon::Main::Acc &)' Function {{0x[a-f0-9]+}} 'Make' 'void (const Carbon::Main::Acc &)'
// CHECK:STDOUT: |     | | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:20> 'const Carbon::Main::Acc' lvalue <NoOp>
// CHECK:STDOUT: |     | | |   `-DeclRefExpr {{0x[a-f0-9]+}} <col:20> 'Carbon::Main::Acc' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'Carbon::Main::Acc'
// CHECK:STDOUT: |     | | `-ReturnStmt {{0x[a-f0-9]+}} <col:20> nrvo_candidate(Var {{0x[a-f0-9]+}} 'return_storage' 'Carbon::Main::Acc')
// CHECK:STDOUT: |     | |   `-CXXConstructExpr {{0x[a-f0-9]+}} <col:20> 'Carbon::Main::Acc' 'void (Acc &&)'
// CHECK:STDOUT: |     | |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:20> 'Carbon::Main::Acc' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'Carbon::Main::Acc'
// CHECK:STDOUT: |     | |-AsmLabelAttr {{0x[a-f0-9]+}} <<invalid sloc>> "_CMake.Acc.Main:cpp_callback"
// CHECK:STDOUT: |     | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |     | `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |     |-CXXConstructorDecl {{0x[a-f0-9]+}} <line:6:11> col:11 implicit Acc 'void ()' inline default trivial noexcept-unevaluated {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |     |-CXXConstructorDecl {{0x[a-f0-9]+}} <col:11> col:11 implicit constexpr Acc 'void (const Acc &)' inline default trivial noexcept-unevaluated {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |     | `-ParmVarDecl {{0x[a-f0-9]+}} <col:11> col:11 'const Acc &'
// CHECK:STDOUT: |     |-CXXMethodDecl {{0x[a-f0-9]+}} <col:11> col:11 implicit constexpr operator= 'Acc &(const Acc &)' inline default trivial noexcept-unevaluated {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |     | `-ParmVarDecl {{0x[a-f0-9]+}} <col:11> col:11 'const Acc &'
// CHECK:STDOUT: |     |-CXXConstructorDecl {{0x[a-f0-9]+}} <col:11> col:11 implicit constexpr Acc 'void (Acc &&)' inline default trivial noexcept-unevaluated {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |     | `-ParmVarDecl {{0x[a-f0-9]+}} <col:11> col:11 'Acc &&'
// CHECK:STDOUT: |     |-CXXMethodDecl {{0x[a-f0-9]+}} <col:11> col:11 implicit constexpr operator= 'Acc &(Acc &&)' inline default trivial noexcept-unevaluated {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |     | `-ParmVarDecl {{0x[a-f0-9]+}} <col:11> col:11 'Acc &&'
// CHECK:STDOUT: |     |-CXXDestructorDecl {{0x[a-f0-9]+}} <col:11> col:11 implicit referenced ~Acc 'void () noexcept' inline default trivial external-linkage
// CHECK:STDOUT: |     |-CXXMethodDecl {{0x[a-f0-9]+}} <line:132:37> col:37 used Add 'void (int) &' inline internal-linkage
// CHECK:STDOUT: |     | |-ParmVarDecl {{0x[a-f0-9]+}} <col:37> col:37 used 'int'
// CHECK:STDOUT: |     | |-CompoundStmt {{0x[a-f0-9]+}} <col:37>
// CHECK:STDOUT: |     | | `-CallExpr {{0x[a-f0-9]+}} <col:37> 'void'
// CHECK:STDOUT: |     | |   |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'void (*)(const Carbon::Main::Acc &, int)' <FunctionToPointerDecay>
// CHECK:STDOUT: |     | |   | `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'void (const Carbon::Main::Acc &, int)' Function {{0x[a-f0-9]+}} 'Add' 'void (const Carbon::Main::Acc &, int)'
// CHECK:STDOUT: |     | |   |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'const Carbon::Main::Acc' lvalue <NoOp>
// CHECK:STDOUT: |     | |   | `-UnaryOperator {{0x[a-f0-9]+}} <col:37> 'Carbon::Main::Acc' lvalue prefix '*' cannot overflow
// CHECK:STDOUT: |     | |   |   `-CXXThisExpr {{0x[a-f0-9]+}} <col:37> 'Carbon::Main::Acc *' implicit this
// CHECK:STDOUT: |     | |   `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:37> 'int' <LValueToRValue>
// CHECK:STDOUT: |     | |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:37> 'int' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'int'
// CHECK:STDOUT: |     | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |     | `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |     |-CXXMethodDecl {{0x[a-f0-9]+}} <line:133:41> col:41 used Add 'void (bool) &' inline internal-linkage
// CHECK:STDOUT: |     | |-ParmVarDecl {{0x[a-f0-9]+}} <col:41> col:41 used 'bool'
// CHECK:STDOUT: |     | |-CompoundStmt {{0x[a-f0-9]+}} <col:41>
// CHECK:STDOUT: |     | | `-CallExpr {{0x[a-f0-9]+}} <col:41> 'void'
// CHECK:STDOUT: |     | |   |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:41> 'void (*)(const Carbon::Main::Acc &, const bool &)' <FunctionToPointerDecay>
// CHECK:STDOUT: |     | |   | `-DeclRefExpr {{0x[a-f0-9]+}} <col:41> 'void (const Carbon::Main::Acc &, const bool &)' Function {{0x[a-f0-9]+}} 'Add' 'void (const Carbon::Main::Acc &, const bool &)'
// CHECK:STDOUT: |     | |   |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:41> 'const Carbon::Main::Acc' lvalue <NoOp>
// CHECK:STDOUT: |     | |   | `-UnaryOperator {{0x[a-f0-9]+}} <col:41> 'Carbon::Main::Acc' lvalue prefix '*' cannot overflow
// CHECK:STDOUT: |     | |   |   `-CXXThisExpr {{0x[a-f0-9]+}} <col:41> 'Carbon::Main::Acc *' implicit this
// CHECK:STDOUT: |     | |   `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:41> 'const bool' lvalue <NoOp>
// CHECK:STDOUT: |     | |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:41> 'bool' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'bool'
// CHECK:STDOUT: |     | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |     | `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |     `-CXXMethodDecl {{0x[a-f0-9]+}} <line:136:23> col:23 used Get 'int () const' inline internal-linkage
// CHECK:STDOUT: |       |-CompoundStmt {{0x[a-f0-9]+}} <col:23>
// CHECK:STDOUT: |       | |-DeclStmt {{0x[a-f0-9]+}} <col:23>
// CHECK:STDOUT: |       | | `-VarDecl {{0x[a-f0-9]+}} <col:23> col:23 used return_storage 'int' nrvo
// CHECK:STDOUT: |       | |-CallExpr {{0x[a-f0-9]+}} <col:23> 'void'
// CHECK:STDOUT: |       | | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:23> 'void (*)(const Carbon::Main::Acc &, const int &)' <FunctionToPointerDecay>
// CHECK:STDOUT: |       | | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:23> 'void (const Carbon::Main::Acc &, const int &)' Function {{0x[a-f0-9]+}} 'Get' 'void (const Carbon::Main::Acc &, const int &)'
// CHECK:STDOUT: |       | | |-UnaryOperator {{0x[a-f0-9]+}} <col:23> 'const Carbon::Main::Acc' lvalue prefix '*' cannot overflow
// CHECK:STDOUT: |       | | | `-CXXThisExpr {{0x[a-f0-9]+}} <col:23> 'const Carbon::Main::Acc *' implicit this
// CHECK:STDOUT: |       | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:23> 'const int' lvalue <NoOp>
// CHECK:STDOUT: |       | |   `-DeclRefExpr {{0x[a-f0-9]+}} <col:23> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |       | `-ReturnStmt {{0x[a-f0-9]+}} <col:23> nrvo_candidate(Var {{0x[a-f0-9]+}} 'return_storage' 'int')
// CHECK:STDOUT: |       |   `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:23> 'int' <LValueToRValue>
// CHECK:STDOUT: |       |     `-DeclRefExpr {{0x[a-f0-9]+}} <col:23> 'int' lvalue Var {{0x[a-f0-9]+}} 'return_storage' 'int'
// CHECK:STDOUT: |       |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: |       `-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> referenced Carbon external-linkage
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:140:1, line:145:1> line:140:12 in method_set.carbon hidden used Drive 'int ()' inline external-linkage
// CHECK:STDOUT: | `-CompoundStmt {{0x[a-f0-9]+}} <col:20, line:145:1>
// CHECK:STDOUT: |   |-DeclStmt {{0x[a-f0-9]+}} <line:141:3, col:31>
// CHECK:STDOUT: |   | `-VarDecl {{0x[a-f0-9]+}} <col:3, col:30> col:8 in method_set.carbon hidden used a 'Carbon::Main::Acc' cinit
// CHECK:STDOUT: |   |   `-CallExpr {{0x[a-f0-9]+}} <col:12, col:30> 'Carbon::Main::Acc'
// CHECK:STDOUT: |   |     `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12, col:25> 'Carbon::Main::Acc (*)()' <FunctionToPointerDecay>
// CHECK:STDOUT: |   |       `-DeclRefExpr {{0x[a-f0-9]+}} <col:12, col:25> 'Carbon::Main::Acc ()' lvalue CXXMethod {{0x[a-f0-9]+}} 'Make' 'Carbon::Main::Acc ()'
// CHECK:STDOUT: |   |         `-NestedNameSpecifier TypeSpec 'Carbon::Acc':'Carbon::Main::Acc'
// CHECK:STDOUT: |   |-CXXMemberCallExpr {{0x[a-f0-9]+}} <line:142:3, col:10> 'void'
// CHECK:STDOUT: |   | |-MemberExpr {{0x[a-f0-9]+}} <col:3, col:5> '<bound member function type>' .Add {{0x[a-f0-9]+}}
// CHECK:STDOUT: |   | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:3> 'Carbon::Main::Acc' lvalue Var {{0x[a-f0-9]+}} 'a' 'Carbon::Main::Acc'
// CHECK:STDOUT: |   | `-IntegerLiteral {{0x[a-f0-9]+}} <col:9> 'int' 1
// CHECK:STDOUT: |   |-CXXMemberCallExpr {{0x[a-f0-9]+}} <line:143:3, col:13> 'void'
// CHECK:STDOUT: |   | |-MemberExpr {{0x[a-f0-9]+}} <col:3, col:5> '<bound member function type>' .Add {{0x[a-f0-9]+}}
// CHECK:STDOUT: |   | | `-DeclRefExpr {{0x[a-f0-9]+}} <col:3> 'Carbon::Main::Acc' lvalue Var {{0x[a-f0-9]+}} 'a' 'Carbon::Main::Acc'
// CHECK:STDOUT: |   | `-CXXBoolLiteralExpr {{0x[a-f0-9]+}} <col:9> 'bool' true
// CHECK:STDOUT: |   `-ReturnStmt {{0x[a-f0-9]+}} <line:144:3, col:16>
// CHECK:STDOUT: |     `-CXXMemberCallExpr {{0x[a-f0-9]+}} <col:10, col:16> 'int'
// CHECK:STDOUT: |       `-MemberExpr {{0x[a-f0-9]+}} <col:10, col:12> '<bound member function type>' .Get {{0x[a-f0-9]+}}
// CHECK:STDOUT: |         `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:10> 'const Carbon::Main::Acc' lvalue <NoOp>
// CHECK:STDOUT: |           `-DeclRefExpr {{0x[a-f0-9]+}} <col:10> 'Carbon::Main::Acc' lvalue Var {{0x[a-f0-9]+}} 'a' 'Carbon::Main::Acc'
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <line:140:12> col:12 in method_set.carbon hidden Drive__carbon_thunk 'int () noexcept' inline internal-linkage
// CHECK:STDOUT: | |-CXXTryStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | | `-ReturnStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | | |   `-CallExpr {{0x[a-f0-9]+}} <col:12> 'int'
// CHECK:STDOUT: | | |     `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'int (*)()' <FunctionToPointerDecay>
// CHECK:STDOUT: | | |       `-DeclRefExpr {{0x[a-f0-9]+}} <col:12> 'int ()' Function {{0x[a-f0-9]+}} 'Drive' 'int ()'
// CHECK:STDOUT: | | `-CXXCatchStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |   |-<<<NULL>>>
// CHECK:STDOUT: | |   `-CompoundStmt {{0x[a-f0-9]+}} <col:12>
// CHECK:STDOUT: | |     |-CallExpr {{0x[a-f0-9]+}} <col:12> 'long'
// CHECK:STDOUT: | |     | |-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 2
// CHECK:STDOUT: | |     | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const void *' <BitCast>
// CHECK:STDOUT: | |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:12> 'const char *' <ArrayToPointerDecay>
// CHECK:STDOUT: | |     | |   `-StringLiteral {{0x[a-f0-9]+}} <col:12> 'const char[72]' lvalue "carbon: C++ exception escaped into Carbon through `Drive`; terminating\n"
// CHECK:STDOUT: | |     |   `-IntegerLiteral {{0x[a-f0-9]+}} <col:12> 'int' 71
// CHECK:STDOUT: | |     `-CXXThrowExpr {{0x[a-f0-9]+}} <col:12> 'void'
// CHECK:STDOUT: | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: | |-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:12> Implicit "_Z5Drivev.carbon_thunk."
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:12> col:12 in method_set.carbon hidden 'int'
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:12> col:12 in method_set.carbon hidden 'const void *'
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:12> Implicit "write"
// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <line:148:39> col:39 in method_set.carbon implicit method_set.carbon
  var total: i32;
  fn Make() -> Acc { return {.total = 0}; }
  overload fn Add(ref self, x: i32) { self.total = self.total + x; }
  overload fn Add(ref self, flag: bool) {
    if (flag) { self.total = self.total + 100; }
  }
  fn Get(self) -> i32 { return self.total; }
}

inline Cpp '''
inline int Drive() {
  auto a = Carbon::Acc::Make();
  a.Add(1);
  a.Add(true);
  return a.Get();
}
''';

fn Use() -> i32 { return Cpp.Drive(); }
