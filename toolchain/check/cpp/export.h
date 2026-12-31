// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_
#define CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_

#include <optional>

#include "clang/AST/Decl.h"
#include "clang/Basic/OperatorKinds.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/check/context.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace clang {
class ConceptDecl;
class CXXDestructorDecl;
class CXXMethodDecl;
class CXXRecordDecl;
}  // namespace clang

namespace Carbon::Check {

// Creates a namespace to use as a semantic parent for exported C++ entities.
// This is used for the root `Carbon` namespace, the package namespaces within
// it, and any nested namespaces within those packages. Does not register the
// namespace as corresponding to any particular Carbon entity.
auto CreateSemanticNamespace(Context& context,
                             clang::DeclContext* parent_context,
                             clang::IdentifierInfo* identifier)
    -> clang::NamespaceDecl*;

// Exports a Carbon namespace into C++ as a semantic sub-namespace of
// `parent_context` (used as the parent `DeclContext` of exported Carbon
// entities), or returns the existing namespace if already exported in this C++
// domain.
auto ExportNamespaceToCpp(Context& context, clang::DeclContext* parent_context,
                          clang::IdentifierInfo* identifier)
    -> clang::NamespaceDecl*;

// Exports a Carbon namespace into C++ as a per-file lookup-only
// `NamespaceDecl`, or returns the C++ declaration context if it was imported
// from C++. Lookup-only namespaces are only used for C++ name lookup in the
// current Carbon file, and are never the parent `DeclContext` of anything
// other than child lookup-only namespaces, so that references to Carbon
// entities are mangled consistently.
auto ExportLookupNamespaceToCpp(Context& context, SemIR::LocId loc_id,
                                SemIR::NameScopeId name_scope_id)
    -> clang::DeclContext*;

// Exports a Carbon name scope into C++ as a namespace or class, or returns the
// C++ namespace or class declaration that it was imported from.
//
// If the name scope has already been exported, returns the existing context.
// Otherwise, creates a new C++ declaration context and returns it. Returns
// nullptr if the name scope could not be exported and an error was diagnosed,
// unless `diagnose` is false. The definition of a class has started then, so
// that Clang can add members to it, but the class can be incomplete.
auto ExportNameScopeToCpp(
    Context& context, SemIR::LocId loc_id, SemIR::NameScopeId name_scope_id,
    SemIR::SpecificId scope_specific_id = SemIR::SpecificId::None,
    bool diagnose = true) -> clang::DeclContext*;

// Exports a Carbon class into C++ as a class, or returns the C++ tag type that
// the class was imported from.
//
// If the class has already been exported, returns the existing C++ class.
// Otherwise, creates a new C++ class and returns it. Returns nullptr if the
// class could not be exported and an error was diagnosed, unless `diagnose` is
// false.
auto ExportClassToCpp(Context& context, SemIR::ClassType class_type,
                      bool diagnose = true) -> clang::TagDecl*;

// Exports a dynamic Carbon class with a foreign (C++) vtable into C++ as a
// class, and completes its definition.
auto ExportAndCompleteClassToCpp(Context& context, SemIR::ClassType class_type)
    -> clang::TagDecl*;

// Exports a parameterized Carbon class into C++ as a templated class.
//
// If the parameterized class has already been exported, returns the existing
// C++ class template.  Otherwise, creates a new C++ class template and
// returns it. Returns nullptr if the class could not be exported and an
// error was diagnosed, unless `diagnose` is false.
auto ExportParameterizedClassToCpp(
    Context& context, SemIR::ParameterizedClassType param_class_type,
    bool diagnose = true) -> clang::ClassTemplateDecl*;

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

// Adds the padding at the end of a Carbon class to its C++ class, after all
// members, as unnamed bit-fields. In C++, that is no member, so initialization
// doesn't see it, but it is data, so no member of another class is placed
// there. So all `sizeof` bytes of an object belong to it, and either language
// can write them. The type traits don't see it either, with one exception: a
// class without fields over a C++ class with tail padding has no standard
// layout.
//
// A class that is empty in C++ stays empty. The bytes of a union, a choice and
// an adapter are exported by `ExportObjectBytesToCpp`.
auto ExportTailPaddingToCpp(Context& context,
                            const SemIR::ClassType& class_type,
                            clang::CXXRecordDecl* class_decl) -> void;

// Adds a private member that covers the whole object to the C++ class of a
// choice, and of an adapter for which `IsTriviallyCopyableIgnoringCopyImpls` is
// true. Neither has Carbon fields that C++ can see, and Clang doesn't copy or
// pass the bytes of a class without members. A union gets such a member if its
// fields don't cover its tail padding, which C++ could otherwise use for
// something else.
auto ExportObjectBytesToCpp(Context& context, SemIR::TypeId class_type_id,
                            clang::CXXRecordDecl* class_decl) -> void;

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
auto GetOrExportFunctionToCpp(
    Context& context, SemIR::LocId loc_id, SemIR::FunctionId function_id,
    SemIR::SpecificId scope_specific_id = SemIR::SpecificId::None)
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

// Tells Clang that the C++ class has a user-declared constructor if the Carbon
// class has a constructor, and whether it has a copy constructor. The
// constructors are only exported when C++ looks for one, but Clang asks the
// class itself whether it is an aggregate, and whether it has an implicit
// default constructor or an implicit copy constructor.
auto DeclareUserDeclaredConstructorsInCpp(Context& context,
                                          clang::CXXRecordDecl* record_decl,
                                          const SemIR::ClassType& class_type)
    -> void;

// Defines an virtual function that was previously exported to C++ with
// ExportVirtualFunctionDeclToCpp.
auto DefineExportedVirtualFunction(Context& context, SemIR::LocId loc_id,
                                   SemIR::FunctionId callee_function_id,
                                   clang::CXXMethodDecl* method_decl) -> void;

// Declares the vtable entry for calls from Carbon of a virtual function that
// `class_decl`, a class with a Carbon root, introduces. It follows the entry of
// the C++ method.
//
// TODO: Define it, as a call of the C++ method. Until then, a call from Carbon
// stops the program if C++ made the object.
auto DeclareCarbonVtableEntry(Context& context, SemIR::FunctionId function_id,
                              clang::CXXRecordDecl* class_decl)
    -> clang::CXXMethodDecl*;

// Returns whether `method` was declared by `DeclareCarbonVtableEntry`.
auto IsCarbonVtableEntry(const clang::CXXMethodDecl* method) -> bool;

// Defines the function that the vtables of Carbon classes have as the entry for
// calls from C++ of a virtual function that `class_decl` introduces. It calls
// the entry for calls from Carbon.
auto DefineCppVtableEntry(Context& context, SemIR::FunctionId function_id,
                          clang::CXXRecordDecl* class_decl) -> void;

// Creates a C++ function template specialization for a generic Carbon
// function.
//
// Returns true if a specialization was added, false otherwise.
auto ExportFunctionSpecializationToCpp(
    Context& context, clang::FunctionTemplateDecl* function_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool;

// Exports the Carbon facet type `facet_type_const_id`, named by `inst_id`, to
// C++20 as a concept `identifier<T>` in `decl_context`, satisfied when `T`
// implements the facet type. Returns nullptr if it cannot be exported there.
auto ExportFacetTypeAsConceptToCpp(Context& context, SemIR::InstId inst_id,
                                   SemIR::ConstantId facet_type_const_id,
                                   clang::DeclContext* decl_context,
                                   clang::IdentifierInfo* identifier)
    -> clang::ConceptDecl*;

// If `helper_decl` is the helper of an exported concept, defines its
// specialization for `template_args` and returns true.
auto ExportConceptCheckToCpp(
    Context& context, clang::FunctionTemplateDecl* helper_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool;

// Returns true if the exported C++ record for the given class must be
// genuinely trivially copyable: a plain concrete class — no base, no virtual
// members, not abstract (`HasTrivialClassShapeForExport`) — whose destroy is
// trivial per the destroy machinery's own classification
// (`IsTriviallyDestructible`, check/custom_witness.cpp; nested class fields
// pass the same shape gate). A qualifying class is exported WITHOUT a
// destructor, so Clang's implicitly-declared special members stay trivial and
// `__is_trivially_copyable` computes true. Everything else keeps the
// thunk-bodied destructor. This is a use of the class at `loc_id`: a
// `Core.DestroyImpl` impl that follows and changes the answer is an error.
auto IsTriviallyCopyableForExport(Context& context, SemIR::LocId loc_id,
                                  const SemIR::Class& class_info,
                                  SemIR::ClassType class_type) -> bool;

// Declares the C++ destructor of an exported Carbon class.
auto DeclareExportedDestructor(Context& context, const SemIR::Class& class_info,
                               clang::CXXRecordDecl* record_decl)
    -> clang::CXXDestructorDecl*;

// Defines a destructor that `DeclareExportedDestructor` returned. This asks for
// the destructors of the fields, so every class around has to be complete.
//
// The destructor runs the class's own `Core.DestroyImpl.Op`. As with any C++
// destructor, C++ then destroys the fields and base of the class.
auto DefineExportedDestructor(Context& context,
                              clang::CXXDestructorDecl* cpp_destructor_decl)
    -> void;

// Export a Carbon variable into C++.
//
// Returns nullptr if the variable could not be exported an an error was
// diagnosed.
auto ExportVarToCpp(Context& context, SemIR::InstId inst_id,
                    SemIR::VarStorage var_storage) -> clang::VarDecl*;

// The function that an `impl` has for a C++ operator.
struct ExportedOperator {
  clang::OverloadedOperatorKind kind;
  SemIR::FunctionType fn_type;

  // The member of the `Core` interface, and the scope of the `impl`. The
  // generated functions get their names from these, because the function can be
  // from elsewhere: other `impl`s or other members can have an alias for it.
  SemIR::NameId member_name_id;
  SemIR::NameScopeId impl_scope_id;

  // The C++ class that has the operator as a member.
  clang::CXXRecordDecl* record_decl;

  // Whether this replaces another member that has the same C++ signature.
  bool is_replacement = false;
};

// The operands of an exported operator without `self`.
struct ExportedOperatorOperands {
  // The canonical unqualified types of the C++ parameters.
  llvm::SmallVector<clang::QualType, 1> cpp_types;
  // Whether the Carbon type of an operand is `const`.
  bool has_const;
};

// Returns the type of the C++ parameter for an operand that an exported
// operator takes as a value, or a null type if there is none. An object of a
// class is passed as `const T&`, so that it need not be copyable and is not
// copied.
auto MapToCppOperandType(Context& context, SemIR::TypeId type_id, bool diagnose)
    -> clang::QualType;

// Returns the operands of an exported operator, or `nullopt` if the type of one
// or that of the result has no C++ type. That is no error.
auto MapOperatorOperandsToCpp(Context& context, SemIR::LocId loc_id,
                              const ExportedOperator& op)
    -> std::optional<ExportedOperatorOperands>;

// Declares the C++ function of an operator. Returns nullptr if an error occurs.
auto ExportOperatorFunctionToCpp(Context& context, SemIR::LocId loc_id,
                                 const ExportedOperator& op)
    -> clang::FunctionDecl*;

// Defines a function that `ExportOperatorFunctionToCpp` returned. It calls the
// Carbon function. This needs the complete type of the result.
auto DefineExportedOperatorFunction(Context& context, SemIR::LocId loc_id,
                                    const ExportedOperator& op,
                                    clang::FunctionDecl* function_decl) -> void;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_
