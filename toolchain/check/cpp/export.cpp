// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/export.h"

#include <algorithm>
#include <optional>

#include "clang/AST/APValue.h"
#include "clang/AST/ASTConsumer.h"
#include "clang/AST/CXXInheritance.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/Expr.h"
#include "clang/Lex/Preprocessor.h"
#include "clang/Sema/EnterExpressionEvaluationContext.h"
#include "clang/Sema/Lookup.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"
#include "llvm/Support/Casting.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/class.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/access.h"
#include "toolchain/check/cpp/constant.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/thunk.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/function.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/thunk.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/declared_facet_type.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/mangler.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/typed_insts.h"
#include "toolchain/sem_ir/vtable.h"

namespace Carbon::Check {

// If the given name scope was produced by importing a C++ declaration or has
// already been exported to C++, return the corresponding Clang decl context.
static auto GetClangDeclContextForScope(Context& context,
                                        SemIR::NameScopeId scope_id)
    -> clang::DeclContext* {
  if (!scope_id.has_value()) {
    return nullptr;
  }
  auto& scope = context.name_scopes().Get(scope_id);
  auto clang_decl_context_id = scope.clang_decl_context_id();
  if (!clang_decl_context_id.has_value()) {
    return nullptr;
  }
  auto* decl = context.clang_decls().Get(clang_decl_context_id).decl();
  return cast<clang::DeclContext>(decl);
}

// Add the same fingerprint that ends the private Carbon symbol to the C++
// name used as part of a template argument.
static auto AddPrivateAbiTag(Context& context, clang::NamedDecl* clang_decl,
                             const std::string& fingerprint) -> void {
  // A tag is an identifier, so it can't start with a digit.
  std::string tag_name = "private" + fingerprint;
  llvm::StringRef tag = tag_name;
  clang_decl->addAttr(clang::AbiTagAttr::CreateImplicit(context.ast_context(),
                                                        &tag, /*TagsSize=*/1));
}

// Adds an ABI tag to `clang_decl`, which declares `entity` in C++, if `entity`
// is private to its library. Clang mangles the name of `clang_decl` into the
// names of C++ templates and functions that use it, and another library can
// have an entity of the same name.
static auto AddAbiTagIfPrivate(Context& context,
                               const SemIR::EntityWithParamsBase& entity,
                               clang::NamedDecl* clang_decl) -> void {
  if (clang_decl->getDeclContext()->isRecord() ||
      !context.name_scopes().GetPrivateLibrary(entity.name_id,
                                               entity.parent_scope_id,
                                               entity.first_owning_decl_id)) {
    // The name of a member contains the class, which has the tag.
    return;
  }
  // TODO: Making the mangler is expensive, we should cache and reuse it.
  SemIR::Mangler mangler(context.sem_ir(), context.total_ir_count(),
                         context.mangle_string_fingerprint());
  AddPrivateAbiTag(context, clang_decl,
                   mangler.MangleDeclFingerprint(entity.first_decl_id()));
}

// The `operator_kind` of the helper of a concept in `ExportedDeclStore`.
static constexpr int32_t ConceptHelperKind = -1;

static auto GetExportedEntity(Context& context, SemIR::InstId inst_id,
                              int32_t operator_kind)
    -> SemIR::ExportedDeclStore::Entity {
  auto [file, canonical_inst_id] =
      SemIR::GetCanonicalFileAndInstId(&context.sem_ir(), inst_id);
  return {.file = file,
          .inst_id = canonical_inst_id,
          .operator_kind = operator_kind};
}

auto AddExportedDecl(Context& context, SemIR::InstId inst_id,
                     clang::Decl* decl, int32_t operator_kind) -> void {
  if (auto* exported = context.cpp_context()->domain().exported_decls()) {
    exported->Add(GetExportedEntity(context, inst_id, operator_kind),
                  decl->getCanonicalDecl());
  }
}

static auto GetExportedFunctionKey(Context& context,
                                   clang::FunctionDecl* clang_function_decl)
    -> SemIR::ClangDeclKey;

// Maps `decl`, which another file made for the entity that `inst_id` declares,
// to `inst_id` in this file.
static auto MapExportedDecl(Context& context, SemIR::InstId inst_id,
                            clang::Decl* decl,
                            SemIR::InstId var_storage_inst_id =
                                SemIR::InstId::None) -> SemIR::ClangDeclId {
  auto* function_decl = dyn_cast<clang::FunctionDecl>(decl);
  auto* method_decl = dyn_cast<clang::CXXMethodDecl>(decl);
  auto key =
      method_decl && method_decl->isVirtual()
          ? SemIR::ClangDeclKey::ForFunctionDecl(
                method_decl, MakeVirtualFunctionSignature(context, method_decl))
      : function_decl ? GetExportedFunctionKey(context, function_decl)
                      : SemIR::ClangDeclKey::ForNonFunctionDecl(decl);
  auto clang_decl_id =
      context.clang_decls().Add({.key = key,
                                 .inst_id = inst_id,
                                 .var_storage_inst_id = var_storage_inst_id});
  if (auto class_decl = context.insts().TryGetAs<SemIR::ClassDecl>(inst_id);
      class_decl && isa<clang::TagDecl>(decl)) {
    const auto& class_info = context.classes().Get(class_decl->class_id);
    if (class_info.scope_id.has_value()) {
      context.name_scopes()
          .Get(class_info.scope_id)
          .set_clang_decl_context_id(clang_decl_id, /*is_cpp_scope=*/false);
    }
  }
  return clang_decl_id;
}

// Returns the C++ declaration of the Carbon entity that `inst_id` declares, if
// this file or another one exported it.
static auto FindExportedDecl(Context& context, SemIR::InstId inst_id,
                             SemIR::InstId var_storage_inst_id =
                                 SemIR::InstId::None)
    -> const SemIR::ClangDecl* {
  if (const auto* clang_decl = context.clang_decls().Lookup(inst_id)) {
    return clang_decl;
  }
  auto* exported = context.cpp_context()->domain().exported_decls();
  if (!exported) {
    return nullptr;
  }
  auto* decl =
      exported->Lookup(GetExportedEntity(context, inst_id, clang::OO_None));
  if (!decl) {
    return nullptr;
  }
  return &context.clang_decls().Get(
      MapExportedDecl(context, inst_id, decl, var_storage_inst_id));
}

// Exports a Carbon class into C++ as a class in the given `decl_context`.
//
// This does not check for an existing export of the class, nor does it add
// the class to `clang_decls()`.
//
// Returns nullptr if the class could not be exported and an error was
// diagnosed.
static auto ExportClassToCppInDeclContext(Context& context,
                                          clang::DeclContext* decl_context,
                                          const SemIR::Class& class_info,
                                          const SemIR::SpecificId specific_id)
    -> clang::TagDecl* {
  SemIR::LocId loc_id(class_info.first_decl_id());

  if (specific_id.has_value()) {
    context.TODO(loc_id, "interop with specific class");
    return nullptr;
  }

  auto* identifier_info = GetClangIdentifierInfo(context, class_info.name_id);
  CARBON_CHECK(identifier_info, "non-identifier class name {0}",
               class_info.name_id);

  auto clang_loc = GetCppLocation(context, loc_id);
  // A Carbon `union` is a genuine C++ union (docs/design/unions.md, "Exporting
  // Carbon unions to C++"): Carbon stays the layout authority through
  // `ReadOnlyASTSource::layoutRecordType`, which supplies the union's size,
  // alignment and an offset of zero for every field.
  auto tag_kind = class_info.is_union ? clang::TagTypeKind::Union
                                      : clang::TagTypeKind::Class;
  auto* record_decl = clang::CXXRecordDecl::Create(
      context.ast_context(), tag_kind, decl_context, clang_loc, clang_loc,
      identifier_info);
  // If this is a member class, set its access.
  if (isa<clang::CXXRecordDecl>(decl_context)) {
    // TODO: Map Carbon access to C++ access.
    record_decl->setAccess(clang::AS_public);
  }

  AddAbiTagIfPrivate(context, class_info, record_decl);

  decl_context->addHiddenDecl(record_decl);
  record_decl->setHasExternalLexicalStorage();
  record_decl->setHasExternalVisibleStorage();

  return record_decl;
}

auto CreateSemanticNamespace(Context& context,
                             clang::DeclContext* parent_context,
                             clang::IdentifierInfo* identifier)
    -> clang::NamespaceDecl* {
  // TODO: Provide a source location.
  auto* namespace_decl = clang::NamespaceDecl::Create(
      context.ast_context(), parent_context, /*Inline=*/false,
      clang::SourceLocation(), clang::SourceLocation(), identifier,
      /*PrevDecl=*/nullptr, /*Nested=*/false);
  // This declaration should never be made visible to name lookups. Clear its
  // set of associated identifier namespaces, which indicates that it should not
  // be found by any kind of lookup.
  namespace_decl->clearIdentifierNamespace();
  parent_context->addHiddenDecl(namespace_decl);
  // Argument-dependent lookup finds the operators of the classes in it.
  namespace_decl->setHasExternalVisibleStorage();
  return namespace_decl;
}

auto ExportNamespaceToCpp(Context& context, clang::DeclContext* parent_context,
                          clang::IdentifierInfo* identifier)
    -> clang::NamespaceDecl* {
  auto& namespaces = context.cpp_context()->domain().semantic_namespaces();
  auto result = namespaces.Insert(std::pair{parent_context, identifier}, [&] {
    return CreateSemanticNamespace(context, parent_context, identifier);
  });
  return result.value();
}

auto ExportLookupNamespaceToCpp(Context& context, SemIR::LocId loc_id,
                                SemIR::NameScopeId name_scope_id)
    -> clang::DeclContext* {
  auto& lookup_namespaces = context.cpp_context()->lookup_namespaces();
  llvm::SmallVector<SemIR::NameScopeId> name_scope_ids_to_create;

  // Collect all the enclosing Carbon namespaces that don't have a corresponding
  // C++ namespace.
  clang::DeclContext* decl_context = nullptr;
  while (true) {
    if (auto lookup = lookup_namespaces.Lookup(name_scope_id)) {
      decl_context = lookup.value();
      break;
    }

    const auto& name_scope = context.name_scopes().Get(name_scope_id);
    if (name_scope.is_cpp_scope()) {
      decl_context = GetClangDeclContextForScope(context, name_scope_id);
      CARBON_CHECK(decl_context);
      break;
    }

    CARBON_CHECK(context.name_scopes().InstIs<SemIR::Namespace>(name_scope_id),
                 "Parent of namespace is non-namespace {0}",
                 context.name_scopes().GetInstIfValid(name_scope_id).second);

    name_scope_ids_to_create.push_back(name_scope_id);
    name_scope_id = name_scope.parent_scope_id();
    CARBON_CHECK(
        name_scope_id.has_value(),
        "Reached the top level without finding a scope mapped into C++");
  }

  // Build each new lookup namespace, from the outermost one inwards. The
  // enclosing namespaces aren't necessary semantically, but they allow Clang to
  // produce diagnostics that match the way we want the contents of namespace
  // `Carbon` to be named.
  for (auto name_scope_id : llvm::reverse(name_scope_ids_to_create)) {
    const auto& name_scope = context.name_scopes().Get(name_scope_id);

    auto* identifier_info =
        GetClangIdentifierInfo(context, name_scope.name_id());
    if (!identifier_info) {
      // TODO: Handle keyword package names like `Cpp` and `Core`. These can
      // be named from C++ via an alias.
      context.TODO(loc_id, "interop with non-identifier package name");
      return nullptr;
    }

    // TODO: Provide a source location.
    auto* namespace_decl = clang::NamespaceDecl::Create(
        context.ast_context(), decl_context, /*Inline=*/false,
        clang::SourceLocation(), clang::SourceLocation(), identifier_info,
        /*PrevDecl=*/nullptr, /*Nested=*/false);

    // Add the declaration to the enclosing scope. We are providing lookup
    // results in that enclosing scope, so don't add it to Clang's name lookup
    // table.
    decl_context->addHiddenDecl(namespace_decl);

    // Notify Clang that we are providing lookup results in the new namespace
    // too.
    namespace_decl->setHasExternalVisibleStorage();

    auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(namespace_decl);
    context.clang_decls().Add({.key = key, .inst_id = name_scope.inst_id()});
    lookup_namespaces.Insert(name_scope_id, namespace_decl);

    decl_context = namespace_decl;
  }

  return decl_context;
}

static auto GetClassTypeInstId(Context& context, SemIR::ClassId class_id,
                               SemIR::SpecificId specific_id)
    -> SemIR::TypeInstId {
  auto type_id = GetClassType(context, class_id, specific_id);
  return context.types().GetTypeInstId(type_id);
}

// Creates a `clang::ClassTemplateSpecializationDecl`, and registers it
// with the `ClassTemplateDecl` and `clang_decls`.
static auto CreateClassTemplateSpecializationDecl(
    Context& context, clang::ClassTemplateDecl* class_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args,
    SemIR::ClassId class_id, SemIR::SpecificId specific_id)
    -> clang::ClassTemplateSpecializationDecl* {
  CARBON_CHECK(specific_id.has_value());
  auto* class_template_specialization_decl =
      clang::ClassTemplateSpecializationDecl::Create(
          context.ast_context(),
          class_template_decl->getTemplatedDecl()->getTagKind(),
          class_template_decl->getDeclContext(),
          class_template_decl->getTemplatedDecl()->getBeginLoc(),
          class_template_decl->getLocation(), class_template_decl,
          template_args,
          /*StrictPackMatch=*/false,
          /*PrevDecl=*/nullptr);
  class_template_decl->AddSpecialization(
      class_template_specialization_decl,
      /*InsertPos=*/llvm::FoldingSetInsertToken());
  class_template_specialization_decl->setHasExternalLexicalStorage();
  class_template_specialization_decl->setHasExternalVisibleStorage();

  // Ensure the specialized `ClassType` constant exists for read-only lookups
  // via `SemIR::GetClassSpecializationConstantId`.
  auto class_type_id = GetClassType(context, class_id, specific_id);
  CARBON_CHECK(
      context.types().GetAs<SemIR::ClassType>(class_type_id).specific_id ==
      specific_id);

  // Create and store the `ClangDecl`.
  const auto& class_info = context.classes().Get(class_id);
  auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(
      class_template_specialization_decl);
  context.clang_decls().Add({.key = key,
                             .inst_id = class_info.first_decl_id(),
                             .specific_id = specific_id});

  return class_template_specialization_decl;
}

// Returns whether a generic binding of this type exports as a C++ non-type
// template parameter: `bool`, or an integer type that maps to a C++ one.
static auto IsNonTypeTemplateParamType(Context& context, SemIR::TypeId type_id)
    -> bool {
  if (context.types().Is<SemIR::BoolType>(type_id)) {
    return true;
  }
  auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
  if (!class_type) {
    return false;
  }
  auto info = SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *class_type);
  switch (info.kind) {
    case SemIR::RecognizedTypeInfo::Numeric:
      return info.numeric.kind != SemIR::NumericTypeLiteralInfo::Float;
    case SemIR::RecognizedTypeInfo::CppLong32:
    case SemIR::RecognizedTypeInfo::CppLong64:
    case SemIR::RecognizedTypeInfo::CppULong32:
    case SemIR::RecognizedTypeInfo::CppULong64:
    case SemIR::RecognizedTypeInfo::CppLongLong64:
    case SemIR::RecognizedTypeInfo::CppULongLong64:
      return true;
    default:
      return false;
  }
}

// Export the bindings in a generic as a `clang::TemplateParameterList`.
static auto ExportGenericBindings(Context& context, SemIR::LocId loc_id,
                                  SemIR::GenericId generic_id,
                                  clang::DeclContext* decl_context,
                                  bool diagnose = true)
    -> clang::TemplateParameterList* {
  auto clang_loc = GetCppLocation(context, loc_id);

  const auto& generic = context.generics().Get(generic_id);
  auto bindings = context.inst_blocks().Get(generic.bindings_id);
  llvm::SmallVector<clang::NamedDecl*> template_param_decls;

  // Create a `clang::TemplateTypeParmDecl` for each type binding, and a
  // `clang::NonTypeTemplateParmDecl` for each binding of integer type.
  //
  // TODO: handle the case where the generic is within an enclosing generic,
  // and only include the bindings introduced in the inner generic here. See
  // `fail_todo_enclosing_generic.carbon`.
  llvm::SmallVector<SemIR::InstId> binding_const_ids;
  for (auto [pos, generic_binding_id] : llvm::enumerate(bindings)) {
    auto binding_inst_id =
        context.constant_values().GetConstantInstId(generic_binding_id);
    auto symbolic_binding =
        context.insts().GetAs<SemIR::SymbolicBinding>(binding_inst_id);

    const auto& entity_name =
        context.entity_names().Get(symbolic_binding.entity_name_id);

    auto* param_ident = GetClangIdentifierInfo(context, entity_name.name_id);
    CARBON_CHECK(param_ident, "non-identifier param name {0}",
                 entity_name.name_id);

    clang::NamedDecl* param_decl = nullptr;
    if (context.types().Is<SemIR::FacetType>(symbolic_binding.type_id)) {
      param_decl = clang::TemplateTypeParmDecl::Create(
          context.ast_context(), decl_context, /*KeyLoc=*/clang_loc,
          /*NameLoc=*/clang_loc, /*D=*/0, /*P=*/pos, param_ident,
          /*Typename=*/true, /*ParameterPack=*/false);
    } else {
      clang::QualType cpp_type;
      if (IsNonTypeTemplateParamType(context, symbolic_binding.type_id)) {
        cpp_type = MapToCppType(context, symbolic_binding.type_id, diagnose);
      }
      if (cpp_type.isNull()) {
        if (diagnose) {
          context.TODO(loc_id, "binding maps to a non-type template parameter");
        }
        return nullptr;
      }
      param_decl = clang::NonTypeTemplateParmDecl::Create(
          context.ast_context(), decl_context, /*StartLoc=*/clang_loc,
          /*IdLoc=*/clang_loc, /*D=*/0, /*P=*/pos, param_ident, cpp_type,
          /*ParameterPack=*/false,
          context.ast_context().getTrivialTypeSourceInfo(cpp_type, clang_loc));
    }
    template_param_decls.push_back(param_decl);
    binding_const_ids.push_back(binding_inst_id);
  }

  // Map each binding to its template parameter once all of them succeeded.
  for (auto [param_decl, binding_inst_id] :
       llvm::zip(template_param_decls, binding_const_ids)) {
    auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(param_decl);
    context.clang_decls().Add({.key = key, .inst_id = binding_inst_id});
  }

  return clang::TemplateParameterList::Create(context.ast_context(),
                                              /*TemplateLoc=*/clang_loc,
                                              /*LAngleLoc=*/clang_loc,
                                              template_param_decls,
                                              /*RAngleLoc=*/clang_loc,
                                              /*RequiresClause=*/nullptr);
}

static auto SetCppClassMemberAccess(const SemIR::NameScope& class_scope,
                                    SemIR::NameId member_name_id,
                                    clang::Decl* member) -> void {
  auto entry_id = class_scope.Lookup(member_name_id);
  CARBON_CHECK(entry_id.has_value());
  const auto& entry = class_scope.GetEntry(*entry_id);
  member->setAccess(MapToCppAccess(entry.result.access_kind()));
}

static auto ExportParameterizedClassToCppInDeclContext(
    Context& context, clang::DeclContext* decl_context, SemIR::ClassId class_id,
    bool diagnose) -> clang::ClassTemplateDecl* {
  // Use existing export if possible.
  const auto& class_info = context.classes().Get(class_id);
  auto decl_id = class_info.first_decl_id();
  if (const auto* clang_decl = FindExportedDecl(context, decl_id)) {
    return cast<clang::ClassTemplateDecl>(clang_decl->decl());
  }

  SemIR::LocId loc_id(decl_id);
  auto* template_param_list = ExportGenericBindings(
      context, loc_id, class_info.generic_id, decl_context, diagnose);
  if (!template_param_list) {
    return nullptr;
  }

  auto clang_loc = GetCppLocation(context, loc_id);
  auto* record_decl = ExportClassToCppInDeclContext(
      context, decl_context, class_info, SemIR::SpecificId::None);
  auto* class_template_decl = clang::ClassTemplateDecl::Create(
      context.ast_context(), decl_context,
      /*L=*/clang_loc, record_decl->getDeclName(), template_param_list,
      record_decl);
  if (isa<clang::CXXRecordDecl>(decl_context)) {
    SetCppClassMemberAccess(
        context.name_scopes().Get(class_info.parent_scope_id),
        class_info.name_id, class_template_decl);
  }

  auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(
      cast<clang::Decl>(class_template_decl));
  context.clang_decls().Add({.key = key, .inst_id = decl_id});
  AddExportedDecl(context, decl_id, class_template_decl);

  return class_template_decl;
}

// Look up the `ClassTemplateSpecializationDecl` corresponding to `class_type`,
// which must be a specific of a parameterized class. Returns nullptr if this
// class specific has not been exported.
static auto GetExistingExportedClassSpecific(Context& context,
                                             SemIR::ClassType class_type)
    -> clang::ClassTemplateSpecializationDecl* {
  const auto& class_info = context.classes().Get(class_type.class_id);
  if (const auto* clang_decl = context.clang_decls().Lookup(
          class_info.first_decl_id(), class_type.specific_id)) {
    return cast<clang::ClassTemplateSpecializationDecl>(clang_decl->decl());
  }
  return nullptr;
}

