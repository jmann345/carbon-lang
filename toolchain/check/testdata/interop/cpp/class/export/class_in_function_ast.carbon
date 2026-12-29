// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-cpp-ast
// SET-CHECK-SUBSET
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/class_in_function_ast.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/class_in_function_ast.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Other external-linkage

// A class or function that a function declares is in the C++ namespace of the
// package, with an ABI tag that tells it from others of its name.

// --- use.h

template <typename T> void Use(const T&);

// --- other.carbon

package Other;

import Cpp library "use.h";

class C {
  fn F() -> auto {
    class Local {}
    if (true) {
      class Local {}
      // CHECK:STDOUT: |   `-CXXRecordDecl {{0x[a-f0-9]+}} <other.carbon:[[@LINE-1]]:19> col:19 <undeserialized declarations> class Local definition external-linkage
      // CHECK:STDOUT: |     |-DefinitionData pass_in_registers empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
      // CHECK:STDOUT: |     | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
      // CHECK:STDOUT: |     | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
      // CHECK:STDOUT: |     | |-MoveConstructor exists simple trivial needs_implicit
      // CHECK:STDOUT: |     | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
      // CHECK:STDOUT: |     | |-MoveAssignment exists simple trivial needs_implicit
      // CHECK:STDOUT: |     | `-Destructor simple irrelevant trivial needs_implicit
      // CHECK:STDOUT: |     |-AbiTagAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit locald714c941a72fd827
      // CHECK:STDOUT: |     `-FinalAttr {{0x[a-f0-9]+}} <col:19> final
      // CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
      // CHECK:STDOUT: |-FunctionTemplateDecl {{0x[a-f0-9]+}} <./use.h:2:1, col:40> col:28 in use.h hidden Use external-linkage
      // CHECK:STDOUT: | |-TemplateTypeParmDecl {{0x[a-f0-9]+}} <col:11, col:20> col:20 in use.h hidden referenced typename depth 0 index 0 T
      // CHECK:STDOUT: | |-FunctionDecl {{0x[a-f0-9]+}} <col:23, col:40> col:28 in use.h hidden Use 'void (const T &)'
      // CHECK:STDOUT: | | `-ParmVarDecl {{0x[a-f0-9]+}} <col:32, col:39> col:40 in use.h hidden 'const T &'
      // CHECK:STDOUT: | `-FunctionDecl {{0x[a-f0-9]+}} <col:23, col:40> col:28 in other.carbon hidden used Use 'void (const Carbon::Other::Local &)' implicit_instantiation instantiated_from {{0x[a-f0-9]+}} external-linkage
      // CHECK:STDOUT: |   |-TemplateArgument type 'Carbon::Other::Local'
      // CHECK:STDOUT: |   | `-RecordType {{0x[a-f0-9]+}} 'Carbon::Other::Local' canonical
      // CHECK:STDOUT: |   |   `-CXXRecord {{0x[a-f0-9]+}} 'Local'
      // CHECK:STDOUT: |   `-ParmVarDecl {{0x[a-f0-9]+}} <col:32, col:39> col:40 in other.carbon hidden 'const Carbon::Other::Local &'
      // CHECK:STDOUT: |-ImportDecl {{0x[a-f0-9]+}} <other.carbon:[[@LINE-27]]:27> col:27 in use.h implicit use.h
      // CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <./use.h:2:28> col:28 in other.carbon hidden Use__carbon_thunk 'void (const Carbon::Other::Local * _Nonnull) noexcept' inline internal-linkage
      // CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in other.carbon hidden used 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *'
      // CHECK:STDOUT: | |-CXXTryStmt {{0x[a-f0-9]+}} <col:28>
      // CHECK:STDOUT: | | |-CompoundStmt {{0x[a-f0-9]+}} <col:28>
      // CHECK:STDOUT: | | | `-ReturnStmt {{0x[a-f0-9]+}} <col:28>
      // CHECK:STDOUT: | | |   `-CallExpr {{0x[a-f0-9]+}} <col:28> 'void'
      // CHECK:STDOUT: | | |     |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'void (*)(const Carbon::Other::Local &)' <FunctionToPointerDecay>
      // CHECK:STDOUT: | | |     | `-DeclRefExpr {{0x[a-f0-9]+}} <col:28> 'void (const Carbon::Other::Local &)' Function {{0x[a-f0-9]+}} 'Use' 'void (const Carbon::Other::Local &)'
      // CHECK:STDOUT: | | |     `-UnaryOperator {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local' lvalue prefix '*' cannot overflow
      // CHECK:STDOUT: | | |       `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *' <LValueToRValue>
      // CHECK:STDOUT: | | |         `-DeclRefExpr {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *'
      // CHECK:STDOUT: | | `-CXXCatchStmt {{0x[a-f0-9]+}} <col:28>
      // CHECK:STDOUT: | |   |-<<<NULL>>>
      // CHECK:STDOUT: | |   `-CompoundStmt {{0x[a-f0-9]+}} <col:28>
      // CHECK:STDOUT: | |     |-CallExpr {{0x[a-f0-9]+}} <col:28> 'long'
      // CHECK:STDOUT: | |     | |-IntegerLiteral {{0x[a-f0-9]+}} <col:28> 'int' 2
      // CHECK:STDOUT: | |     | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const void *' <BitCast>
      // CHECK:STDOUT: | |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const char *' <ArrayToPointerDecay>
      // CHECK:STDOUT: | |     | |   `-StringLiteral {{0x[a-f0-9]+}} <col:28> 'const char[70]' lvalue "carbon: C++ exception escaped into Carbon through `Use`; terminating\n"
      // CHECK:STDOUT: | |     |   `-IntegerLiteral {{0x[a-f0-9]+}} <col:28> 'int' 69
      // CHECK:STDOUT: | |     `-CXXThrowExpr {{0x[a-f0-9]+}} <col:28> 'void'
      // CHECK:STDOUT: | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
      // CHECK:STDOUT: | |-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
      // CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:28> Implicit "_Z3UseIN6Carbon5Other5LocalB21locald714c941a72fd827EEvRKT_.carbon_thunk._"
      // CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in other.carbon hidden 'int'
      // CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in other.carbon hidden 'const void *'
      // CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:28> Implicit "write"
      Cpp.Use({} as Local);
    }
    return {} as Local;
  }
}

// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <other.carbon:[[@LINE+25]]:145> col:145 in other.carbon implicit other.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Main external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Other external-linkage
// CHECK:STDOUT: |   `-CXXRecordDecl {{0x[a-f0-9]+}} <other.carbon:[[@LINE-63]]:17> col:17 <undeserialized declarations> class Local definition external-linkage
// CHECK:STDOUT: |     |-DefinitionData pass_in_registers empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
// CHECK:STDOUT: |     | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
// CHECK:STDOUT: |     | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: |     | |-MoveConstructor exists simple trivial needs_implicit
// CHECK:STDOUT: |     | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: |     | |-MoveAssignment exists simple trivial needs_implicit
// CHECK:STDOUT: |     | `-Destructor simple irrelevant trivial needs_implicit
// CHECK:STDOUT: |     |-AbiTagAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit local365bb9d2c3ab1de4
// CHECK:STDOUT: |     `-FinalAttr {{0x[a-f0-9]+}} <col:17> final
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: |-FunctionTemplateDecl {{0x[a-f0-9]+}} <./use.h:2:1, col:40> col:28 in use.h hidden Use external-linkage
// CHECK:STDOUT: | |-TemplateTypeParmDecl {{0x[a-f0-9]+}} <col:11, col:20> col:20 in use.h hidden referenced typename depth 0 index 0 T
// CHECK:STDOUT: | |-FunctionDecl {{0x[a-f0-9]+}} <col:23, col:40> col:28 in use.h hidden Use 'void (const T &)'
// CHECK:STDOUT: | | `-ParmVarDecl {{0x[a-f0-9]+}} <col:32, col:39> col:40 in use.h hidden 'const T &'
// CHECK:STDOUT: | `-FunctionDecl {{0x[a-f0-9]+}} <col:23, col:40> col:28 in class_of_other_package.carbon hidden used Use 'void (const Carbon::Other::Local &)' implicit_instantiation instantiated_from {{0x[a-f0-9]+}} external-linkage
// CHECK:STDOUT: |   |-TemplateArgument type 'Carbon::Other::Local'
// CHECK:STDOUT: |   | `-RecordType {{0x[a-f0-9]+}} 'Carbon::Other::Local' canonical
// CHECK:STDOUT: |   |   `-CXXRecord {{0x[a-f0-9]+}} 'Local'
// CHECK:STDOUT: |   `-ParmVarDecl {{0x[a-f0-9]+}} <col:32, col:39> col:40 in class_of_other_package.carbon hidden 'const Carbon::Other::Local &'
// --- class_of_other_package.carbon

