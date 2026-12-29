// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/generate_ast.h"

#include <memory>
#include <string>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Attr.h"
#include "clang/AST/Decl.h"
#include "clang/AST/DeclContextInternals.h"
#include "clang/AST/Mangle.h"
#include "clang/AST/VTableBuilder.h"
#include "clang/Basic/DiagnosticParse.h"
#include "clang/Basic/FileManager.h"
#include "clang/Basic/Module.h"
#include "clang/Basic/TargetOptions.h"
#include "clang/CodeGen/ModuleBuilder.h"
#include "clang/Frontend/CompilerInstance.h"
#include "clang/Frontend/CompilerInvocation.h"
#include "clang/Frontend/FrontendAction.h"
#include "clang/Frontend/MultiplexConsumer.h"
#include "clang/Frontend/TextDiagnostic.h"
#include "clang/Lex/PreprocessorOptions.h"
#include "clang/Parse/Parser.h"
#include "clang/Sema/ExternalSemaSource.h"
#include "clang/Sema/MultiplexExternalSemaSource.h"
#include "clang/Sema/Sema.h"
#include "common/check.h"
#include "common/growing_range.h"
#include "common/map.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/IntrusiveRefCntPtr.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/ADT/StringSet.h"
#include "llvm/Support/raw_ostream.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/class.h"
#include "toolchain/check/context.h"
#include "toolchain/check/cpp/access.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/diagnostic_consumer.h"
#include "toolchain/check/cpp/diagnostic_listener.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/diagnostics/diagnostic.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/cpp_domain.h"
#include "toolchain/sem_ir/cpp_file.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/overload_set.h"
#include "toolchain/sem_ir/read_only_ast_source.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Add a line marker directive pointing at the location of the `import Cpp`
// declaration in the Carbon source file. This will cause Clang's diagnostics
// machinery to track and report the location in Carbon code where the import
// was written.
static auto GenerateLineMarker(Context& context, llvm::raw_ostream& out,
                               int line) {
  out << "# " << line << " \""
      << FormatEscaped(context.tokens().source().filename()) << "\"\n";
}

// Appends a line marker and the specified `code` to `out`, adjusting the
// `line` number if the `code_token` represents a block string literal.
static auto AppendInlineCode(Context& context, llvm::raw_ostream& out,
                             Lex::TokenIndex code_token, llvm::StringRef code)
    -> void {
  // Compute the line number on which the C++ code starts. Usually the code
  // is specified as a block string literal and starts on the line after the
  // start of the string token.
  // TODO: Determine if this is a block string literal without calling
  // `GetTokenText`, which re-lexes the string.
  int line = context.tokens().GetLineNumber(code_token);
  if (context.tokens().GetTokenText(code_token).contains('\n')) {
    ++line;
  }

  GenerateLineMarker(context, out, line);
  out << code << "\n";
}

namespace {

// A wrapper around a clang::CompilerInvocation that allows us to make a shallow
// copy of most of the invocation and only make a deep copy of the parts that we
// want to change.
//
// clang::CowCompilerInvocation almost allows this, but doesn't derive from
// CompilerInvocation or support shallow copies from a CompilerInvocation, so is
// not useful to us as we can't build an ASTUnit from it.
class ShallowCopyCompilerInvocation : public clang::CompilerInvocation {
 public:
  explicit ShallowCopyCompilerInvocation(
      const clang::CompilerInvocation& invocation) {
    shallow_copy_assign(invocation);

    // Make a deep copy of options that we modify.
    FrontendOpts = std::make_shared<clang::FrontendOptions>(*FrontendOpts);
    PPOpts = std::make_shared<clang::PreprocessorOptions>(*PPOpts);
    TargetOpts = std::make_shared<clang::TargetOptions>(*TargetOpts);
  }
};

// Provides clang AST nodes representing Carbon SemIR entities.
class CarbonExternalASTSource : public SemIR::ReadOnlyASTSource {
 public:
  explicit CarbonExternalASTSource(Context* context)
      : ReadOnlyASTSource(context->sem_ir()), context_(context) {}

  // Builds the top-level C++ namespace `Carbon` and adds it to the translation
  // unit.
  auto BuildCarbonNamespace() -> void;

  // Look up decls for `decl_name` inside `decl_context`, adding the decls to
  // `decl_context`. Returns true if any decls were added.
  auto FindExternalVisibleDeclsByName(
      const clang::DeclContext* decl_context, clang::DeclarationName decl_name,
      const clang::DeclContext* original_decl_context) -> bool override;

  auto LoadExternalSpecializations(
      const clang::Decl* decl,
      llvm::ArrayRef<clang::TemplateArgument> template_args) -> bool override {
    // As in `ExportClassToCpp`.
    Diagnostics::UntrapScope untrap(&context_->emitter());

    ImportExportedDecl(*context_, const_cast<clang::Decl*>(decl));

    if (const auto* function_template_decl =
            llvm::dyn_cast<clang::FunctionTemplateDecl>(decl)) {
      auto* mutable_decl =
          const_cast<clang::FunctionTemplateDecl*>(function_template_decl);
      return ExportConceptCheckToCpp(*context_, mutable_decl, template_args) ||
             ExportFunctionSpecializationToCpp(*context_, mutable_decl,
                                               template_args);
    }

    if (const auto* class_template_decl =
            llvm::dyn_cast<clang::ClassTemplateDecl>(decl)) {
      return ExportClassSpecializationToCpp(
          *context_, const_cast<clang::ClassTemplateDecl*>(class_template_decl),
          template_args);
    }

    return false;
  }

  auto CompleteType(clang::TagDecl* tag_decl) -> void override;

  auto layoutRecordType(
      const clang::RecordDecl* record_decl, uint64_t& size, uint64_t& alignment,
      llvm::DenseMap<const clang::FieldDecl*, uint64_t>& field_offsets,
      llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>&
          base_offsets,
      llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>&
          vbase_offsets) -> bool override;

  auto isA(const void* class_id) const -> bool override {
    return class_id == &id || ReadOnlyASTSource::isA(class_id);
  }
  static auto classof(const ExternalASTSource* s) -> bool {
    return s->isA(&id);
  }

 private:
  // The declarations of an overload set, or what `MakeUnsupportedDecls`
  // returns.
  using NamedDeclList = llvm::SmallVector<clang::NamedDecl*, 4>;

  // Exports what `decl_context` has under `decl_name` in Carbon, and adds the
  // declarations to it. Returns false if there are none. Sets `result` to what
  // Carbon found under the name, if it was looked up there.
  auto ExportDeclsForName(clang::DeclContext* decl_context,
                          clang::DeclarationName decl_name,
                          LookupResult& result) -> bool;

  // Returns the declarations of a name that `decl_context` has in Carbon for
  // something that C++ cannot have. They hide the name in the base classes and
  // the enclosing scopes from every kind of C++ name lookup, as a supported
  // declaration does. A use is an error, except where C++ accepts an incomplete
  // class, as in `struct Derived::Name* p;`.
  auto MakeUnsupportedDecls(clang::DeclContext* decl_context,
                            clang::IdentifierInfo* identifier,
                            clang::SourceLocation loc) -> NamedDeclList;

  // Map a Carbon entity to a Clang NamedDecl. Returns null if the entity cannot
  // currently be represented in C++. A Carbon overload set maps to the
  // declarations of its exportable members. A C++ overload set maps to all
  // the original candidates, or to null if any candidate is unsupported.
  auto MapInstIdToClangDeclOrType(LookupResult lookup,
                                  clang::DeclContext* decl_context,
                                  SemIR::InstId scope_inst_id,
                                  clang::IdentifierInfo* identifier)
      -> std::variant<clang::NamedDecl*, clang::QualType, NamedDeclList>;

  // Returns the context that an entity found by a lookup in `decl_context`, the
  // C++ context of `scope_inst_id`, is declared in: a lookup-only namespace is
  // mapped to its semantic namespace. Returns null if that fails.
  auto TryGetSemanticDeclContext(clang::DeclContext* decl_context,
                                 SemIR::InstId scope_inst_id,
                                 SemIR::InstId target_inst_id)
      -> clang::DeclContext*;

  // Get a current best-effort location for the current position within C++
  // processing.
  auto GetCurrentCppLocId() -> SemIR::LocId {
    auto* cpp_context = context_->cpp_context();
    CARBON_CHECK(cpp_context);

    // Use the current token location when parsing.
    auto clang_source_loc = cpp_context->parser().getCurToken().getLocation();
    if (auto& code_synthesis_contexts =
            cpp_context->sema().CodeSynthesisContexts;
        !code_synthesis_contexts.empty()) {
      // Use the current point of instantiation during template instantiation.
      clang_source_loc = code_synthesis_contexts.back().PointOfInstantiation;
    }

    return AddImportIRInst(context_->sem_ir(), clang_source_loc);
  }

  // For LLVM RTTI.
  static char id;

  Check::Context* context_;
};

char CarbonExternalASTSource::id;

}  // namespace

auto CarbonExternalASTSource::TryGetSemanticDeclContext(
    clang::DeclContext* decl_context, SemIR::InstId scope_inst_id,
    SemIR::InstId target_inst_id) -> clang::DeclContext* {
  if (auto namespace_info =
          context_->insts().TryGetAs<SemIR::Namespace>(scope_inst_id)) {
    return ExportNameScopeToCpp(*context_, SemIR::LocId(target_inst_id),
                                namespace_info->name_scope_id);
  }
  return decl_context;
}

