// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
// EXTRA-ARGS: --dump-cpp-ast --target=x86_64-linux-gnu
// SET-CHECK-SUBSET
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl_ast.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl_ast.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Main external-linkage
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage

// The search for the declaration that corresponds to one of another file adds
// nothing to the C++ AST but the specialization that is found. In particular,
// it doesn't add the attributes of the other declaration to a class.

// --- types.h

#pragma once

struct [[clang::annotate("once")]] S {};
// CHECK:STDOUT: |-CXXRecordDecl {{0x[a-f0-9]+}} <./types.h:[[@LINE-1]]:1, col:39> col:36 in types.h hidden struct S definition external-linkage
// CHECK:STDOUT: | |-DefinitionData pass_in_registers empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
// CHECK:STDOUT: | | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
// CHECK:STDOUT: | | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | |-MoveConstructor exists simple trivial needs_implicit
// CHECK:STDOUT: | | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | |-MoveAssignment exists simple trivial needs_implicit
// CHECK:STDOUT: | | `-Destructor simple irrelevant trivial needs_implicit
// CHECK:STDOUT: | |-AnnotateAttr {{0x[a-f0-9]+}} <col:10, col:32> "once"
// CHECK:STDOUT: | `-CXXRecordDecl {{0x[a-f0-9]+}} <col:1, col:36> col:36 in types.h hidden implicit struct S
// CHECK:STDOUT: |-ClassTemplateDecl {{0x[a-f0-9]+}} <line:31:1, col:60> col:55 in types.h hidden referenced Box external-linkage
// CHECK:STDOUT: | |-TemplateTypeParmDecl {{0x[a-f0-9]+}} <col:11, col:17> col:17 in types.h hidden class depth 0 index 0 T
// CHECK:STDOUT: | |-CXXRecordDecl {{0x[a-f0-9]+}} <col:20, col:60> col:55 in types.h hidden struct Box definition
// CHECK:STDOUT: | | |-DefinitionData empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
// CHECK:STDOUT: | | | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
// CHECK:STDOUT: | | | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | | |-MoveConstructor exists simple trivial needs_implicit
// CHECK:STDOUT: | | | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | | |-MoveAssignment exists simple trivial needs_implicit
// CHECK:STDOUT: | | | `-Destructor simple irrelevant trivial needs_implicit
// CHECK:STDOUT: | | |-AnnotateAttr {{0x[a-f0-9]+}} <col:29, col:51> "once"
// CHECK:STDOUT: | | `-CXXRecordDecl {{0x[a-f0-9]+}} <col:20, col:55> col:55 in types.h hidden implicit struct Box
// CHECK:STDOUT: | `-ClassTemplateSpecializationDecl {{0x[a-f0-9]+}} <col:1, col:60> col:55 in library.carbon hidden referenced struct Box external-linkage
// CHECK:STDOUT: |   `-TemplateArgument type 'S'
// CHECK:STDOUT: |     `-RecordType {{0x[a-f0-9]+}} 'S' canonical
// CHECK:STDOUT: |       `-CXXRecord {{0x[a-f0-9]+}} 'S'
template <class T> struct [[clang::annotate("once")]] Box {};

// --- library.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
// CHECK:STDOUT: |-ImportDecl {{0x[a-f0-9]+}} <library.carbon:[[@LINE-1]]:29> col:29 in types.h implicit types.h
// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <line:39:29> col:29 in library.carbon implicit library.carbon
// CHECK:STDOUT: TranslationUnitDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc>
// CHECK:STDOUT: |-EmptyDecl {{0x[a-f0-9]+}} <<carbon Cpp imports>:1:1> col:1
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: | `-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Main external-linkage
// CHECK:STDOUT: |-NamespaceDecl {{0x[a-f0-9]+}} <<invalid sloc>> <invalid sloc> Carbon external-linkage
// CHECK:STDOUT: |-CXXRecordDecl {{0x[a-f0-9]+}} <./types.h:4:1, col:39> col:36 in types.h hidden struct S definition external-linkage
// CHECK:STDOUT: | |-DefinitionData pass_in_registers empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
// CHECK:STDOUT: | | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
// CHECK:STDOUT: | | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | |-MoveConstructor exists simple trivial needs_implicit
// CHECK:STDOUT: | | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | |-MoveAssignment exists simple trivial needs_implicit
// CHECK:STDOUT: | | `-Destructor simple irrelevant trivial needs_implicit
// CHECK:STDOUT: | |-AnnotateAttr {{0x[a-f0-9]+}} <col:10, col:32> "once"
// CHECK:STDOUT: | `-CXXRecordDecl {{0x[a-f0-9]+}} <col:1, col:36> col:36 in types.h hidden implicit struct S
// CHECK:STDOUT: |-ClassTemplateDecl {{0x[a-f0-9]+}} <line:31:1, col:60> col:55 in types.h hidden referenced Box external-linkage
// CHECK:STDOUT: | |-TemplateTypeParmDecl {{0x[a-f0-9]+}} <col:11, col:17> col:17 in types.h hidden class depth 0 index 0 T
// CHECK:STDOUT: | |-CXXRecordDecl {{0x[a-f0-9]+}} <col:20, col:60> col:55 in types.h hidden struct Box definition
// CHECK:STDOUT: | | |-DefinitionData empty aggregate standard_layout trivially_copyable pod trivial literal has_constexpr_non_copy_move_ctor can_const_default_init
// CHECK:STDOUT: | | | |-DefaultConstructor exists trivial constexpr needs_implicit defaulted_is_constexpr
// CHECK:STDOUT: | | | |-CopyConstructor simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | | |-MoveConstructor exists simple trivial needs_implicit
// CHECK:STDOUT: | | | |-CopyAssignment simple trivial has_const_param needs_implicit implicit_has_const_param
// CHECK:STDOUT: | | | |-MoveAssignment exists simple trivial needs_implicit
// CHECK:STDOUT: | | | `-Destructor simple irrelevant trivial needs_implicit
// CHECK:STDOUT: | | |-AnnotateAttr {{0x[a-f0-9]+}} <col:29, col:51> "once"
// CHECK:STDOUT: | | `-CXXRecordDecl {{0x[a-f0-9]+}} <col:20, col:55> col:55 in types.h hidden implicit struct Box
// CHECK:STDOUT: | `-ClassTemplateSpecializationDecl {{0x[a-f0-9]+}} <col:1, col:60> col:55 in use_of_library.carbon hidden referenced struct Box external-linkage
// CHECK:STDOUT: |   `-TemplateArgument type 'S'
// CHECK:STDOUT: |     `-RecordType {{0x[a-f0-9]+}} 'S' canonical
// CHECK:STDOUT: |       `-CXXRecord {{0x[a-f0-9]+}} 'S'

fn Get() -> Cpp.Box(Cpp.S)*;

// --- use_of_library.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
// CHECK:STDOUT: |-ImportDecl {{0x[a-f0-9]+}} <use_of_library.carbon:[[@LINE-1]]:29> col:29 in types.h implicit types.h
// CHECK:STDOUT: `-ImportDecl {{0x[a-f0-9]+}} <line:9:16> col:16 in use_of_library.carbon implicit use_of_library.carbon
import library "library";

alias Use = Get;