library "[[@TEST_NAME]]";

import Other;
import Cpp library "use.h";
// CHECK:STDOUT: |-ImportDecl {{0x[a-f0-9]+}} <class_of_other_package.carbon:[[@LINE-1]]:27> col:27 in use.h implicit use.h
// CHECK:STDOUT: |-FunctionDecl {{0x[a-f0-9]+}} <./use.h:2:28> col:28 in class_of_other_package.carbon hidden Use__carbon_thunk 'void (const Carbon::Other::Local * _Nonnull) noexcept' inline internal-linkage
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in class_of_other_package.carbon hidden used 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *'
// CHECK:STDOUT: | |-CXXTryStmt {{0x[a-f0-9]+}} <col:28>
// CHECK:STDOUT: | | |-CompoundStmt {{0x[a-f0-9]+}} <col:28>
// CHECK:STDOUT: | | | `-ReturnStmt {{0x[a-f0-9]+}} <col:28>
// CHECK:STDOUT: | | |   `-CallExpr {{0x[a-f0-9]+}} <col:28> 'void'
// CHECK:STDOUT: | | |     |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'void (*)(const Carbon::Other::Local &)' <FunctionToPointerDecay>
// CHECK:STDOUT: | | |     | `-DeclRefExpr {{0x[a-f0-9]+}} <col:28> 'void (const Carbon::Other::Local &)' Function {{0x[a-f0-9]+}} 'Use' 'void (const Carbon::Other::Local &)'
// CHECK:STDOUT: | | |     `-UnaryOperator {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local' lvalue prefix '*' cannot overflow
// CHECK:STDOUT: | | |       `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *' <LValueToRValue>
// CHECK:STDOUT: | | |         `-DeclRefExpr {{0x[a-f0-9]+}} <col:28> 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *' lvalue ParmVar {{0x[a-f0-9]+}} depth 0 index 0 'const Carbon::Other::Local * _Nonnull':'const Carbon::Other::Local *'
// CHECK:STDOUT: | | `-CXXCatchStmt {{0x[a-f0-9]+}} <col:28>
// CHECK:STDOUT: | |   |-<<<NULL>>>
// CHECK:STDOUT: | |   `-CompoundStmt {{0x[a-f0-9]+}} <col:28>
// CHECK:STDOUT: | |     |-CallExpr {{0x[a-f0-9]+}} <col:28> 'long'
// CHECK:STDOUT: | |     | |-IntegerLiteral {{0x[a-f0-9]+}} <col:28> 'int' 2
// CHECK:STDOUT: | |     | |-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const void *' <BitCast>
// CHECK:STDOUT: | |     | | `-ImplicitCastExpr {{0x[a-f0-9]+}} <col:28> 'const char *' <ArrayToPointerDecay>
// CHECK:STDOUT: | |     | |   `-StringLiteral {{0x[a-f0-9]+}} <col:28> 'const char[70]' lvalue "carbon: C++ exception escaped into Carbon through `Use`; terminating\n"
// CHECK:STDOUT: | |     |   `-IntegerLiteral {{0x[a-f0-9]+}} <col:28> 'int' 69
// CHECK:STDOUT: | |     `-CXXThrowExpr {{0x[a-f0-9]+}} <col:28> 'void'
// CHECK:STDOUT: | |-AlwaysInlineAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit always_inline
// CHECK:STDOUT: | |-InternalLinkageAttr {{0x[a-f0-9]+}} <<invalid sloc>> Implicit
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:28> Implicit "_Z3UseIN6Carbon5Other5LocalB21local365bb9d2c3ab1de4EEvRKT_.carbon_thunk._"
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in class_of_other_package.carbon hidden 'int'
// CHECK:STDOUT: | |-ParmVarDecl {{0x[a-f0-9]+}} <col:28> col:28 in class_of_other_package.carbon hidden 'const void *'
// CHECK:STDOUT: | `-AsmLabelAttr {{0x[a-f0-9]+}} <col:28> Implicit "write"

fn G() {
  Cpp.Use(Other.C.F());
}

// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <class_of_other_package.carbon:[[@LINE+0]]:173> col:173 in class_of_other_package.carbon implicit class_of_other_package.carbon