auto CarbonExternalASTSource::MapInstIdToClangDeclOrType(
    LookupResult lookup, clang::DeclContext* decl_context,
    SemIR::InstId scope_inst_id, clang::IdentifierInfo* identifier)
    -> std::variant<clang::NamedDecl*, clang::QualType, NamedDeclList> {
  auto target_inst_id = lookup.scope_result.target_inst_id();
  auto target_const_id = SemIR::GetConstantValueInSpecific(
      context_->sem_ir(), lookup.specific_id, target_inst_id);
  if (!target_const_id.is_constant()) {
    // TODO: Support a `let`.
    return nullptr;
  }
  auto target_inst = context_->constant_values().GetInst(target_const_id);

  if (target_inst.type_id() == SemIR::TypeType::TypeId) {
    // Under C++20, a facet type, such as an interface, is a concept.
    if (target_inst.Is<SemIR::FacetType>() &&
        context_->ast_context().getLangOpts().CPlusPlus20) {
      if (auto* semantic_decl_context = TryGetSemanticDeclContext(
              decl_context, scope_inst_id, target_inst_id)) {
        if (auto* concept_decl = ExportFacetTypeAsConceptToCpp(
                *context_, target_inst_id, target_const_id,
                semantic_decl_context, identifier)) {
          return concept_decl;
        }
      }
    }
    auto type_id =
        context_->types().GetTypeIdForTypeConstantId(target_const_id);
    auto type = MapToCppType(*context_, type_id);
    if (type.isNull()) {
      context_->TODO(GetCurrentCppLocId(), "interop with unsupported type");
      return nullptr;
    }
    return type;
  }

  CARBON_KIND_SWITCH(target_inst) {
    case CARBON_KIND(SemIR::Namespace namespace_info): {
      auto* decl_context =
          ExportLookupNamespaceToCpp(*context_, SemIR::LocId(target_inst_id),
                                     namespace_info.name_scope_id);
      if (!decl_context) {
        return nullptr;
      }
      if (isa<clang::TranslationUnitDecl>(decl_context)) {
        context_->TODO(GetCurrentCppLocId(),
                       "interop with translation unit decl");
        return nullptr;
      }
      return cast<clang::NamedDecl>(decl_context);
    }
    case SemIR::StructValue::Kind: {
      auto type_inst_id =
          context_->types().GetTypeInstId(target_inst.type_id());
      auto callee =
          GetCallee(context_->sem_ir(), target_inst_id, lookup.specific_id);
      if (auto* callee_function = std::get_if<SemIR::CalleeFunction>(&callee)) {
        if (callee_function->resolved_specific_id.has_value()) {
          context_->TODO(GetCurrentCppLocId(),
                         "interop with specific function");
          return nullptr;
        }
        return GetOrExportFunctionToCpp(*context_, SemIR::LocId(target_inst_id),
                                        callee_function->function_id,
                                        callee_function->enclosing_specific_id);
      } else if (auto param_class_type =
                     context_->insts().TryGetAs<SemIR::ParameterizedClassType>(
                         type_inst_id)) {
        if (param_class_type->enclosing_specific_id.has_value()) {
          context_->TODO(GetCurrentCppLocId(),
                         "interop with generic class nested in generic scope");
          return nullptr;
        }
        return ExportParameterizedClassToCpp(*context_, *param_class_type);
      }

      return nullptr;
    }
    case CARBON_KIND(SemIR::FieldDecl field_decl): {
      return ExportFieldToCpp(*context_, target_inst_id, field_decl,
                              lookup.specific_id);
    }
    case CARBON_KIND(SemIR::VarStorage var_storage): {
      return ExportVarToCpp(*context_, target_inst_id, var_storage);
    }
    case CARBON_KIND(SemIR::CppOverloadSetValue set_value): {
      // A namespace-scope alias of a C++ function can make the original
      // declarations visible again, just like a C++ using-declaration.
      // Keep the whole overload set so that Clang resolves the call.
      const auto& set =
          context_->cpp_overload_sets().Get(set_value.overload_set_id);
      if (set.naming_class || !isa<clang::NamespaceDecl>(decl_context) ||
          set.candidate_functions.empty()) {
        return nullptr;
      }
      NamedDeclList candidates;
      for (auto* candidate : set.candidate_functions) {
        // Clang uses the declaration's own name when another using-declaration
        // imports it. Under a different spelling this could silently call a
        // function of the alias's name from an enclosing scope.
        if (candidate->getIdentifier() != identifier) {
          return nullptr;
        }
        candidates.push_back(candidate);
      }
      return candidates;
    }
    case CARBON_KIND(SemIR::OverloadSetValue set_value): {
      // Every member of a Carbon `overload fn` set is exported as its own C++
      // declaration under the shared name — a function in the mapped
      // namespace, a member function in the mapped class — so C++ sees an
      // ordinary C++ overload set and resolves calls to it under C++'s rules.
      // That is the documented divergence from Carbon's declaration-order
      // first-match (docs/design/functions_overloading.md, "Documented
      // divergence"): the two sides may select different members, or C++ may
      // reject a call Carbon accepts, but each member is its own declaration
      // with its own symbol, so no call crosses the boundary with the wrong
      // ABI. A member whose signature has no C++ mapping is dropped from the
      // list after the per-function export path has emitted its semantics TODO
      // (an error: the unit is rejected until the member maps); the mappable
      // members are still delivered to Clang, so that TODO is the only
      // diagnostic and no spurious "no member named" cascade follows. An empty
      // list is the single-function "no declarations" outcome.
      const auto& overload_set =
          context_->overload_sets().Get(set_value.overload_set_id);
      // The specific that encloses the set, as for a single function. It isn't
      // always that of the lookup: an alias can name a set of another class.
      auto callee =
          GetCallee(context_->sem_ir(), target_inst_id, lookup.specific_id);
      auto enclosing_specific_id =
          std::get<SemIR::CalleeOverloadSet>(callee).enclosing_specific_id;
      NamedDeclList member_decls;
      for (auto member_decl_id : overload_set.member_decl_ids) {
        auto function_id = context_->insts()
                               .GetAs<SemIR::FunctionDecl>(member_decl_id)
                               .function_id;
        if (auto* member_decl = GetOrExportFunctionToCpp(
                *context_, SemIR::LocId(member_decl_id), function_id,
                enclosing_specific_id)) {
          member_decls.push_back(member_decl);
        }
      }
      if (member_decls.empty()) {
        return nullptr;
      }
      return member_decls;
    }
    default:
      return nullptr;
  }
}

auto CarbonExternalASTSource::BuildCarbonNamespace() -> void {
  static const llvm::StringLiteral carbon_namespace_name = "Carbon";
  auto& ast_context = context_->ast_context();
  auto* identifier = &ast_context.Idents.get(carbon_namespace_name);

  auto* tu_decl = ast_context.getTranslationUnitDecl();

  // Create or find the semantic `::Carbon` namespace for this C++ domain, which
  // is used as the parent `DeclContext` for package sub-namespaces.
  auto& domain = context_->cpp_context()->domain();
  auto* semantic_carbon_namespace = domain.carbon_namespace();
  if (!semantic_carbon_namespace) {
    semantic_carbon_namespace =
        CreateSemanticNamespace(*context_, tu_decl, identifier);
    domain.set_carbon_namespace(semantic_carbon_namespace);
  }

  // Create or find the semantic sub-namespace for this file's package, which is
  // used as the parent `DeclContext` for package-scope entities so that the
  // package name is included in C++ mangled names.
  auto& package_scope =
      context_->name_scopes().Get(SemIR::NameScopeId::Package);
  auto package_name = context_->names().GetIRBaseName(package_scope.name_id());
  auto* package_identifier = &ast_context.Idents.get(package_name);
  auto* package_cpp_namespace = ExportNamespaceToCpp(
      *context_, semantic_carbon_namespace, package_identifier);

  auto package_key =
      SemIR::ClangDeclKey::ForNonFunctionDecl(package_cpp_namespace);
  auto package_clang_decl_id = context_->clang_decls().Add(
      {.key = package_key, .inst_id = SemIR::Namespace::PackageInstId});
  package_scope.set_clang_decl_context_id(package_clang_decl_id,
                                          /*is_cpp_scope=*/false);

  // Create a per-file lookup-only `::Carbon` namespace, mapped to the package
  // scope so that C++ lookups in `Carbon` find package-scope entities directly
  // (and do not find the current package name), and are isolated to this file.
  auto* lookup_carbon_namespace = clang::NamespaceDecl::Create(
      ast_context, tu_decl, /*Inline=*/false, clang::SourceLocation(),
      clang::SourceLocation(), identifier, /*PrevDecl=*/nullptr,
      /*Nested=*/false);
  tu_decl->addDecl(lookup_carbon_namespace);
  lookup_carbon_namespace->setHasExternalVisibleStorage();

  // Create a per-file namespace for the operators that this file implements for
  // the classes of other files. The C++ code of this file finds them without
  // argument-dependent lookup, as if it had declared them.
  auto* operator_namespace = clang::NamespaceDecl::Create(
      ast_context, tu_decl, /*Inline=*/false, clang::SourceLocation(),
      clang::SourceLocation(),
      &ast_context.Idents.get(
          llvm::formatv("__carbon_operators_{0}",
                        context_->sem_ir().check_ir_id().index)
              .str()),
      /*PrevDecl=*/nullptr, /*Nested=*/false);
  operator_namespace->clearIdentifierNamespace();
  tu_decl->addHiddenDecl(operator_namespace);
  operator_namespace->setHasExternalVisibleStorage();
  auto* using_directive = clang::UsingDirectiveDecl::Create(
      ast_context, tu_decl, clang::SourceLocation(), clang::SourceLocation(),
      clang::NestedNameSpecifierLoc(), clang::SourceLocation(),
      operator_namespace, /*CommonAncestor=*/tu_decl);
  using_directive->setImplicit();
  tu_decl->addDecl(using_directive);
  context_->cpp_context()->set_operator_namespace(operator_namespace);

  context_->cpp_context()->set_carbon_lookup_namespace(lookup_carbon_namespace);
  context_->cpp_context()->lookup_namespaces().Insert(
      SemIR::NameScopeId::Package, lookup_carbon_namespace);

  auto carbon_key =
      SemIR::ClangDeclKey::ForNonFunctionDecl(lookup_carbon_namespace);
  context_->clang_decls().Add(
      {.key = carbon_key, .inst_id = SemIR::Namespace::PackageInstId});
}

// Removes the empty entry that Clang added for `decl_name` before asking this
// source, so that Clang asks again on the next lookup of that name.
static auto ForgetNegativeLookup(clang::DeclContext* primary_context,
                                 clang::DeclarationName decl_name) -> void {
  if (auto* lookup_map = primary_context->getLookupPtr()) {
    if (auto it = lookup_map->find(decl_name);
        it != lookup_map->end() && it->second.isNull()) {
      lookup_map->erase(it);
    }
  }
}

// Makes Clang ask this source again on the next lookup of `decl_name`, which it
// adds to what it has. Returns whether that is anything.
static auto KeepAskingForName(clang::DeclContext* primary_context,
                              clang::DeclarationName decl_name) -> bool {
  ForgetNegativeLookup(primary_context, decl_name);
  if (auto* lookup_map = primary_context->getLookupPtr()) {
    if (auto it = lookup_map->find(decl_name); it != lookup_map->end()) {
      it->second.setHasExternalDecls();
      return true;
    }
  }
  return false;
}

