// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_

#include "clang/AST/Decl.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class CXXDestructorDecl;
class CXXMethodDecl;
class CXXRecordDecl;
class ConceptDecl;
}  // namespace clang

namespace Carbon::Check {

// Exports a Carbon name scope into C++ as a namespace or class, or returns the
// C++ namespace or class declaration that it was imported from.
//
// If the name scope has already been exported, returns the existing context.
// Otherwise, creates a new C++ declaration context and returns it. Returns
// nullptr if the name scope could not be exported and an error was diagnosed.
auto ExportNameScopeToCpp(Context& context, SemIR::LocId loc_id,
                          SemIR::NameScopeId name_scope_id)
    -> clang::DeclContext*;

// Exports a Carbon class into C++ as a class, or returns the C++ tag type that
// the class was imported from.
//
// If the class has already been exported, returns the existing C++ class.
// Otherwise, creates a new C++ class and returns it. Returns nullptr if the
// class could not be exported and an error was diagnosed.
auto ExportClassToCpp(Context& context, SemIR::ClassType class_type)
    -> clang::TagDecl*;

// Exports a dynamic Carbon class with a foreign (C++) vtable into C++ as a
// class, and completes its definition.
auto ExportAndCompleteClassToCpp(Context& context, SemIR::ClassType class_type)
    -> clang::TagDecl*;

// Exports a generic Carbon class into C++ as a templated class.
//
// If the generic class has already been exported, returns the existing
// C++ class template.  Otherwise, creates a new C++ class template and
// returns it. Returns nullptr if the class could not be exported and an
// error was diagnosed.
auto ExportGenericClassToCpp(Context& context,
                             SemIR::GenericClassType generic_class_type)
    -> clang::ClassTemplateDecl*;

// Creates a C++ class template specialization for a generic Carbon
// class.
//
// Returns true if a specialization was added, false otherwise.
auto ExportClassSpecializationToCpp(
    Context& context, clang::ClassTemplateDecl* class_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool;

// Export all `SemIR::FieldDecl`s in the class body as `clang::FieldDecl`s.
auto ExportAllFieldsToCpp(Context& context,
                          SemIR::TypeInstId class_type_inst_id) -> void;

// Exports a Carbon class field into C++.
//
// If the field has already been exported, returns the existing C++
// field.
//
// If the field has not already been exported, *all* fields of the class
// are exported, and then the requested C++ field is returned.
//
// Returns nullptr if the class could not be exported and an error was
// diagnosed.
auto ExportFieldToCpp(Context& context, SemIR::InstId field_inst_id,
                      SemIR::FieldDecl field_decl,
                      SemIR::SpecificId specific_id) -> clang::FieldDecl*;

// Returns the `ClangDeclId` of a `clang::FunctionDecl` or
// `clang::FunctionTemplateDecl` that can be used to call the given function.
// Returns null if an error was diagnosed.
auto GetOrExportFunctionToCpp(Context& context, SemIR::LocId loc_id,
                              SemIR::FunctionId function_id)
    -> clang::NamedDecl*;

// Exports the necessary declarations to permit conversion from the given
// Carbon function type to the given C++ function pointer type. If the
// conversion would be invalid, this will return false, and if `diagnose` is
// true it will also emit one or more diagnostics explaining the reason it would
// be invalid. In those diagnostics, `src_id` is the source of the conversion.
auto ExportFunctionToCppPointerConversion(
    Context& context, SemIR::InstId src_id, SemIR::FunctionType src_type,
    SemIR::CppFunctionPointerType dest_type, bool diagnose) -> bool;

// Exports a Carbon virtual function as a C++ `clang::FunctionDecl` declaration.
// Does not emit a definition.
auto ExportVirtualFunctionDeclToCpp(Context& context, SemIR::LocId loc_id,
                                    clang::CXXRecordDecl* parent,
                                    SemIR::FunctionId callee_function_id)
    -> clang::CXXMethodDecl*;

// Defines an virtual function that was previously exported to C++ with
// ExportVirtualFunctionDeclToCpp.
auto DefineExportedVirtualFunction(Context& context, SemIR::LocId loc_id,
                                   SemIR::FunctionId callee_function_id,
                                   clang::CXXMethodDecl* method_decl) -> void;

// Creates a C++ function template specialization for a generic Carbon
// function.
//
// Returns true if a specialization was added, false otherwise.
auto ExportFunctionSpecializationToCpp(
    Context& context, clang::FunctionTemplateDecl* function_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool;

// Returns true if the exported C++ record for the given class must be
// genuinely trivially copyable: a plain concrete class — no base, no virtual
// members, not abstract (`HasTrivialClassShapeForExport`) — whose destroy is
// trivial per the destroy machinery's own classification
// (`IsTriviallyDestructible`, check/custom_witness.cpp; nested class fields
// pass the same shape gate). A qualifying class is exported WITHOUT a
// destructor, so Clang's implicitly-declared special members stay trivial and
// `__is_trivially_copyable` computes true — the TA-D2 fix (W-021,
// fork/f008/plan.md §2.2). Everything else keeps the thunk-bodied destructor.
auto IsTriviallyCopyableForExport(Context& context,
                                  const SemIR::Class& class_info,
                                  SemIR::ClassType class_type) -> bool;

// Export a Carbon destructor into C++.
//
// The destructor calls the `Destroy` operator.
auto ExportDestructorToCpp(Context& context, const SemIR::Class& class_info,
                           clang::CXXRecordDecl* record_decl)
    -> clang::CXXDestructorDecl*;

// Export a Carbon variable into C++.
//
// Returns nullptr if the variable could not be exported an an error was
// diagnosed.
auto ExportVarToCpp(Context& context, SemIR::InstId inst_id,
                    SemIR::VarStorage var_storage) -> clang::VarDecl*;

// Exports a concrete Carbon facet type (such as a non-generic `interface`,
// `constraint`, or facet-type alias) into C++20 as a `clang::ConceptDecl`.
// Returns nullptr if it cannot be exported in `decl_context`.
auto ExportFacetTypeAsConceptToCpp(Context& context, SemIR::LocId loc_id,
                                   SemIR::InstId target_inst_id,
                                   SemIR::ConstantId facet_type_const_id,
                                   clang::DeclContext* decl_context,
                                   clang::IdentifierInfo* identifier)
    -> clang::ConceptDecl*;

// Exports a generic Carbon `interface` into C++20 as a `clang::ConceptDecl`.
// Returns nullptr if it cannot be exported in `decl_context`.
auto ExportGenericInterfaceAsConceptToCpp(
    Context& context, SemIR::LocId loc_id,
    SemIR::GenericInterfaceType generic_interface,
    clang::DeclContext* decl_context, clang::IdentifierInfo* identifier)
    -> clang::ConceptDecl*;

// Exports a generic Carbon `constraint` into C++20 as a `clang::ConceptDecl`.
// Returns nullptr if it cannot be exported in `decl_context`.
auto ExportGenericNamedConstraintAsConceptToCpp(
    Context& context, SemIR::LocId loc_id,
    SemIR::GenericNamedConstraintType generic_constraint,
    clang::DeclContext* decl_context, clang::IdentifierInfo* identifier)
    -> clang::ConceptDecl*;

// Evaluates a specialization of a hidden helper template backing an exported
// C++20 concept via Carbon impl lookup and installs its `constexpr bool`
// specialization returning the result. Returns true if `helper_template_decl`
// was an exported concept helper and a specialization was added.
auto ExportConceptCheckSpecializationToCpp(
    Context& context, clang::FunctionTemplateDecl* helper_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool;

// Exports Carbon `impl` methods matching `name_id` for `class_type_id` as C++
// member functions on `record_decl`. Used as a fallback when C++ member lookup
// does not find `name_id` directly in the Carbon class's own scope.
auto ExportImplMethodsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                            SemIR::TypeId class_type_id, SemIR::NameId name_id)
    -> llvm::SmallVector<clang::NamedDecl*, 4>;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_