// Exports a specific Carbon class into C++ as a template class specialization.
//
// If the specific class has already been exported, returns the existing C++
// decl.  Otherwise, creates a new C++ class template specialization and
// returns it. Returns nullptr if the class could not be exported and an error
// was diagnosed, unless `diagnose` is false.
static auto ExportClassSpecificToCpp(
    Context& context, clang::ClassTemplateDecl* class_template_decl,
    SemIR::LocId loc_id, SemIR::ClassType class_type, bool diagnose)
    -> clang::ClassTemplateSpecializationDecl* {
  CARBON_CHECK(class_type.specific_id.has_value());

  // Use existing export if possible.
  if (auto* decl = GetExistingExportedClassSpecific(context, class_type)) {
    return decl;
  }

  llvm::SmallVector<clang::TemplateArgument> template_args;
  const auto specific = context.specifics().Get(class_type.specific_id);
  auto specific_args = context.inst_blocks().Get(specific.args_id);
  for (auto specific_arg_inst_id : specific_args) {
    // A non-type argument becomes an integral template argument of the C++
    // type its binding maps to.
    auto arg_type_id = context.insts().Get(specific_arg_inst_id).type_id();
    if (IsNonTypeTemplateParamType(context, arg_type_id)) {
      auto cpp_type = MapToCppType(context, arg_type_id, diagnose);
      std::optional<clang::APValue> value;
      if (!cpp_type.isNull()) {
        value = MapConstantToAPValue(context, specific_arg_inst_id, cpp_type);
      }
      // A symbolic argument, such as `M` in a generic function's parameter
      // type `Buf(M)*`, has no value to map.
      if (!value || !value->isInt()) {
        if (diagnose) {
          context.TODO(loc_id, "failed to map specific value arg to C++");
        }
        return nullptr;
      }
      template_args.push_back(clang::TemplateArgument(context.ast_context(),
                                                      value->getInt(), cpp_type,
                                                      /*IsDefaulted=*/false));
      continue;
    }

    // Extract the access type from constrained types.
    SemIR::TypeId specific_arg_type_id = SemIR::TypeId::None;
    if (context.types().IsConstrainedFacetType(
            context.insts().GetAttachedType(specific_arg_inst_id))) {
      specific_arg_type_id = GetFacetAccessType(context, specific_arg_inst_id);
    } else {
      specific_arg_type_id =
          context.types().GetTypeIdForTypeInstId(specific_arg_inst_id);
    }

    auto cpp_type = MapToCppType(context, specific_arg_type_id, diagnose);
    if (cpp_type.isNull()) {
      if (diagnose) {
        context.TODO(loc_id, "failed to map specific type arg to C++");
      }
      return nullptr;
    }

    template_args.push_back(cpp_type);
  }

  // Exporting an argument can complete a class that has a field of this type,
  // and so have exported it.
  if (auto* decl = GetExistingExportedClassSpecific(context, class_type)) {
    return decl;
  }
  // Another file can have exported it.
  if (context.cpp_context()->domain().exported_decls()) {
    auto is_same = [&](const clang::TemplateArgument& a,
                       const clang::TemplateArgument& b) {
      const auto& ast_context = context.ast_context();
      return ast_context.getCanonicalTemplateArgument(a).structurallyEquals(
          ast_context.getCanonicalTemplateArgument(b));
    };
    for (auto* decl : class_template_decl->specializations()) {
      if (llvm::equal(decl->getTemplateArgs().asArray(),
                      llvm::ArrayRef<clang::TemplateArgument>(template_args),
                      is_same)) {
        context.clang_decls().Add(
            {.key = SemIR::ClangDeclKey::ForNonFunctionDecl(decl),
             .inst_id =
                 context.classes().Get(class_type.class_id).first_decl_id(),
             .specific_id = class_type.specific_id});
        return decl;
      }
    }
  }
  return CreateClassTemplateSpecializationDecl(
      context, class_template_decl, template_args, class_type.class_id,
      class_type.specific_id);
}

// Returns whether an imported scope is that of the current package. A library
// that the file only imports through others has a scope of its own for it. A
// namespace can have the same name as the package.
static auto IsCurrentPackage(Context& context,
                             const SemIR::NameScope& name_scope) -> bool {
  return name_scope.name_id() ==
             context.name_scopes().Get(SemIR::NameScopeId::Package).name_id() &&
         SemIR::GetCanonicalFileAndInstId(&context.sem_ir(),
                                          name_scope.inst_id())
                 .second == SemIR::Namespace::PackageInstId;
}

auto ExportNameScopeToCpp(Context& context, SemIR::LocId loc_id,
                          SemIR::NameScopeId name_scope_id,
                          SemIR::SpecificId scope_specific_id, bool diagnose)
    -> clang::DeclContext* {
  llvm::SmallVector<SemIR::NameScopeId> name_scope_ids_to_create;

  // Walk through the parent scopes, looking for one that's already mapped into
  // C++. We already mapped the package scope to ::Carbon::<PackageName>, so we
  // must find one.
  clang::DeclContext* decl_context = nullptr;
  while (true) {
    // If this name scope was produced by importing a C++ declaration or has
    // already been exported to C++, return the corresponding Clang declaration.
    if (auto* existing_decl_context =
            GetClangDeclContextForScope(context, name_scope_id)) {
      decl_context = existing_decl_context;
      break;
    }

    // Otherwise, continue to the parent and create a scope for it first.
    name_scope_ids_to_create.push_back(name_scope_id);
    const auto& name_scope = context.name_scopes().Get(name_scope_id);
    if (name_scope.is_imported_package()) {
      if (IsCurrentPackage(context, name_scope)) {
        name_scope_ids_to_create.pop_back();
        name_scope_id = SemIR::NameScopeId::Package;
        continue;
      }
      // Imported packages are exported as sub-namespaces of `::Carbon`, not of
      // the current package's sub-namespace.
      decl_context = context.cpp_context()->domain().carbon_namespace();
      break;
    }
    name_scope_id = name_scope.parent_scope_id();

    // TODO: What should happen if there's an intervening function scope?
    CARBON_CHECK(
        name_scope_id.has_value(),
        "Reached the top level without finding a scope mapped into C++");
  }

  // Create the name scopes in order, starting from the outermost one.
  while (!name_scope_ids_to_create.empty()) {
    name_scope_id = name_scope_ids_to_create.pop_back_val();

    // The scope is added to `decl_context`, and Clang can only add something to
    // a class that has a definition. An existing class can lack one.
    if (auto* record_decl = llvm::dyn_cast<clang::CXXRecordDecl>(decl_context);
        record_decl && !record_decl->hasDefinition()) {
      context.ast_context().getExternalSource()->CompleteType(record_decl);
    }

    // Completing the enclosing class can have exported this scope, for a field.
    if (auto* existing_decl_context =
            GetClangDeclContextForScope(context, name_scope_id)) {
      decl_context = existing_decl_context;
      continue;
    }

    auto& name_scope = context.name_scopes().Get(name_scope_id);
    bool cache_scope_decl_context = true;

    auto inst_id = name_scope.inst_id();
    auto const_inst_id = context.constant_values().GetConstantInstId(inst_id);
    auto type_inst_id =
        context.types().GetTypeInstId(context.insts().Get(inst_id).type_id());
    if (context.insts().Is<SemIR::Namespace>(const_inst_id)) {
      auto* identifier_info =
          GetClangIdentifierInfo(context, name_scope.name_id());
      if (!identifier_info) {
        // TODO: Handle keyword package names like `Cpp` and `Core`. These can
        // be named from C++ via an alias.
        if (diagnose) {
          context.TODO(loc_id, "interop with non-identifier package name");
        }
        return nullptr;
      }

      decl_context =
          ExportNamespaceToCpp(context, decl_context, identifier_info);
    } else if (auto class_type =
                   context.insts().TryGetAs<SemIR::ClassType>(const_inst_id)) {
      const auto& class_info = context.classes().Get(class_type->class_id);
      if (const auto* clang_decl =
              FindExportedDecl(context, class_info.first_decl_id())) {
        decl_context = cast<clang::CXXRecordDecl>(clang_decl->decl());
        continue;
      }
      auto* record_decl = ExportClassToCppInDeclContext(
          context, decl_context, class_info, class_type->specific_id);
      if (!record_decl) {
        return nullptr;
      }
      decl_context = record_decl;
      AddExportedDecl(context, class_info.first_decl_id(), record_decl);
    } else if (auto param_class_type =
                   context.insts().TryGetAs<SemIR::ParameterizedClassType>(
                       type_inst_id)) {
      // Require a specific so that the specialized class can be used for the
      // decl context. The unspecialized template class is only a declaration,
      // not a definition, and can't be used as a decl context.
      if (!scope_specific_id.has_value()) {
        if (diagnose) {
          context.TODO(loc_id, "interop with class nested in generic class");
        }
        return nullptr;
      }

      SemIR::ClassType class_type{
          .type_id = SemIR::TypeType::TypeId,
          .class_id = param_class_type->class_id,
          .specific_id = scope_specific_id,
      };
      if (auto* existing_decl_context =
              GetExistingExportedClassSpecific(context, class_type)) {
        decl_context = existing_decl_context;
      } else {
        auto* class_template_decl = ExportParameterizedClassToCppInDeclContext(
            context, decl_context, class_type.class_id, diagnose);
        if (!class_template_decl) {
          return nullptr;
        }
        decl_context = ExportClassSpecificToCpp(context, class_template_decl,
                                                loc_id, class_type, diagnose);
        if (!decl_context) {
          return nullptr;
        }
      }
      // Do not cache the specialized DeclContext on the unspecialized
      // ParameterizedClassType name scope, as different specializations map to
      // distinct Clang specializations.
      cache_scope_decl_context = false;
    } else {
      if (diagnose) {
        context.TODO(loc_id, "non-class non-namespace name scope");
      }
      return nullptr;
    }

    if (cache_scope_decl_context) {
      auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(
          cast<clang::Decl>(decl_context));
      auto clang_decl_id = context.clang_decls().Add(
          {.key = key, .inst_id = name_scope.inst_id()});
      name_scope.set_clang_decl_context_id(clang_decl_id,
                                           /*is_cpp_scope=*/false);
    }
  }

  if (auto* record_decl = llvm::dyn_cast<clang::CXXRecordDecl>(decl_context);
      record_decl && !record_decl->isBeingDefined()) {
    // We can't use a class as a name scope until it's complete, so we need to
    // ensure it's complete here.
    context.clang_sema().RequireCompleteType(
        GetCppLocation(context, loc_id),
        context.ast_context().getCanonicalTagType(record_decl),
        clang::diag::err_incomplete_member_access);
  }
  return decl_context;
}

auto ExportClassToCpp(Context& context, SemIR::ClassType class_type,
                      bool diagnose) -> clang::TagDecl* {
  // An export is kept, so an error in it is diagnosed even if the caller traps
  // diagnostics because it only tries something. A caller that has another
  // answer for a class without an export passes `diagnose` as false.
  Diagnostics::UntrapScope untrap(&context.emitter());

  const auto& class_info = context.classes().Get(class_type.class_id);
  SemIR::LocId loc_id(class_info.first_decl_id());

  if (class_type.specific_id.has_value()) {
    SemIR::ParameterizedClassType param_class_type{
        .type_id = SemIR::TypeType::TypeId,
        .class_id = class_type.class_id,
        .enclosing_specific_id = SemIR::SpecificId::None,
    };
    auto* class_template_decl =
        ExportParameterizedClassToCpp(context, param_class_type, diagnose);
    if (!class_template_decl) {
      return nullptr;
    }
    return ExportClassSpecificToCpp(context, class_template_decl, loc_id,
                                    class_type, diagnose);
  }

  // If this class was produced by importing a C++ declaration or has
  // already been exported to C++, return the corresponding Clang declaration.
  // That could either be a CXXRecordDecl or an EnumDecl.
  if (const auto* clang_decl =
          FindExportedDecl(context, class_info.first_decl_id())) {
    return cast<clang::TagDecl>(clang_decl->decl());
  }

  auto* decl_context =
      ExportNameScopeToCpp(context, loc_id, class_info.parent_scope_id,
                           SemIR::SpecificId::None, diagnose);
  if (!decl_context) {
    return nullptr;
  }
  // That completes an enclosing class, which can have a field of this type, and
  // so have exported it.
  if (const auto* clang_decl =
          FindExportedDecl(context, class_info.first_decl_id())) {
    return cast<clang::TagDecl>(clang_decl->decl());
  }
  auto* record_decl = ExportClassToCppInDeclContext(
      context, decl_context, class_info, class_type.specific_id);

  auto key =
      SemIR::ClangDeclKey::ForNonFunctionDecl(cast<clang::Decl>(record_decl));
  auto clang_decl_id = context.clang_decls().Add(
      {.key = key, .inst_id = class_info.first_decl_id()});
  AddExportedDecl(context, class_info.first_decl_id(), record_decl);
  if (class_info.scope_id.has_value()) {
    // TODO: Record the Carbon class -> clang declaration mapping for incomplete
    // classes too.
    context.name_scopes()
        .Get(class_info.scope_id)
        .set_clang_decl_context_id(clang_decl_id, /*is_cpp_scope=*/false);
  }
  return record_decl;
}

auto ExportAndCompleteClassToCpp(Context& context, SemIR::ClassType class_type)
    -> clang::TagDecl* {
  auto* tag_decl = ExportClassToCpp(context, class_type);
  if (tag_decl && context.cpp_context() &&
      context.ast_context().getExternalSource()) {
    context.ast_context().getExternalSource()->CompleteType(tag_decl);
  }
  return tag_decl;
}

/// Create a Specific for the given generic using the given template args.
///
/// Returns `SemIR::SpecificId::None` if an error occurs.
static auto MakeSpecificForTemplateArgs(
    Context& context, SemIR::LocId loc_id, SemIR::GenericId generic_id,
    llvm::ArrayRef<clang::TemplateArgument> template_args)
    -> SemIR::SpecificId {
  const auto& generic = context.generics().Get(generic_id);

  auto bindings = context.inst_blocks().Get(generic.bindings_id);
  CARBON_CHECK(bindings.size() == template_args.size());

  // Map the `clang::TemplateArgument`s into Carbon constants suitable for
  // passing into `MakeSpecific`.
  llvm::SmallVector<SemIR::InstId> specific_arg_ids;
  for (auto [binding_inst_id, clang_template_arg] :
       llvm::zip(bindings, template_args)) {
    auto binding_type_id =
        context.insts()
            .Get(context.constant_values().GetConstantInstId(binding_inst_id))
            .type_id();
    if (clang_template_arg.getKind() == clang::TemplateArgument::Integral) {
      // The value as a constant of its C++ type, converted to the binding's.
      auto value_id = MapAPValueToConstant(
          context, loc_id, clang::APValue(clang_template_arg.getAsIntegral()),
          clang_template_arg.getIntegralType(), /*is_lvalue=*/false);
      if (!value_id.is_constant()) {
        return SemIR::SpecificId::None;
      }
      auto arg_id = ConvertToValueOfType(
          context, loc_id, context.constant_values().GetInstId(value_id),
          binding_type_id);
      if (arg_id == SemIR::ErrorInst::InstId) {
        return SemIR::SpecificId::None;
      }
      auto const_inst_id = context.constant_values().GetConstantInstId(arg_id);
      if (!const_inst_id.has_value()) {
        return SemIR::SpecificId::None;
      }
      specific_arg_ids.push_back(const_inst_id);
      continue;
    }
    if (clang_template_arg.getKind() != clang::TemplateArgument::Type) {
      return SemIR::SpecificId::None;
    }
    auto type_expr =
        ImportCppType(context, loc_id, clang_template_arg.getAsType());
    if (type_expr.type_id == SemIR::ErrorInst::TypeId) {
      return SemIR::SpecificId::None;
    }
    if (!type_expr.type_id.has_value()) {
      context.TODO(loc_id, "failed to import C++ type");
      return SemIR::SpecificId::None;
    }

    auto arg_inst_id = ConvertToValueOfType(context, loc_id, type_expr.inst_id,
                                            binding_type_id);
    auto const_inst_id =
        context.constant_values().GetConstantInstId(arg_inst_id);
    if (!const_inst_id.has_value()) {
      return SemIR::SpecificId::None;
    }
    specific_arg_ids.push_back(const_inst_id);
  }

  return MakeSpecific(context, loc_id, generic_id, specific_arg_ids);
}

auto ImportExportedDecl(Context& context, clang::Decl* decl) -> void {
  if (!context.cpp_context() ||
      !context.cpp_context()->domain().exported_decls()) {
    return;
  }
  auto* exported = context.cpp_context()->domain().exported_decls();

  if (auto* specialization =
          dyn_cast<clang::ClassTemplateSpecializationDecl>(decl)) {
    // Its template arguments give the specific, so only the template has an
    // entry.
    auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(specialization);
    auto* template_decl =
        specialization->getSpecializedTemplate()->getCanonicalDecl();
    if (context.clang_decls().LookupId(key).has_value() ||
        !exported->Lookup(template_decl)) {
      return;
    }
    ImportExportedDecl(context, template_decl);
    auto template_decl_id = context.clang_decls().LookupId(
        SemIR::ClangDeclKey::ForNonFunctionDecl(template_decl));
    if (!template_decl_id.has_value()) {
      return;
    }
    auto class_decl_id = context.clang_decls().Get(template_decl_id).inst_id;
    auto class_id =
        context.insts().GetAs<SemIR::ClassDecl>(class_decl_id).class_id;
    auto specific_id = MakeSpecificForTemplateArgs(
        context, SemIR::LocId(class_decl_id),
        context.classes().Get(class_id).generic_id,
        specialization->getTemplateArgs().asArray());
    if (!specific_id.has_value()) {
      return;
    }
    // `SemIR::GetClassSpecializationConstantId` needs the type.
    GetClassType(context, class_id, specific_id);
    context.clang_decls().Add(
        {.key = key, .inst_id = class_decl_id, .specific_id = specific_id});
    return;
  }

  auto entity = exported->Lookup(decl->getCanonicalDecl());
  if (!entity || entity->operator_kind > 0 ||
      entity->file == &context.sem_ir()) {
    return;
  }
  auto import_ir_id =
      GetOrAddImportIR(context, {.decl_id = SemIR::InstId::None,
                                 .is_export = false,
                                 .sem_ir = entity->file});
  auto ref_id = AddImportRef(
      context, SemIR::ImportIRInst(import_ir_id, entity->inst_id),
      SemIR::EntityNameId::None);
  LoadImportRef(context, ref_id);
  if (entity->operator_kind == ConceptHelperKind) {
    context.cpp_context()->concept_helpers().insert(
        {cast<clang::FunctionTemplateDecl>(decl->getCanonicalDecl()),
         {.loc_id = SemIR::LocId(ref_id),
          .facet_type_const_id = context.constant_values().Get(ref_id)}});
    return;
  }

  auto const_inst_id = context.constant_values().GetConstantInstId(ref_id);
  if (!const_inst_id.has_value()) {
    return;
  }
  auto type_inst_id = context.types().GetTypeInstId(
      context.insts().Get(const_inst_id).type_id());
  auto inst_id = SemIR::InstId::None;
  if (auto class_type =
          context.insts().TryGetAs<SemIR::ClassType>(const_inst_id)) {
    inst_id = context.classes().Get(class_type->class_id).first_decl_id();
  } else if (auto generic_class =
                 context.insts().TryGetAs<SemIR::ParameterizedClassType>(
                     type_inst_id)) {
    inst_id = context.classes().Get(generic_class->class_id).first_decl_id();
  } else if (auto function_type =
                 context.insts().TryGetAs<SemIR::FunctionType>(type_inst_id)) {
    inst_id =
        context.functions().Get(function_type->function_id).first_decl_id();
  }
  if (inst_id.has_value() && !context.clang_decls().Lookup(inst_id)) {
    MapExportedDecl(context, inst_id, decl->getCanonicalDecl());
  }
}

auto ExportParameterizedClassToCpp(
    Context& context, SemIR::ParameterizedClassType param_class_type,
    bool diagnose) -> clang::ClassTemplateDecl* {
  // Map the parent scope into the C++ AST.
  const auto& class_info = context.classes().Get(param_class_type.class_id);
  SemIR::LocId loc_id(class_info.first_decl_id());
  auto* decl_context =
      ExportNameScopeToCpp(context, loc_id, class_info.parent_scope_id,
                           SemIR::SpecificId::None, diagnose);
  if (!decl_context) {
    return nullptr;
  }

  return ExportParameterizedClassToCppInDeclContext(
      context, decl_context, param_class_type.class_id, diagnose);
}