// Adds the declarations that `decl_context` doesn't have to it.
static auto AddOperators(clang::DeclContext* decl_context,
                         clang::DeclarationName decl_name,
                         llvm::ArrayRef<clang::NamedDecl*> decls)
    -> llvm::SmallVector<clang::NamedDecl*> {
  auto* primary_context = decl_context->getPrimaryContext();
  llvm::SmallVector<clang::NamedDecl*> added;
  for (auto* decl : decls) {
    bool found = false;
    if (auto* lookup_map = primary_context->getLookupPtr()) {
      if (auto it = lookup_map->find(decl_name); it != lookup_map->end()) {
        found = llvm::is_contained(it->second.getLookupResult(), decl);
      }
    }
    if (!found) {
      added.push_back(decl);
    }
  }
  return added;
}

// Given a name in Carbon for which nothing was exported, returns whether it is
// known to be something that C++ doesn't have. That is so for each name that is
// declared where it was found, and for an alias of a function, a type or an
// interface in Carbon.
//
// TODO: Export an alias as what it names. An alias of something else can be of
// a field, or of something that C++ declares, which C++ then finds without it
// if that has the same name in a base class or an enclosing scope.
static auto IsKnownMissingInCpp(Context& context, const LookupResult& lookup)
    -> bool {
  auto target_inst_id = lookup.scope_result.target_inst_id();
  auto [file, inst_id] =
      SemIR::GetCanonicalFileAndInstId(&context.sem_ir(), target_inst_id);
  if (!file->insts().Is<SemIR::AliasBinding>(inst_id)) {
    return true;
  }

  // Look at what the alias names in the specific of its class.
  auto const_id = SemIR::GetConstantValueInSpecific(
      context.sem_ir(), lookup.specific_id, target_inst_id);
  if (!const_id.is_constant()) {
    return false;
  }
  auto inst = context.constant_values().GetInst(const_id);
  return inst.type_id() == SemIR::TypeType::TypeId ||
         inst.Is<SemIR::AssociatedEntity>() ||
         context.types()
             .IsOneOf<SemIR::FunctionType, SemIR::FunctionTypeWithSelfType,
                      SemIR::OverloadSetType, SemIR::ParameterizedClassType,
                      SemIR::GenericInterfaceType,
                      SemIR::GenericNamedConstraintType>(inst.type_id());
}

auto CarbonExternalASTSource::MakeUnsupportedDecls(
    clang::DeclContext* decl_context, clang::IdentifierInfo* identifier,
    clang::SourceLocation loc) -> NamedDeclList {
  auto& ast_context = context_->ast_context();
  auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl_context);

  // The name of a class is declared in it, as the class. Clang only adds this
  // declaration to the classes that it parses. Like Clang's, this one is no
  // redeclaration of the class, which can be a specialization of a template.
  if (record_decl && record_decl->getIdentifier() == identifier) {
    auto* injected_class_name =
        clang::CXXRecordDecl::Create(ast_context, record_decl->getTagKind(),
                                     record_decl, loc, loc, identifier);
    injected_class_name->setImplicit();
    injected_class_name->setAccess(clang::AS_public);
    return {injected_class_name};
  }

  // Where only a type or namespace can be meant, such as before a `::` or in a
  // list of base classes, C++ ignores functions.
  auto* tag_decl =
      clang::CXXRecordDecl::Create(ast_context, clang::TagTypeKind::Struct,
                                   decl_context, loc, loc, identifier);

  // Everywhere else the function hides the type. It takes any arguments, and
  // needs no object, so that each use is an error that has the reason.
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  ext_proto_info.Variadic = true;
  auto type =
      ast_context.getFunctionType(ast_context.VoidTy, {}, ext_proto_info);
  auto* type_info = ast_context.getTrivialTypeSourceInfo(type, loc);
  clang::FunctionDecl* function_decl = nullptr;
  if (record_decl) {
    function_decl = clang::CXXMethodDecl::Create(
        ast_context, record_decl, loc, {identifier, loc}, type, type_info,
        clang::SC_Static, /*UsesFPIntrin=*/false, /*isInline=*/true,
        clang::ConstexprSpecKind::Unspecified, loc);
    tag_decl->setAccess(clang::AS_public);
    function_decl->setAccess(clang::AS_public);
  } else {
    function_decl = clang::FunctionDecl::Create(
        ast_context, decl_context, loc, loc, identifier, type, type_info,
        clang::SC_None, /*UsesFPIntrin=*/false, /*isInlineSpecified=*/true);
  }
  function_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(
                "Carbon declares this name for something that is not supported "
                "in C++"));
  return {tag_decl, function_decl};
}

auto CarbonExternalASTSource::FindExternalVisibleDeclsByName(
    const clang::DeclContext* const_decl_context,
    clang::DeclarationName decl_name, const clang::DeclContext* /*OriginalDC*/)
    -> bool {
  // As in `ExportClassToCpp`.
  Diagnostics::UntrapScope untrap(&context_->emitter());

  // Clang expects us to modify the DeclContext but passes it as `const`.
  // TODO: Fix clang to pass in a mutable DeclContext.
  auto* decl_context = const_cast<clang::DeclContext*>(const_decl_context);
  ImportExportedDecl(*context_,
                     cast<clang::Decl>(decl_context->getPrimaryContext()));

  // An `impl` declares an operator, so the set of them is not that of a scope.
  // More of them can be declared until the end of the file, so Clang asks each
  // time.
  auto op_kind = decl_name.getCXXOverloadedOperator();
  auto* primary_context = decl_context->getPrimaryContext();
  bool is_operator =
      op_kind != clang::OO_None && !GetCoreOperatorMembers(op_kind).empty();
  if (auto* namespace_decl = dyn_cast<clang::NamespaceDecl>(decl_context);
      namespace_decl && namespace_decl->getIdentifierNamespace() == 0) {
    if (!is_operator) {
      SetNoExternalVisibleDeclsForName(primary_context, decl_name);
      return false;
    }
    if (auto added =
            AddOperators(decl_context, decl_name,
                         ExportNonMemberOperatorsToCpp(*context_, decl_context,
                                                       op_kind));
        !added.empty()) {
      SetExternalVisibleDeclsForName(decl_context, decl_name, added);
    }
    return KeepAskingForName(primary_context, decl_name);
  }
  if (auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl_context);
      record_decl && is_operator) {
    if (auto class_info =
            SemIR::GetAsCarbonOwnedClass(context_->sem_ir(), record_decl)) {
      if (auto added =
              AddOperators(decl_context, decl_name,
                           ExportOperatorsToCpp(*context_, record_decl,
                                                class_info->second, op_kind));
          !added.empty()) {
        SetExternalVisibleDeclsForName(decl_context, decl_name, added);
      }
      return KeepAskingForName(primary_context, decl_name);
    }
  }

  LookupResult result{
      .specific_id = SemIR::SpecificId::None,
      .scope_result = SemIR::ScopeLookupResult::MakeNotFound(),
  };
  if (ExportDeclsForName(decl_context, decl_name, result)) {
    return true;
  }
  auto* identifier = decl_name.getAsIdentifierInfo();
  if (!identifier || !result.scope_result.is_found() ||
      !IsKnownMissingInCpp(*context_, result)) {
    return false;
  }

  // Without a declaration, C++ would go on to the base classes and the
  // enclosing scopes, and use something else that has the same name.
  auto target_inst_id = result.scope_result.target_inst_id();
  auto scope_inst_id = GetCarbonOwnedDeclAsLookupContext(decl_context)->inst_id;
  auto* semantic_decl_context =
      TryGetSemanticDeclContext(decl_context, scope_inst_id, target_inst_id);
  if (!semantic_decl_context) {
    return false;
  }
  SetExternalVisibleDeclsForName(
      decl_context, decl_name,
      MakeUnsupportedDecls(
          semantic_decl_context, identifier,
          GetCppLocation(*context_, SemIR::LocId(target_inst_id))));
  return true;
}

