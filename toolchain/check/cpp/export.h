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
#include "toolchain/check/pattern.h"
#include "toolchain/sem_ir/ids.h"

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
// unless `diagnose` is false. A class is completed here, and errors from that
// are always diagnosed.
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
// false. Errors from completing an enclosing class are always diagnosed.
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
// error was diagnosed, unless `diagnose` is false. Errors from completing an
// enclosing class are always diagnosed.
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
// choice, and of an adapter whose objects can be copied as bytes. Neither has
// Carbon fields that C++ can see, and Clang doesn't copy or pass the bytes of a
// class without members. A union gets such a member if its fields don't cover
// its tail padding, which C++ could otherwise use for something else.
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

// A Carbon function and how to export it to C++ as a function that is not a
// template.
struct FunctionInfo {
  struct Param {
    // Construct a `Param`. The `type_id` will be set to the parameter pattern's
    // expected scrutinee type (in `specific_id`, if it is not `None`).
    Param(Context& context, SemIR::InstId param_pattern_inst_id,
          SemIR::SpecificId specific_id,
          SemIR::ConstantId default_value_const_id);

    // The parameter's pattern type.
    SemIR::InstId pattern_inst_id;

    // Type of the parameter's scrutinee.
    SemIR::TypeId type_id;

    // Kind of the parameter pattern.
    ParamPatternKind kind;

    // ConstantId for a default value for the pattern, if specified, or `None`
    // if the parameter pattern has no default value.
    SemIR::ConstantId default_value_const_id;
  };

  explicit FunctionInfo(Context& context, SemIR::FunctionId function_id,
                        SemIR::SpecificId specific_id,
                        SemIR::SpecificId scope_specific_id,
                        const SemIR::Function& function,
                        clang::DeclContext* decl_context,
                        bool export_as_constructor);

  // Get the `StorageClass` to use for `CXXMethodDecl`s.
  auto GetStorageClass() const -> clang::StorageClass {
    if (self_param) {
      return clang::SC_None;
    } else {
      return clang::SC_Static;
    }
  }

  // Get the `self` param type, or `None` if the function does not have
  // a `self` param.
  auto GetSelfTypeId() const -> SemIR::TypeId {
    if (self_param) {
      return self_param->type_id;
    }
    return SemIR::TypeId::None;
  }

  // Get the identifier that names this function. Only functions declared in
  // Carbon are exported, and a Carbon declaration always names its function
  // with an identifier.
  auto GetIdentifier(Context& context) const -> clang::IdentifierInfo*;

  // Get the clang::DeclarationName of this function's C++ counterpart.
  auto GetCppName(Context& context) const -> clang::DeclarationName;

  SemIR::FunctionId function_id;
  SemIR::SpecificId specific_id;
  SemIR::SpecificId scope_specific_id;
  const SemIR::Function& function;

  // Parent scope in the C++ AST where a C++ thunk for this function can
  // be created. If the function is a method or constructor, this will be a
  // `CXXRecordDecl`.
  clang::DeclContext* decl_context;

  // For each of the function's explicit parameters, the expected scrutinee type
  // and whether the parameter is a reference.
  llvm::SmallVector<Param> explicit_params;

  // Return type of the function.
  SemIR::TypeId return_type_id;

  // For methods, the type of `self` and whether it is a reference. If
  // the function does not have a `self` parameter, this is `nullopt`.
  std::optional<Param> self_param;

  // Whether this function should be exported as a C++ constructor.
  bool export_as_constructor;

  // If non-`OO_None`, export this function as the corresponding C++ member
  // operator method.
  clang::OverloadedOperatorKind operator_kind = clang::OO_None;

  // The name and parent scope of the generated Carbon thunk, which its mangled
  // name is built from. These are the function's own by default.
  SemIR::NameId thunk_name_id;
  SemIR::NameScopeId thunk_parent_scope_id;
};

// Converts the type of a parameter of an exported operator to the parameter
// type that should be exposed to C++ callers. A class value operand is passed
// as `const T&`, so that it need not be copyable and is not copied.
auto MapToCppOperatorParamType(Context& context, SemIR::LocId loc_id,
                               const FunctionInfo::Param& param,
                               bool diagnose = true) -> clang::QualType;

// Creates a `clang::FunctionDecl` that calls the Carbon function in `target`.
//
// Returns nullptr if an error occurs.
auto ExportNonGenericFunctionToCpp(Context& context, SemIR::LocId loc_id,
                                   const FunctionInfo& target)
    -> clang::FunctionDecl*;

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_CPP_EXPORT_H_