auto ExportClassSpecializationToCpp(
    Context& context, clang::ClassTemplateDecl* class_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool {
  // Map from the `clang::ClassTemplateDecl` to the Carbon `ClassDecl`.
  auto clang_decl_id =
      context.clang_decls().LookupId(SemIR::ClangDeclKey(class_template_decl));
  if (clang_decl_id == SemIR::ClangDeclId::None) {
    return false;
  }
  const auto& clang_decl = context.clang_decls().Get(clang_decl_id);
  if (clang_decl.is_imported) {
    return false;
  }
  auto class_decl = context.insts().GetAs<SemIR::ClassDecl>(clang_decl.inst_id);

  const auto& class_info = context.classes().Get(class_decl.class_id);
  SemIR::LocId loc_id(class_info.first_decl_id());

  auto specific_id = MakeSpecificForTemplateArgs(
      context, loc_id, class_info.generic_id, template_args);
  if (specific_id == SemIR::SpecificId::None) {
    return false;
  }

  CreateClassTemplateSpecializationDecl(context, class_template_decl,
                                        template_args, class_decl.class_id,
                                        specific_id);

  return true;
}

// Creates a `clang::FieldDecl` for a Carbon class field. Returns
// nullptr if an error occurs.
static auto CreateCppFieldDecl(Context& context,
                               const SemIR::NameScope& class_scope,
                               clang::CXXRecordDecl* record_decl,
                               SemIR::InstId field_inst_id,
                               const SemIR::FieldDecl& field_decl,
                               SemIR::SpecificId specific_id)
    -> clang::FieldDecl* {
  // Get the field's C++ type.
  auto unbound_element_type = context.types().GetAs<SemIR::UnboundElementType>(
      SemIR::GetTypeOfInstInSpecific(context.sem_ir(), specific_id,
                                     field_inst_id));
  auto cpp_type =
      MapToCppType(context, context.types().GetTypeIdForTypeInstId(
                                unbound_element_type.element_type_inst_id));
  if (cpp_type.isNull()) {
    context.TODO(field_inst_id, "failed to map Carbon type to C++");
    return nullptr;
  }

  auto clang_loc = GetCppLocation(context, SemIR::LocId(field_inst_id));
  bool invalid = false;

  // The field is required to have a complete type in the Clang AST, not just in
  // SemIR.
  if (context.clang_sema().RequireCompleteSizedType(
          clang_loc, cpp_type, clang::diag::err_field_incomplete_or_sizeless)) {
    // Follow Clang in marking the class as invalid if it contains a field with
    // an incomplete type. In Clang this prevents record layout; it's unclear if
    // it's necessary for us.
    record_decl->setInvalidDecl();
    invalid = true;
  }

  // Get the field's C++ identifier.
  const auto& field = context.fields().Get(field_decl.field_id);
  auto* identifier_info = GetClangIdentifierInfo(context, field.name_id);
  CARBON_CHECK(identifier_info, "field with non-identifier name {0}",
               field.name_id);

  // Create the `clang::FieldDecl`.
  auto* cpp_field_decl = clang::FieldDecl::Create(
      context.ast_context(), record_decl, /*StartLoc=*/clang_loc,
      /*IdLoc=*/clang_loc, identifier_info, cpp_type, /*TInfo=*/nullptr,
      /*BW=*/nullptr,
      /*Mutable=*/true, clang::ICIS_NoInit);
  cpp_field_decl->setInvalidDecl(invalid);

  SetCppClassMemberAccess(class_scope, field.name_id, cpp_field_decl);

  record_decl->addHiddenDecl(cpp_field_decl);

  return cpp_field_decl;
}

// Create an invalid `clang::FieldDecl`. This is only used as an error marker
// to indicate that a Carbon field has already been unsuccessfully exported.
static auto CreateInvalidFieldDecl(Context& context,
                                   clang::DeclContext* decl_context)
    -> clang::FieldDecl* {
  clang::SourceLocation clang_loc;
  auto* identifier_info =
      context.clang_sema().getPreprocessor().getIdentifierInfo("invalid_field");
  auto cpp_type = context.ast_context().IntTy;
  auto* field_decl = clang::FieldDecl::Create(
      context.ast_context(), decl_context, /*StartLoc=*/clang_loc,
      /*IdLoc=*/clang_loc, identifier_info, cpp_type, /*TInfo=*/nullptr,
      /*BW=*/nullptr,
      /*Mutable=*/true, clang::ICIS_NoInit);
  field_decl->setInvalidDecl();
  return field_decl;
}

auto ExportAllFieldsToCpp(Context& context,
                          SemIR::TypeInstId class_type_inst_id) -> void {
  auto class_type = context.insts().GetAs<SemIR::ClassType>(class_type_inst_id);
  auto& class_info = context.classes().Get(class_type.class_id);

  const auto& class_scope = context.name_scopes().Get(class_info.scope_id);

  for (const auto& struct_field : class_info.GetStructTypeFields(
           context.sem_ir(), class_type.specific_id)) {
    auto class_field =
        LookupClassFieldByStructField(context, class_scope, struct_field);
    if (!class_field) {
      continue;
    }

    // Return early if the field is already exported. Since fields are always
    // exported as a group, this indicates all fields have been exported so
    // there's no need to continue to the rest.
    if (context.clang_decls().Lookup(class_field->inst_id,
                                     class_type.specific_id)) {
      return;
    }

    // Get the field's record decl.
    const auto* clang_decl = context.clang_decls().Lookup(
        class_info.first_decl_id(), class_type.specific_id);
    auto* record_decl = llvm::cast<clang::CXXRecordDecl>(clang_decl->decl());

    auto* exported = context.cpp_context()->domain().exported_decls();
    const auto* completing_file =
        exported ? exported->GetCompletingFile(record_decl->getFirstDecl())
                 : nullptr;
    clang::FieldDecl* cpp_field_decl = nullptr;
    if (completing_file && completing_file != &context.sem_ir()) {
      // Another file completed the class, so the class has its fields.
      auto* name = GetClangIdentifierInfo(
          context,
          context.fields().Get(class_field->inst.field_id).name_id);
      for (auto* member : record_decl->noload_decls()) {
        if (auto* field = dyn_cast<clang::FieldDecl>(member);
            field && field->getIdentifier() == name) {
          cpp_field_decl = field;
          break;
        }
      }
    } else {
      cpp_field_decl = CreateCppFieldDecl(
          context, class_scope, record_decl, class_field->inst_id,
          class_field->inst, class_type.specific_id);
    }

    // If the field cannot be exported, create an invalid `FieldDecl` to store
    // in `clang_decls`. This marks the field as unsuccessfully exported, so
    // that we know not to attempt export again (which could create duplicate
    // error diagnostics).
    if (!cpp_field_decl) {
      cpp_field_decl = CreateInvalidFieldDecl(context, record_decl);
    }

    // Create and store the `ClangDeclId`.
    auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(cpp_field_decl);
    context.clang_decls().Add({.key = key,
                               .inst_id = class_field->inst_id,
                               .specific_id = class_type.specific_id});
  }
}

auto ExportObjectBytesToCpp(Context& context, SemIR::TypeId class_type_id,
                            clang::CXXRecordDecl* class_decl) -> void {
  auto class_type = context.types().GetAs<SemIR::ClassType>(class_type_id);
  const auto& class_info = context.classes().Get(class_type.class_id);
  auto get_size = [&](SemIR::TypeId type_id) -> int64_t {
    return context.types()
        .GetCompleteTypeInfo(type_id)
        .object_layout.size.bytes();
  };

  auto has_only_trivial_payloads = [&] {
    context.inst_block_stack().Push();
    bool result = HasOnlyTrivialPayloads(
        context, SemIR::LocId(class_info.first_decl_id()), class_type);
    context.inst_block_stack().PopAndDiscard();
    return result;
  };

  int64_t size = get_size(class_type_id);
  int64_t covered_size = 0;
  if (class_info.is_union) {
    for (const auto& field : class_info.GetStructTypeFields(
             context.sem_ir(), class_type.specific_id)) {
      covered_size = std::max(
          covered_size,
          get_size(context.types().GetTypeIdForTypeInstId(field.type_inst_id)));
    }
  } else if (class_info.adapt_id.has_value()) {
    // TODO: Export the object of the other adapters, once C++ copies and
    // destroys a Carbon object as Carbon does. Until then, C++ takes them for
    // empty classes.
    context.inst_block_stack().Push();
    bool is_trivially_copyable = IsTriviallyCopyable(
        context, SemIR::LocId(class_info.first_decl_id()), class_type_id);
    context.inst_block_stack().PopAndDiscard();
    if (!is_trivially_copyable) {
      return;
    }
  } else if (!class_info.is_choice) {
    return;
  } else if (!has_only_trivial_payloads()) {
    context.TODO(SemIR::LocId(class_info.first_decl_id()),
                 "use in C++ of a choice whose payload is not trivially "
                 "copyable and destructible");
    return;
  }
  if (covered_size == size) {
    return;
  }

  // The name is not an identifier, so no code can use the member. C++ must not
  // take any bit for padding, which it can clear, nor assume that equal objects
  // have equal bytes. For an array of `unsigned char`, the type trait
  // `std::has_unique_object_representations` is true, but not for one of
  // vectors.
  auto& ast_context = context.ast_context();
  auto loc = class_decl->getLocation();
  auto* name = context.clang_sema().getPreprocessor().getIdentifierInfo(
      "<object bytes>");
  auto byte_type = ast_context.getVectorType(ast_context.UnsignedCharTy, 1,
                                             clang::VectorKind::Generic);
  auto* field_decl = clang::FieldDecl::Create(
      ast_context, class_decl, /*StartLoc=*/loc, /*IdLoc=*/loc, name,
      ast_context.getConstantArrayType(byte_type, llvm::APInt(64, size),
                                       /*SizeExpr=*/nullptr,
                                       clang::ArraySizeModifier::Normal,
                                       /*IndexTypeQuals=*/0),
      /*TInfo=*/nullptr, /*BW=*/nullptr, /*Mutable=*/true, clang::ICIS_NoInit);
  // A union without private fields stays an aggregate.
  field_decl->setAccess(class_info.is_union ? clang::AS_public
                                            : clang::AS_private);
  class_decl->addHiddenDecl(field_decl);
}

auto ExportTailPaddingToCpp(Context& context,
                            const SemIR::ClassType& class_type,
                            clang::CXXRecordDecl* class_decl) -> void {
  const auto& class_info = context.classes().Get(class_type.class_id);
  if (class_info.is_union || class_info.is_choice ||
      class_info.adapt_id.has_value() || class_decl->isEmpty()) {
    return;
  }

  // Find where the data of the class ends. The tail padding of a C++ base class
  // is padding of this class too if no field follows, but the one of a field is
  // not, because C++ doesn't place anything there.
  auto layout = SemIR::ObjectLayout::Empty();
  int64_t data_size = 0;
  for (const auto& struct_field : class_info.GetStructTypeFields(
           context.sem_ir(), class_type.specific_id)) {
    layout.AppendField(
        context.types()
            .GetCompleteTypeInfo(context.types().GetTypeIdForTypeInstId(
                struct_field.type_inst_id))
            .object_layout);
    data_size = layout.size.bytes();
    if (struct_field.name_id == SemIR::NameId::Base) {
      data_size -= layout.tail_padding.bytes();
    }
  }
  layout.AddTailPadding();

  // Use a bit-field for each byte. A wider one would have to be aligned.
  auto& ast_context = context.ast_context();
  auto loc = class_decl->getLocation();
  for (auto _ : llvm::seq(data_size, layout.size.bytes())) {
    llvm::APSInt width = ast_context.MakeIntValue(8, ast_context.IntTy);
    auto* width_expr = clang::ConstantExpr::Create(
        ast_context,
        clang::IntegerLiteral::Create(ast_context, width, ast_context.IntTy,
                                      loc),
        clang::APValue(width));
    auto* bit_field = clang::FieldDecl::Create(
        ast_context, class_decl, /*StartLoc=*/loc, /*IdLoc=*/loc,
        /*Id=*/nullptr, ast_context.UnsignedCharTy, /*TInfo=*/nullptr,
        width_expr, /*Mutable=*/false, clang::ICIS_NoInit);
    bit_field->setAccess(clang::AS_public);
    class_decl->addHiddenDecl(bit_field);
  }
}

auto ExportFieldToCpp(Context& context, SemIR::InstId field_inst_id,
                      SemIR::FieldDecl field_decl,
                      SemIR::SpecificId specific_id) -> clang::FieldDecl* {
  if (field_decl.type_id == SemIR::ErrorInst::TypeId) {
    return nullptr;
  }

  // Get the `SemIR::Class` that contains the `field_decl`.
  auto unbound_element_type =
      context.types().GetAs<SemIR::UnboundElementType>(field_decl.type_id);
  SemIR::TypeId class_type_id = context.types().GetTypeIdForTypeInstId(
      unbound_element_type.class_type_inst_id);
  auto class_type = context.types().GetAs<SemIR::ClassType>(class_type_id);

  // If the class's fields haven't already been exported, do so now.
  auto class_type_inst_id =
      GetClassTypeInstId(context, class_type.class_id, specific_id);
  ExportAllFieldsToCpp(context, class_type_inst_id);

  // Get the exported `clang::FieldDecl`. Exported fields are keyed by the
  // `FieldDecl` instruction, but `field_inst_id` is an import ref if the field
  // was imported, so look up the instruction it resolves to.
  if (const auto* clang_decl = context.clang_decls().Lookup(
          context.constant_values().GetConstantInstId(field_inst_id),
          specific_id)) {
    if (!clang_decl->decl()->isInvalidDecl()) {
      return cast<clang::FieldDecl>(clang_decl->decl());
    }
  }
  return nullptr;
}

namespace {
struct FunctionInfo {
  struct Param {
    // Construct a `Param`. The `type_id` will be set to the parameter pattern's
    // expected scrutinee type (in `specific_id`, if it is not `None`).
    Param(Context& context, SemIR::InstId param_pattern_inst_id,
          SemIR::SpecificId specific_id,
          SemIR::ConstantId default_value_const_id)
        : pattern_inst_id(param_pattern_inst_id),
          type_id(GetExpectedScrutineeTypeInSpecific(
              context, param_pattern_inst_id, specific_id)),
          kind(GetParamPatternKind(context, param_pattern_inst_id)),
          default_value_const_id(default_value_const_id) {}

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
                        bool export_as_constructor)
      : function_id(function_id),
        specific_id(specific_id),
        scope_specific_id(scope_specific_id),
        function(function),
        decl_context(decl_context),
        return_type_id(
            function.GetDeclaredReturnType(context.sem_ir(), specific_id)),
        export_as_constructor(export_as_constructor),
        thunk_name_id(function.name_id),
        thunk_parent_scope_id(function.parent_scope_id) {
    auto function_params =
        context.inst_blocks().Get(function.call_param_patterns_id);
    const auto& ranges = function.call_param_ranges;
    auto explicit_begin = ranges.explicit_begin().index;
    auto param_start = explicit_begin;

    // Get the function's `self` parameter, if present. `self` is the first
    // explicit call parameter. (The lowered call parameters are leaf patterns
    // without binding names, so we rely on `self_param_id` and the positional
    // convention rather than inspecting the pattern.)
    if (function.self_param_id.has_value()) {
      CARBON_CHECK(param_start != ranges.explicit_end().index);
      self_param = Param(context, function_params[param_start], specific_id,
                         SemIR::ConstantId::None);
      ++param_start;
    }

    auto param_patterns =
        context.inst_blocks().GetOrEmpty(function.param_patterns_id);
    // The remaining explicit parameters are the caller-provided arguments.
    for (auto i = param_start; i != ranges.explicit_end().index; ++i) {
      // We only calculated default values for the explicit parameters, so
      // we need to adjust the index within `parameter_defaults` by any elements
      // in `function_params` that may have preceded them.
      auto default_value_const_id =
          ExtractParameterDefault(context, param_patterns[i - explicit_begin]);
      explicit_params.push_back(Param(context, function_params[i], specific_id,
                                      default_value_const_id));
    }
  }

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
  auto GetIdentifier(Context& context) const -> clang::IdentifierInfo* {
    auto* identifier_info = GetClangIdentifierInfo(context, function.name_id);
    CARBON_CHECK(identifier_info, "non-identifier function name {0}",
                 function.name_id);
    return identifier_info;
  }

  // Get the clang::DeclarationName of this function's C++ counterpart.
  auto GetCppName(Context& context) const -> clang::DeclarationName {
    if (export_as_constructor) {
      auto* record_decl = cast<clang::CXXRecordDecl>(decl_context);
      return context.ast_context().DeclarationNames.getCXXConstructorName(
          context.ast_context().getCanonicalTagType(record_decl));
    }
    if (operator_kind != clang::OO_None) {
      return context.ast_context().DeclarationNames.getCXXOperatorName(
          operator_kind);
    }
    return GetIdentifier(context);
  }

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

  // Whether this is an operator that C++ has as a function that is no member,
  // whose first parameter is `self`.
  bool self_is_param = false;

  // The name and parent scope of the generated Carbon thunk, which its mangled
  // name is built from. These are the function's own by default.
  SemIR::NameId thunk_name_id;
  SemIR::NameScopeId thunk_parent_scope_id;
};
}  // namespace

// Converts a Carbon parameter type to the parameter type that should be used
// for the C++ declaration of the Carbon -> Carbon thunk.
static auto MapToCppThunkParamType(Context& context, SemIR::TypeId type_id,
                                   bool pass_by_value = false)
    -> clang::QualType {
  auto cpp_type = MapToCppType(context, type_id);
  if (cpp_type.isNull() || pass_by_value) {
    return cpp_type;
  }
  // The function exposed to C++ may have a `const&` parameter type for a value
  // parameter. Always use a const reference here so we accept the argument,
  // even though we might not need the `const`.
  return context.ast_context().getLValueReferenceType(
      context.ast_context().getConstType(cpp_type));
}

// Build FunctionInfo for an export of the given Carbon function. Exports the
// name scope if necessary. Returns `nullopt` if an error was diagnosed.
static auto BuildFunctionInfo(Context& context, SemIR::LocId loc_id,
                              SemIR::FunctionId callee_function_id,
                              SemIR::SpecificId callee_specific_id,
                              SemIR::SpecificId scope_specific_id)
    -> std::optional<FunctionInfo> {
  const SemIR::Function& callee = context.functions().Get(callee_function_id);

  // Map the parent scope into the C++ AST.
  auto* decl_context = ExportNameScopeToCpp(
      context, loc_id, callee.parent_scope_id, scope_specific_id);
  if (!decl_context) {
    return std::nullopt;
  }

  bool export_as_constructor = false;
  const auto& parent_scope = context.name_scopes().Get(callee.parent_scope_id);
  if (auto class_decl =
          context.insts().TryGetAs<SemIR::ClassDecl>(parent_scope.inst_id())) {
    auto& class_info = context.classes().Get(class_decl->class_id);
    if (class_info.name_id == callee.name_id) {
      // If the function's name matches the name of the enclosing class,
      // we can't export it as an ordinary function, so from this point on
      // if we can't export it as a constructor we can't export it at all.
      //
      // TODO: figure out a way to provide good diagnostics in this situation.
      // Ideally we'd only diagnose if the user actually tries to call it,
      // because it's perfectly valid as Carbon code, but it's not clear how
      // to do that.
      //
      // TODO: some impl functions should also be exported as constructors
      // (e.g. `Core.Copy.Op`). Figure out how to avoid colliding with those
      // here.
      if (callee.self_param_id != SemIR::InstId::None) {
        return std::nullopt;
      }
      if (!context.insts().TryGetAsIfValid<SemIR::InitForm>(
              callee.GetDeclaredReturnForm(context.sem_ir(),
                                           callee_specific_id))) {
        return std::nullopt;
      }
      auto class_type_id =
          GetClassType(context, class_decl->class_id, scope_specific_id);
      auto return_type_id =
          callee.GetDeclaredReturnType(context.sem_ir(), callee_specific_id);
      if (class_type_id != return_type_id) {
        return std::nullopt;
      }
      // TODO figure out how to deal with explicit generic parameters.
      export_as_constructor = true;
    }
  }

  return FunctionInfo(context, callee_function_id, callee_specific_id,
                      scope_specific_id, callee, decl_context,
                      export_as_constructor);
}

// Synthesizes a global variable with a value of `value_id` and exports it to
// clang. To generate a unique name, `parameter_index` should be the index of
// the parameter within the function. `pattern_id` is the parameter pattern.
// Returns a `clang::Expr*` suitable for conversion into an argument default
// value to provide to clang, or `nullptr` if `value_id` is None.
static auto BuildDefaultValueExpr(Context& context, SemIR::LocId loc_id,
                                  const FunctionInfo& target,
                                  int32_t parameter_index,
                                  SemIR::InstId pattern_id,
                                  SemIR::ConstantId value_id) -> clang::Expr* {
  if (!value_id.has_value()) {
    return nullptr;
  }

  // Generic function decls must provide an evaluated context for synthesis
  // of these default values.
  CARBON_CHECK(!context.clang_sema().isUnevaluatedContext());

  // Synthesize a global variable, initialized to the default value, for export
  // to C++.
  // TODO: making the mangler is expensive, we should cache and reuse it.
  SemIR::Mangler mangler(context.sem_ir(), context.total_ir_count(),
                         context.mangle_string_fingerprint());
  auto mangled_fn_name = mangler.Mangle(target.function_id, target.specific_id);
  llvm::SmallString<64> var_name = llvm::formatv(
      "__carbon_default_value_{}_{}", mangled_fn_name, parameter_index);

  // We should not be exporting the same variable twice.
  CARBON_CHECK(!context.identifiers().Lookup(var_name).has_value());

  auto& ident = context.ast_context().Idents.get(var_name);
  auto name_id =
      SemIR::NameId::ForIdentifier(context.identifiers().Add(ident.getName()));

  // First we synthesize the variable definition by creating an EntityName from
  // the generated name stored in `var_name`. We want to generate a
  // `SemIR::VarStorage` instruction in the `InstBlockId::ExtraGlobalVariables`
  // special block. During lowering this block is scanned for `VarStorage`
  // instructions, and each one encountered is exported as a global variable
  // with the associated typed storage.
  auto pattern_type_id = context.insts().Get(pattern_id).type_id();

  // TODO: we are not storing the original TypeInstIds of the parameter patterns
  // with the function, so the location of those instructions are lost in this
  // entity. If we ever need to know that location (e.g. for diagnostics), we
  // will need to preserve them with functions and then pipe that through here.
  SemIR::EntityName entity_name = {
      .name_id = name_id,
      .parent_scope_id = SemIR::NameScopeId::Package,
      .type_inst_id = context.types().GetTypeInstId(pattern_type_id),
  };

  auto entity_name_id = context.entity_names().AddCanonical(entity_name);

  auto binding_pattern_id = AddInstInNoBlock<SemIR::RefBindingPattern>(
      context, loc_id,
      {.type_id = pattern_type_id, .entity_name_id = entity_name_id});
  context.extra_global_variables().push_back(binding_pattern_id);

  auto var_pattern_id = AddInstInNoBlock(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), loc_id,
                   SemIR::VarPattern({.type_id = pattern_type_id,
                                      .subpattern_id = binding_pattern_id})));
  context.extra_global_variables().push_back(var_pattern_id);
  // Note that as this is a global variable, we will not be pushing any cleanup
  // instructions.
  auto var_storage_id = AddInstInNoBlock(
      context,
      SemIR::LocIdAndInst(
          loc_id, SemIR::VarStorage({.type_id = ExtractExpectedScrutineeType(
                                         context.sem_ir(), pattern_type_id),
                                     .pattern_id = var_pattern_id})));
  context.extra_global_variables().push_back(var_storage_id);

  // Add the variable initialization commands to the global initialization
  // section so that it will have its value set before being referenced by the
  // C++ code. Because we are exporting variables (vs. constants), we don't
  // export the value of that default value, only the location of the global
  // storage for that value. As a result, we must add instructions to
  // the global initialization table to actually initialize that storage
  // at binary startup time, so that when the C++ code dereferences
  // it, the value is correct.
  context.global_init().Resume();
  auto init_id = InitializeExisting(
      context, loc_id, var_storage_id,
      context.constant_values().GetInstId(value_id), /*for_return=*/false);
  AddInst<SemIR::Assign>(context, loc_id,
                         {.lhs_id = var_storage_id, .rhs_id = init_id});
  context.global_init().Suspend();

  auto* var_decl =
      ExportVarToCpp(context, var_storage_id,
                     context.insts().GetAs<SemIR::VarStorage>(var_storage_id));
  auto decl_ref_expr = context.clang_sema().BuildDeclarationNameExpr(
      clang::CXXScopeSpec(),
      clang::DeclarationNameInfo(var_decl->getDeclName(),
                                 clang::SourceLocation()),
      var_decl);
  return decl_ref_expr.get();
}