auto CarbonExternalASTSource::ExportDeclsForName(
    clang::DeclContext* decl_context, clang::DeclarationName decl_name,
    LookupResult& result) -> bool {
  auto clang_decl = GetCarbonOwnedDeclAsLookupContext(decl_context);
  if (!clang_decl) {
    return false;
  }

  auto* primary_context = decl_context->getPrimaryContext();
  if (auto* lookup_map = primary_context->getLookupPtr()) {
    if (auto it = lookup_map->find(decl_name);
        it != lookup_map->end() && !it->second.isNull()) {
      // We already exported declarations for this name, and may have been
      // asked again after `completeVisibleDeclsMap` re-enabled external
      // visible storage. Mark external lookup complete without re-exporting.
      //
      // Note that this only sets that there are no external decls from an AST
      // file, despite its name. External visible decls already added by other
      // AST sources, such as this one, are retained.
      SetNoExternalVisibleDeclsForName(primary_context, decl_name);
      return true;
    }
  }

  // An external lookup never exports a second declaration for a name that the
  // class already declares. Only the virtual functions that `CompleteType`
  // exports for the vtable need a check here: they are declared hidden, so they
  // are not in the lookup table, and they are keyed to the vtable entry's
  // function, which can differ from the function that the lookup below finds.
  if (isa<clang::CXXRecordDecl>(primary_context)) {
    llvm::SmallVector<clang::NamedDecl*> virtual_decls;
    for (auto* member : primary_context->noload_decls()) {
      if (auto* method = dyn_cast<clang::CXXMethodDecl>(member);
          method && method->isVirtual() && method->getDeclName() == decl_name) {
        virtual_decls.push_back(method);
      }
    }
    if (!virtual_decls.empty()) {
      SetExternalVisibleDeclsForName(primary_context, decl_name, virtual_decls);
      return true;
    }
  }

  llvm::SmallVector<Check::LookupScope> lookup_scopes;

  auto lookup_const_id = SemIR::ConstantId::None;
  if (clang_decl->specific_id.has_value()) {
    lookup_const_id = SemIR::GetClassSpecializationConstantId(
        context_->sem_ir(), *clang_decl);
    CARBON_CHECK(lookup_const_id.has_value());
  } else {
    lookup_const_id = context_->constant_values().Get(clang_decl->inst_id);
  }
  // LocId::None seems fine here because we shouldn't produce any diagnostics
  // here - completeness should've been checked by clang before this point.
  if (!AppendLookupScopesForConstant(
          *context_, SemIR::LocId::None, lookup_const_id,
          SemIR::ConstantId::None, /*extended_scope=*/false, &lookup_scopes)) {
    return false;
  }

  clang::IdentifierInfo* identifier = nullptr;
  switch (decl_name.getNameKind()) {
    case clang::DeclarationName::Identifier: {
      identifier = decl_name.getAsIdentifierInfo();
      break;
    }
    case clang::DeclarationName::CXXConstructorName: {
      // The Carbon counterpart of a constructor is a function whose name
      // matches the class name. A constructor name also reaches NON-class
      // contexts: Clang's unqualified redeclaration lookup for a constructor
      // declarator walks the enclosing scopes, so a C++-declared class nested
      // in `namespace Carbon` (the `<carbon/expected.h>` support header's
      // `unexpected(E)`, for one) asks this source about the namespace with a
      // constructor name. No Carbon entity answers that; it is not a class.
      auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl_context);
      if (!record_decl) {
        return false;
      }
      identifier = record_decl->getIdentifier();
      break;
    }
    case clang::DeclarationName::CXXOperatorName: {
      // Outside a class, such as in a namespace, operators keep the negative
      // result.
      auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl_context);
      auto op_kind = decl_name.getCXXOverloadedOperator();
      if (!record_decl || GetCoreOperatorMembers(op_kind).empty()) {
        SetNoExternalVisibleDeclsForName(primary_context, decl_name);
        return false;
      }
      auto class_type = context_->types().TryGetAs<SemIR::ClassType>(
          context_->types().GetTypeIdForTypeConstantId(lookup_const_id));
      if (!class_type) {
        SetNoExternalVisibleDeclsForName(primary_context, decl_name);
        return false;
      }
      auto op_decls =
          ExportOperatorsToCpp(*context_, record_decl, *class_type, op_kind);
      if (op_decls.empty()) {
        // An impl declared later can still be exported.
        ForgetNegativeLookup(primary_context, decl_name);
        return false;
      }
      SetExternalVisibleDeclsForName(decl_context, decl_name, op_decls);
      context_->cpp_context()->exported_operator_lookups().push_back(
          {primary_context, decl_name});
      return true;
    }
    default:
      SetNoExternalVisibleDeclsForName(primary_context, decl_name);
      return false;
  }
  if (!identifier) {
    return false;
  }

  auto name_id = AddIdentifierName(*context_, identifier->getName());

  for (auto lookup_scope : lookup_scopes) {
    auto scope_id = lookup_scope.name_scope_id;
    if (!scope_id.has_value()) {
      continue;
    }
    result.scope_result =
        LookupNameInExactScope(*context_, GetCurrentCppLocId(), name_id,
                               scope_id, context_->name_scopes().Get(scope_id));
    result.specific_id = lookup_scope.specific_id;
    // TODO: If the name is found in multiple scopes, it should be treated as
    // ambiguous, possibly by adding all the results to the name lookup table
    // so Clang reports the ambiguity.
    if (result.scope_result.is_found()) {
      break;
    }
  }

  if (!result.scope_result.is_found()) {
    // Avoid caching a negative lookup, as a declaration with this name may be
    // added in Carbon later.
    ForgetNegativeLookup(primary_context, decl_name);
    return false;
  }

  // Map the found Carbon entity to a Clang NamedDecl.
  CARBON_KIND_SWITCH(MapInstIdToClangDeclOrType(result, decl_context,
                                                clang_decl->inst_id,
                                                identifier)) {
    case CARBON_KIND(clang::NamedDecl* mapped_decl): {
      if (mapped_decl && isa<clang::CXXRecordDecl>(decl_context) &&
          mapped_decl->getDeclContext()->getPrimaryContext() !=
              decl_context->getPrimaryContext()) {
        context_->TODO(
            GetCurrentCppLocId(),
            "interop with class member alias to entity from another scope");
        mapped_decl = nullptr;
      }
      if (mapped_decl) {
        SetExternalVisibleDeclsForName(decl_context, decl_name, {mapped_decl});
        return true;
      } else {
        SetNoExternalVisibleDeclsForName(decl_context, decl_name);
        return false;
      }
    }

    case CARBON_KIND(clang::QualType type): {
      // Create a typedef declaration to model the type result. We create the
      // typedef declaration in whatever name context the lookup was performed
      // in, since we don't have a Carbon declaration to take a name scope from.
      // But if that context was a namespace, map from the lookup-only namespace
      // to the corresponding semantic namespace so that lookup-only
      // NamespaceDecls are never the parent DeclContext of exported entities.
      // TODO: If the type is a tag type that was declared with this name in
      // this context, use the tag decl directly.
      auto* semantic_decl_context =
          TryGetSemanticDeclContext(decl_context, clang_decl->inst_id,
                                    result.scope_result.target_inst_id());
      if (!semantic_decl_context) {
        SetNoExternalVisibleDeclsForName(decl_context, decl_name);
        return false;
      }
      auto& ast_context = context_->ast_context();
      auto loc = GetCppLocation(
          *context_, SemIR::LocId(result.scope_result.target_inst_id()));
      auto* typedef_decl = clang::TypedefDecl::Create(
          ast_context, semantic_decl_context, loc, loc, identifier,
          ast_context.getTrivialTypeSourceInfo(type, loc));
      if (isa<clang::CXXRecordDecl>(decl_context)) {
        typedef_decl->setAccess(
            MapToCppAccess(result.scope_result.access_kind()));
      }
      SetExternalVisibleDeclsForName(decl_context, decl_name, {typedef_decl});
      return true;
    }

    case CARBON_KIND(NamedDeclList member_decls): {
      // C++ name lookup receives all candidates as one overload set.
      CARBON_CHECK(!member_decls.empty());
      // Every member of a Carbon overload set is declared in its scope.
      if (isa<clang::CXXRecordDecl>(decl_context) &&
          member_decls.front()->getDeclContext()->getPrimaryContext() !=
              decl_context->getPrimaryContext()) {
        context_->TODO(
            GetCurrentCppLocId(),
            "interop with class member alias to entity from another scope");
        SetNoExternalVisibleDeclsForName(decl_context, decl_name);
        return false;
      }
      SetExternalVisibleDeclsForName(decl_context, decl_name, member_decls);
      return true;
    }
  }
}

// Returns whether this file defines a class that another file declares. That is
// an implementation file, which no file can import, so the files that import the
// declaration must not see the definition.
static auto IsDefinedAfterForwardDecl(Context& context,
                                      const SemIR::Class& class_info) -> bool {
  auto get_file = [&](SemIR::InstId inst_id) {
    return SemIR::GetCanonicalFileAndInstId(&context.sem_ir(), inst_id).first;
  };
  return get_file(class_info.definition_id) == &context.sem_ir() &&
         get_file(class_info.first_decl_id()) != &context.sem_ir();
}

// Declares `class_decl` again, for a definition that belongs to the Clang module
// of this file, so that Clang hides it from the files that don't import it.
static auto DeclareHiddenDefinition(Context& context,
                                    clang::CXXRecordDecl* class_decl)
    -> clang::CXXRecordDecl* {
  auto loc = class_decl->getLocation();
  auto* definition = clang::CXXRecordDecl::Create(
      context.ast_context(), class_decl->getTagKind(),
      class_decl->getDeclContext(), loc, loc, class_decl->getIdentifier(),
      class_decl);
  definition->setAccess(class_decl->getAccess());
  if (const auto* tag = class_decl->getAttr<clang::AbiTagAttr>()) {
    definition->addAttr(tag->clone(context.ast_context()));
  }
  definition->setModuleOwnershipKind(
      clang::Decl::ModuleOwnershipKind::VisibleWhenImported);
  definition->setLocalOwningModule(context.clang_sema().getCurrentModule());
  class_decl->getDeclContext()->addHiddenDecl(definition);
  definition->setHasExternalLexicalStorage();
  definition->setHasExternalVisibleStorage();
  return definition;
}

auto CarbonExternalASTSource::CompleteType(clang::TagDecl* tag_decl) -> void {
  // As in `ExportClassToCpp`.
  Diagnostics::UntrapScope untrap(&context_->emitter());

  auto* class_decl = dyn_cast<clang::CXXRecordDecl>(tag_decl);
  if (!class_decl) {
    // TODO: If we start producing clang EnumTypes, we may have to handle them
    // here too.
    return;
  }
  if (class_decl->hasDefinition()) {
    return;
  }

  ImportExportedDecl(*context_, tag_decl->getFirstDecl());
  auto carbon_class_info =
      SemIR::GetAsCarbonOwnedClass(context_->sem_ir(), tag_decl);
  if (!carbon_class_info) {
    return;
  }
  auto& [class_type_id, class_type] = *carbon_class_info;

  if (!TryToCompleteType(*context_, class_type_id, GetCurrentCppLocId())) {
    return;
  }
  // A specific that failed to monomorphize was diagnosed while completing it.
  // Its C++ class stays incomplete.
  if (context_->specifics().HasError(class_type.specific_id)) {
    return;
  }

  auto& class_info = context_->classes().Get(class_type.class_id);
  if (context_->cpp_context()->domain().exported_decls() &&
      IsDefinedAfterForwardDecl(*context_, class_info)) {
    class_decl = DeclareHiddenDefinition(*context_, class_decl);
  }
  class_decl->startDefinition();
  CARBON_CHECK(class_decl->hasDefinition());
  if (auto* exported =
          context_->cpp_context()->domain().exported_decls()) {
    exported->SetCompletingFile(class_decl->getFirstDecl(),
                                &context_->sem_ir());
  }

  // If the Carbon class is final, mark the C++ class as also being `final`.
  // Abstract classes are handled when generating the destructor declaration.
  // A `union` is always `Final` on the Carbon side, but `final` is meaningless
  // on a C++ union, so the attribute is not added: C++ sees an ordinary trivial
  // union.
  if (class_info.inheritance_kind == SemIR::Class::InheritanceKind::Final &&
      !class_info.is_union) {
    // TODO: Find the location of the `final` modifier and use it here.
    class_decl->addAttr(clang::FinalAttr::Create(
        context_->ast_context(),
        GetCppLocation(*context_, SemIR::LocId(class_info.definition_id))));
  }

  // If the Carbon class has a base class that we can map into C++, add that as
  // a C++ base class.
  auto base_type_id =
      class_info.GetBaseType(context_->sem_ir(), class_type.specific_id);
  if (base_type_id.has_value()) {
    auto base_loc = GetCppLocation(*context_, SemIR::LocId(class_info.base_id));
    if (auto base_type = MapToCppType(*context_, base_type_id);
        !base_type.isNull() && base_type->isStructureOrClassType() &&
        !context_->clang_sema().RequireCompleteType(
            base_loc, base_type, clang::diag::err_incomplete_base_class)) {
      bool is_virtual = false;
      bool is_base_of_class = true;
      clang::CXXBaseSpecifier base(
          base_loc, is_virtual, is_base_of_class, clang::AS_public,
          context_->ast_context().getTrivialTypeSourceInfo(base_type, base_loc),
          /*EllipsisLoc=*/clang::SourceLocation());
      clang::CXXBaseSpecifier* bases[1] = {&base};
      CARBON_CHECK(class_decl->hasDefinition());
      class_decl->setBases(bases, 1);
    }
  }

  ExportAllFieldsToCpp(*context_,
                       context_->types().GetTypeInstId(class_type_id));
  ExportObjectBytesToCpp(*context_, class_type_id, class_decl);

  // From here on, C++ relies on whether the class needs destruction. That is a
  // use at the C++ code, or at the class if no C++ is being parsed.
  auto& parser = context_->cpp_context()->parser();
  auto loc_id = parser.getCurToken().is(clang::tok::eof)
                    ? SemIR::LocId(class_info.first_decl_id())
                    : GetCurrentCppLocId();

  // TODO: support exporting destructors for generic classes.
  if (!llvm::isa<clang::ClassTemplateSpecializationDecl>(class_decl)) {
    // A class that is trivially copyable for export gets NO destructor
    // declaration: Clang's implicitly-declared special members then stay
    // trivial, so `__is_trivially_copyable` genuinely holds and libc++'s
    // `std::atomic<T>` triviality gate accepts the class. Other classes keep
    // the thunk-bodied destructor calling the Carbon `Destroy` operator.
    if (!IsTriviallyCopyableForExport(*context_, loc_id, class_info,
                                      class_type)) {
      auto* destructor_decl =
          DeclareExportedDestructor(*context_, class_info, class_decl);
      class_decl->addDecl(destructor_decl);
      context_->cpp_context()->pending_destructors().push_back(destructor_decl);
    }
  }

  // TODO: Import any special member functions that affect class properties.

  // Virtual functions whose definitions we have deferred generating until the
  // class is complete.
  struct PendingVirtualFunction {
    SemIR::LocId loc_id;
    SemIR::FunctionId function_id;
    clang::CXXMethodDecl* method_decl;
  };
  llvm::SmallVector<PendingVirtualFunction> pending_virtual_functions;
  // The vtable index Carbon gave each exported virtual function.
  llvm::SmallVector<std::pair<clang::CXXMethodDecl*, int32_t>>
      exported_virtual_indexes;

  if (auto table_id = LoadClassVtable(*context_, class_info);
      table_id.has_value()) {
    const auto& vtable = context_->vtables().Get(table_id);
    auto entries = context_->inst_blocks().Get(vtable.virtual_functions_id);
    for (auto vtable_entry_id : entries) {
      if (!vtable_entry_id.has_value()) {
        continue;
      }

      const auto callee_function =
          GetCalleeAsFunction(context_->sem_ir(), vtable_entry_id);
      const SemIR::Function& function =
          context_->functions().Get(callee_function.function_id);

      // If this is a member of a base class, nothing to do here.
      if (function.parent_scope_id != class_info.scope_id) {
        continue;
      }
      auto* method_decl =
          cast_or_null<clang::CXXMethodDecl>(ExportVirtualFunctionDeclToCpp(
              *context_, SemIR::LocId(vtable_entry_id), class_decl,
              callee_function.function_id));
      if (!method_decl) {
        continue;
      }
      context_->clang_sema().AddOverriddenMethods(class_decl, method_decl);
      exported_virtual_indexes.push_back({method_decl, function.virtual_index});
      context_->clang_decls().Add(
          {.key = SemIR::ClangDeclKey::ForFunctionDecl(
               method_decl,
               MakeVirtualFunctionSignature(*context_, method_decl)),
           .inst_id = function.first_decl_id()});
      AddExportedDecl(*context_, function.first_decl_id(), method_decl);
      // An abstract function has no definition, so it doesn't need a thunk.
      if (function.virtual_modifier ==
          SemIR::Function::VirtualModifier::Abstract) {
        continue;
      }
      pending_virtual_functions.push_back(
          {.loc_id = SemIR::LocId(vtable_entry_id),
           .function_id = callee_function.function_id,
           .method_decl = method_decl});
    }
  }
  ExportTailPaddingToCpp(*context_, class_type, class_decl);

  // A generic specialization still uses Clang's implicit destructor.
  // Declare it before a derived class looks for its nearest override. The
  // checks below need the layout of the class, which is not supported with a
  // virtual base. Carbon has rejected such a class already.
  //
  // TODO: Run a `Core.DestroyImpl` of the class here too. See
  // `interop/cpp_destroys_generic_base` in the conformance suite.
  auto& sema = context_->clang_sema();
  clang::CXXDestructorDecl* implicit_dtor = nullptr;
  if (llvm::isa<clang::ClassTemplateSpecializationDecl>(class_decl) &&
      class_decl->isDynamicClass() && class_decl->getNumVBases() == 0 &&
      !class_decl->isDependentContext() &&
      class_decl->needsImplicitDestructor()) {
    implicit_dtor = sema.DeclareImplicitDestructor(class_decl);
  }
  class_decl->completeDefinition();
  if (implicit_dtor) {
    // Like Sema::ActOnFields, finish the check deferred until layout is known.
    if (sema.ShouldDeleteSpecialMember(
            implicit_dtor, clang::CXXSpecialMemberKind::Destructor)) {
      class_decl->setImplicitDestructorIsDeleted();
      sema.SetDeclDeleted(implicit_dtor, class_decl->getLocation());
    }
    if (implicit_dtor->isVirtual()) {
      // C++ classes around this one can still be incomplete, so its exception
      // specification and its definition have to wait.
      context_->cpp_context()->pending_destructors().push_back(implicit_dtor);
    }
  }

  // C++ passes and returns an object in registers, or as bytes on the stack,
  // only if that can't matter to it: it consists of scalars and pointers, and
  // nothing destroys it. Any other object goes by address, which is always
  // right, because both sides of a call ask the same question here.
  //
  // This is not the whole rule of the C++ ABI, which also asks what the copy
  // and move constructors do. They are not declared yet, and declaring them can
  // need any member of any class. So a class whose C++ field is trivial to copy
  // goes by address too, and a class with a copy constructor in Carbon, a
  // function `fn C(ref other: Self)`, can go in registers.
  //
  // TODO: So can a class with a `Core.Copy` impl. Send it by address once an
  // impl of `Core.Copy` that follows this question is an error, as one of
  // `Core.DestroyImpl` is. Until then, the file with the class could say here
  // that there is no impl, and another file that there is one.
  class_decl->setArgPassingRestrictions(
      IsTriviallyDestructible(*context_, loc_id, class_type_id)
          ? clang::RecordArgPassingKind::CanPassInRegs
          : clang::RecordArgPassingKind::CannotPassInRegs);

  // Carbon calls a virtual function through the slot Carbon numbered, and C++
  // through the slot Clang numbered, so the two must agree. Computing Clang's
  // slots lays out the class's vtable now, during check; that is not yet
  // supported with a virtual base.
  if (!llvm::isa<clang::ClassTemplateSpecializationDecl>(class_decl) &&
      !class_decl->isInvalidDecl() && class_decl->getNumVBases() == 0) {
    auto& vtable_context = *llvm::cast<clang::ItaniumVTableContext>(
        context_->ast_context().getVTableContext());
    for (auto [method_decl, virtual_index] : exported_virtual_indexes) {
      uint64_t clang_index = vtable_context.getMethodVTableIndex(method_decl);
      CARBON_CHECK(clang_index == static_cast<uint64_t>(virtual_index),
                   "Carbon and C++ give `{0}` different vtable slots",
                   method_decl->getName());
    }
  }

  // Now the class is complete, we can define the virtual function thunks.
  if (llvm::isa<clang::ClassTemplateSpecializationDecl>(class_decl) &&
      !pending_virtual_functions.empty()) {
    context_->TODO(class_info.first_decl_id(),
                   "generic class overriding methods from a C++ virtual class");
  } else {
    for (auto virtual_fn : pending_virtual_functions) {
      DefineExportedVirtualFunction(*context_, virtual_fn.loc_id,
                                    virtual_fn.function_id,
                                    virtual_fn.method_decl);
    }
  }

  // Export friends.
  for (auto friend_scope : class_info.friend_scopes.entries()) {
    auto friend_inst_id = context_->constant_values().GetInstId(friend_scope);
    if (auto friend_class_type =
            context_->insts().TryGetAs<SemIR::ClassType>(friend_inst_id)) {
      const auto& friend_class_info =
          context_->classes().Get(friend_class_type->class_id);
      if (const auto* friend_clang_decl = context_->clang_decls().Lookup(
              friend_class_info.first_decl_id())) {
        auto* friend_tag_decl =
            llvm::cast<clang::TagDecl>(friend_clang_decl->decl());
        auto* friend_tsi = context_->ast_context().getTrivialTypeSourceInfo(
            context_->ast_context().getCanonicalTagType(friend_tag_decl));
        clang::FriendDecl::Create(context_->ast_context(), class_decl,
                                  /*L=*/clang::SourceLocation(), friend_tsi,
                                  /*FL=*/clang::SourceLocation());
      }
    }
    // TODO: support other kinds of friends.
  }
}

auto CarbonExternalASTSource::layoutRecordType(
    const clang::RecordDecl* record_decl, uint64_t& size, uint64_t& alignment,
    llvm::DenseMap<const clang::FieldDecl*, uint64_t>& field_offsets,
    llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>& base_offsets,
    llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>&
        vbase_offsets) -> bool {
  auto carbon_class_info =
      SemIR::GetAsCarbonOwnedClass(context_->sem_ir(), record_decl);
  if (!carbon_class_info) {
    return false;
  }
  auto& [class_type_id, class_type] = *carbon_class_info;
  if (auto* exported =
          context_->cpp_context()->domain().exported_decls()) {
    const auto* file = exported->GetCompletingFile(record_decl->getFirstDecl());
    if (file && file != &context_->sem_ir()) {
      return false;
    }
  }

  // Clang should not have asked for the layout of an incomplete type, but check
  // now to be sure, and to generate a specific definition if needed.
  // TODO: Add a test for layout of a specific class once they're supported in
  // general.
  CompleteTypeOrCheckFail(*context_, class_type_id);

  ExportAllFieldsToCpp(*context_,
                       context_->types().GetTypeInstId(class_type_id));

  return ReadOnlyASTSource::layoutRecordType(
      record_decl, size, alignment, field_offsets, base_offsets, vbase_offsets);
}