// Create a `clang::FunctionDecl` with the given parameter types and
// return type.
//
// The function's name will match the one referenced by `function_name_id`,
// and the function will be added to the given `decl_context`. If provided,
// `default_value_exprs` must be index-aligned with `param_types`, and at every
// index must have either a `clang::Expr*` suitable for use as a default value
// for that parameter, or `nullptr` if no default value is specified.
static auto BuildCppFunctionDecl(
    Context& context, clang::DeclContext* decl_context, SemIR::LocId loc_id,
    clang::DeclarationName declaration_name,
    clang::ArrayRef<clang::QualType> param_types,
    std::optional<clang::ArrayRef<clang::Expr*>> default_value_exprs,
    clang::QualType return_type, bool export_as_constructor)
    -> clang::FunctionDecl* {
  CARBON_CHECK(!default_value_exprs.has_value() ||
               default_value_exprs->size() == param_types.size());
  auto clang_loc = GetCppLocation(context, loc_id);

  auto cpp_function_type = context.ast_context().getFunctionType(
      return_type, param_types, clang::FunctionProtoType::ExtProtoInfo());

  auto* tinfo = context.ast_context().getTrivialTypeSourceInfo(
      cpp_function_type, clang_loc);
  clang::FunctionDecl* function_decl;
  if (export_as_constructor) {
    auto* record_decl = cast<clang::CXXRecordDecl>(decl_context);
    function_decl = clang::CXXConstructorDecl::Create(
        context.ast_context(), record_decl, /*StartLoc=*/clang_loc,
        clang::DeclarationNameInfo{declaration_name, clang_loc},
        cpp_function_type, tinfo,
        clang::ExplicitSpecifier{nullptr,
                                 clang::ExplicitSpecKind::ResolvedTrue},
        /*UsesFPIntrin=*/false,
        /*isInline=*/false, /*isImplicitlyDeclared=*/false,
        clang::ConstexprSpecKind::Unspecified);
  } else {
    function_decl = clang::FunctionDecl::Create(
        context.ast_context(), decl_context,
        /*StartLoc=*/clang_loc, /*NLoc=*/clang_loc, declaration_name,
        cpp_function_type, tinfo, clang::SC_Extern);
  }

  // Build parameter decls.
  llvm::SmallVector<clang::ParmVarDecl*> param_var_decls;
  for (auto [i, type] : llvm::enumerate(param_types)) {
    auto* param_tinfo =
        context.ast_context().getTrivialTypeSourceInfo(type, clang_loc);
    clang::ParmVarDecl* param = clang::ParmVarDecl::Create(
        context.ast_context(), function_decl, /*StartLoc=*/clang_loc,
        /*IdLoc=*/clang_loc, /*Id=*/nullptr, type, param_tinfo, clang::SC_None,
        /*DefArg=*/nullptr);
    auto* default_value_expr =
        default_value_exprs ? default_value_exprs.value()[i] : nullptr;
    if (default_value_expr) {
      auto converted_result = context.clang_sema().ConvertParamDefaultArgument(
          param, default_value_expr, clang_loc);
      CARBON_CHECK(!converted_result.isInvalid());
      context.clang_sema().SetParamDefaultArgument(
          param, converted_result.get(), clang_loc);
    }
    param_var_decls.push_back(param);
  }
  function_decl->setParams(param_var_decls);

  return function_decl;
}

// Create a `clang::FunctionDecl` for the given Carbon function. This
// can be used to call the Carbon function from C++. The Carbon
// function's ABI must be compatible with C++.
//
// The resulting decl is used to allow a generated C++ function to call
// a generated Carbon function.
static auto BuildCppFunctionDeclForNonGenericCarbonFn(Context& context,
                                                      SemIR::LocId loc_id,
                                                      FunctionInfo target)
    -> clang::FunctionDecl* {
  CARBON_CHECK(!target.function.generic_id.has_value());

  // Get parameters types.
  llvm::SmallVector<clang::QualType> cpp_param_types;
  if (target.self_param) {
    auto cpp_type = MapToCppThunkParamType(context, target.self_param->type_id);
    if (cpp_type.isNull()) {
      context.TODO(loc_id, "failed to map Carbon self type to C++");
      return nullptr;
    }
    cpp_param_types.push_back(cpp_type);
  }
  // For constructors, the first Carbon parameter is the object being
  // constructed, which is not explicitly declared in C++.
  llvm::ArrayRef<FunctionInfo::Param> params_to_map = target.explicit_params;
  if (target.export_as_constructor) {
    params_to_map = params_to_map.drop_front();
  }
  for (const auto& param : params_to_map) {
    auto cpp_type = MapToCppThunkParamType(
        context, param.type_id, param.kind == ParamPatternKind::Value);
    if (cpp_type.isNull()) {
      context.TODO(loc_id, "failed to map Carbon type to C++");
      return nullptr;
    }
    cpp_param_types.push_back(cpp_type);
  }

  CARBON_CHECK(target.function.return_type_inst_id == SemIR::TypeInstId::None);
  auto cpp_return_type = context.ast_context().VoidTy;

  auto* decl_context = target.export_as_constructor
                           ? target.decl_context
                           : context.ast_context().getTranslationUnitDecl();
  auto* function_decl = BuildCppFunctionDecl(
      context, decl_context, loc_id, target.GetCppName(context),
      cpp_param_types, std::nullopt, cpp_return_type,
      target.export_as_constructor);

  // Mangle the function name and attach it to the `FunctionDecl`.
  SemIR::Mangler m(context.sem_ir(), context.total_ir_count(),
                   context.mangle_string_fingerprint());
  std::string mangled_name =
      m.MangleWithPlatform(target.function_id, SemIR::SpecificId::None);
  function_decl->addAttr(
      clang::AsmLabelAttr::Create(context.ast_context(), mangled_name));

  return function_decl;
}

// Create a `clang::FunctionDecl` for the given generic Carbon function.
//
// The `clang::FunctionDecl` created here is only used as a function template
// decl. Only specializations of this function template decl are called
// directly, so the ABI of this function decl is irrelevant.
static auto BuildCppFunctionDeclForGenericCarbonFn(Context& context,
                                                   SemIR::LocId loc_id,
                                                   FunctionInfo callee)
    -> clang::FunctionDecl* {
  CARBON_CHECK(callee.function.generic_id.has_value());

  // Get parameters types.
  //
  // TODO: currently this matches the behavior of
  // BuildCppFunctionDeclForNonGenericCarbonFn, but for templates the ABI is
  // irrelevant, and the parameter should instead map to something that will
  // guide C++ template argument deduction into doing the right thing.
  llvm::SmallVector<clang::QualType> cpp_param_types;
  llvm::SmallVector<clang::Expr*> cpp_default_values;
  if (callee.self_param) {
    auto cpp_type = MapToCppThunkParamType(context, callee.self_param->type_id);
    if (cpp_type.isNull()) {
      context.TODO(loc_id, "failed to map Carbon self type to C++");
      return nullptr;
    }
    cpp_param_types.push_back(cpp_type);
    cpp_default_values.push_back(nullptr);
  }
  for (auto [i, param] : llvm::enumerate(callee.explicit_params)) {
    auto cpp_type = MapToCppThunkParamType(context, param.type_id);
    if (cpp_type.isNull()) {
      context.TODO(loc_id, "failed to map Carbon type to C++");
      return nullptr;
    }
    cpp_param_types.push_back(cpp_type);
    cpp_default_values.push_back(
        BuildDefaultValueExpr(context, loc_id, callee, i, param.pattern_inst_id,
                              param.default_value_const_id));
  }

  clang::QualType cpp_return_type = context.ast_context().VoidTy;
  if (callee.return_type_id.has_value()) {
    cpp_return_type = MapToCppType(context, callee.return_type_id);
    if (cpp_return_type.isNull()) {
      context.TODO(loc_id, "failed to map Carbon return type to C++");
      return nullptr;
    }
  }

  // TODO: provide the decl context corresponding to the Carbon generic
  // function.
  auto* decl_context = callee.export_as_constructor
                           ? callee.decl_context
                           : context.ast_context().getTranslationUnitDecl();
  return BuildCppFunctionDecl(context, decl_context, loc_id,
                              callee.GetCppName(context), cpp_param_types,
                              cpp_default_values, cpp_return_type,
                              callee.export_as_constructor);
}

// Returns whether the given Carbon parameter should be passed as a C++ const
// reference.
static auto PassAsConstRef(Context& /*context*/,
                           const FunctionInfo::Param& param,
                           clang::QualType cpp_type) -> bool {
  // Use pass-by-const-ref for value parameters of array type.
  // TODO: Should we do this for value parameters of any type that uses a
  // pointer value representation?
  return param.kind == ParamPatternKind::Value && cpp_type->isArrayType();
}

// Converts a Carbon parameter type to the parameter type that should be exposed
// to C++ callers.
static auto MapToCppParamType(Context& context, SemIR::LocId loc_id,
                              const FunctionInfo::Param& param,
                              bool diagnose = true) -> clang::QualType {
  auto cpp_type = MapToCppType(context, param.type_id, diagnose);
  if (cpp_type.isNull()) {
    return clang::QualType();
  }
  if (param.kind == Check::ParamPatternKind::Ref) {
    cpp_type = context.ast_context().getLValueReferenceType(cpp_type);
  } else if (PassAsConstRef(context, param, cpp_type)) {
    cpp_type = context.ast_context().getLValueReferenceType(
        context.ast_context().getConstType(cpp_type));
  } else if (cpp_type->isArrayType()) {
    // C++ doesn't support passing arrays by value.
    if (diagnose) {
      context.TODO(loc_id, "by-var array parameter");
    }
    return clang::QualType();
  }
  return cpp_type;
}

// Like `MapToCppParamType`, but passes a class value operand of an exported
// operator as `const T&`, so that it need not be copyable and is not copied.
static auto MapToCppOperatorParamType(Context& context, SemIR::LocId loc_id,
                                      const FunctionInfo::Param& param,
                                      bool diagnose = true) -> clang::QualType {
  auto cpp_type = MapToCppParamType(context, loc_id, param, diagnose);
  if (param.kind == ParamPatternKind::Value && !cpp_type.isNull() &&
      cpp_type->isRecordType()) {
    return context.ast_context().getLValueReferenceType(
        context.ast_context().getConstType(cpp_type));
  }
  return cpp_type;
}

// Returns the C++ function type (`clang::FunctionProtoType`) to use for a C++
// thunk calling a Carbon function.
static auto BuildCppToCarbonThunkFunctionType(Context& context,
                                              SemIR::LocId loc_id,
                                              const FunctionInfo& target,
                                              bool diagnose)
    -> const clang::FunctionProtoType* {
  llvm::SmallVector<clang::QualType> thunk_param_types;
  thunk_param_types.reserve(target.explicit_params.size() + 1);
  if (target.self_is_param) {
    auto cpp_type = MapToCppOperatorParamType(context, loc_id,
                                              *target.self_param, diagnose);
    if (cpp_type.isNull()) {
      return nullptr;
    }
    thunk_param_types.push_back(cpp_type);
  }
  for (auto param : target.explicit_params) {
    auto cpp_type =
        target.operator_kind == clang::OO_None
            ? MapToCppParamType(context, loc_id, param, diagnose)
            : MapToCppOperatorParamType(context, loc_id, param, diagnose);
    if (cpp_type.isNull()) {
      if (diagnose) {
        context.TODO(loc_id, "failed to map C++ type to Carbon");
      }
      return nullptr;
    }
    thunk_param_types.push_back(cpp_type);
  }

  // Get the C++ return type (this corresponds to the return type of the
  // target Carbon function).
  clang::QualType cpp_return_type = context.ast_context().VoidTy;
  if (!target.export_as_constructor &&
      (target.return_type_id != SemIR::TypeId::None)) {
    cpp_return_type = MapToCppType(context, target.return_type_id, diagnose);
    if (cpp_return_type.isNull()) {
      if (!diagnose) {
        return nullptr;
      }
      // A `Core.Result(T, E)` return maps to `Carbon::expected<T', E'>`
      // (docs/design/error_handling.md, "Exporting fallible Carbon
      // functions"), which the C++ code must declare by including the
      // support header shipped in the install tree.
      if (auto class_type =
              context.types().TryGetAs<SemIR::ClassType>(target.return_type_id);
          class_type &&
          SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *class_type)
                  .kind == SemIR::RecognizedTypeInfo::Result &&
          !LookupCppClassTemplate(context, {"Carbon", "expected"})) {
        CARBON_DIAGNOSTIC(CppExportResultNeedsExpectedHeader, Error,
                          "exporting {0} to C++ requires `#include "
                          "<carbon/expected.h>` in the C++ code",
                          InstIdAsType);
        context.emitter().Emit(
            loc_id, CppExportResultNeedsExpectedHeader,
            context.types().GetTypeInstId(target.return_type_id));
        return nullptr;
      }
      context.TODO(loc_id, "failed to map Carbon return type to C++ type");
      return nullptr;
    }
    if (cpp_return_type->isArrayType()) {
      // C++ doesn't support returning arrays by value.
      if (diagnose) {
        context.TODO(loc_id, "array return type");
      }
      return nullptr;
    }
  }

  auto ext_proto_info = clang::FunctionProtoType::ExtProtoInfo();
  if (target.self_param && !target.self_is_param) {
    if (target.self_param->kind == ParamPatternKind::Ref) {
      ext_proto_info.RefQualifier = clang::RQ_LValue;
    } else {
      // A method with `self` doesn't modify the object, so export it as
      // `const`. Unlike `ref self`, `self` doesn't require a reference
      // expression, so no ref-qualifier is added.
      ext_proto_info.TypeQuals.addConst();
    }
  }
  return context.ast_context()
      .getFunctionType(cpp_return_type, thunk_param_types, ext_proto_info)
      ->getAs<clang::FunctionProtoType>();
}

// An override can resolve a name shared by unrelated public bases. Clang
// records ambiguous declarations without merging in the access of each path.
// Use those declarations only if every path and declaration is public.
static auto HasPublicBasePaths(const clang::LookupResult& lookup) -> bool {
  const auto* paths = lookup.getBasePaths();
  if (!paths || lookup.getAmbiguityKind() !=
                    clang::LookupAmbiguityKind::AmbiguousBaseSubobjectTypes) {
    return false;
  }
  for (const auto& path : *paths) {
    if (path.Access != clang::AS_public) {
      return false;
    }
    for (auto it = path.Decls; it != it.end(); ++it) {
      if ((*it)->getAccess() != clang::AS_public) {
        return false;
      }
    }
  }
  return true;
}

// Carbon exports a single public base. Walk those edges up to the signature
// itself or the first C++ class, where inheritance and using can change access.
static auto GetCppOverrideAccess(Context& context, clang::FunctionDecl* method,
                                 const clang::NamedDecl* signature)
    -> clang::AccessSpecifier {
  auto* parent = cast<clang::CXXRecordDecl>(method->getDeclContext());
  while (parent->hasDefinition() && parent->getNumBases() == 1) {
    auto* base = parent->bases_begin()->getType()->getAsCXXRecordDecl();
    if (!base || !base->hasDefinition()) {
      break;
    }
    if (signature->getDeclContext()->Equals(base)) {
      return signature->getAccess();
    }
    if (SemIR::GetAsCarbonOwnedClass(context.sem_ir(), base)) {
      parent = base;
      continue;
    }

    auto& sema = context.clang_sema();
    clang::LookupResult lookup(sema, signature->getDeclName(),
                               method->getLocation(),
                               clang::Sema::LookupNameKind::LookupOrdinaryName);
    lookup.suppressDiagnostics();
    if (sema.LookupQualifiedName(lookup, base) &&
        (!lookup.isAmbiguous() || HasPublicBasePaths(lookup))) {
      for (auto found : lookup.asUnresolvedSet().pairs()) {
        // Match through a using shadow, but keep its lookup access.
        if (found->getUnderlyingDecl()->getCanonicalDecl() ==
            signature->getCanonicalDecl()) {
          return MapToCppAccess(MapCppAccess(found));
        }
      }
    }
    break;
  }
  // Keep the override private if lookup cannot establish its access.
  return clang::AS_private;
}

static auto SetCppMethodAccess(Context& context,
                               const SemIR::Function& function,
                               clang::FunctionDecl* method) -> void {
  // Carbon hides an `override fn` from lookup so that calls use the base
  // signature. Export its vtable thunk with the access of that signature.
  // A Carbon base may itself have an override thunk in this slot.
  const auto* source = &function;
  while (source->thunk_id().has_value()) {
    const auto& thunk = context.thunks().Get(source->thunk_id());
    if (!thunk.override_self_type_id.has_value()) {
      break;
    }
    source = &context.functions().Get(thunk.signature_id);
    if (const auto* clang_decl =
            FindExportedDecl(context, source->first_decl_id())) {
      method->setAccess(GetCppOverrideAccess(
          context, method, cast<clang::NamedDecl>(clang_decl->decl())));
      return;
    }
  }

  // TODO: Support exporting member functions whose parent scope is not a
  // class, such as a function in an `impl`.
  auto parent_scope_id = source->parent_scope_id;
  CARBON_CHECK(context.name_scopes().InstIs<SemIR::ClassDecl>(parent_scope_id),
               "Parent scope of member function is non-class {0}",
               context.name_scopes().GetInstIfValid(parent_scope_id).second);
  SetCppClassMemberAccess(context.name_scopes().Get(parent_scope_id),
                          source->name_id, method);
}