// Parses a sequence of top-level declarations and forms a corresponding
// representation in the Clang AST. Unlike clang::ParseAST, does not finish the
// translation unit when EOF is reached.
static auto ParseTopLevelDecls(clang::Parser& parser,
                               clang::ASTConsumer& consumer) -> void {
  // Don't allow C++20 module declarations in inline Cpp code fragments.
  auto module_import_state = clang::Sema::ModuleImportState::NotACXX20Module;

  // Parse top-level declarations until we see EOF. Do not parse EOF, as that
  // will cause the parser to end the translation unit prematurely.
  while (parser.getCurToken().isNot(clang::tok::eof)) {
    clang::Parser::DeclGroupPtrTy decl_group;
    bool eof = parser.ParseTopLevelDecl(decl_group, module_import_state);
    CARBON_CHECK(!eof, "Should not parse decls at EOF");
    if (decl_group && !consumer.HandleTopLevelDecl(decl_group.get())) {
      // If the consumer rejects the declaration, bail out of parsing.
      //
      // TODO: In this case, we shouldn't parse any more declarations even in
      // separate inline C++ fragments. But our current AST consumer only ever
      // returns true.
      break;
    }
  }
}

// Generate a Clang module corresponding to the current Carbon file.
static auto CreateModuleForCarbonFile(SemIR::CppDomain& domain,
                                      const SemIR::File& file)
    -> clang::Module* {
  // TODO: Consider creating a parent module to hold all Carbon modules.
  // Consider naming the module after the package and library rather than using
  // the filename.
  auto& module_map = domain.clang_instance()
                         .getPreprocessor()
                         .getHeaderSearchInfo()
                         .getModuleMap();
  auto* module =
      module_map.createModule(file.filename(), /*Parent=*/nullptr,
                              /*IsFramework=*/false, /*IsExplicit=*/true);
  auto insert_result = domain.file_modules().Insert(file.check_ir_id(), module);
  CARBON_CHECK(insert_result.is_inserted());
  return module;
}

// Generates a Clang module corresponding to the given C++ header name. Note
// that this is separate from Clang's header -> module mapping. Even if a C++
// header is imported into Carbon, C++-side #includes of the same header are
// still treated as textual inclusions.
// Returns the module and a bool indicating whether it was newly created.
static auto GetOrCreateModuleForHeader(SemIR::CppDomain& domain,
                                       llvm::StringRef header_name)
    -> std::pair<clang::Module*, bool> {
  auto [it, added] = domain.header_modules().insert({header_name, nullptr});
  if (!added) {
    CARBON_CHECK(it->second);
    return {it->second, false};
  }

  auto& module_map = domain.clang_instance()
                         .getPreprocessor()
                         .getHeaderSearchInfo()
                         .getModuleMap();
  it->second = module_map.createModule(header_name, /*Parent=*/nullptr,
                                       /*IsFramework=*/false,
                                       /*IsExplicit=*/true);
  return {it->second, true};
}

// Parse the tokens that have been injected into the preprocessor in the given
// context.
static auto ParseInjectedTokens(CppContext& cpp_context) -> void {
  clang::Sema& sema = cpp_context.sema();
  clang::Parser& parser = cpp_context.parser();
  CARBON_CHECK(parser.getCurToken().is(clang::tok::eof));
  parser.ConsumeToken();
  ParseTopLevelDecls(parser, sema.getASTConsumer());
}

// Injects the C++ code in `buffer` into the Clang preprocessor. Returns the
// file ID of the injected buffer.
static auto InjectBuffer(CppContext& cpp_context, llvm::StringRef contents,
                         llvm::StringRef name, clang::SourceLocation import_loc)
    -> clang::FileID {
  auto buffer = llvm::MemoryBuffer::getMemBufferCopy(contents, name);

  clang::Preprocessor& preprocessor = cpp_context.sema().getPreprocessor();
  clang::FileID file_id = preprocessor.getSourceManager().createFileID(
      std::move(buffer), clang::SrcMgr::C_User, /*LoadedID=*/0,
      /*LoadedOffset=*/0, import_loc);
  if (preprocessor.EnterSourceFile(file_id, nullptr, import_loc)) {
    CARBON_FATAL("Failed to enter buffer");
  }

  return file_id;
}

// Instruct the Clang preprocessor and Sema to enter the scope of the given
// module.
static auto EnterModule(CppContext& cpp_context, clang::Module* mod,
                        clang::SourceLocation loc) -> void {
  auto& preprocessor = cpp_context.sema().getPreprocessor();
  preprocessor.EnterSubmodule(mod, loc, /*ForPragma=*/false);
  preprocessor.EnterAnnotationToken(loc, clang::tok::annot_module_begin, mod);
  ParseInjectedTokens(cpp_context);
}

// Leave the current Clang module.
static auto LeaveModule(CppContext& cpp_context, clang::SourceLocation loc)
    -> void {
  CARBON_CHECK(loc.isValid());

  auto& preprocessor = cpp_context.sema().getPreprocessor();
  auto* mod = preprocessor.LeaveSubmodule(/*ForPragma=*/false);
  CARBON_CHECK(mod);

  // We *should* only need to enter one annotation token, but Clang has some
  // error recovery where Sema enters and never leaves an additional module if
  // it sees a `module;` directive in the source. So recover from this by
  // leaving modules until we find the preprocessor's module.
  while (true) {
    auto* sema_mod = cpp_context.sema().getCurrentModule();
    CARBON_CHECK(sema_mod, "Sema prematurely exited Carbon module");

    preprocessor.EnterAnnotationToken(loc, clang::tok::annot_module_end,
                                      sema_mod);
    ParseInjectedTokens(cpp_context);
    if (sema_mod == mod) {
      break;
    }
  }
}

// Imports the module `import_mod` into the current Clang state.
static auto ImportModule(CppContext& cpp_context, clang::Module* import_mod,
                         clang::SourceLocation loc) -> void {
  CARBON_CHECK(import_mod);
  cpp_context.sema().getModuleLoader().makeModuleVisible(
      import_mod, clang::Module::AllVisible, loc);
  cpp_context.sema().getPreprocessor().makeModuleVisible(import_mod, loc);
  cpp_context.sema().makeModuleVisible(import_mod, loc);
}

// Imports the header specified by the given import declaration.
static auto ImportHeader(Context& context, clang::Module* mod,
                         const Parse::Tree::PackagingNames& import) -> void {
  auto* cpp_context = context.cpp_context();
  CARBON_CHECK(cpp_context);

  clang::SourceLocation import_loc = GetCppLocation(context, import.node_id);

  // Import the corresponding module.
  auto name = context.string_literal_values().Get(import.library_id);
  auto [header_mod, added] =
      GetOrCreateModuleForHeader(cpp_context->domain(), name);

  // Re-export the header.
  // TODO: Only do this if the header is `export import`ed. For now we don't
  // syntactically allow `export` on `import Cpp ...` declarations.
  mod->Exports.push_back({header_mod, false});

  // If this is the first time we've seen an import of this header, build
  // the contents of its module now.
  if (added) {
    EnterModule(*cpp_context, header_mod, import_loc);

    // The header module re-exports everything it imports.
    header_mod->Exports.push_back({nullptr, true});

    RawStringOstream code_stream;
    GenerateLineMarker(context, code_stream,
                       context.tokens().GetLineNumber(
                           context.parse_tree().node_token(import.node_id)));
    if (name.starts_with('<') && name.ends_with('>')) {
      code_stream << "#include <"
                  << FormatEscaped(name.drop_front().drop_back()) << ">\n";
    } else {
      code_stream << "#include \"" << FormatEscaped(name) << "\"\n";
    }
    InjectBuffer(*cpp_context, code_stream.TakeStr(), "<header import>",
                 import_loc);
    ParseInjectedTokens(*cpp_context);

    LeaveModule(*cpp_context, import_loc);
  }

  ImportModule(*cpp_context, header_mod, import_loc);
}

// Injects code to import the given set of headers into Clang and parses it as
// top-level declarations.
static auto ParseImports(Context& context,
                         llvm::ArrayRef<Parse::Tree::PackagingNames> imports)
    -> void {
  auto* cpp_context = context.cpp_context();
  CARBON_CHECK(cpp_context);

  auto& preprocessor = cpp_context->sema().getPreprocessor();
  auto filename = context.sem_ir().filename();

  // Enter the module for this file. Generate a placeholder empty buffer so we
  // can provide a location for entering the module. Like each Carbon file, it
  // is placed at the start of the main file, so that its locations are ordered
  // against every other location.
  auto& src_mgr = preprocessor.getSourceManager();
  auto file_id =
      InjectBuffer(*cpp_context, "", filename,
                   src_mgr.getLocForStartOfFile(src_mgr.getMainFileID()));
  auto loc = src_mgr.getLocForStartOfFile(file_id);
  auto* mod =
      CreateModuleForCarbonFile(cpp_context->domain(), context.sem_ir());
  EnterModule(*cpp_context, mod, loc);

  // Import the modules for all the imported IRs.
  for (const auto& import_ir : context.import_irs().values()) {
    if (!import_ir.sem_ir) {
      continue;
    }
    if (auto lookup = cpp_context->domain().file_modules().Lookup(
            import_ir.sem_ir->check_ir_id())) {
      auto* import_mod = lookup.value();
      ImportModule(*cpp_context, import_mod, loc);
      if (import_ir.is_export) {
        mod->Exports.push_back({import_mod, false});
      } else {
        mod->Imports.push_back(import_mod);
      }
    }
  }

  // For each imported C++ header, generate a module and include the header into
  // that module. For imported inline code, parse the code directly.
  for (const Parse::Tree::PackagingNames& import : imports) {
    if (import.inline_body_id.has_value()) {
      // `import Cpp inline "foo";` behaves the same as `inline Cpp "foo";`.
      auto code_token = context.parse_tree().node_token(import.inline_body_id);
      InjectAstFromInlineCode(
          context, import.inline_body_id,
          context.string_literal_values().Get(
              context.tokens().GetStringLiteralValue(code_token)));
    } else if (import.library_id.has_value()) {
      ImportHeader(context, mod, import);
    }
  }
}

namespace {

// Passes the C++ declarations of several Carbon files to one code generator.
class ProgramCodeGenConsumer : public clang::MultiplexConsumer {
 public:
  explicit ProgramCodeGenConsumer(
      std::vector<std::unique_ptr<clang::ASTConsumer>> code_generator,
      llvm::ArrayRef<SemIR::CppInputFile> inputs)
      : MultiplexConsumer(std::move(code_generator)) {
    for (const auto& input : inputs) {
      filenames_.insert(input.filename);
    }
  }

  auto HandleTopLevelDecl(clang::DeclGroupRef group) -> bool override {
    for (auto* decl : group) {
      TagInternalDecls(*decl);
    }
    return MultiplexConsumer::HandleTopLevelDecl(group);
  }

  auto HandleImplicitImportDecl(clang::ImportDecl* import) -> void override {
    auto* module = import->getImportedModule();
    if (module && filenames_.contains(module->Name)) {
      // The end of a Carbon file. The code generator already has its code.
      CloseUnnamedNamespaces(*import->getASTContext().getTranslationUnitDecl());
      return;
    }
    MultiplexConsumer::HandleImplicitImportDecl(import);
  }

 private:
  // Clang continues an unnamed namespace where it finds another one. The next
  // file has to start its own.
  static auto CloseUnnamedNamespaces(clang::DeclContext& context) -> void {
    if (auto* unit = dyn_cast<clang::TranslationUnitDecl>(&context)) {
      unit->setAnonymousNamespace(nullptr);
    } else if (auto* name_space = dyn_cast<clang::NamespaceDecl>(&context)) {
      name_space->setAnonymousNamespace(nullptr);
    }
    for (auto* decl : context.noload_decls()) {
      if (isa<clang::NamespaceDecl, clang::LinkageSpecDecl>(decl)) {
        CloseUnnamedNamespaces(*cast<clang::DeclContext>(decl));
      }
    }
  }

  // Gives each entity with internal linkage in a Carbon file a name that no
  // other file has.
  auto TagInternalDecls(clang::Decl& decl) -> void {
    const auto* module = decl.getOwningModule();
    if (!module || !filenames_.contains(module->Name)) {
      return;
    }
    if (isa<clang::NamespaceDecl, clang::LinkageSpecDecl>(decl)) {
      for (auto* child : cast<clang::DeclContext>(decl).noload_decls()) {
        TagInternalDecls(*child);
      }
      return;
    }
    clang::NamedDecl* named = dyn_cast<clang::NamedDecl>(&decl);
    if (auto* templ = dyn_cast<clang::TemplateDecl>(&decl)) {
      named = templ->getTemplatedDecl();
    }
    if (!named ||
        !isa<clang::FunctionDecl, clang::VarDecl, clang::TagDecl>(named) ||
        named->isExternallyVisible() || named->hasAttr<clang::AbiTagAttr>()) {
      return;
    }
    std::string tag_name =
        llvm::formatv("carbonfile{0:x-}", llvm::xxh3_64bits(module->Name));
    llvm::StringRef tag = tag_name;
    named->addAttr(clang::AbiTagAttr::CreateImplicit(named->getASTContext(),
                                                     &tag, /*TagsSize=*/1));
  }

  llvm::StringSet<> filenames_;
};

// An action and a set of registered Clang callbacks used to generate an AST
// from a set of Cpp imports.
class GenerateASTAction : public clang::ASTFrontendAction {
 public:
  explicit GenerateASTAction(llvm::ArrayRef<SemIR::CppInputFile> inputs,
                             llvm::LLVMContext* llvm_context,
                             bool single_module)
      : inputs_(inputs),
        llvm_context_(llvm_context),
        single_module_(single_module) {}

  auto code_generators() const -> llvm::ArrayRef<clang::CodeGenerator*> {
    return code_generators_;
  }

  auto TakeParser() -> std::unique_ptr<clang::Parser> {
    return std::move(parser_);
  }

 protected:
  auto CreateASTConsumer(clang::CompilerInstance& clang_instance,
                         llvm::StringRef /*file*/)
      -> std::unique_ptr<clang::ASTConsumer> override {
    if (!llvm_context_) {
      return std::make_unique<clang::ASTConsumer>();
    }
    // Build a code generator for each object file we will be building: one for
    // each Carbon source file, or one for all of them.
    // TODO: Only build CodeGenerators for the files we're actually generating
    // code for.
    std::vector<std::unique_ptr<clang::ASTConsumer>> consumers;
    for (const auto& input : inputs_) {
      if (!input.is_lowered) {
        code_generators_.push_back(nullptr);
        continue;
      }
      if (single_module_ && !consumers.empty()) {
        code_generators_.push_back(
            static_cast<clang::CodeGenerator*>(consumers.front().get()));
        continue;
      }
      // TODO: Filter what goes into each code generator. If there are strong
      // external C++ definitions in a Carbon file (for example, in inline C++
      // code), they should be emitted only in that one file.
      auto code_generator =
          std::unique_ptr<clang::CodeGenerator>(clang::CreateLLVMCodeGen(
              clang_instance.getDiagnostics(), input.filename,
              clang_instance.getVirtualFileSystemPtr(),
              clang_instance.getHeaderSearchOpts(),
              clang_instance.getPreprocessorOpts(),
              clang_instance.getCodeGenOpts(), *llvm_context_));
      code_generators_.push_back(code_generator.get());
      consumers.push_back(std::move(code_generator));
    }
    if (single_module_) {
      return std::make_unique<ProgramCodeGenConsumer>(std::move(consumers),
                                                      inputs_);
    }
    return std::make_unique<clang::MultiplexConsumer>(std::move(consumers));
  }

  auto BeginSourceFileAction(clang::CompilerInstance& /*clang_instance*/)
      -> bool override {
    return true;
  }

  // Parse the imports and inline C++ fragments. This is notionally very similar
  // to `clang::ParseAST`, which `ASTFrontendAction::ExecuteAction` calls, but
  // this version doesn't parse C++20 modules and stops just before reaching the
  // end of the translation unit.
  auto ExecuteAction() -> void override {
    clang::CompilerInstance& clang_instance = getCompilerInstance();
    clang_instance.createSema(getTranslationUnitKind(),
                              /*CompletionConsumer=*/nullptr);

    parser_ = std::make_unique<clang::Parser>(clang_instance.getPreprocessor(),
                                              clang_instance.getSema(),
                                              /*SkipFunctionBodies=*/false);

    clang_instance.getPreprocessor().enableIncrementalProcessing();
    clang_instance.getPreprocessor().EnterMainSourceFile();
    parser_->Initialize();

    if (auto* source = clang_instance.getASTContext().getExternalSource()) {
      source->StartTranslationUnit(&clang_instance.getASTConsumer());
    }

    clang_instance.getSema().ActOnStartOfTranslationUnit();

    ParseTopLevelDecls(*parser_, clang_instance.getASTConsumer());
  }

 private:
  llvm::ArrayRef<SemIR::CppInputFile> inputs_;
  llvm::LLVMContext* llvm_context_;
  bool single_module_;
  llvm::SmallVector<clang::CodeGenerator*> code_generators_;
  std::unique_ptr<clang::Parser> parser_;
};

}  // namespace

// Initializes the Clang state by building a new compiler invocation,
// creating a diagnostics engine, and parsing a dummy main file containing a
// semicolon. Returns the initialized state, or null on failure.
auto InitializeCppDomain(
    Diagnostics::Consumer& consumer, llvm::ArrayRef<SemIR::CppInputFile> inputs,
    llvm::IntrusiveRefCntPtr<llvm::vfs::FileSystem> fs,
    llvm::LLVMContext* llvm_context, bool single_module,
    std::shared_ptr<clang::CompilerInvocation> base_invocation)
    -> std::unique_ptr<SemIR::CppDomain> {
  std::shared_ptr<clang::CompilerInstance> clang_instance;
  llvm::IntrusiveRefCntPtr<clang::DiagnosticsEngine> diags;

  // Build a new invocation.
  auto invocation =
      std::make_shared<ShallowCopyCompilerInvocation>(*base_invocation);

  // Ask Clang to not leak memory.
  invocation->getFrontendOpts().DisableFree = false;

  // Build a diagnostics engine.
  diags = clang::CompilerInstance::createDiagnostics(
      *fs, invocation->getDiagnosticOpts(),
      MakeDiagnosticConsumer(consumer, invocation).release(),
      /*ShouldOwnClient=*/true);

  // Ensure any diagnostics emitted in this function are flushed before we
  // return.
  auto on_exit =
      llvm::scope_exit([&] { FlushDiagnosticConsumer(*diags->getClient()); });

  // Extract the input from the frontend invocation and make sure it makes
  // sense.
  const auto& clang_inputs = invocation->getFrontendOpts().Inputs;
  CARBON_CHECK(clang_inputs.size() == 1);
  CARBON_CHECK(clang_inputs[0].getKind().getLanguage() == clang::Language::CXX);
  CARBON_CHECK(clang_inputs[0].getKind().getFormat() ==
               clang::InputKind::Source);
  llvm::StringRef file_name = clang_inputs[0].getFile();

  // Remap the input file to a dummy buffer containing a semicolon to start
  // with an empty AST. Clang requires at least one token in the main file
  // to avoid assertion failures if it later encounters module declarations.
  // TODO: See if we can fix this by injecting code into the main file rather
  // than entering nested buffers.
  // The synthetic main file must satisfy -Wnewline-eof.
  auto empty_buffer = llvm::MemoryBuffer::getMemBuffer(";\n");
  invocation->getPreprocessorOpts().addRemappedFile(file_name,
                                                    empty_buffer.release());

  clang_instance = std::make_shared<clang::CompilerInstance>(invocation);

  clang_instance->setDiagnostics(diags);
  clang_instance->setVirtualFileSystem(fs);
  clang_instance->createFileManager();
  clang_instance->createSourceManager();
  if (!clang_instance->createTarget()) {
    return nullptr;
  }

  GenerateASTAction action(inputs, llvm_context, single_module);
  if (!action.BeginSourceFile(*clang_instance, clang_inputs[0])) {
    return nullptr;
  }

  auto& ast = clang_instance->getASTContext();

  // Create an AST reader before we set up our own source. Clang does this
  // automatically later if we don't do it now, and will overwrite our external
  // source with its own when it does so.
  clang_instance->createASTReader();

  // Always build a multiplex source, even if there's only one child
  // source. During lowering, the `CarbonExternalASTSource` can no longer be
  // used (because it uses `Check::Context`), so a `ReadOnlyASTSource` is
  // installed instead. However, clang internally keeps pointers to the
  // top-level `ExternalASTSource` installed via `setExternalSource`, and
  // those pointers aren't updated if `setExternalSource` is called again. By
  // using `MultiplexExternalSemaSource`, we can keep the top-level
  // `ExternalASTSource` pointer the same, and only update its children.
  auto multiplex_source_ref_cnt_ptr =
      llvm::makeIntrusiveRefCnt<clang::MultiplexExternalSemaSource>();
  auto* multiplex_source = cast<clang::MultiplexExternalSemaSource>(
      multiplex_source_ref_cnt_ptr.get());
  if (auto* existing_source = llvm::cast_or_null<clang::ExternalSemaSource>(
          ast.getExternalSource())) {
    multiplex_source->AddSource(existing_source);
  }
  ast.setExternalSource(std::move(multiplex_source_ref_cnt_ptr));

  if (llvm::Error error = action.Execute()) {
    // `Execute` currently never fails, but its contract allows it to.
    CARBON_FATAL("Failed to execute clang action: {0}",
                 llvm::toString(std::move(error)));
  }

  auto parser = action.TakeParser();
  CARBON_CHECK(parser);

  CARBON_CHECK(action.code_generators().size() == inputs.size());
  return std::make_unique<SemIR::CppDomain>(
      std::move(clang_instance), std::move(parser), inputs,
      action.code_generators(), llvm_context, single_module);
}