// Create the declaration of the C++ thunk.
static auto BuildCppToCarbonThunkDecl(Context& context, SemIR::LocId loc_id,
                                      const FunctionInfo& target,
                                      clang::DeclarationName thunk_name,
                                      bool diagnose = true)
    -> clang::FunctionDecl* {
  clang::ASTContext& ast_context = context.ast_context();

  auto clang_loc = GetCppLocation(context, loc_id);

  // If the signature was imported from C++, use that declaration to form the
  // parameter types rather than (lossily) re-exporting the Carbon signature
  // back to C++.
  const clang::FunctionProtoType* thunk_function_type = nullptr;
  if (auto thunk_id = target.function.thunk_id(); thunk_id.has_value()) {
    const auto& thunk = context.thunks().Get(thunk_id);
    const auto& thunk_signature = context.functions().Get(thunk.signature_id);
    if (const auto* clang_decl =
            FindExportedDecl(context, thunk_signature.first_decl_id())) {
      thunk_function_type = cast<clang::FunctionDecl>(clang_decl->decl())
                                ->getType()
                                ->getAs<clang::FunctionProtoType>();
    }
  }
  if (!thunk_function_type) {
    thunk_function_type =
        BuildCppToCarbonThunkFunctionType(context, loc_id, target, diagnose);
    if (!thunk_function_type) {
      return nullptr;
    }
  }

  clang::DeclarationNameInfo name_info(thunk_name, clang_loc);
  clang::QualType thunk_qual_type(thunk_function_type, 0);
  auto* tinfo =
      ast_context.getTrivialTypeSourceInfo(thunk_qual_type, clang_loc);

  bool uses_fp_intrin = false;
  bool inline_specified = true;
  auto constexpr_kind = clang::ConstexprSpecKind::Unspecified;
  auto trailing_requires_clause = clang::AssociatedConstraint();

  clang::FunctionDecl* thunk_function_decl = nullptr;
  if (auto* parent_class =
          dyn_cast<clang::CXXRecordDecl>(target.decl_context)) {
    if (target.export_as_constructor) {
      thunk_function_decl = clang::CXXConstructorDecl::Create(
          ast_context, parent_class, clang_loc, name_info, thunk_qual_type,
          tinfo,
          clang::ExplicitSpecifier{nullptr,
                                   clang::ExplicitSpecKind::ResolvedTrue},
          uses_fp_intrin, inline_specified, /* isImplicitlyDeclared= */ false,
          constexpr_kind);
    } else {
      thunk_function_decl = clang::CXXMethodDecl::Create(
          ast_context, parent_class, clang_loc, name_info, thunk_qual_type,
          tinfo, target.GetStorageClass(), uses_fp_intrin, inline_specified,
          constexpr_kind, clang_loc, trailing_requires_clause);
    }

    if (target.operator_kind != clang::OO_None) {
      // An operator comes from an `impl`, whose members are always public.
      thunk_function_decl->setAccess(clang::AS_public);
    } else {
      SetCppMethodAccess(context, target.function, thunk_function_decl);
    }

    // Carbon overriders are non-virtual in C++; only the corresponding thunk is
    // virtual.
    thunk_function_decl->setVirtualAsWritten(
        target.function.virtual_modifier !=
            SemIR::Function::VirtualModifier::None &&
        target.function.virtual_modifier !=
            SemIR::Function::VirtualModifier::Override);
    if (target.function.virtual_modifier ==
        SemIR::Function::VirtualModifier::Abstract) {
      cast<clang::CXXMethodDecl>(thunk_function_decl)->setIsPureVirtual(true);
    }
  } else {
    thunk_function_decl = clang::FunctionDecl::Create(
        ast_context, target.decl_context, clang_loc, name_info, thunk_qual_type,
        tinfo, clang::SC_None, uses_fp_intrin, inline_specified,
        /*hasWrittenPrototype=*/true, constexpr_kind, trailing_requires_clause);
  }

  llvm::SmallVector<clang::ParmVarDecl*> param_var_decls;
  for (auto [i, type] : llvm::enumerate(thunk_function_type->param_types())) {
    const auto& param = target.self_is_param && i == 0
                            ? *target.self_param
                            : target.explicit_params[i - target.self_is_param];
    clang::ParmVarDecl* thunk_param = clang::ParmVarDecl::Create(
        ast_context, thunk_function_decl, /*StartLoc=*/clang_loc,
        /*IdLoc=*/clang_loc, /*Id=*/nullptr, type,
        /*TInfo=*/nullptr, clang::SC_None, /*DefArg=*/nullptr);
    if (param.default_value_const_id.has_value()) {
      clang::Sema& sema = context.clang_sema();
      clang::Sema::ContextRAII context_raii(sema, thunk_function_decl);
      // Ensure that the evaluation context is not `Unevaluated`, as that
      // would cause code generation to fail.
      clang::EnterExpressionEvaluationContext evaluated(
          sema, clang::Sema::ExpressionEvaluationContext::PotentiallyEvaluated);
      auto* default_value_expr = BuildDefaultValueExpr(
          context, loc_id, target, i, param.pattern_inst_id,
          param.default_value_const_id);
      auto converted_result = context.clang_sema().ConvertParamDefaultArgument(
          thunk_param, default_value_expr, clang_loc);
      CARBON_CHECK(!converted_result.isInvalid());
      context.clang_sema().SetParamDefaultArgument(
          thunk_param, converted_result.get(), clang_loc);
    }
    param_var_decls.push_back(thunk_param);
  }
  thunk_function_decl->setParams(param_var_decls);
  target.decl_context->addHiddenDecl(thunk_function_decl);

  // Force the thunk to be inlined and discarded.
  thunk_function_decl->addAttr(
      clang::AlwaysInlineAttr::CreateImplicit(ast_context));
  thunk_function_decl->addAttr(
      clang::InternalLinkageAttr::CreateImplicit(ast_context));
  AddAbiTagIfPrivate(context, target.function, thunk_function_decl);

  return thunk_function_decl;
}

// Get an expr for accessing `this` in a method.
static auto GetThisArg(clang::Sema& sema, clang::SourceLocation clang_loc,
                       const clang::CXXMethodDecl* method_decl)
    -> clang::Expr* {
  // These pick up the method's `const` qualifier, if any.
  clang::QualType class_type = method_decl->getFunctionObjectParameterType();
  auto* this_expr = sema.BuildCXXThisExpr(clang_loc, method_decl->getThisType(),
                                          /*IsImplicit=*/true);
  return clang::UnaryOperator::Create(
      sema.getASTContext(), this_expr, clang::UO_Deref, class_type,
      clang::ExprValueKind::VK_LValue, clang::ExprObjectKind::OK_Ordinary,
      clang_loc, /*CanOverflow=*/false, clang::FPOptionsOverride());
}

// When the Carbon callee's `self` is a base class of the method's class, such
// as the C++ class that declares a virtual function that a Carbon class
// overrides, converts `this_arg` to that base. C++ lets a class override a
// virtual function of a base that it cannot otherwise convert to, such as a
// `private` base, and the this-adjustment of an override is not access checked,
// so neither is this conversion. An ambiguous base is still diagnosed. This is
// the conversion that a C-style cast to the base performs: Clang's
// `SK_CastDerivedToBaseLValue` in SemaInit.cpp ignores base access for those
// casts and builds the same `CK_DerivedToBase` cast. Returns the argument
// unchanged when no derived-to-base conversion applies.
static auto ConvertThisArgToCalleeSelfBase(clang::Sema& sema,
                                           clang::SourceLocation clang_loc,
                                           clang::Expr* this_arg,
                                           const clang::ParmVarDecl* self_param)
    -> clang::ExprResult {
  clang::ASTContext& ast_context = sema.getASTContext();
  clang::QualType derived_type = this_arg->getType();
  clang::QualType base_type =
      self_param->getType().getNonReferenceType().getUnqualifiedType();
  const auto* derived_decl = derived_type->getAsCXXRecordDecl();
  const auto* base_decl = base_type->getAsCXXRecordDecl();
  if (!derived_decl || !base_decl || !derived_decl->isDerivedFrom(base_decl)) {
    return this_arg;
  }
  clang::CXXCastPath path;
  if (sema.CheckDerivedToBaseConversion(derived_type, base_type, clang_loc,
                                        clang::SourceRange(clang_loc), &path,
                                        /*IgnoreAccess=*/true)) {
    return clang::ExprError();
  }
  clang::QualType cast_type =
      ast_context.getQualifiedType(base_type, derived_type.getQualifiers());
  return clang::ImplicitCastExpr::Create(
      ast_context, cast_type, clang::CK_DerivedToBase, this_arg, &path,
      clang::VK_LValue, clang::FPOptionsOverride());
}

// Create the body of a C++ thunk that calls a Carbon thunk. Clang converts
// each argument to the corresponding declared parameter type.
static auto BuildCppToCarbonThunkBody(Context& context,
                                      const FunctionInfo& target,
                                      clang::FunctionDecl* function_decl,
                                      clang::FunctionDecl* callee_function_decl)
    -> clang::StmtResult {
  clang::Sema& sema = context.clang_sema();
  clang::SourceLocation clang_loc = function_decl->getLocation();

  llvm::SmallVector<clang::Stmt*> stmts;

  // Create return storage if the target function returns non-void.
  const bool has_return_value = !function_decl->getReturnType()->isVoidType();
  clang::VarDecl* return_storage_var_decl = nullptr;
  clang::ExprResult return_storage_expr;
  if (has_return_value) {
    CARBON_CHECK(!target.export_as_constructor);
    auto& return_storage_ident =
        sema.getASTContext().Idents.get("return_storage");
    return_storage_var_decl =
        clang::VarDecl::Create(sema.getASTContext(), function_decl,
                               /*StartLoc=*/clang_loc,
                               /*IdLoc=*/clang_loc, &return_storage_ident,
                               function_decl->getReturnType(),
                               /*TInfo=*/nullptr, clang::SC_None);
    return_storage_var_decl->setNRVOVariable(true);
    return_storage_expr = sema.BuildDeclRefExpr(
        return_storage_var_decl, return_storage_var_decl->getType(),
        clang::VK_LValue, clang_loc);

    auto decl_group_ref = clang::DeclGroupRef(return_storage_var_decl);
    auto decl_stmt =
        sema.ActOnDeclStmt(clang::Sema::DeclGroupPtrTy::make(decl_group_ref),
                           clang_loc, clang_loc);
    stmts.push_back(decl_stmt.get());
  }

  llvm::SmallVector<clang::Expr*> call_args;
  // For methods, pass the `this` pointer as the first argument to the callee.
  if (target.self_param && !target.self_is_param) {
    clang::Expr* this_arg =
        GetThisArg(sema, clang_loc, cast<clang::CXXMethodDecl>(function_decl));
    if (!target.export_as_constructor &&
        callee_function_decl->getNumParams() > 0) {
      clang::ExprResult converted = ConvertThisArgToCalleeSelfBase(
          sema, clang_loc, this_arg, callee_function_decl->getParamDecl(0));
      if (converted.isInvalid()) {
        return clang::StmtError();
      }
      this_arg = converted.get();
    }
    call_args.push_back(this_arg);
  }
  for (auto* param : function_decl->parameters()) {
    clang::Expr* call_arg =
        sema.BuildDeclRefExpr(param, param->getType().getNonReferenceType(),
                              clang::VK_LValue, clang_loc);
    call_args.push_back(call_arg);
  }

  // If the target function returns non-void, the Carbon thunk takes an
  // extra output parameter referencing the return storage.
  if (has_return_value) {
    call_args.push_back(return_storage_expr.get());
  }

  if (target.export_as_constructor) {
    auto* class_decl = cast<clang::CXXRecordDecl>(target.decl_context);
    clang::QualType class_type =
        sema.getASTContext().getCanonicalTagType(class_decl);
    auto* callee_ctor_decl =
        llvm::cast<clang::CXXConstructorDecl>(callee_function_decl);
    llvm::SmallVector<clang::Expr*> converted_args;
    if (sema.CompleteConstructorCall(callee_ctor_decl, class_type, call_args,
                                     clang_loc, converted_args,
                                     /*AllowExplicit=*/true)) {
      CARBON_FATAL("CompleteConstructorCall failed");
    }
    auto call = sema.BuildCXXConstructExpr(
        clang_loc, class_type, callee_ctor_decl, /*Elidable=*/false,
        converted_args,
        /*HadMultipleCandidates=*/true, /*IsListInitialization=*/false,
        /*IsStdInitListInitialization=*/false,
        /*RequiresZeroInit=*/false, clang::CXXConstructionKind::Delegating,
        clang::SourceRange(clang_loc, clang_loc));
    auto* tinfo =
        context.ast_context().getTrivialTypeSourceInfo(class_type, clang_loc);
    auto* ctor_initializer =
        new (context.ast_context()) clang::CXXCtorInitializer(
            context.ast_context(), tinfo, clang_loc, call.get(), clang_loc);
    CARBON_CHECK(call.isUsable());
    sema.SetDelegatingInitializer(
        llvm::cast<clang::CXXConstructorDecl>(function_decl), ctor_initializer);
  } else {
    clang::ExprResult callee = sema.BuildDeclRefExpr(
        callee_function_decl, callee_function_decl->getType(),
        clang::VK_PRValue, clang_loc);
    clang::ExprResult call = sema.BuildCallExpr(
        nullptr, callee.get(), clang_loc, call_args, clang_loc);
    if (!call.isUsable()) {
      return clang::StmtError();
    }
    stmts.push_back(call.get());

    if (has_return_value) {
      // Return `return_storage` by value. The variable is an NRVO candidate,
      // so CodeGen constructs it directly in the return slot and ignores the
      // returned expression, but the AST should still model a by-value return
      // (a prvalue) rather than returning an lvalue referring to the local.
      clang::QualType return_type = return_storage_var_decl->getType();
      clang::Expr* return_val_expr = sema.BuildDeclRefExpr(
          return_storage_var_decl, return_type, clang::VK_LValue, clang_loc);
      if (auto* record_decl = return_type->getAsCXXRecordDecl()) {
        // Find a move constructor (if it exists, and creating the decl if it's
        // implicit), and create an expression to call it. The expression isn't
        // marked as elidable, which Clang expects only for a construction from
        // a temporary object. The return statement names the NRVO candidate.
        sema.ForceDeclarationOfImplicitMembers(record_decl);
        auto ctor = llvm::find_if(record_decl->ctors(), [](auto* ctor) {
          return ctor->isMoveConstructor();
        });
        if (ctor != record_decl->ctor_end()) {
          llvm::SmallVector<clang::Expr*> args;
          args.push_back(return_val_expr);

          return_val_expr = clang::CXXConstructExpr::Create(
              context.ast_context(), return_type,
              /*Loc=*/clang_loc, *ctor,
              /*Elidable=*/false, args,
              /*HadMultipleCandidates=*/false,
              /*ListInitialization=*/false,
              /*StdInitListInitialization=*/false,
              /*ZeroInitialization=*/false,
              clang::CXXConstructionKind::Complete,
              /*ParenOrBraceRange=*/clang_loc);
        }
      } else if (!return_type->isNullPtrType()) {
        return_val_expr = clang::ImplicitCastExpr::Create(
            sema.getASTContext(), return_type, clang::CK_LValueToRValue,
            return_val_expr, /*BasePath=*/nullptr, clang::VK_PRValue,
            clang::FPOptionsOverride());
      }
      auto* return_stmt =
          clang::ReturnStmt::Create(sema.getASTContext(), clang_loc,
                                    return_val_expr, return_storage_var_decl);
      stmts.push_back(return_stmt);
    }
  }
  return clang::CompoundStmt::Create(sema.getASTContext(), stmts,
                                     clang::FPOptionsOverride(), clang_loc,
                                     clang_loc);
}

// Create a Carbon thunk that calls the target. Pass arguments by value when
// the Carbon and C++ calling conventions agree.
static auto BuildCarbonToCarbonThunk(Context& context, SemIR::LocId loc_id,
                                     const FunctionInfo& target,
                                     const clang::FunctionDecl& cpp_thunk)
    -> FunctionInfo {
  // Get the thunk's parameters. These match the callee parameters, with
  // the addition of an output parameter for the callee's return value
  // (if it has one).
  llvm::SmallVector<SemIR::TypeId> thunk_param_type_ids;
  for (const auto& param : target.explicit_params) {
    thunk_param_type_ids.push_back(param.type_id);
  }
  if (target.return_type_id != SemIR::TypeId::None) {
    thunk_param_type_ids.push_back(target.return_type_id);
  }

  // If this thunk will be exposed as a C++ constructor, we put the output
  // parameter first to match the Itanium constructor ABI.
  //
  // Some C++ ABIs also return `this` from constructors. We don't model that
  // here; instead, lowering defines the thunk in the LLVM function Clang
  // creates for its C++ declaration, and returns `this` if Clang's signature
  // does. See `FileContext::GetCppThunkLLVMFunction`.
  if (target.export_as_constructor) {
    CARBON_CHECK(target.return_type_id != SemIR::TypeId::None);
    std::rotate(thunk_param_type_ids.begin(), thunk_param_type_ids.end() - 1,
                thunk_param_type_ids.end());
  }

  llvm::SmallVector<ParamPatternKind> thunk_param_kinds(
      thunk_param_type_ids.size(), ParamPatternKind::Ref);
  // Only optimize ordinary explicit inputs. The object parameter and return
  // storage stay indirect, as do the arguments of a delegating constructor.
  if (!target.export_as_constructor) {
    CARBON_CHECK(cpp_thunk.getNumParams() ==
                 target.explicit_params.size() + target.self_is_param);
    for (auto [i, param] : llvm::enumerate(target.explicit_params)) {
      if (param.kind == ParamPatternKind::Value &&
          IsSimpleCppValueAbiType(context.ast_context(),
                                  cpp_thunk
                                      .getParamDecl(i + target.self_is_param)
                                      ->getType())) {
        thunk_param_kinds[i] = ParamPatternKind::Value;
      }
    }
  }
  auto carbon_thunk_function_id =
      MakeGeneratedFunctionDecl(
          context, loc_id,
          {.parent_scope_id = target.thunk_parent_scope_id,
           .name_id = target.thunk_name_id,
           .self_type_id = target.GetSelfTypeId(),
           .param_type_ids = thunk_param_type_ids,
           .param_kinds = thunk_param_kinds})
          .second;
  auto thunk_id =
      context.thunks().Add({.callee_id = target.function.first_decl_id(),
                            .specific_id = target.specific_id});
  context.functions().Get(carbon_thunk_function_id).SetCppThunk(thunk_id);

  // The members of an `overload fn` set share a name, and this thunk is a
  // generated function of its own — not a set member — so the member's
  // `:overload<N>` mangling marker does not reach the thunk's symbol by itself:
  // two members' thunks would mangle equal, and lowering's
  // `GetOrCreateFunction` would silently reuse the first member's thunk for the
  // second. Carry the member's set-relative index on the thunk so the mangler
  // keys it the same way it keys the member (`_CF:overload<N>:cpp_thunk...`,
  // unspellable in Carbon source). The thunk is not a set member, so
  // `overload_set_id` stays unset.
  context.functions().Get(carbon_thunk_function_id).overload_index =
      target.function.overload_index;

  BuildThunkDefinitionForExport(
      context, carbon_thunk_function_id, target.function_id,
      context.functions().Get(carbon_thunk_function_id).first_decl_id(),
      target.function.first_decl_id(), target.scope_specific_id,
      target.export_as_constructor, target.specific_id);

  return FunctionInfo(context, carbon_thunk_function_id,
                      SemIR::SpecificId::None, SemIR::SpecificId::None,
                      context.functions().Get(carbon_thunk_function_id),
                      target.decl_context, target.export_as_constructor);
}

static auto ExportNonGenericFunctionDeclToCpp(Context& context,
                                              SemIR::LocId loc_id,
                                              const FunctionInfo& target,
                                              bool diagnose = true)
    -> clang::FunctionDecl* {
  return BuildCppToCarbonThunkDecl(context, loc_id, target,
                                   target.GetCppName(context), diagnose);
}

auto ExportVirtualFunctionDeclToCpp(Context& context, SemIR::LocId loc_id,
                                    clang::CXXRecordDecl* parent,
                                    SemIR::FunctionId function_id)
    -> clang::CXXMethodDecl* {
  FunctionInfo target(context, function_id, SemIR::SpecificId::None,
                      SemIR::SpecificId::None,
                      context.functions().Get(function_id), parent,
                      /*export_as_constructor=*/false);
  return cast_or_null<clang::CXXMethodDecl>(
      ExportNonGenericFunctionDeclToCpp(context, loc_id, target));
}

static auto BuildCppToCarbonThunk(Context& context, SemIR::LocId loc_id,
                                  const FunctionInfo& target,
                                  clang::FunctionDecl* thunk_function_decl)
    -> void {
  // Create a Carbon thunk with a C++-compatible calling convention.
  auto carbon_thunk_target =
      BuildCarbonToCarbonThunk(context, loc_id, target, *thunk_function_decl);

  // Create a `clang::FunctionDecl` that can be used to call the Carbon thunk.
  auto* carbon_function_decl = BuildCppFunctionDeclForNonGenericCarbonFn(
      context, loc_id, carbon_thunk_target);
  if (!carbon_function_decl) {
    // CAUTION: this bail leaves `thunk_function_decl` BODYLESS while callers
    // (`ExportNonGenericFunctionToCpp`) still return it non-null, so a
    // consumer that embeds a reference to the exported decl — e.g. a Carbon
    // function converted to a C++ function pointer
    // (`ExportFunctionToCppPointerConversion`) — would get an address-taken
    // internal function with no definition: a LINK-time undefined-symbol error,
    // not a check-time diagnostic. Today no concrete divergence is known: this
    // bail fires only when `BuildCppFunctionDeclForNonGenericCarbonFn` fails to
    // map a signature type, and the types it maps were already mapped (or
    // shortcut through an imported C++ signature) by
    // `BuildCppToCarbonThunkDecl` — whose failures return null and propagate —
    // before this point. If these two mappings ever diverge, the failure mode
    // above is what a silent return here produces — prefer surfacing a
    // diagnostic over returning.
    return;
  }

  // Map the Carbon thunk to its C++ declaration, so that lowering can define
  // the thunk in the same LLVM function that Clang uses to call it.
  SemIR::ClangDeclSignature carbon_function_signature{
      .kind = SemIR::ClangDeclSignature::Normal,
      .num_params = static_cast<int32_t>(carbon_function_decl->getNumParams())};
  carbon_function_signature.passing_modes.assign(
      carbon_function_signature.num_params,
      SemIR::ClangDeclSignature::PassingMode::ByValue);
  context.clang_decls().Add(
      {.key = SemIR::ClangDeclKey::ForFunctionDecl(
           carbon_function_decl, context.clang_decl_signatures().Add(
                                     std::move(carbon_function_signature))),
       .inst_id = carbon_thunk_target.function.first_decl_id()});

  // Build the thunk function body.
  clang::Sema& sema = context.clang_sema();
  clang::Sema::ContextRAII context_raii(sema, thunk_function_decl);
  // Ensure that the evaluation context is not `Unevaluated`, as that
  // would cause code generation to fail.
  clang::EnterExpressionEvaluationContext evaluated(
      sema, clang::Sema::ExpressionEvaluationContext::PotentiallyEvaluated);
  sema.ActOnStartOfFunctionDef(nullptr, thunk_function_decl);
  clang::StmtResult body = BuildCppToCarbonThunkBody(
      context, target, thunk_function_decl, carbon_function_decl);
  if (body.isInvalid()) {
    // Clang has diagnosed the failure. Finish the function with an empty body
    // so that its scope is closed, and keep it out of code generation.
    thunk_function_decl->setInvalidDecl();
    clang::SourceLocation clang_loc = thunk_function_decl->getLocation();
    body = clang::CompoundStmt::Create(sema.getASTContext(), {},
                                       clang::FPOptionsOverride(), clang_loc,
                                       clang_loc);
    sema.ActOnFinishFunctionBody(thunk_function_decl, body.get());
    return;
  }
  sema.ActOnFinishFunctionBody(thunk_function_decl, body.get());

  context.clang_sema().getASTConsumer().HandleTopLevelDecl(
      clang::DeclGroupRef(thunk_function_decl));
}

auto DefineExportedVirtualFunction(Context& context, SemIR::LocId loc_id,
                                   SemIR::FunctionId callee_function_id,
                                   clang::CXXMethodDecl* method_decl) -> void {
  const SemIR::Function& callee = context.functions().Get(callee_function_id);
  FunctionInfo target_function_info(
      context, callee_function_id, SemIR::SpecificId::None,
      SemIR::SpecificId::None, callee, method_decl->getDeclContext(),
      /*export_as_constructor=*/false);
  BuildCppToCarbonThunk(context, loc_id, target_function_info, method_decl);
}

// Creates a `clang::FunctionDecl` that calls the Carbon function in `target`.
//
// Returns nullptr if an error occurs.
static auto ExportNonGenericFunctionToCpp(Context& context, SemIR::LocId loc_id,
                                          const FunctionInfo& target)
    -> clang::FunctionDecl* {
  auto* thunk_function_decl =
      ExportNonGenericFunctionDeclToCpp(context, loc_id, target);
  if (!thunk_function_decl) {
    return nullptr;
  }

  BuildCppToCarbonThunk(context, loc_id, target, thunk_function_decl);
  return thunk_function_decl;
}

auto ExportFunctionSpecializationToCpp(
    Context& context, clang::FunctionTemplateDecl* function_template_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool {
  // Map from the `clang::FunctionTemplateDecl` to the Carbon `FunctionDecl`.
  auto clang_decl_id = context.clang_decls().LookupId(
      SemIR::ClangDeclKey(function_template_decl));
  if (clang_decl_id == SemIR::ClangDeclId::None) {
    return false;
  }
  SemIR::InstId inst_id = context.clang_decls().Get(clang_decl_id).inst_id;
  CARBON_CHECK(inst_id.has_value());
  auto target_function_decl =
      context.insts().GetAs<SemIR::FunctionDecl>(inst_id);
  auto target_function =
      context.functions().Get(target_function_decl.function_id);

  SemIR::LocId loc_id(target_function.first_decl_id());

  // Create a specific, and use that to convert return type and
  // parameters with symbolic types to concrete types.
  auto specific_id = MakeSpecificForTemplateArgs(
      context, loc_id, target_function.generic_id, template_args);
  if (specific_id == SemIR::SpecificId::None) {
    return false;
  }
  if (!ResolveReturnTypeInSpecific(context, loc_id, target_function,
                                   specific_id)) {
    return false;
  }

  auto* decl_context = function_template_decl->getDeclContext();
  FunctionInfo target(context, target_function_decl.function_id, specific_id,
                      SemIR::SpecificId::None, target_function, decl_context,
                      llvm::isa<clang::CXXConstructorDecl>(
                          function_template_decl->getTemplatedDecl()));

  // Build the thunks. Mark the C++ thunk as a template specialization before
  // building its body, because Clang's code generator names the function when
  // the body is handed to it, and the name must include the template
  // arguments.
  auto* function_decl =
      ExportNonGenericFunctionDeclToCpp(context, loc_id, target);
  if (!function_decl) {
    return false;
  }
  auto* template_arg_list = clang::TemplateArgumentList::CreateCopy(
      context.ast_context(), template_args);
  function_decl->setFunctionTemplateSpecialization(
      function_template_decl, template_arg_list,
      /*InsertPos=*/llvm::FoldingSetInsertToken(),
      clang::TSK_ExplicitSpecialization,
      /*TemplateArgsAsWritten=*/nullptr,
      /*PointOfInstantiation=*/clang::SourceLocation());
  BuildCppToCarbonThunk(context, loc_id, target, function_decl);

  return true;
}

// Returns whether a Carbon function should be exported as a templated function,
// or just a regular function.
static auto DoesFunctionRequireTemplate(Context& context,
                                        const SemIR::Function& function,
                                        SemIR::SpecificId scope_specific_id)
    -> bool {
  // If the function isn't generic, no reason to create a template.
  if (!function.generic_id.has_value()) {
    return false;
  }

  // If the enclosing scope is not generic, then a generic function needs a
  // template.
  if (!scope_specific_id.has_value()) {
    return true;
  }

  const auto& generic = context.generics().Get(function.generic_id);
  auto bindings = context.inst_blocks().Get(generic.bindings_id);

  const auto& scope_specific = context.specifics().Get(scope_specific_id);
  auto scope_specific_args = context.inst_blocks().Get(scope_specific.args_id);

  // If the function doesn't add any additional generic bindings on top of the
  // enclosing scope, then no template is needed.
  CARBON_CHECK(bindings.size() >= scope_specific_args.size());
  return bindings.size() > scope_specific_args.size();
}

// Creates a `clang::FunctionTemplateDecl` for a generic Carbon function.
//
// Returns nullptr if an error occurs.
static auto ExportGenericFunctionToCpp(Context& context, SemIR::LocId loc_id,
                                       const FunctionInfo& callee)
    -> clang::FunctionTemplateDecl* {
  auto clang_loc = GetCppLocation(context, loc_id);

  auto* template_param_list = ExportGenericBindings(
      context, loc_id, callee.function.generic_id, callee.decl_context);
  if (!template_param_list) {
    return nullptr;
  }

  auto* function_decl =
      BuildCppFunctionDeclForGenericCarbonFn(context, loc_id, callee);
  if (!function_decl) {
    return nullptr;
  }

  AddAbiTagIfPrivate(context, callee.function, function_decl);

  auto* template_decl = clang::FunctionTemplateDecl::Create(
      context.ast_context(), callee.decl_context, clang_loc,
      function_decl->getDeclName(), template_param_list, function_decl);
  function_decl->setDescribedFunctionTemplate(template_decl);

  return template_decl;
}

// Exports the given function to C++ and returns the exported `NamedDecl`,
// or `nullptr` if an error was diagnosed.
static auto ExportFunctionToCpp(Context& context, SemIR::LocId loc_id,
                                SemIR::FunctionId callee_function_id,
                                SemIR::SpecificId scope_specific_id)
    -> clang::NamedDecl* {
  const auto& function = context.functions().Get(callee_function_id);
  if (function.has_pending_deduced_return_type()) {
    context.TODO(loc_id,
                 "export of function before its return type is deduced");
    return nullptr;
  }

  bool requires_template =
      DoesFunctionRequireTemplate(context, function, scope_specific_id);
  if (requires_template && context.name_scopes().InstIs<SemIR::ClassDecl>(
                               function.parent_scope_id)) {
    context.TODO(loc_id, "support exporting generic member functions");
    return nullptr;
  }

  auto specific_id = SemIR::SpecificId::None;
  if (!requires_template && function.generic_id.has_value()) {
    specific_id = CopySpecificToGeneric(context, loc_id, scope_specific_id,
                                        function.generic_id);
    if (!ResolveReturnTypeInSpecific(context, loc_id, function, specific_id)) {
      context.TODO(loc_id,
                   "export of function before its return type is deduced");
      return nullptr;
    }
  }

  auto target =
      BuildFunctionInfo(context, loc_id, callee_function_id,
                        /*callee_specific_id=*/specific_id, scope_specific_id);
  if (!target) {
    return nullptr;
  }

  if (requires_template) {
    CARBON_CHECK(!llvm::isa<clang::CXXRecordDecl>(target->decl_context));
    // A variadic function would be a function template over a parameter pack;
    // its deduced arity has no name to export.
    if (llvm::any_of(
            context.inst_blocks().GetOrEmpty(
                target->function.param_patterns_id),
            [&](SemIR::InstId pattern_id) {
              return context.insts().Is<SemIR::PackExpansionPattern>(
                  context.constant_values().GetConstantInstId(pattern_id));
            })) {
      context.TODO(loc_id, "exporting a variadic function to C++");
      return nullptr;
    }
    return ExportGenericFunctionToCpp(context, loc_id, *target);
  }

  return ExportNonGenericFunctionToCpp(context, loc_id, *target);
}

// Returns the key of `clang_function_decl`, a C++ declaration that was exported
// for a Carbon function.
static auto GetExportedFunctionKey(Context& context,
                                   clang::FunctionDecl* clang_function_decl)
    -> SemIR::ClangDeclKey {
  SemIR::ClangDeclSignature thunk_signature{
      .kind = SemIR::ClangDeclSignature::Normal,
      .num_params = static_cast<int32_t>(clang_function_decl->getNumParams())};
  thunk_signature.passing_modes.assign(
      thunk_signature.num_params,
      SemIR::ClangDeclSignature::PassingMode::ByValue);
  return SemIR::ClangDeclKey::ForFunctionDecl(
      clang_function_decl,
      context.clang_decl_signatures().Add(std::move(thunk_signature)));
}

auto GetOrExportFunctionToCpp(Context& context, SemIR::LocId loc_id,
                              SemIR::FunctionId function_id,
                              SemIR::SpecificId scope_specific_id)
    -> clang::NamedDecl* {
  // As in `ExportClassToCpp`.
  Diagnostics::UntrapScope untrap(&context.emitter());

  SemIR::Function& function = context.functions().Get(function_id);
  if (auto clang_decl_id = context.clang_decls().LookupId(
          function.first_decl_id(), scope_specific_id);
      clang_decl_id.has_value()) {
    return llvm::cast<clang::NamedDecl>(
        context.clang_decls().Get(clang_decl_id).decl());
  }
  if (!scope_specific_id.has_value()) {
    if (const auto* clang_decl =
            FindExportedDecl(context, function.first_decl_id())) {
      return llvm::cast<clang::NamedDecl>(clang_decl->decl());
    }
  }

  auto* named_decl =
      ExportFunctionToCpp(context, loc_id, function_id, scope_specific_id);
  if (!named_decl) {
    return nullptr;
  }
  if (!scope_specific_id.has_value()) {
    AddExportedDecl(context, context.functions().Get(function_id).first_decl_id(),
                    named_decl);
  }

  if (auto* function_template_decl =
          llvm::dyn_cast<clang::FunctionTemplateDecl>(named_decl)) {
    context.clang_decls().Add(
        {.key = SemIR::ClangDeclKey::ForNonFunctionDecl(function_template_decl),
         .inst_id = function.first_decl_id(),
         .specific_id = scope_specific_id});
    return function_template_decl;
  }

  auto* clang_function_decl = llvm::cast<clang::FunctionDecl>(named_decl);
  context.clang_decls().Add(
      {.key = GetExportedFunctionKey(context, clang_function_decl),
       .inst_id = function.first_decl_id(),
       .specific_id = scope_specific_id});
  return clang_function_decl;
}

auto ExportFunctionToCppPointerConversion(
    Context& context, SemIR::InstId src_id, SemIR::FunctionType src_type,
    SemIR::CppFunctionPointerType dest_type, bool diagnose) -> bool {
  if (src_type.specific_id.has_value()) {
    context.TODO(
        src_id,
        "can't convert generic function specific to a C++ function pointer");
    return false;
  }
  auto* src_clang_decl = GetOrExportFunctionToCpp(context, SemIR::LocId(src_id),
                                                  src_type.function_id);
  if (src_clang_decl == nullptr) {
    return false;
  }

  // A generic function with only type bindings exports as a
  // `clang::FunctionTemplateDecl`, which has no function type to point to (a
  // generic with a non-type binding fails inside the export above instead).
  // Diagnose rather than assert, as the `specific_id` case does.
  if (!llvm::isa<clang::FunctionDecl>(src_clang_decl)) {
    if (diagnose) {
      context.TODO(src_id,
                   "can't convert generic function to a C++ function pointer");
    }
    return false;
  }

  clang::QualType src_fn_type(src_clang_decl->getFunctionType(), /*Quals=*/0);
  clang::QualType src_ptr_type;
  if (const auto* src_method_decl =
          llvm::dyn_cast<clang::CXXMethodDecl>(src_clang_decl);
      src_method_decl != nullptr && src_method_decl->isInstance()) {
    src_ptr_type = context.ast_context().getMemberPointerType(
        src_fn_type, std::nullopt, src_method_decl->getParent());
  } else {
    src_ptr_type = context.ast_context().getPointerType(src_fn_type);
  }

  // TODO: consider directly diagnosing things like function pointer/method
  // pointer mismatch, or parent type mismatch, rather than deferring them to
  // the general pointer type mismatch diagnostic below.

  auto dest_function_ptr_type_info =
      context.clang_function_pointer_types().Get(dest_type.clang_type_id);
  clang::QualType dest_ptr_type(dest_function_ptr_type_info.clang_type,
                                /*Quals=*/0);

  if (src_ptr_type.getCanonicalType() != dest_ptr_type.getCanonicalType()) {
    if (diagnose) {
      auto function = context.functions().Get(src_type.function_id);
      CARBON_DIAGNOSTIC(
          ExportedFunctionPtrTypeMismatch, Error,
          "can't convert exported {0:member |}function pointer to `{1}`",
          Diagnostics::BoolAsSelect, CppType);
      CARBON_DIAGNOSTIC_LABEL(ExportedFromFunction,
                              "function exported with pointer type `{0}`",
                              CppType);
      context.emitter()
          .Build(src_id, ExportedFunctionPtrTypeMismatch,
                 src_ptr_type->isMemberFunctionPointerType(), dest_ptr_type)
          .Attach(function.first_decl_id(), ExportedFromFunction, src_ptr_type)
          .Emit();
    }
    return false;
  }

  return true;
}

// Returns whether the given class has any abstract methods.
static auto HasAnyAbstractMethods(Context& context,
                                  const SemIR::Class& class_info,
                                  SemIR::SpecificId class_specific_id) -> bool {
  auto vtable_id = LoadClassVtable(context, class_info, class_specific_id);
  if (!vtable_id.has_value()) {
    return false;
  }
  const auto& vtable = context.vtables().Get(vtable_id);
  for (auto virtual_fn_id :
       context.inst_blocks().Get(vtable.virtual_functions_id)) {
    // A C++ vtable has holes, such as for destructors.
    if (!virtual_fn_id.has_value()) {
      continue;
    }
    auto virtual_fn = DecomposeVirtualFunction(context.sem_ir(), virtual_fn_id,
                                               class_specific_id);
    if (context.functions().Get(virtual_fn.function_id).virtual_modifier ==
        SemIR::Function::VirtualModifier::Abstract) {
      return true;
    }
  }
  return false;
}

auto IsTriviallyCopyableForExport(Context& context, SemIR::LocId loc_id,
                                  const SemIR::Class& class_info,
                                  SemIR::ClassType class_type) -> bool {
  // Generic classes and specifics keep the existing (separately gated)
  // destructor-export path.
  if (class_info.generic_id.has_value() || class_type.specific_id.has_value()) {
    return false;
  }
  // Bases, dynamic classes, and abstract classes have non-trivial special
  // members or need the (possibly pure-virtual) destructor declaration. The
  // shape gate is shared with the nested-class recursion inside
  // `IsTriviallyDestructible`, so nested class fields pass the same checks.
  if (!HasTrivialClassShapeForExport(class_info)) {
    return false;
  }
  // The destroy half rides the destroy machinery's own classification (one
  // predicate, not a parallel walk).
  return IsTriviallyDestructible(context, loc_id, class_info.self_type_id);
}

auto DeclareExportedDestructor(Context& context, const SemIR::Class& class_info,
                               clang::CXXRecordDecl* record_decl)
    -> clang::CXXDestructorDecl* {
  auto clang_loc = record_decl->getLocation();

  // TODO: Add support for exporting specific classes.
  const auto specific_id = SemIR::SpecificId::None;

  // Create C++ destructor decl.
  auto class_type = context.ast_context().getCanonicalTagType(record_decl);
  auto name =
      context.ast_context().DeclarationNames.getCXXDestructorName(class_type);
  clang::DeclarationNameInfo name_info(name, clang_loc);
  clang::QualType type = context.ast_context().getFunctionType(
      context.ast_context().VoidTy, llvm::ArrayRef<clang::QualType>(),
      clang::FunctionProtoType::ExtProtoInfo().withExceptionSpec(
          clang::EST_BasicNoexcept));
  auto* cpp_destructor_decl = clang::CXXDestructorDecl::Create(
      context.ast_context(), record_decl,
      /*StartLoc=*/clang_loc, name_info, type, /*TInfo=*/nullptr,
      /*UsesFPIntrin=*/false, /*isInline=*/true, /*isImplicitlyDeclared=*/true,
      clang::ConstexprSpecKind::Unspecified);
  cpp_destructor_decl->setAccess(clang::AS_public);

  // Find and register any base class virtual destructors that this destructor
  // overrides. This marks the destructor as implicitly virtual if needed.
  context.clang_sema().AddOverriddenMethods(record_decl, cpp_destructor_decl);

  // If the class is abstract and has no abstract methods, we need to mark the
  // destructor as pure virtual.
  if (class_info.inheritance_kind == SemIR::Class::InheritanceKind::Abstract &&
      !HasAnyAbstractMethods(context, class_info, specific_id)) {
    if (cpp_destructor_decl->isVirtual()) {
      cpp_destructor_decl->setIsPureVirtual(true);
    } else {
      context.TODO(class_info.definition_id,
                   "exporting abstract class with no abstract methods and "
                   "non-virtual destructor to C++");
    }
  }

  return cpp_destructor_decl;
}

auto DefineExportedDestructor(Context& context,
                              clang::CXXDestructorDecl* cpp_destructor_decl)
    -> void {
  auto class_type = SemIR::GetAsCarbonOwnedClass(
      context.sem_ir(), cpp_destructor_decl->getParent());
  CARBON_CHECK(class_type);
  const auto& class_info = context.classes().Get(class_type->second.class_id);
  SemIR::LocId loc_id(class_info.first_decl_id());
  auto clang_loc = cpp_destructor_decl->getLocation();
  clang::Sema& sema = context.clang_sema();

  // Create the Carbon thunk that runs the class's own `DestroyImpl.Op`, and
  // get a C++ function decl for calling it.
  // TODO: Once we support exporting specific classes, export the specific
  // destructor here rather than a generic one.
  auto thunk_function_id = BuildDestroyThunk(context, loc_id, class_info);
  FunctionInfo thunk_target(context, thunk_function_id, SemIR::SpecificId::None,
                            SemIR::SpecificId::None,
                            context.functions().Get(thunk_function_id),
                            cpp_destructor_decl->getParent(),
                            /*export_as_constructor=*/false);
  auto* cpp_function_decl =
      BuildCppFunctionDeclForNonGenericCarbonFn(context, loc_id, thunk_target);
  if (!cpp_function_decl) {
    return;
  }

  // Build the destructor body.
  clang::Sema::ContextRAII context_raii(sema, cpp_destructor_decl);
  sema.ActOnStartOfFunctionDef(nullptr, cpp_destructor_decl);

  // Create a clang call expr to call the Carbon thunk.
  clang::ExprResult callee =
      sema.BuildDeclRefExpr(cpp_function_decl, cpp_function_decl->getType(),
                            clang::VK_PRValue, clang_loc);
  llvm::SmallVector<clang::Expr*> call_args;
  call_args.push_back(GetThisArg(sema, clang_loc, cpp_destructor_decl));
  clang::ExprResult call = sema.BuildCallExpr(nullptr, callee.get(), clang_loc,
                                              call_args, clang_loc);

  sema.ActOnFinishFunctionBody(cpp_destructor_decl, call.get());

  // Code that uses the destructor may have been generated already.
  sema.getASTConsumer().HandleTopLevelDecl(
      clang::DeclGroupRef(cpp_destructor_decl));
}

auto ExportVarToCpp(Context& context, SemIR::InstId inst_id,
                    SemIR::VarStorage var_storage) -> clang::VarDecl* {
  // Check if the variable was already exported and return the existing
  // `VarDecl` if so. Note that the `pattern_id` is used as the key
  // rather than the `InstId` for the `VarStorage`.
  if (const auto* clang_decl =
          FindExportedDecl(context, var_storage.pattern_id, inst_id)) {
    return cast<clang::VarDecl>(clang_decl->decl());
  }

  // Look up the entity name and check the scope.
  LoadImportRef(context, var_storage.pattern_id);
  auto entity_name_id = GetFirstBindingNameFromPatternId(
      context.sem_ir(), var_storage.pattern_id);
  const auto& entity_name = context.entity_names().Get(entity_name_id);
  const auto& name_scope =
      context.name_scopes().Get(entity_name.parent_scope_id);
  auto scope_inst = context.insts().Get(name_scope.inst_id());
  CARBON_CHECK(scope_inst.Is<SemIR::Namespace>() ||
               scope_inst.Is<SemIR::ClassDecl>());

  // Map the parent scope into the C++ AST.
  SemIR::LocId loc_id(inst_id);
  auto* decl_context =
      ExportNameScopeToCpp(context, loc_id, entity_name.parent_scope_id);
  if (!decl_context) {
    return nullptr;
  }

  // Map the type.
  auto cpp_type = MapToCppType(context, var_storage.type_id);
  if (cpp_type.isNull()) {
    context.TODO(loc_id, "failed to map Carbon type to C++");
    return nullptr;
  }

  // Create the `clang::VarDecl` and add it to `clang_decls()`.
  auto clang_loc = GetCppLocation(context, loc_id);
  auto* identifier_info = GetClangIdentifierInfo(context, entity_name.name_id);
  auto* var_decl = clang::VarDecl::Create(
      context.ast_context(), decl_context,
      /*StartLoc=*/clang_loc, /*IdLoc=*/clang_loc, identifier_info, cpp_type,
      /*TInfo=*/nullptr, clang::SC_Extern);
  context.clang_decls().Add(
      {.key = SemIR::ClangDeclKey::ForNonFunctionDecl(var_decl),
       .inst_id = var_storage.pattern_id,
       .var_storage_inst_id = inst_id});
  AddExportedDecl(context, var_storage.pattern_id, var_decl);

  if (scope_inst.Is<SemIR::ClassDecl>()) {
    SetCppClassMemberAccess(name_scope, entity_name.name_id, var_decl);
  }

  // Set the Carbon mangled variable name.
  // TODO: do we need to apply the platform mangling, like we do for exported
  // functions?
  auto [file, pattern_id] = SemIR::GetCanonicalFileAndInstId(
      &context.sem_ir(), var_storage.pattern_id);
  // An imported C++ declaration is not a Carbon definition in its source
  // file. Keep its existing local mapping.
  if (const auto* decl = file->clang_decls().Lookup(pattern_id);
      decl && decl->is_imported) {
    file = &context.sem_ir();
    pattern_id = var_storage.pattern_id;
  }
  SemIR::Mangler m(*file, context.total_ir_count(),
                   context.mangle_string_fingerprint());
  // Use the selected binding directly. MangleGlobalVariable follows the
  // import again, even when we kept the local pattern for a C++ declaration.
  auto binding_id = GetFirstBindingNameFromPatternId(*file, pattern_id);
  std::string mangled_name = m.MangleGlobalBinding(binding_id, pattern_id);
  var_decl->addAttr(
      clang::AsmLabelAttr::Create(context.ast_context(), mangled_name));

  if (!decl_context->isRecord()) {
    const auto& name = file->entity_names().Get(binding_id);
    if (file->name_scopes().GetPrivateLibrary(name.name_id,
                                              name.parent_scope_id)) {
      AddPrivateAbiTag(context, var_decl, m.MangleDeclFingerprint(pattern_id));
    }
  }

  return var_decl;
}

// Returns the IR that defines `class_info`, which is `Local` if it is this IR,
// or `None` if the class has no owning declaration.
static auto GetClassDefiningIR(Context& context, const SemIR::Class& class_info)
    -> SemIR::ImportIRId {
  if (!class_info.first_owning_decl_id.has_value()) {
    return SemIR::ImportIRId::None;
  }
  return GetCanonicalImportIRInst(context, class_info.first_owning_decl_id)
      .ir_id();
}

// Returns the function that a complete impl has for the member of its interface
// at `index`, or `nullopt` if the member is not a function. A member that the
// impl takes from the interface's `default fn` is skipped too: a thunk cannot
// yet call it with its own specific.
static auto TryGetImplMemberFunction(Context& context, const SemIR::Impl& impl,
                                     SemIR::ElementIndex index)
    -> std::optional<SemIR::FunctionType> {
  // An imported impl's witness can be an error.
  LoadImportRef(context, impl.witness_id);
  auto witness = context.insts().TryGetAs<SemIR::ImplWitness>(
      context.constant_values().GetConstantInstId(impl.witness_id));
  if (!witness) {
    return std::nullopt;
  }
  LoadImportRef(context, witness->witness_table_id);
  auto table = context.insts().GetAs<SemIR::ImplWitnessTable>(
      context.constant_values().GetConstantInstId(witness->witness_table_id));
  auto entry_id = context.inst_blocks().Get(table.elements_id)[index.index];
  LoadImportRef(context, entry_id);
  auto fn_type = context.types().TryGetAs<SemIR::FunctionType>(
      context.insts()
          .Get(context.constant_values().GetConstantInstId(entry_id))
          .type_id());
  if (!fn_type) {
    return std::nullopt;
  }
  auto parent_scope_id =
      context.functions().Get(fn_type->function_id).parent_scope_id;
  const auto& interface = context.interfaces().Get(impl.interface.interface_id);
  if (parent_scope_id == interface.scope_with_self_id ||
      parent_scope_id == interface.scope_without_self_id) {
    return std::nullopt;
  }
  return fn_type;
}

namespace {
// A member of a `Core` interface that is a C++ operator, with its names here.
struct OperatorMember {
  CoreOperatorMember member;
  SemIR::NameId interface_name_id;
  SemIR::NameId op_name_id;
};

// The impl of an operator, as C++ sees it.
struct OperatorCandidate {
  SemIR::ImplId impl_id;
  SemIR::LocId loc_id;
  FunctionInfo target;
  // The canonical unqualified types of `self` and of the operand.
  llvm::SmallVector<clang::QualType, 2> cpp_param_types;
  bool has_const_operand;
};
}  // namespace

// `-` is both unary `Core.Negate` and binary `Core.SubWith`; C++ overload
// resolution picks between their exports by the number of operands.
static auto GetOperatorMembers(Context& context,
                               clang::OverloadedOperatorKind op_kind)
    -> llvm::SmallVector<OperatorMember, 2> {
  llvm::SmallVector<OperatorMember, 2> members;
  for (auto member : GetCoreOperatorMembers(op_kind)) {
    members.push_back(
        {.member = member,
         .interface_name_id =
             context.core_identifiers().AddNameId(member.interface_name),
         .op_name_id = context.core_identifiers().AddNameId(member.op_name)});
  }
  CARBON_CHECK(!members.empty(), "Not an exported operator: {0}",
               static_cast<int>(op_kind));
  return members;
}

static auto IsOperatorImpl(const SemIR::File& file, const SemIR::Impl& impl,
                           llvm::ArrayRef<OperatorMember> members) -> bool {
  if (!impl.interface.interface_id.has_value()) {
    return false;
  }
  const auto& interface = file.interfaces().Get(impl.interface.interface_id);
  return file.name_scopes().IsCorePackage(interface.parent_scope_id) &&
         llvm::any_of(members, [&](const OperatorMember& names) {
           return file.names().GetAsStringIfIdentifier(interface.name_id) ==
                  names.member.interface_name.name();
         });
}

// Imports the operator impls that the file `ir_id` has, so that they are found
// however an entity of that file reached this one.
static auto ImportOperatorImpls(Context& context, SemIR::ImportIRId ir_id,
                                llvm::ArrayRef<OperatorMember> members)
    -> void {
  if (!ir_id.has_value() || ir_id == SemIR::ImportIRId::Local ||
      ir_id == SemIR::ImportIRId::Cpp) {
    return;
  }
  const auto& import_ir = *context.import_irs().Get(ir_id).sem_ir;
  for (auto [impl_id, impl] : import_ir.impls().enumerate()) {
    if (IsOperatorImpl(import_ir, impl, members)) {
      ImportId(context, ir_id, impl_id);
    }
  }
}

static auto FindOperatorImpls(Context& context,
                              llvm::ArrayRef<OperatorMember> members)
    -> llvm::SmallVector<SemIR::ImplId> {
  llvm::SmallVector<SemIR::ImplId> impl_ids;
  for (auto [impl_id, impl] : context.impls().enumerate()) {
    if (IsOperatorImpl(context.sem_ir(), impl, members)) {
      impl_ids.push_back(impl_id);
    }
  }
  return impl_ids;
}

static auto GetImplIR(Context& context, const SemIR::Impl& impl)
    -> SemIR::ImportIRId {
  return GetCanonicalImportIRInst(context, impl.latest_decl_id()).ir_id();
}

// Returns whether a class is declared or defined in the file `ir_id`.
static auto IsClassOfFile(Context& context, const SemIR::Class& class_info,
                          SemIR::ImportIRId ir_id) -> bool {
  if (GetClassDefiningIR(context, class_info) == ir_id) {
    return true;
  }
  return class_info.definition_id.has_value() &&
         GetCanonicalImportIRInst(context, class_info.definition_id).ir_id() ==
             ir_id;
}

// Returns the class that an impl is for, if C++ can have its operators.
static auto GetOperatorSelfClass(Context& context, const SemIR::Impl& impl)
    -> std::optional<SemIR::ClassType> {
  if (impl.generic_id.has_value() ||
      impl.witness_id == SemIR::ErrorInst::InstId || !impl.is_complete()) {
    return std::nullopt;
  }
  auto const_id = GetCanonicalFacet(
      context.sem_ir(), context.constant_values().Get(impl.self_id));
  auto class_type =
      context.constant_values().TryGetInstAs<SemIR::ClassType>(const_id);
  // TODO: Support the specifics of a generic class.
  if (!class_type || class_type->specific_id.has_value()) {
    return std::nullopt;
  }
  const auto& class_info = context.classes().Get(class_type->class_id);
  if (class_info.generic_id.has_value() ||
      (class_info.parent_scope_id.has_value() &&
       context.name_scopes()
           .Get(class_info.parent_scope_id)
           .is_cpp_scope())) {
    return std::nullopt;
  }
  return class_type;
}

// Returns a class that is named in a type and is in the file `ir_id`.
static auto FindClassOfFileInType(Context& context, SemIR::InstId inst_id,
                                  SemIR::ImportIRId ir_id)
    -> std::optional<SemIR::ClassType> {
  auto const_inst_id = context.constant_values().GetConstantInstId(inst_id);
  if (!const_inst_id.has_value()) {
    return std::nullopt;
  }
  auto inst = context.insts().Get(const_inst_id);
  if (auto facet = inst.TryAs<SemIR::FacetValue>()) {
    return FindClassOfFileInType(context, facet->type_inst_id, ir_id);
  }
  if (auto pointer = inst.TryAs<SemIR::PointerType>()) {
    return FindClassOfFileInType(context, pointer->pointee_id, ir_id);
  }
  if (auto const_type = inst.TryAs<SemIR::ConstType>()) {
    return FindClassOfFileInType(context, const_type->inner_id, ir_id);
  }
  if (auto class_type = inst.TryAs<SemIR::ClassType>()) {
    if (IsClassOfFile(context, context.classes().Get(class_type->class_id),
                      ir_id)) {
      return class_type;
    }
    for (auto arg_id : context.inst_blocks().GetOrEmpty(
             context.specifics().GetArgsOrEmpty(class_type->specific_id))) {
      if (auto found = FindClassOfFileInType(context, arg_id, ir_id)) {
        return found;
      }
    }
  }
  return std::nullopt;
}

// Returns the C++ class that an operator which is no member is a friend of: an
// operand's class that is in the file of the impl. The orphan rule asks for
// one, except where the impl has a C++ class for it.
static auto FindOperatorFriendClass(Context& context, const SemIR::Impl& impl)
    -> clang::CXXRecordDecl* {
  auto impl_ir = GetImplIR(context, impl);
  for (auto arg_id : context.inst_blocks().GetOrEmpty(
           context.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    if (auto class_type = FindClassOfFileInType(context, arg_id, impl_ir)) {
      auto cpp_type = MapToCppType(
          context,
          GetClassType(context, class_type->class_id, class_type->specific_id),
          /*diagnose=*/false);
      return cpp_type.isNull() ? nullptr : cpp_type->getAsCXXRecordDecl();
    }
  }
  return nullptr;
}

// Returns what C++ sees of an impl for the operator `op_kind`, if it can see
// it.
static auto MakeOperatorCandidate(Context& context, SemIR::ImplId impl_id,
                                  llvm::ArrayRef<OperatorMember> members,
                                  clang::OverloadedOperatorKind op_kind,
                                  clang::DeclContext* decl_context,
                                  bool self_is_param)
    -> std::optional<OperatorCandidate> {
  const auto& impl = context.impls().Get(impl_id);
  const auto& interface =
      context.interfaces().Get(impl.interface.interface_id);
  const auto* names_it =
      llvm::find_if(members, [&](const OperatorMember& names) {
        return names.interface_name_id == interface.name_id;
      });
  CARBON_CHECK(names_it != members.end());

  // Find the member in the impl's witness table. An imported impl's scope has
  // no members, so name lookup cannot find it there.
  SemIR::LocId loc_id(impl.definition_id.has_value() ? impl.definition_id
                                                     : impl.latest_decl_id());
  auto op_lookup = LookupNameInExactScope(
      context, loc_id, names_it->op_name_id, interface.scope_with_self_id,
      context.name_scopes().Get(interface.scope_with_self_id));
  auto assoc_entity = op_lookup.is_found()
                          ? context.insts().TryGetAs<SemIR::AssociatedEntity>(
                                context.constant_values().GetConstantInstId(
                                    op_lookup.target_inst_id()))
                          : std::nullopt;
  if (!assoc_entity) {
    return std::nullopt;
  }
  auto fn_type = TryGetImplMemberFunction(context, impl, assoc_entity->index);
  if (!fn_type) {
    return std::nullopt;
  }

  const auto& callee_fn = context.functions().Get(fn_type->function_id);
  if (!callee_fn.self_param_id.has_value()) {
    return std::nullopt;
  }

  FunctionInfo target(context, fn_type->function_id, SemIR::SpecificId::None,
                      /*scope_specific_id=*/fn_type->specific_id, callee_fn,
                      decl_context, /*export_as_constructor=*/false);
  target.operator_kind = op_kind;
  target.self_is_param = self_is_param;
  // C++ does not see an impl whose operand or result type has no C++ type.
  if ((target.return_type_id.has_value() &&
       MapToCppType(context, target.return_type_id).isNull()) ||
      llvm::any_of(target.explicit_params, [&](const auto& param) {
        return MapToCppType(context, param.type_id).isNull();
      })) {
    return std::nullopt;
  }
  // Name the thunk as the member of this impl. The callee can be a function
  // from elsewhere that the impl has an alias for, and other impls or other
  // members can have an alias for the same function.
  target.thunk_name_id = names_it->op_name_id;
  target.thunk_parent_scope_id = impl.scope_id;

  llvm::SmallVector<clang::QualType, 2> cpp_param_types;
  auto add_type = [&](const FunctionInfo::Param& param) {
    cpp_param_types.push_back(MapToCppOperatorParamType(context, loc_id, param)
                                  .getCanonicalType()
                                  .getUnqualifiedType());
  };
  add_type(*target.self_param);
  bool has_const_operand = false;
  for (const auto& param : target.explicit_params) {
    add_type(param);
    has_const_operand |= context.types().Is<SemIR::ConstType>(param.type_id);
  }
  return OperatorCandidate{.impl_id = impl_id,
                           .loc_id = loc_id,
                           .target = target,
                           .cpp_param_types = std::move(cpp_param_types),
                           .has_const_operand = has_const_operand};
}

// When impls' operators would have the same C++ signature, C++ sees only the
// one with no `const` operand, or none of them if there is not exactly one.
static auto IsHiddenByOtherOperator(
    const OperatorCandidate& candidate,
    llvm::ArrayRef<OperatorCandidate> candidates) -> bool {
  auto same = [&](const OperatorCandidate& other) {
    return other.cpp_param_types == candidate.cpp_param_types;
  };
  auto same_non_const = [&](const OperatorCandidate& other) {
    return same(other) && !other.has_const_operand;
  };
  return llvm::count_if(candidates, same) > 1 &&
         (candidate.has_const_operand ||
          llvm::count_if(candidates, same_non_const) != 1);
}

// Returns a declaration for the namespace of the operators of this file, which
// names the function `function_decl` from elsewhere.
static auto GetOrAddOperatorOfFile(Context& context,
                                   clang::FunctionDecl* function_decl)
    -> clang::NamedDecl* {
  auto& shadow_decl =
      context.cpp_context()->operators_of_file()[function_decl];
  if (!shadow_decl) {
    // The declaration is found where the function was visible to ordinary
    // lookup when this names it, but a friend is not.
    function_decl->setObjectOfFriendDecl(/*PerformFriendInjection=*/true);
    shadow_decl = clang::UsingShadowDecl::Create(
        context.ast_context(), context.cpp_context()->operator_namespace(),
        function_decl->getLocation(), function_decl->getDeclName(),
        /*Introducer=*/nullptr, function_decl);
    function_decl->setObjectOfFriendDecl();
  }
  return shadow_decl;
}

// Exports an operator, or returns the function from the first time.
static auto GetOrExportOperator(Context& context,
                                const OperatorCandidate& candidate,
                                clang::CXXRecordDecl* friend_class)
    -> clang::FunctionDecl* {
  auto& exports = context.cpp_context()->operator_exports();
  std::pair<int32_t, int> key(candidate.impl_id.index,
                              candidate.target.operator_kind);
  if (auto it = exports.find(key); it != exports.end()) {
    return it->second;
  }
  auto impl_decl_id = context.impls().Get(candidate.impl_id).first_decl_id();
  if (auto* shared = context.cpp_context()->domain().exported_decls()) {
    if (auto* decl = shared->Lookup(GetExportedEntity(
            context, impl_decl_id, candidate.target.operator_kind))) {
      exports.insert({key, cast<clang::FunctionDecl>(decl)});
      return cast<clang::FunctionDecl>(decl);
    }
  }
  auto* function_decl = ExportNonGenericFunctionToCpp(context, candidate.loc_id,
                                                      candidate.target);
  exports.insert({key, function_decl});
  if (!function_decl) {
    return nullptr;
  }
  AddExportedDecl(context, impl_decl_id, function_decl,
                  candidate.target.operator_kind);
  if (candidate.target.self_is_param) {
    function_decl->setNonMemberOperator();
  }
  // A friend is only found by argument-dependent lookup, for the class and the
  // classes derived from it.
  if (friend_class) {
    function_decl->setLexicalDeclContext(friend_class);
    function_decl->setObjectOfFriendDecl();
  }
  return function_decl;
}

auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          SemIR::ClassType class_type,
                          clang::OverloadedOperatorKind op_kind)
    -> llvm::SmallVector<clang::NamedDecl*> {
  llvm::SmallVector<clang::NamedDecl*> exported;
  auto members = GetOperatorMembers(context, op_kind);
  const auto& class_info = context.classes().Get(class_type.class_id);
  if (class_info.generic_id.has_value() || class_type.specific_id.has_value()) {
    // Only concrete non-generic classes are supported here.
    return exported;
  }
  ImportOperatorImpls(context, GetClassDefiningIR(context, class_info),
                      members);

  llvm::SmallVector<OperatorCandidate> candidates;
  for (auto impl_id : FindOperatorImpls(context, members)) {
    const auto& impl = context.impls().Get(impl_id);
    auto self_class = GetOperatorSelfClass(context, impl);
    if (!self_class || self_class->class_id != class_type.class_id ||
        !IsClassOfFile(context, context.classes().Get(class_type.class_id),
                       GetImplIR(context, impl))) {
      continue;
    }
    if (auto candidate =
            MakeOperatorCandidate(context, impl_id, members, op_kind,
                                  record_decl, /*self_is_param=*/false)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  for (const auto& candidate : candidates) {
    if (IsHiddenByOtherOperator(candidate, candidates)) {
      continue;
    }
    if (auto* decl = GetOrExportOperator(context, candidate, nullptr)) {
      exported.push_back(decl);
    }
  }
  return exported;
}

// Exports the impls of an operator that C++ has as functions which are no
// members: those for a class of another file. Returns the friends of the classes
// in `decl_context`, or if that is the namespace for the operators of this file,
// all that are in this file.
auto ExportNonMemberOperatorsToCpp(Context& context,
                                   clang::DeclContext* decl_context,
                                   clang::OverloadedOperatorKind op_kind)
    -> llvm::SmallVector<clang::NamedDecl*> {
  llvm::SmallVector<clang::NamedDecl*> exported;
  // C++ only allows these as members.
  if (op_kind == clang::OO_Subscript) {
    return exported;
  }
  auto members = GetOperatorMembers(context, op_kind);
  auto* file_namespace = context.cpp_context()->operator_namespace();
  bool is_file = decl_context == file_namespace;

  if (!is_file) {
    // Only the classes that C++ knows can be the class of an operand.
    llvm::SmallVector<SemIR::ImportIRId> ir_ids;
    for (const auto& class_info : context.classes().values()) {
      auto ir_id = GetClassDefiningIR(context, class_info);
      if (ir_id.has_value() && ir_id != SemIR::ImportIRId::Local &&
          ir_id != SemIR::ImportIRId::Cpp &&
          !llvm::is_contained(ir_ids, ir_id)) {
        ir_ids.push_back(ir_id);
      }
    }
    for (auto ir_id : ir_ids) {
      ImportOperatorImpls(context, ir_id, members);
    }
  }

  llvm::SmallVector<OperatorCandidate> candidates;
  llvm::SmallVector<clang::CXXRecordDecl*> friend_classes;
  for (auto impl_id : FindOperatorImpls(context, members)) {
    const auto& impl = context.impls().Get(impl_id);
    auto impl_ir = GetImplIR(context, impl);
    bool is_in_file = impl_ir == SemIR::ImportIRId::Local ||
                      impl_ir == SemIR::ImportIRId::ApiForImpl;
    if (is_file && !is_in_file) {
      continue;
    }
    auto self_class = GetOperatorSelfClass(context, impl);
    if (!self_class ||
        IsClassOfFile(context, context.classes().Get(self_class->class_id),
                      impl_ir)) {
      continue;
    }
    auto* friend_class = FindOperatorFriendClass(context, impl);
    if (!friend_class && !is_in_file) {
      continue;
    }
    auto* parent = friend_class
                       ? friend_class->getDeclContext()
                             ->getEnclosingNamespaceContext()
                       : file_namespace;
    if (auto candidate = MakeOperatorCandidate(
            context, impl_id, members, op_kind, parent,
            /*self_is_param=*/true)) {
      candidates.push_back(std::move(*candidate));
      friend_classes.push_back(friend_class);
    }
  }
  for (auto [candidate, friend_class] :
       llvm::zip_equal(candidates, friend_classes)) {
    if (IsHiddenByOtherOperator(candidate, candidates) ||
        (!is_file && (!friend_class ||
                      candidate.target.decl_context->getPrimaryContext() !=
                          decl_context->getPrimaryContext()))) {
      continue;
    }
    auto* decl = GetOrExportOperator(context, candidate, friend_class);
    if (!decl) {
      continue;
    }
    if (is_file && friend_class) {
      exported.push_back(GetOrAddOperatorOfFile(context, decl));
    } else {
      exported.push_back(decl);
    }
  }
  return exported;
}

// Returns `<typename T>` for an exported concept or its helper.
static auto MakeConceptTemplateParams(Context& context,
                                      clang::DeclContext* decl_context,
                                      clang::SourceLocation clang_loc)
    -> clang::TemplateParameterList* {
  auto& ast_context = context.ast_context();
  clang::NamedDecl* param = clang::TemplateTypeParmDecl::Create(
      ast_context, decl_context, /*KeyLoc=*/clang_loc, /*NameLoc=*/clang_loc,
      /*D=*/0, /*P=*/0, &ast_context.Idents.get("T"), /*Typename=*/true,
      /*ParameterPack=*/false);
  return clang::TemplateParameterList::Create(
      ast_context, /*TemplateLoc=*/clang_loc, /*LAngleLoc=*/clang_loc, {param},
      /*RAngleLoc=*/clang_loc, /*RequiresClause=*/nullptr);
}

// Returns the template argument list `<type>`.
static auto MakeTypeTemplateArgs(Context& context, clang::QualType type,
                                 clang::SourceLocation clang_loc)
    -> clang::TemplateArgumentListInfo {
  clang::TemplateArgumentListInfo args(clang_loc, clang_loc);
  args.addArgument(clang::TemplateArgumentLoc(
      clang::TemplateArgument(type),
      context.ast_context().getTrivialTypeSourceInfo(type, clang_loc)));
  return args;
}

// Returns the constraint of an interface's concept: a call of a hidden
// `constexpr bool` helper template, whose specialization for each `T` is
// defined by `ExportConceptCheckToCpp` when Clang asks for it.
static auto MakeInterfaceConstraint(Context& context, SemIR::InstId decl_id,
                                    clang::DeclContext* decl_context,
                                    clang::IdentifierInfo* identifier,
                                    clang::QualType param_type,
                                    clang::SourceLocation clang_loc)
    -> clang::Expr* {
  auto& ast_context = context.ast_context();
  auto* helper_ident = &ast_context.Idents.get(
      llvm::formatv("__carbon_concept_{0}", identifier->getName()).str());
  auto helper_type = ast_context.getFunctionType(
      ast_context.BoolTy, {}, clang::FunctionProtoType::ExtProtoInfo());
  auto* helper_fn = clang::FunctionDecl::Create(
      ast_context, decl_context, clang_loc, clang_loc, helper_ident,
      helper_type, ast_context.getTrivialTypeSourceInfo(helper_type, clang_loc),
      clang::SC_None, /*UsesFPIntrin=*/false, /*isInlineSpecified=*/true,
      /*hasWrittenPrototype=*/true, clang::ConstexprSpecKind::Constexpr);
  auto* helper_decl = clang::FunctionTemplateDecl::Create(
      ast_context, decl_context, clang_loc, helper_ident,
      MakeConceptTemplateParams(context, decl_context, clang_loc), helper_fn);
  helper_fn->setDescribedFunctionTemplate(helper_decl);
  decl_context->addHiddenDecl(helper_decl);
  context.cpp_context()->concept_helpers().insert(
      {helper_decl,
       {.loc_id = SemIR::LocId(decl_id),
        .facet_type_const_id = context.constant_values().Get(decl_id)}});
  AddExportedDecl(context, decl_id, helper_decl, ConceptHelperKind);

  auto args = MakeTypeTemplateArgs(context, param_type, clang_loc);
  clang::UnresolvedSet<1> helper_set;
  helper_set.addDecl(helper_decl);
  auto* callee = clang::UnresolvedLookupExpr::Create(
      ast_context, /*NamingClass=*/nullptr, clang::NestedNameSpecifierLoc(),
      /*TemplateKWLoc=*/clang::SourceLocation(),
      clang::DeclarationNameInfo(helper_ident, clang_loc),
      /*RequiresADL=*/false, &args, helper_set.begin(), helper_set.end(),
      /*KnownDependent=*/true, /*KnownInstantiationDependent=*/true);
  return clang::CallExpr::Create(ast_context, callee, {},
                                 ast_context.DependentTy, clang::VK_PRValue,
                                 clang_loc, clang::FPOptionsOverride());
}

// Returns the type of the parameter `T` of a concept's `params`.
static auto GetConceptParamType(Context& context,
                                clang::TemplateParameterList* params)
    -> clang::QualType {
  return context.ast_context().getTypeDeclType(
      cast<clang::TypeDecl>(params->getParam(0)));
}

// Returns the conjunction of the concept-ids `C<param_type>` for each concept
// `C` in `interfaces`, or nullptr if one is invalid.
static auto MakeConjunction(Context& context,
                            llvm::ArrayRef<clang::ConceptDecl*> concepts,
                            clang::QualType param_type,
                            clang::SourceLocation clang_loc) -> clang::Expr* {
  auto& ast_context = context.ast_context();
  clang::Expr* constraint = nullptr;
  for (auto* interface_concept : concepts) {
    auto args = MakeTypeTemplateArgs(context, param_type, clang_loc);
    auto concept_id = context.clang_sema().CheckConceptTemplateId(
        clang::CXXScopeSpec(), /*TemplateKWLoc=*/clang::SourceLocation(),
        clang::DeclarationNameInfo(interface_concept->getDeclName(), clang_loc),
        interface_concept, interface_concept, &args);
    if (concept_id.isInvalid()) {
      return nullptr;
    }
    constraint = constraint ? clang::BinaryOperator::Create(
                                  ast_context, constraint, concept_id.get(),
                                  clang::BO_LAnd, ast_context.BoolTy,
                                  clang::VK_PRValue, clang::OK_Ordinary,
                                  clang_loc, clang::FPOptionsOverride())
                            : concept_id.get();
  }
  return constraint;
}

// Declares the concept `identifier<params>` with `constraint`, and records it
// as the C++ declaration of `inst_id`.
static auto CreateConcept(Context& context, SemIR::InstId inst_id,
                          clang::DeclContext* decl_context,
                          clang::IdentifierInfo* identifier,
                          clang::TemplateParameterList* params,
                          clang::Expr* constraint) -> clang::ConceptDecl* {
  auto* concept_decl = clang::ConceptDecl::Create(
      context.ast_context(), decl_context, params->getTemplateLoc(), identifier,
      params, constraint);
  decl_context->addHiddenDecl(concept_decl);
  context.clang_decls().Add(
      {.key = SemIR::ClangDeclKey::ForNonFunctionDecl(concept_decl),
       .inst_id = inst_id});
  AddExportedDecl(context, inst_id, concept_decl);
  return concept_decl;
}

// Returns the concept that a non-generic interface has under its own name in
// its own scope, or nullptr if it cannot be exported.
static auto TryGetInterfaceConcept(Context& context,
                                   SemIR::InterfaceId interface_id)
    -> clang::ConceptDecl* {
  const auto& interface = context.interfaces().Get(interface_id);
  auto decl_id = interface.first_decl_id();
  if (const auto* clang_decl = FindExportedDecl(context, decl_id)) {
    return dyn_cast<clang::ConceptDecl>(clang_decl->decl());
  }
  auto* identifier = GetClangIdentifierInfo(context, interface.name_id);
  if (interface.generic_id.has_value() || !identifier) {
    return nullptr;
  }
  auto* decl_context = ExportNameScopeToCpp(context, SemIR::LocId(decl_id),
                                            interface.parent_scope_id);
  if (!decl_context || !decl_context->isFileContext()) {
    return nullptr;
  }
  auto clang_loc = GetCppLocation(context, SemIR::LocId(decl_id));
  auto* params = MakeConceptTemplateParams(context, decl_context, clang_loc);
  auto* constraint =
      MakeInterfaceConstraint(context, decl_id, decl_context, identifier,
                              GetConceptParamType(context, params), clang_loc);
  auto* concept_decl = CreateConcept(context, decl_id, decl_context, identifier,
                                     params, constraint);
  AddAbiTagIfPrivate(context, context.interfaces().Get(interface_id),
                     concept_decl);
  return concept_decl;
}

// Returns the concept already created for `decl_id`, if any.
static auto LookupConcept(Context& context, SemIR::InstId decl_id)
    -> clang::ConceptDecl* {
  const auto* clang_decl = FindExportedDecl(context, decl_id);
  return clang_decl ? dyn_cast<clang::ConceptDecl>(clang_decl->decl())
                    : nullptr;
}

// Appends the concepts of the interfaces and named constraints that
// `declared` requires of `Self`. A named constraint's concept must already
// exist. Returns false if `declared` has any other requirement, or one that
// cannot be exported.
static auto AppendRequiredConcepts(
    Context& context, const SemIR::DeclaredFacetType& declared,
    llvm::SmallVectorImpl<clang::ConceptDecl*>& concepts) -> bool {
  if (!declared.type_impls_interfaces.empty() ||
      !declared.type_impls_named_constraints.empty() ||
      !declared.rewrite_constraints.empty() || declared.other_requirements) {
    return false;
  }
  for (const auto& required : llvm::concat<const SemIR::SpecificInterface>(
           declared.extend_constraints, declared.self_impls_constraints)) {
    auto* required_concept =
        required.specific_id.has_value()
            ? nullptr
            : TryGetInterfaceConcept(context, required.interface_id);
    if (!required_concept) {
      return false;
    }
    concepts.push_back(required_concept);
  }
  for (const auto& required :
       llvm::concat<const SemIR::SpecificNamedConstraint>(
           declared.extend_named_constraints,
           declared.self_impls_named_constraints)) {
    auto* required_concept =
        required.specific_id.has_value()
            ? nullptr
            : LookupConcept(context, context.named_constraints()
                                         .Get(required.named_constraint_id)
                                         .first_decl_id());
    if (!required_concept) {
      return false;
    }
    concepts.push_back(required_concept);
  }
  return true;
}

// Appends the facet types that a named constraint requires of its own `Self`,
// as `require impls I`, `require Self impls I` and `extend require impls I`
// do. Returns false if it requires anything of another type.
static auto AppendSelfRequirements(
    Context& context, const SemIR::NamedConstraint& constraint,
    llvm::SmallVectorImpl<const SemIR::DeclaredFacetType*>& required) -> bool {
  auto self_id =
      context.constant_values().GetConstantInstId(constraint.self_param_id);
  for (auto require_id :
       context.require_impls_blocks().Get(constraint.require_impls_block_id)) {
    const auto& require = context.require_impls().Get(require_id);
    auto facet_type = context.insts().TryGetAs<SemIR::FacetType>(
        context.constant_values().GetConstantInstId(
            require.facet_type_inst_id));
    auto self_access = context.insts().TryGetAs<SemIR::FacetAccessType>(
        context.constant_values().GetConstantInstId(require.self_id));
    if (!facet_type ||
        !(require.extend_self ||
          (self_access && context.constant_values().GetConstantInstId(
                              self_access->facet_value_inst_id) == self_id))) {
      return false;
    }
    required.push_back(&context.declared_facet_types().Get(
        facet_type->declared_facet_type_id));
  }
  return true;
}

// Returns the concept that a named constraint has under its own name in its
// own scope: the conjunction of the concepts of what it requires of `Self`, so
// that C++ orders it against them, or `true` if it requires nothing. Returns
// nullptr for a template, generic or incomplete constraint, one whose name or
// scope C++ cannot use, or one that requires anything else.
static auto TryGetConstraintConcept(Context& context,
                                    SemIR::NamedConstraintId root_id)
    -> clang::ConceptDecl* {
  // A named constraint's concept is built from the concepts of the named
  // constraints it requires, so build those first, in post-order, with an
  // explicit stack. They form a DAG, since `require` rejects a cycle.
  llvm::SmallVector<std::pair<SemIR::NamedConstraintId, bool>> stack = {
      {root_id, false}};
  while (!stack.empty()) {
    auto [constraint_id, required_done] = stack.pop_back_val();
    const auto& constraint = context.named_constraints().Get(constraint_id);
    auto decl_id = constraint.first_decl_id();
    if (LookupConcept(context, decl_id)) {
      continue;
    }
    auto* identifier = GetClangIdentifierInfo(context, constraint.name_id);
    llvm::SmallVector<const SemIR::DeclaredFacetType*> required;
    if (constraint.is_template || !constraint.is_complete() ||
        constraint.generic_id.has_value() || !identifier ||
        !AppendSelfRequirements(context, constraint, required)) {
      return nullptr;
    }
    if (!required_done) {
      stack.push_back({constraint_id, true});
      for (const auto* declared : required) {
        for (const auto& nested :
             llvm::concat<const SemIR::SpecificNamedConstraint>(
                 declared->extend_named_constraints,
                 declared->self_impls_named_constraints)) {
          stack.push_back({nested.named_constraint_id, false});
        }
      }
      continue;
    }
    llvm::SmallVector<clang::ConceptDecl*> concepts;
    for (const auto* declared : required) {
      if (!AppendRequiredConcepts(context, *declared, concepts)) {
        return nullptr;
      }
    }
    auto* decl_context = ExportNameScopeToCpp(context, SemIR::LocId(decl_id),
                                              constraint.parent_scope_id);
    if (!decl_context || !decl_context->isFileContext()) {
      return nullptr;
    }
    auto clang_loc = GetCppLocation(context, SemIR::LocId(decl_id));
    auto* params = MakeConceptTemplateParams(context, decl_context, clang_loc);
    clang::Expr* constraint_expr =
        concepts.empty()
            ? clang::CXXBoolLiteralExpr::Create(context.ast_context(), true,
                                                context.ast_context().BoolTy,
                                                clang_loc)
            : MakeConjunction(context, concepts,
                              GetConceptParamType(context, params), clang_loc);
    if (!constraint_expr) {
      return nullptr;
    }
    auto* concept_decl = CreateConcept(context, decl_id, decl_context,
                                       identifier, params, constraint_expr);
    AddAbiTagIfPrivate(context, context.named_constraints().Get(constraint_id),
                       concept_decl);
  }
  return LookupConcept(
      context, context.named_constraints().Get(root_id).first_decl_id());
}

auto ExportFacetTypeAsConceptToCpp(Context& context, SemIR::InstId inst_id,
                                   SemIR::ConstantId facet_type_const_id,
                                   clang::DeclContext* decl_context,
                                   clang::IdentifierInfo* identifier)
    -> clang::ConceptDecl* {
  // Only a facet type that requires non-generic interfaces and named
  // constraints of `Self`, and nothing else, is exported.
  const auto& declared = context.declared_facet_types().Get(
      context.constant_values()
          .GetInstAs<SemIR::FacetType>(facet_type_const_id)
          .declared_facet_type_id);
  if (!decl_context->isFileContext() ||
      !declared.type_impls_interfaces.empty() ||
      !declared.type_impls_named_constraints.empty() ||
      !declared.rewrite_constraints.empty() || declared.other_requirements) {
    return nullptr;
  }
  for (const auto& required :
       llvm::concat<const SemIR::SpecificNamedConstraint>(
           declared.extend_named_constraints,
           declared.self_impls_named_constraints)) {
    TryGetConstraintConcept(context, required.named_constraint_id);
  }
  llvm::SmallVector<clang::ConceptDecl*> concepts;
  if (!AppendRequiredConcepts(context, declared, concepts)) {
    return nullptr;
  }

  // An interface or named constraint named by its own name in its own scope is
  // its own concept. Any other name, such as an alias, is a concept whose
  // constraint is the concept-ids of what it requires, so that C++ sees the
  // same atomic constraints and orders the two by subsumption.
  if (concepts.size() == 1 && concepts.front()->getIdentifier() == identifier &&
      concepts.front()->getDeclContext()->Equals(decl_context)) {
    return concepts.front();
  }
  if (const auto* clang_decl = FindExportedDecl(context, inst_id)) {
    return dyn_cast<clang::ConceptDecl>(clang_decl->decl());
  }
  if (concepts.empty()) {
    return nullptr;
  }
  auto clang_loc = GetCppLocation(context, SemIR::LocId(inst_id));
  auto* params = MakeConceptTemplateParams(context, decl_context, clang_loc);
  auto* constraint = MakeConjunction(
      context, concepts, GetConceptParamType(context, params), clang_loc);
  return constraint ? CreateConcept(context, inst_id, decl_context, identifier,
                                    params, constraint)
                    : nullptr;
}

auto ExportConceptCheckToCpp(
    Context& context, clang::FunctionTemplateDecl* helper_decl,
    llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool {
  auto it = context.cpp_context()->concept_helpers().find(helper_decl);
  if (it == context.cpp_context()->concept_helpers().end()) {
    return false;
  }
  auto [loc_id, facet_type_const_id] = it->second;
  if (template_args.size() != 1 ||
      template_args[0].getKind() != clang::TemplateArgument::Type ||
      template_args[0].isDependent()) {
    return false;
  }

  // Look for an impl without diagnosing a failure, so that the concept is
  // just not satisfied, as C++ expects. A type that Carbon does not import
  // (`None` or an error) does not satisfy it.
  bool satisfied = false;
  context.inst_block_stack().Push();
  auto self_type =
      ImportCppType(context, loc_id, template_args[0].getAsType()).type_id;
  if (self_type.has_value() && self_type != SemIR::ErrorInst::TypeId) {
    TryToCompleteType(context, self_type, loc_id);
    auto witnesses = LookupImplWitness(context, loc_id,
                                       context.types().GetConstantId(self_type),
                                       facet_type_const_id, /*diagnose=*/false);
    satisfied = witnesses.has_value() && !witnesses.has_error_value();
  }
  context.inst_block_stack().PopAndDiscard();

  // Define the specialization as `return satisfied;`.
  auto& ast_context = context.ast_context();
  auto* decl_context = helper_decl->getDeclContext();
  auto clang_loc = helper_decl->getLocation();
  auto fn_type = helper_decl->getTemplatedDecl()->getType();
  auto* spec = clang::FunctionDecl::Create(
      ast_context, decl_context, clang_loc, clang_loc,
      helper_decl->getDeclName(), fn_type,
      ast_context.getTrivialTypeSourceInfo(fn_type, clang_loc), clang::SC_None,
      /*UsesFPIntrin=*/false, /*isInlineSpecified=*/true,
      /*hasWrittenPrototype=*/true, clang::ConstexprSpecKind::Constexpr);
  decl_context->addHiddenDecl(spec);
  auto* value = clang::CXXBoolLiteralExpr::Create(
      ast_context, satisfied, ast_context.BoolTy, clang_loc);
  spec->setBody(clang::CompoundStmt::Create(
      ast_context,
      {clang::ReturnStmt::Create(ast_context, clang_loc, value,
                                 /*NRVOCandidate=*/nullptr)},
      clang::FPOptionsOverride(), clang_loc, clang_loc));
  spec->setFunctionTemplateSpecialization(
      helper_decl,
      clang::TemplateArgumentList::CreateCopy(ast_context, template_args),
      /*InsertPos=*/llvm::FoldingSetInsertToken(),
      clang::TSK_ExplicitSpecialization, /*TemplateArgsAsWritten=*/nullptr,
      /*PointOfInstantiation=*/clang::SourceLocation());
  return true;
}

}  // namespace Carbon::Check