auto GenerateAst(Context& context,
                 llvm::ArrayRef<Parse::Tree::PackagingNames> imports,
                 SemIR::CppDomain& domain) -> bool {
  CARBON_CHECK(!context.cpp_context());
  CARBON_CHECK(!context.sem_ir().cpp_file());

  // Register a context scope to flush any Clang diagnostics when we return.
  // This ensures C++ diagnostics get flushed before `diags` is destroyed, and
  // that diagnostics created here don't interleave with later Carbon
  // diagnostics.
  Diagnostics::ContextScope diagnostic_context(&context.emitter(),
                                               [](auto& /*builder*/) {});

  auto clang_instance = domain.clang_instance_ptr();

  auto mangle_context = std::unique_ptr<clang::MangleContext>(
      clang_instance->getASTContext().createMangleContext());

  // Set up CppFile for the current SemIR::File.
  context.sem_ir().set_cpp_file(std::make_unique<SemIR::CppFile>(
      clang_instance, std::move(mangle_context), domain.llvm_context(),
      domain.GetCodeGenerator(context.sem_ir().check_ir_id()), &domain));

  // Set up CppContext for the current Context.
  context.set_cpp_context(std::make_unique<CppContext>(
      domain, MakeContextDiagnosticListener(
                  *clang_instance->getDiagnostics().getClient(), context)));

  // Add an external source referring to this context.
  auto* multiplex_source = cast<clang::MultiplexExternalSemaSource>(
      context.ast_context().getExternalSource());
  auto ast_source =
      llvm::makeIntrusiveRefCnt<CarbonExternalASTSource>(&context);
  multiplex_source->AddSource(ast_source);

  // Map the package scope to the Carbon namespace.
  ast_source->BuildCarbonNamespace();

  // Parse the imports-as-#includes buffer.
  ParseImports(context, imports);
  return true;
}

auto InjectAstFromInlineCode(Context& context, SemIR::LocId loc_id,
                             llvm::StringRef source_code) -> void {
  auto* cpp_context = context.cpp_context();
  CARBON_CHECK(cpp_context);

  RawStringOstream code_stream;
  AppendInlineCode(context, code_stream,
                   context.parse_tree().node_token(loc_id.node_id()),
                   source_code);

  // Clang will have generated a suitable error if this fails. There's nothing
  // more to do here.
  InjectBuffer(*cpp_context, code_stream.TakeStr(), "<inline c++>",
               GetCppLocation(context, loc_id));
  ParseInjectedTokens(*cpp_context);
}

// Defines the destructors that C++ sees in Carbon classes. All C++ classes that
// the C++ code completes are complete now.
//
// `CompleteType` only declares them. It can run in the middle of anything that
// asks about a class: while a class around it is incomplete, in an unevaluated
// operand, or during the Carbon impl lookup that the definition needs too. The
// definition asks for the destructors of the fields, which can ask about the
// class or about a class around it.
//
// For a generic class, this is the implicit virtual destructor. The vtable
// refers to it, and lowering uses that vtable without a C++ use of the
// destructor that would define it. Whether lowering will need the vtable is not
// known here, so this also defines the destructor of a class that C++ only
// refers to, as for a class that is not generic. See
// `interop/cpp_virtual_dtor_generic_incomplete` in the conformance suite.
static auto DefinePendingDestructors(Context& context) -> void {
  auto& pending = context.cpp_context()->pending_destructors();
  auto& sema = context.clang_sema();
  // Defining a destructor can complete another class.
  for (auto* dtor : GrowingRange(pending)) {
    if (!dtor->isDefaulted()) {
      DefineExportedDestructor(context, dtor);
      continue;
    }
    // Declaring a destructor in an incomplete class queued the comparison of
    // its exception specification with the one it overrides. Clang does it
    // at the end of a C++ class around it, and otherwise only after checking,
    // when an error no longer stops lowering.
    sema.CheckDelayedMemberExceptionSpecs();
    // A use in C++ can have defined it.
    if (!dtor->isDeleted() && !dtor->doesThisDeclarationHaveABody()) {
      sema.DefineImplicitDestructor(dtor->getParent()->getLocation(), dtor);
    }
  }
  pending.clear();
}

auto FinalizeCppAstFragment(Context& context) -> void {
  // `FinalizeCppAst` operates very close to where AST fragment is
  // nullified. Builds may call this function with a null AST fragment,
  // so we exit early in the case where it's null.
  //
  // TODO: investigate if we can avoid AST fragment resolution when the
  // fragment is null.
  if (!context.cpp_context()) {
    return;
  }

  // Finalize the per-Context AST fragment. The final ActOnEndOfTranslationUnit
  // call for the CppDomain is performed in FinalizeCppDomain once all files
  // sharing the domain have been checked.
  auto& cpp_context = *context.cpp_context();
  do {
    DefinePendingDestructors(context);
    // This can instantiate templates, which complete more classes.
    cpp_context.sema().ActOnEndOfTranslationUnitFragment(
        clang::TUFragmentKind::Normal);
  } while (!cpp_context.pending_destructors().empty());
  FlushDiagnosticConsumer(
      *context.cpp_context()->sema().getDiagnostics().getClient());
  context.emitter().Flush();
}

auto DisconnectCppAst(Context& context) -> void {
  // `DisconnectCppAst` operates very close to where AST fragment is
  // nullified. Builds may call this function with a null AST fragment,
  // so we exit early in the case where it's null.
  //
  // TODO: investigate if we can avoid AST fragment disconnection when
  // the fragment is null.
  if (!context.cpp_context()) {
    return;
  }

  // Leave the module we entered to encapsulate the contents of this Carbon
  // file. This happens here rather than in `FinalizeCppAstFragment`, because
  // that can run more than once for a file, but the module is only entered
  // once.
  auto end_loc_id =
      SemIR::LocId(*(context.sem_ir().parse_tree().postorder().end() - 1));
  // Shuffle the end of file location back by one character to work around a
  // Clang bug: if we give Clang the end-of-file location, it will replace the
  // location with the include location without checking whether the file was
  // actually included, and then crash because it picked an invalid location!
  // There is always at least one token in a file with a `Cpp` import, so this
  // location adjustment is safe.
  // The next file has a namespace of its own for its operators.
  auto* tu_decl = context.ast_context().getTranslationUnitDecl();
  for (auto* directive : tu_decl->using_directives()) {
    if (directive->getNominatedNamespace() ==
        context.cpp_context()->operator_namespace()) {
      tu_decl->removeDecl(directive);
      break;
    }
  }

  LeaveModule(*context.cpp_context(),
              GetCppLocation(context, end_loc_id).getLocWithOffset(-1));
  // Leaving the module can issue diagnostics while parsing its last token.
  // Deliver them before removing this file's diagnostic listener.
  context.emitter().Flush();


  // Hide the per-file lookup-only `::Carbon` namespace from the further lookup
  // results and remove it from the translation unit's name lookup table if it's
  // already there, so that subsequent files in a shared C++ AST domain do not
  // see it.
  if (auto* lookup_ns = context.cpp_context()->carbon_lookup_namespace()) {
    lookup_ns->clearIdentifierNamespace();
    auto* tu_decl = context.ast_context().getTranslationUnitDecl();
    if (auto* lookup = tu_decl->getLookupPtr()) {
      if (auto it = lookup->find(lookup_ns->getDeclName());
          it != lookup->end()) {
        it->second.remove(lookup_ns);
      }
    }
  }

  // Remove the `CarbonExternalASTSource` installed in `GenerateAst` and
  // replace it with a `ReadOnlyASTSource`. This is necessary because
  // the source may be accessed later during lowering, but the
  // `CarbonExternalASTSource` has a pointer to `Check::Context` that
  // will not remain valid.
  auto* multiplex_source = cast<clang::MultiplexExternalSemaSource>(
      context.ast_context().getExternalSource());
  multiplex_source->EraseIf([](const auto& src) {
    return llvm::isa<CarbonExternalASTSource>(src.get());
  });
  multiplex_source->AddSource(
      llvm::makeIntrusiveRefCnt<SemIR::ReadOnlyASTSource>(context.sem_ir()));

  // We don't call FrontendAction::EndSourceFile, because that destroys the AST.
  context.set_cpp_context(nullptr);
}

auto FinalizeCppDomain(SemIR::CppDomain& domain) -> void {
  if (domain.clang_instance_ptr()) {
    domain.clang_instance().getSema().ActOnEndOfTranslationUnit();
    FlushDiagnosticConsumer(
        *domain.clang_instance().getDiagnostics().getClient());
  }
}

}  // namespace Carbon::Check
