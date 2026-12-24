// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/import.h"

#include <algorithm>
#include <memory>
#include <optional>
#include <string>
#include <tuple>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/ASTImporter.h"
#include "clang/AST/Mangle.h"
#include "clang/AST/RecordLayout.h"
#include "clang/AST/UnresolvedSet.h"
#include "clang/AST/VTableBuilder.h"
#include "clang/Basic/TargetInfo.h"
#include "clang/Frontend/CompilerInvocation.h"
#include "clang/Lex/MacroInfo.h"
#include "clang/Lex/Preprocessor.h"
#include "clang/Sema/Lookup.h"
#include "clang/Sema/Overload.h"
#include "clang/Sema/Sema.h"
#include "common/check.h"
#include "common/ostream.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/IntrusiveRefCntPtr.h"
#include "llvm/ADT/ScopeExit.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Support/raw_ostream.h"
#include "toolchain/base/int.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/base/value_ids.h"
#include "toolchain/check/call.h"
#include "toolchain/check/class.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/access.h"
#include "toolchain/check/cpp/custom_type_mapping.h"
#include "toolchain/check/cpp/generate_ast.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/macros.h"
#include "toolchain/check/cpp/thunk.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/function.h"
#include "toolchain/check/import.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/literal.h"
#include "toolchain/check/member_access.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/operator.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/pattern_match.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/check/unused.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/sem_ir/clang_decl.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/cpp_domain.h"
#include "toolchain/sem_ir/cpp_file.h"
#include "toolchain/sem_ir/cpp_overload_set.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/name_scope.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto IsObjectMemberFunction(const clang::FunctionDecl& decl) -> bool {
  const auto* method = dyn_cast<clang::CXXMethodDecl>(&decl);
  return method && !method->isStatic() &&
         !isa<clang::CXXConstructorDecl>(&decl);
}

// Adds the name to the scope with the given `access_kind` and `inst_id`.
// `inst_id` must have a value.
static auto AddNameToScope(Context& context, SemIR::NameScopeId scope_id,
                           SemIR::NameId name_id, SemIR::AccessKind access_kind,
                           SemIR::InstId inst_id) -> void {
  CARBON_CHECK(inst_id.has_value());
  context.name_scopes().Get(scope_id).AddRequired(
      {.name_id = name_id,
       .result = SemIR::ScopeLookupResult::MakeFound(inst_id, access_kind)});
}

// Maps a Clang name to a Carbon `NameId`.
auto AddIdentifierName(Context& context, llvm::StringRef name)
    -> SemIR::NameId {
  return SemIR::NameId::ForIdentifier(context.identifiers().Add(name));
}

// Adds a namespace for the `Cpp` import and returns its `NameScopeId`.
static auto AddNamespace(Context& context,
                         llvm::ArrayRef<Parse::Tree::PackagingNames> imports)
    -> SemIR::NameScopeId {
  if (imports.empty()) {
    return AddImportNamespace(
               context,
               GetSingletonType(context, SemIR::NamespaceType::TypeInstId),
               SemIR::NameId::Cpp, SemIR::NameScopeId::Package,
               /*import_id=*/SemIR::InstId::None)
        .name_scope_id;
  }

  PackageNameId package_id = imports.front().package_id;
  CARBON_CHECK(
      llvm::all_of(imports, [&](const Parse::Tree::PackagingNames& import) {
        return import.package_id == package_id;
      }));

  return AddImportNamespaceToScope(
             context,
             GetSingletonType(context, SemIR::NamespaceType::TypeInstId),
             SemIR::NameId::ForPackageName(package_id),
             SemIR::NameScopeId::Package,
             /*diagnose_duplicate_namespace=*/false,
             [&] {
               return AddInst<SemIR::ImportCppDecl>(
                   context,
                   context.parse_tree().As<Parse::ImportDeclId>(
                       imports.front().node_id),
                   {});
             })
      .add_result.name_scope_id;
}

auto ImportCpp(Context& context,
               llvm::ArrayRef<Parse::Tree::PackagingNames> imports,
               SemIR::CppDomain* domain) -> void {
  // If there are no direct C++ imports and no shared domain covers this unit,
  // there is nothing to import.
  if (imports.empty() && !domain) {
    return;
  }

  auto name_scope_id = AddNamespace(context, imports);
  SemIR::NameScope& name_scope = context.name_scopes().Get(name_scope_id);
  name_scope.set_is_closed_import(true);

  if (domain && GenerateAst(context, imports, *domain)) {
    name_scope.set_clang_decl_context_id(
        context.clang_decls().Add(
            {.key = SemIR::ClangDeclKey(
                 context.ast_context().getTranslationUnitDecl()),
             .inst_id = name_scope.inst_id(),
             .is_imported = true}),
        /*is_cpp_scope=*/true);
  } else {
    name_scope.set_has_error();
  }
}

// Returns whether the current context has any C++ imports. If not, produces a
// suitable diagnostic.
static auto CheckForCppContextForIndirectImport(Context& context,
                                                SemIR::LocId loc_id) -> bool {
  // TODO: We should perform cross-file imports by importing the C++ AST. For
  // now we require the C++ declaration to already be imported into the
  // destination file, and find the corresponding declaration there and import
  // that.
  if (!context.cpp_context()) {
    context.TODO(
        loc_id, "indirect import of C++ declaration with no direct Cpp import");
    return false;
  }
  return true;
}

// Returns whether `decl` is a type or a template that only another library
// declares.
static auto IsHiddenCppDecl(const clang::NamedDecl* decl) -> bool {
  const auto* canonical_decl = decl->getCanonicalDecl();
  return canonical_decl->getFriendObjectKind() == clang::Decl::FOK_Undeclared &&
         canonical_decl->getLocation().isInvalid() &&
         canonical_decl->getMostRecentDecl() == canonical_decl;
}

// Returns whether a type is, or mentions, one that only another library
// declares, so that C++ code in this file could not name it.
static auto MentionsHiddenCppDecl(clang::QualType type) -> bool {
  llvm::SmallVector<clang::QualType> types = {type};
  llvm::SmallPtrSet<const clang::Type*, 8> visited;
  auto add_args = [&](llvm::ArrayRef<clang::TemplateArgument> args) {
    for (const auto& arg : args) {
      switch (arg.getKind()) {
        case clang::TemplateArgument::Type:
          types.push_back(arg.getAsType());
          break;
        case clang::TemplateArgument::Integral:
          types.push_back(arg.getIntegralType());
          break;
        case clang::TemplateArgument::NullPtr:
          types.push_back(arg.getNullPtrType());
          break;
        case clang::TemplateArgument::Declaration:
          types.push_back(arg.getParamTypeForDecl());
          break;
        case clang::TemplateArgument::Template:
          if (IsHiddenCppDecl(arg.getAsTemplate().getAsTemplateDecl())) {
            return true;
          }
          break;
        default:
          break;
      }
    }
    return false;
  };
  while (!types.empty()) {
    auto part = types.pop_back_val().getCanonicalType();
    if (!visited.insert(part.getTypePtr()).second) {
      continue;
    }
    if (const auto* function_type = part->getAs<clang::FunctionProtoType>()) {
      types.push_back(function_type->getReturnType());
      llvm::append_range(types, function_type->param_types());
    } else if (const auto* array_type = part->getAsArrayTypeUnsafe()) {
      types.push_back(array_type->getElementType());
    } else if (auto pointee = part->getPointeeType(); !pointee.isNull()) {
      types.push_back(pointee);
    }
    const clang::DeclContext* scope = part->getAsTagDecl();
    if (const auto* member_type = part->getAs<clang::MemberPointerType>()) {
      scope = member_type->getMostRecentCXXRecordDecl();
    }
    for (; scope && scope->isRecord(); scope = scope->getParent()) {
      const auto* record_decl = cast<clang::RecordDecl>(scope);
      if (IsHiddenCppDecl(record_decl)) {
        return true;
      }
      const auto* spec =
          dyn_cast<clang::ClassTemplateSpecializationDecl>(record_decl);
      if (!spec) {
        continue;
      }
      if (IsHiddenCppDecl(spec->getSpecializedTemplate())) {
        return true;
      }
      for (const auto& arg : spec->getTemplateArgs().asArray()) {
        if (add_args(arg.getKind() == clang::TemplateArgument::Pack
                         ? arg.pack_elements()
                         : llvm::ArrayRef(arg))) {
          return true;
        }
      }
    }
  }
  return false;
}

auto DiagnoseHiddenCppType(Context& context, SemIR::LocId loc_id,
                           clang::QualType type) -> bool {
  if (type.isNull() || !MentionsHiddenCppDecl(type)) {
    return false;
  }
  context.TODO(
      loc_id,
      "use of imported C++ declaration with no corresponding local import");
  return true;
}

namespace {
// Finds the declaration in the C++ AST of `context` that corresponds to one in
// the C++ AST of another file.
//
// The search for a declaration needs those of its scope, and of the template
// and the arguments that it is a specialization of. `Find` keeps a stack of the
// declarations that are still needed. An attempt that needs one more puts it on
// the stack, and is repeated once that one is found.
//
// This only finds what is known to be the same. A declaration or an argument of
// a kind that is not listed here is not found, and its use is an error.
//
// TODO: Remove this once we support importing C++ ASTs for cross file imports.
class CorrespondingDeclFinder {
 public:
  explicit CorrespondingDeclFinder(Context& context, const SemIR::File& file)
      : context_(&context), file_(&file) {}

  // Returns the declaration that corresponds to `decl`, or nullptr if none was
  // found.
  auto Find(clang::Decl* decl) -> clang::Decl*;

  // After a search that found nothing, returns the text of the TODO for that.
  auto error() const -> llvm::StringRef { return error_; }

 private:
  using DeclMap = llvm::SmallDenseMap<clang::Decl*, clang::Decl*>;

  // Translates types and template arguments. Clang does that, but it adds the
  // declarations that they name to the target AST. Here nothing is added: those
  // declarations have to be found already.
  //
  // This is used for one attempt only, because Clang remembers which
  // declarations could not be imported.
  class Importer : public clang::ASTImporter {
   public:
    explicit Importer(clang::ASTContext& target, clang::ASTContext& source,
                      const DeclMap& found)
        : ASTImporter(target, target.getSourceManager().getFileManager(),
                      source, source.getSourceManager().getFileManager(),
                      /*MinimalImport=*/true) {
      // Tell Clang about each redeclaration. If it had to ask `ImportImpl` for
      // one, it would add the attributes of that one to the target.
      for (auto [decl, target_decl] : found) {
        for (auto* redecl : decl->redecls()) {
          MapImported(redecl, target_decl);
        }
      }
    }

    // Returns what corresponds to `node`, or a default value if a declaration
    // is missing for that.
    template <typename NodeT>
    auto ImportOrNull(NodeT node) -> NodeT {
      if (auto result = Import(node)) {
        return *result;
      } else {
        llvm::consumeError(result.takeError());
        return NodeT();
      }
    }

    // The same for a template argument that is not a pack.
    auto ImportArgOrNull(const clang::TemplateArgument& arg)
        -> clang::TemplateArgument;

    // The declarations that were needed and have not been found yet.
    auto missing() const -> llvm::ArrayRef<clang::Decl*> { return missing_; }

   protected:
    // Clang calls this for a declaration that it wasn't told about.
    auto ImportImpl(clang::Decl* decl)
        -> llvm::Expected<clang::Decl*> override {
      missing_.push_back(decl->getCanonicalDecl());
      return llvm::make_error<clang::ASTImportError>();
    }

   private:
    llvm::SmallVector<clang::Decl*> missing_;
  };

  // Declares a type that this file has no declaration of, or the template or
  // the namespace that it is in, as `friend class C;` declares a class: C++
  // finds the name only to declare it again. Returns nullptr if `parent` has
  // something else under the name.
  auto DeclareHidden(Importer& importer, clang::NamedDecl* decl,
                     clang::DeclContext* parent) -> clang::NamedDecl*;
  auto DeclareHiddenTemplate(Importer& importer, clang::ClassTemplateDecl* decl,
                             clang::DeclContext* parent)
      -> clang::ClassTemplateDecl*;

  // Each of these returns nullptr if there is no such declaration, or if
  // `importer` misses a declaration that is needed to know.
  auto TryFind(Importer& importer, clang::NamedDecl* decl) -> clang::Decl*;
  auto TryFindSpecialization(Importer& importer,
                             clang::ClassTemplateSpecializationDecl* spec)
      -> clang::Decl*;
  auto TryFindUnnamedTag(Importer& importer, clang::TagDecl* decl,
                         clang::DeclContext* parent) -> clang::TagDecl*;

  Context* context_;
  const SemIR::File* file_;
  llvm::StringLiteral error_ = "";
  // Whether what is missing is declared.
  bool can_declare_ = false;
};
}  // namespace

// Returns whether `decl` is a type that only its function or file can name. A
// type in an unnamed namespace is a different one in each file, even if they
// include the same header, and so is a class without a name that is no member
// of another class.
static auto IsLocalToFunctionOrFile(const clang::Decl* decl) -> bool {
  const auto* tag_decl = dyn_cast<clang::TagDecl>(decl);
  return tag_decl && (!tag_decl->isExternallyVisible() ||
                      tag_decl->getParentFunctionOrMethod() ||
                      (!tag_decl->hasNameForLinkage() &&
                       !isa<clang::RecordDecl>(tag_decl->getDeclContext())));
}

// Returns the TODO for a declaration in another file that was not found.
static auto GetMissingDeclError(const clang::Decl* decl)
    -> llvm::StringLiteral {
  if (IsLocalToFunctionOrFile(decl)) {
    return "use of imported C++ type that is local to a function or file";
  }
  const auto* function_decl = dyn_cast<clang::FunctionDecl>(decl);
  if ((function_decl && function_decl->isFunctionTemplateSpecialization()) ||
      isa<clang::VarTemplateSpecializationDecl>(decl)) {
    return "use of imported C++ specialization of a function or variable "
           "template";
  }
  return "use of imported C++ declaration with no corresponding local import";
}

// Returns the mangled name of the type that `decl` declares in the C++ AST of
// `file`, or an empty string if it is no type.
static auto GetMangledTypeName(const SemIR::File& file, const clang::Decl* decl)
    -> std::string {
  RawStringOstream name;
  if (const auto* tag_decl = dyn_cast<clang::TagDecl>(decl)) {
    file.cpp_file()->mangle_context().mangleCanonicalTypeName(
        decl->getASTContext().getCanonicalTagType(tag_decl), name);
  }
  return name.TakeStr();
}

auto CorrespondingDeclFinder::Find(clang::Decl* decl) -> clang::Decl* {
  auto& source = decl->getASTContext();
  DeclMap found = {{source.getTranslationUnitDecl(),
                    context_->ast_context().getTranslationUnitDecl()}};
  decl = decl->getCanonicalDecl();
  can_declare_ = isa<clang::TagDecl>(decl);
  llvm::SmallVector<clang::Decl*> stack = {decl};
  llvm::SmallPtrSet<const clang::Decl*, 8> attempted;
  while (!stack.empty()) {
    auto* next = stack.back();
    if (found.contains(next)) {
      stack.pop_back();
      continue;
    }
    Importer importer(context_->ast_context(), source, found);
    auto* named_decl = dyn_cast<clang::NamedDecl>(next);
    auto* result = named_decl ? TryFind(importer, named_decl) : nullptr;
    if (result) {
      found.insert({next, result});
      stack.pop_back();
      continue;
    }

    // The search has failed if nothing is missing for another attempt, or if it
    // goes in a circle.
    attempted.insert(next);
    if (importer.missing().empty() ||
        llvm::any_of(importer.missing(), [&](const clang::Decl* missing) {
          return attempted.contains(missing);
        })) {
      error_ = GetMissingDeclError(next);
      return nullptr;
    }
    llvm::append_range(stack, importer.missing());
  }

  // C++ identifies a type by its mangled name. So this notices a type that is
  // not the same, for whatever reason.
  auto* result = found.lookup(decl);
  if (GetMangledTypeName(*file_, decl) !=
      GetMangledTypeName(context_->sem_ir(), result)) {
    error_ = GetMissingDeclError(decl);
    return nullptr;
  }
  return result;
}

auto CorrespondingDeclFinder::Importer::ImportArgOrNull(
    const clang::TemplateArgument& arg) -> clang::TemplateArgument {
  auto import_type = [&](clang::QualType type) {
    return ImportOrNull(type.getCanonicalType());
  };
  switch (arg.getKind()) {
    case clang::TemplateArgument::Type: {
      auto type = import_type(arg.getAsType());
      return type.isNull() ? clang::TemplateArgument()
                           : clang::TemplateArgument(type);
    }
    case clang::TemplateArgument::Integral: {
      auto type = import_type(arg.getIntegralType());
      return type.isNull() ? clang::TemplateArgument()
                           : clang::TemplateArgument(arg, type);
    }
    case clang::TemplateArgument::NullPtr: {
      auto type = import_type(arg.getNullPtrType());
      return type.isNull() ? clang::TemplateArgument()
                           : clang::TemplateArgument(type, /*isNullPtr=*/true);
    }
    case clang::TemplateArgument::Declaration: {
      auto type = import_type(arg.getParamTypeForDecl());
      auto* decl = ImportOrNull<clang::Decl*>(arg.getAsDecl());
      return type.isNull() || !decl
                 ? clang::TemplateArgument()
                 : clang::TemplateArgument(cast<clang::ValueDecl>(decl), type);
    }
    case clang::TemplateArgument::Template: {
      auto name = ImportOrNull(arg.getAsTemplate());
      return name.isNull() ? clang::TemplateArgument()
                           : clang::TemplateArgument(name);
    }
    default:
      // TODO: Support the other values that C++20 has: objects of class types,
      // pointers into objects, and floating-point numbers. Clang's importer
      // crashes on some of them, and makes other values of some.
      return clang::TemplateArgument();
  }
}

auto CorrespondingDeclFinder::TryFindSpecialization(
    Importer& importer, clang::ClassTemplateSpecializationDecl* spec)
    -> clang::Decl* {
  auto& sema = context_->clang_sema();
  auto* target_template = cast_or_null<clang::ClassTemplateDecl>(
      importer.ImportOrNull<clang::Decl*>(spec->getSpecializedTemplate()));

  // Go on after an argument that isn't found, so that the next attempt has the
  // declarations for all of them.
  bool found_all = target_template;
  auto loc =
      found_all ? target_template->getLocation() : clang::SourceLocation();
  clang::TemplateArgumentListInfo arg_list(loc, loc);
  auto add_args = [&](llvm::ArrayRef<clang::TemplateArgument> args) {
    for (const auto& arg : args) {
      auto target_arg = importer.ImportArgOrNull(arg);
      if (target_arg.isNull()) {
        found_all = false;
      } else {
        arg_list.addArgument(sema.getTrivialTemplateArgumentLoc(
            target_arg, /*NTTPType=*/clang::QualType(), loc));
      }
    }
  };
  for (const auto& arg : spec->getTemplateArgs().asArray()) {
    add_args(arg.getKind() == clang::TemplateArgument::Pack
                 ? arg.pack_elements()
                 : llvm::ArrayRef(arg));
  }
  if (!found_all) {
    return nullptr;
  }

  // This file can have another template of that name, which doesn't take these
  // arguments.
  clang::Sema::SFINAETrap trap(sema);
  auto type = sema.CheckTemplateIdType(
      clang::ElaboratedTypeKeyword::None, clang::TemplateName(target_template),
      loc, arg_list, /*Scope=*/nullptr, /*ForNestedNameSpecifier=*/false);
  auto* result = type.isNull() ? nullptr : type->getAsCXXRecordDecl();
  if (result && !result->getDefinition() &&
      MentionsHiddenCppDecl(
          context_->ast_context().getCanonicalTagType(result))) {
    // The library can have a specialization that this file doesn't know. Have
    // Clang ask `CompleteType` before it instantiates the template.
    result->setHasExternalLexicalStorage();
  }
  return result;
}

auto CorrespondingDeclFinder::DeclareHiddenTemplate(
    Importer& importer, clang::ClassTemplateDecl* decl,
    clang::DeclContext* parent) -> clang::ClassTemplateDecl* {
  auto& ast_context = context_->ast_context();
  auto* params = decl->getTemplateParameters();
  if (params->hasAssociatedConstraints()) {
    return nullptr;
  }
  llvm::SmallVector<clang::NamedDecl*> target_params;
  for (auto* param : *params) {
    auto* name =
        importer.ImportOrNull(param->getDeclName()).getAsIdentifierInfo();
    if (auto* type_param = dyn_cast<clang::TemplateTypeParmDecl>(param)) {
      target_params.push_back(clang::TemplateTypeParmDecl::Create(
          ast_context, parent, clang::SourceLocation(), clang::SourceLocation(),
          type_param->getDepth(), type_param->getIndex(), name,
          type_param->wasDeclaredWithTypename(),
          type_param->isParameterPack()));
    } else if (auto* value_param =
                   dyn_cast<clang::NonTypeTemplateParmDecl>(param);
               value_param && !value_param->isExpandedParameterPack()) {
      auto type =
          importer.ImportOrNull(value_param->getType().getCanonicalType());
      if (type.isNull()) {
        return nullptr;
      }
      target_params.push_back(clang::NonTypeTemplateParmDecl::Create(
          ast_context, parent, clang::SourceLocation(), clang::SourceLocation(),
          value_param->getDepth(), value_param->getIndex(), name, type,
          value_param->isParameterPack(),
          ast_context.getTrivialTypeSourceInfo(type)));
    } else {
      // TODO: Support a template as a parameter.
      return nullptr;
    }
  }
  auto* target_params_list = clang::TemplateParameterList::Create(
      ast_context, clang::SourceLocation(), clang::SourceLocation(),
      target_params, clang::SourceLocation(), /*RequiresClause=*/nullptr);
  auto name = importer.ImportOrNull(decl->getDeclName());
  auto* record_decl = clang::CXXRecordDecl::Create(
      ast_context, decl->getTemplatedDecl()->getTagKind(), parent,
      clang::SourceLocation(), clang::SourceLocation(),
      name.getAsIdentifierInfo());
  auto* result = clang::ClassTemplateDecl::Create(
      ast_context, parent, clang::SourceLocation(), name, target_params_list,
      record_decl);
  record_decl->setDescribedClassTemplate(result);
  record_decl->setObjectOfFriendDecl();
  return result;
}

auto CorrespondingDeclFinder::DeclareHidden(Importer& importer,
                                            clang::NamedDecl* decl,
                                            clang::DeclContext* parent)
    -> clang::NamedDecl* {
  auto& ast_context = context_->ast_context();
  auto* tag_decl = dyn_cast<clang::TagDecl>(decl);
  auto* typedef_decl =
      tag_decl ? tag_decl->getTypedefNameForAnonDecl() : nullptr;
  auto name = importer.ImportOrNull(typedef_decl ? typedef_decl->getDeclName()
                                                 : decl->getDeclName());
  auto* scope = dyn_cast<clang::DeclContext>(decl);
  if (auto* template_decl = dyn_cast<clang::ClassTemplateDecl>(decl)) {
    scope = template_decl->getTemplatedDecl();
  }
  // TODO: Find the Carbon class for one that was exported to C++.
  // A class in a class can't be declared before its parent is defined: Clang
  // would take a later declaration of it for another class.
  if (!can_declare_ || name.isEmpty() || !scope || parent->isRecord() ||
      (scope->isRecord() && scope->hasExternalVisibleStorage())) {
    return nullptr;
  }
  for (auto* other : parent->lookup(name)) {
    // Only a function can have the name of a type.
    if (!isa<clang::FunctionDecl, clang::FunctionTemplateDecl>(other)) {
      return nullptr;
    }
  }

  if (auto* namespace_decl = dyn_cast<clang::NamespaceDecl>(decl)) {
    auto* result = clang::NamespaceDecl::Create(
        ast_context, parent, namespace_decl->isInline(),
        clang::SourceLocation(), clang::SourceLocation(),
        name.getAsIdentifierInfo(), /*PrevDecl=*/nullptr,
        namespace_decl->isNested());
    for (const auto* attr : decl->specific_attrs<clang::AbiTagAttr>()) {
      result->addAttr(attr->clone(ast_context));
    }
    parent->addDecl(result);
    return result;
  }

  clang::NamedDecl* result = nullptr;
  if (auto* template_decl = dyn_cast<clang::ClassTemplateDecl>(decl)) {
    result = DeclareHiddenTemplate(importer, template_decl, parent);
  } else if (auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl)) {
    auto* target_decl = clang::CXXRecordDecl::Create(
        ast_context, record_decl->getTagKind(), parent, clang::SourceLocation(),
        clang::SourceLocation(), name.getAsIdentifierInfo());
    target_decl->setHasExternalLexicalStorage();
    result = target_decl;
  }
  if (!result) {
    return nullptr;
  }
  result->setObjectOfFriendDecl();
  for (const auto* attr : decl->specific_attrs<clang::AbiTagAttr>()) {
    result->addAttr(attr->clone(ast_context));
  }
  parent->addDecl(result);
  return result;
}

// Returns the classes and enumerations in a scope that have no name, not even a
// typedef name.
static auto GetUnnamedTags(const clang::DeclContext* scope)
    -> llvm::SmallVector<clang::TagDecl*> {
  llvm::SmallVector<clang::TagDecl*> result;
  for (auto* decl : scope->decls()) {
    if (auto* tag_decl = dyn_cast<clang::TagDecl>(decl);
        tag_decl && !tag_decl->hasNameForLinkage()) {
      result.push_back(tag_decl);
    }
  }
  return result;
}

auto CorrespondingDeclFinder::TryFindUnnamedTag(Importer& importer,
                                                clang::TagDecl* decl,
                                                clang::DeclContext* parent)
    -> clang::TagDecl* {
  if (auto* typedef_decl = decl->getTypedefNameForAnonDecl()) {
    for (auto* candidate :
         parent->lookup(importer.ImportOrNull(typedef_decl->getDeclName()))) {
      if (auto* hidden = dyn_cast<clang::CXXRecordDecl>(candidate);
          hidden && IsHiddenCppDecl(hidden)) {
        return hidden;
      }
      auto* typedef_name = dyn_cast<clang::TypedefNameDecl>(candidate);
      auto* tag_decl = typedef_name
                           ? typedef_name->getUnderlyingType()->getAsTagDecl()
                           : nullptr;
      if (tag_decl && tag_decl->getTypedefNameForAnonDecl() &&
          tag_decl->getTypedefNameForAnonDecl()->getDeclName() ==
              typedef_name->getDeclName()) {
        return tag_decl;
      }
    }
    return nullptr;
  }

  // An unnamed member of a class only has its position. The definition of a
  // class is the same in every file.
  auto source_tags = GetUnnamedTags(decl->getDeclContext());
  auto target_tags = GetUnnamedTags(parent);
  auto* it = llvm::find(source_tags, decl);
  if (!isa<clang::RecordDecl>(parent) || it == source_tags.end() ||
      source_tags.size() != target_tags.size()) {
    return nullptr;
  }
  return target_tags[it - source_tags.begin()];
}

// Returns whether another declaration with the scope, the name, the kind and,
// for a function, the type of `decl` declares the same.
static auto CanFindByName(const clang::NamedDecl* decl) -> bool {
  if (const auto* function_decl = dyn_cast<clang::FunctionDecl>(decl)) {
    // `F<int>` can have all of these in common with a function `F`.
    return !function_decl->isFunctionTemplateSpecialization();
  }
  switch (decl->getKind()) {
    case clang::Decl::Namespace:
    case clang::Decl::CXXRecord:
    case clang::Decl::Enum:
    case clang::Decl::EnumConstant:
    case clang::Decl::Typedef:
    case clang::Decl::TypeAlias:
    case clang::Decl::ClassTemplate:
    case clang::Decl::TypeAliasTemplate:
    case clang::Decl::Var:
    case clang::Decl::Field:
      return true;
    default:
      return false;
  }
}

auto CorrespondingDeclFinder::TryFind(Importer& importer,
                                      clang::NamedDecl* decl) -> clang::Decl* {
  if (IsLocalToFunctionOrFile(decl)) {
    return nullptr;
  }
  if (auto* spec = dyn_cast<clang::ClassTemplateSpecializationDecl>(decl)) {
    return TryFindSpecialization(importer, spec);
  }
  // A declaration in `extern "C" {}` is a member of the scope around it.
  auto* parent = dyn_cast_or_null<clang::DeclContext>(importer.ImportOrNull(
      cast<clang::Decl>(decl->getDeclContext()->getRedeclContext())));
  if (!parent || parent->isFunctionOrMethod() || !CanFindByName(decl)) {
    return nullptr;
  }
  if (auto* record = dyn_cast<clang::CXXRecordDecl>(parent);
      record && !IsHiddenCppDecl(record)) {
    // Instantiate the class if it is a specialization of a template. Without
    // that, it has no members.
    context_->clang_sema().isCompleteType(
        record->getLocation(),
        context_->ast_context().getCanonicalTagType(record));
  }

  const auto* record_decl = dyn_cast<clang::RecordDecl>(decl);
  auto is_same = [&](const clang::NamedDecl* candidate) {
    return candidate->getKind() == decl->getKind() &&
           candidate->getDeclContext()->getRedeclContext()->Equals(parent) &&
           (!record_decl || cast<clang::RecordDecl>(candidate)->isUnion() ==
                                record_decl->isUnion());
  };

  if (auto* tag_decl = dyn_cast<clang::TagDecl>(decl);
      tag_decl && !tag_decl->getDeclName()) {
    auto* result = TryFindUnnamedTag(importer, tag_decl, parent);
    return result ? (is_same(result) ? result : nullptr)
                  : DeclareHidden(importer, decl, parent);
  }

  // Functions of one name differ in their type.
  auto* function_decl = dyn_cast<clang::FunctionDecl>(decl);
  auto function_type =
      function_decl
          ? importer.ImportOrNull(function_decl->getType().getCanonicalType())
          : clang::QualType();
  if (function_decl && function_type.isNull()) {
    return nullptr;
  }
  clang::NamedDecl* result = nullptr;
  for (auto* candidate :
       parent->lookup(importer.ImportOrNull(decl->getDeclName()))) {
    if (is_same(candidate) &&
        (!function_decl ||
         clang::ASTContext::hasSameType(
             cast<clang::FunctionDecl>(candidate)->getType(), function_type))) {
      if (result) {
        // Two functions can also differ in nothing but a constraint.
        return nullptr;
      }
      result = candidate;
    }
  }
  return result ? result : DeclareHidden(importer, decl, parent);
}

auto FindCorrespondingClangDeclKey(Context& context, SemIR::LocId loc_id,
                                   const SemIR::File& file,
                                   SemIR::ClangDeclId clang_decl_id)
    -> std::optional<SemIR::ClangDeclKey> {
  if (!CheckForCppContextForIndirectImport(context, loc_id)) {
    return std::nullopt;
  }
  CARBON_CHECK(clang_decl_id.has_value());
  auto key = file.clang_decls().Get(clang_decl_id).key;

  // Easy case: files are from the same domain. We can just reuse the decl
  // pointer.
  if (context.sem_ir().cpp_file() && file.cpp_file() &&
      context.sem_ir().cpp_file()->cpp_domain() ==
          file.cpp_file()->cpp_domain()) {
    if (key.signature_id.has_value()) {
      key.signature_id = context.sem_ir().clang_decl_signatures().Add(
          file.clang_decl_signatures().Get(key.signature_id));
    }
    if (ImportCppDecl(context, loc_id, key) != SemIR::ErrorInst::InstId) {
      return key;
    }
    return std::nullopt;
  }

  CorrespondingDeclFinder finder(context, file);
  auto* corresponding = finder.Find(key.decl);
  if (!corresponding) {
    // TODO: This needs a proper diagnostic.
    context.TODO(loc_id, finder.error().str());
    return std::nullopt;
  }

  key.decl = corresponding;
  return key;
}

auto ImportCppDeclFromFile(Context& context, SemIR::LocId loc_id,
                           const SemIR::File& file,
                           SemIR::ClangDeclId clang_decl_id)
    -> SemIR::ConstantId {
  auto key =
      FindCorrespondingClangDeclKey(context, loc_id, file, clang_decl_id);
  if (!key) {
    return SemIR::ErrorInst::ConstantId;
  }
  auto imported_inst_id = ImportCppDecl(context, loc_id, *key);
  auto imported_const_id = context.constant_values().Get(imported_inst_id);
  if (!imported_const_id.is_constant()) {
    context.TODO(loc_id, "imported C++ declaration is not constant");
    return SemIR::ErrorInst::ConstantId;
  }
  return imported_const_id;
}

auto ImportCppConstantFromFile(Context& context, SemIR::LocId loc_id,
                               const SemIR::File& file, SemIR::InstId inst_id)
    -> SemIR::ConstantId {
  if (!CheckForCppContextForIndirectImport(context, loc_id)) {
    return SemIR::ErrorInst::ConstantId;
  }

  if (const auto* clang_decl = file.clang_decls().Lookup(inst_id)) {
    auto clang_decl_id = file.clang_decls().LookupId(clang_decl->key);
    return ImportCppDeclFromFile(context, loc_id, file, clang_decl_id);
  }

  context.TODO(loc_id, "indirect import of unsupported C++ declaration");
  return SemIR::ErrorInst::ConstantId;
}

// Returns the Clang `DeclContext` for the given name scope. Return the
// translation unit decl if no scope is provided.
static auto GetDeclContext(Context& context, SemIR::NameScopeId scope_id)
    -> clang::DeclContext* {
  if (!scope_id.has_value()) {
    return context.ast_context().getTranslationUnitDecl();
  }
  auto scope_clang_decl_context_id =
      context.name_scopes().Get(scope_id).clang_decl_context_id();
  return dyn_cast<clang::DeclContext>(
      context.clang_decls().Get(scope_clang_decl_context_id).decl());
}

// Returns true if the given Clang declaration is the implicit injected class
// name within the class.
static auto IsDeclInjectedClassName(Context& context,
                                    SemIR::NameScopeId scope_id,
                                    SemIR::NameId name_id,
                                    const clang::NamedDecl* named_decl)
    -> bool {
  if (!named_decl->isImplicit()) {
    return false;
  }

  const auto* record_decl = dyn_cast<clang::CXXRecordDecl>(named_decl);
  if (!record_decl) {
    return false;
  }

  const SemIR::ClangDecl& clang_decl = context.clang_decls().Get(
      context.name_scopes().Get(scope_id).clang_decl_context_id());
  const auto* scope_record_decl = cast<clang::CXXRecordDecl>(clang_decl.decl());

  const clang::ASTContext& ast_context = context.ast_context();
  CARBON_CHECK(ast_context.getCanonicalTagType(scope_record_decl) ==
               ast_context.getCanonicalTagType(record_decl));

  auto class_decl = context.insts().GetAs<SemIR::ClassDecl>(clang_decl.inst_id);
  CARBON_CHECK(name_id == context.classes().Get(class_decl.class_id).name_id);
  return true;
}

auto ClangLookupName(Context& context, SemIR::NameScopeId scope_id,
                     clang::IdentifierInfo* identifier_name)
    -> std::optional<clang::LookupResult> {
  CARBON_CHECK(identifier_name, "Identifier name is empty");
  clang::Sema& sema = context.clang_sema();

  // TODO: Map the LocId of the lookup to a clang SourceLocation and provide it
  // here so that clang's diagnostics can point into the carbon code that uses
  // the name.
  clang::LookupResult lookup(
      sema,
      clang::DeclarationNameInfo(clang::DeclarationName(identifier_name),
                                 clang::SourceLocation()),
      clang::Sema::LookupNameKind::LookupOrdinaryName);

  bool found =
      sema.LookupQualifiedName(lookup, GetDeclContext(context, scope_id));

  if (!found) {
    return std::nullopt;
  }

  return lookup;
}

namespace {
// A key that identifies a C++ declaration to import. A `ClangDeclKey`
// represents an ordinary clang declaration, and a `clang::Type*` represents
// that function pointer type's notional `__invoke` method, which has no clang
// declaration.
using ImportKey = std::variant<SemIR::ClangDeclKey, const clang::Type*>;
}  // namespace

// Returns whether `key` already mapped to an instruction.
static auto IsImported(Context& context, ImportKey key) -> bool {
  CARBON_KIND_SWITCH(key) {
    case CARBON_KIND(SemIR::ClangDeclKey decl_key):
      return context.clang_decls().LookupId(decl_key).has_value();
    case CARBON_KIND(const clang::Type* type):
      return context.clang_function_pointer_types().Lookup(type).has_value();
  }
}

// If `decl` already mapped to an instruction, returns that instruction.
// Otherwise returns `None`.
auto LookupClangDeclInstId(Context& context, SemIR::ClangDeclKey key)
    -> SemIR::InstId {
  const auto& clang_decls = context.clang_decls();
  if (auto context_clang_decl_id = clang_decls.LookupId(key);
      context_clang_decl_id.has_value()) {
    const auto& clang_decl = clang_decls.Get(context_clang_decl_id);
    if (clang_decl.var_storage_inst_id.has_value()) {
      return clang_decl.var_storage_inst_id;
    }
    if (auto const_id = SemIR::GetClassSpecializationConstantId(
            context.sem_ir(), clang_decl);
        const_id.has_value()) {
      return context.constant_values().GetInstId(const_id);
    }
    return clang_decl.inst_id;
  }
  return SemIR::InstId::None;
}

// Returns the parent of the given declaration. Skips declaration types we
// ignore.
static auto GetParentDecl(clang::Decl* clang_decl) -> clang::Decl* {
  auto* parent_dc = clang_decl->getDeclContext();
  while (!parent_dc->isLookupContext()) {
    parent_dc = parent_dc->getParent();
  }
  return cast<clang::Decl>(parent_dc);
}

// Returns the given declaration's parent scope. Assumes the parent declaration
// was already imported.
static auto GetParentNameScopeId(Context& context, clang::Decl* clang_decl)
    -> SemIR::NameScopeId {
  if (clang_decl == nullptr) {
    return SemIR::NameScopeId::Package;
  }
  auto* parent_decl = GetParentDecl(clang_decl);

  if (auto* tag_decl = dyn_cast<clang::TagDecl>(parent_decl)) {
    auto class_inst_id =
        LookupClangDeclInstId(context, SemIR::ClangDeclKey(tag_decl));
    CARBON_CHECK(class_inst_id.has_value());
    auto class_inst = context.insts().Get(class_inst_id);
    auto class_id = SemIR::ClassId::None;
    if (auto class_decl = class_inst.TryAs<SemIR::ClassDecl>()) {
      // Common case: the tag was imported as a new Carbon class.
      class_id = class_decl->class_id;
    } else {
      // Rare case: the tag was imported as an existing Carbon class. This
      // happens for C++ classes that get mapped to Carbon prelude types, such
      // as `std::string_view`.
      // TODO: In this case, should we import the C++ class declaration and use
      // it as the parent, rather than using the existing Carbon class?
      class_id = class_inst.As<SemIR::ClassType>().class_id;
    }
    return context.classes().Get(class_id).scope_id;
  }

  if (isa<clang::NamespaceDecl, clang::TranslationUnitDecl>(parent_decl)) {
    auto namespace_inst_id = LookupClangDeclInstId(
        context, SemIR::ClangDeclKey::ForNonFunctionDecl(parent_decl));
    CARBON_CHECK(namespace_inst_id.has_value());
    return context.insts()
        .GetAs<SemIR::Namespace>(namespace_inst_id)
        .name_scope_id;
  }

  CARBON_FATAL("Unexpected kind of parent {0}", parent_decl->getDeclKindName());
}

// Imports a namespace declaration from Clang to Carbon. If successful, returns
// the new Carbon namespace declaration `InstId`. If the declaration was already
// imported, returns the mapped instruction.
static auto ImportNamespaceDecl(Context& context,
                                clang::NamespaceDecl* clang_decl)
    -> SemIR::InstId {
  auto key = SemIR::ClangDeclKey(clang_decl);

  // Check if the declaration is already mapped.
  if (SemIR::InstId existing_inst_id = LookupClangDeclInstId(context, key);
      existing_inst_id.has_value()) {
    return existing_inst_id;
  }
  auto result = AddImportNamespace(
      context, GetSingletonType(context, SemIR::NamespaceType::TypeInstId),
      AddIdentifierName(context, clang_decl->getName()),
      GetParentNameScopeId(context, clang_decl),
      /*import_id=*/SemIR::InstId::None);
  context.name_scopes()
      .Get(result.name_scope_id)
      .set_clang_decl_context_id(
          context.clang_decls().Add(
              {.key = key, .inst_id = result.inst_id, .is_imported = true}),
          /*is_cpp_scope=*/true);
  return result.inst_id;
}

// Creates a class declaration for the given class name in the given scope.
// Returns the `InstId` for the declaration.
static auto BuildClassDecl(Context& context,
                           SemIR::ImportIRInstId import_ir_inst_id,
                           SemIR::NameScopeId parent_scope_id,
                           SemIR::NameId name_id)
    -> std::tuple<SemIR::ClassId, SemIR::TypeInstId> {
  // Add the class declaration.
  auto class_decl = SemIR::ClassDecl{.type_id = SemIR::TypeType::TypeId,
                                     .class_id = SemIR::ClassId::None,
                                     .decl_block_id = SemIR::InstBlockId::None};
  auto class_decl_id = AddPlaceholderImportedInstInNoBlock(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), import_ir_inst_id, class_decl));

  SemIR::Class class_info = {
      {.name_id = name_id,
       .parent_scope_id = parent_scope_id,
       .generic_id = SemIR::GenericId::None,
       .first_param_node_id = Parse::NodeId::None,
       .last_param_node_id = Parse::NodeId::None,
       .pattern_block_id = SemIR::InstBlockId::None,
       .implicit_param_patterns_id = SemIR::InstBlockId::None,
       .param_patterns_id = SemIR::InstBlockId::None,
       .is_extern = false,
       .extern_library_id = SemIR::LibraryNameId::None,
       .non_owning_decl_id = SemIR::InstId::None,
       .first_owning_decl_id = class_decl_id,
       .return_specifier_node_id = Parse::NodeId::None},
      {// `.self_type_id` depends on the ClassType, so is set below.
       .self_type_id = SemIR::TypeId::None,
       // TODO: Support Dynamic classes.
       // TODO: Support Final classes.
       .inheritance_kind = SemIR::Class::Base}};

  class_decl.class_id = context.classes().Add(class_info);

  // Write the class ID into the ClassDecl.
  ReplaceInstBeforeConstantUse(context, class_decl_id, class_decl);

  SetClassSelfType(context, class_decl.class_id);

  return {class_decl.class_id, context.types().GetAsTypeInstId(class_decl_id)};
}

// Imports a tag declaration from Clang to Carbon. This covers classes (which
// includes structs and unions) as well as enums. If successful, returns the new
// Carbon class declaration `InstId`.
static auto ImportTagDecl(Context& context, clang::TagDecl* clang_decl)
    -> SemIR::InstId {
  auto import_ir_inst_id =
      AddImportIRInst(context.sem_ir(), clang_decl->getLocation());

  const auto* typedef_decl = clang_decl->getTypedefNameForAnonDecl();
  auto [class_id, class_inst_id] = BuildClassDecl(
      context, import_ir_inst_id, GetParentNameScopeId(context, clang_decl),
      AddIdentifierName(context, typedef_decl ? typedef_decl->getName()
                                              : clang_decl->getName()));

  // TODO: The caller does the same lookup. Avoid doing it twice.
  auto key = SemIR::ClangDeclKey(clang_decl);
  auto clang_decl_id = context.clang_decls().Add(
      {.key = key, .inst_id = class_inst_id, .is_imported = true});

  // Name lookup into the Carbon class looks in the C++ class definition.
  auto& class_info = context.classes().Get(class_id);
  class_info.scope_id = context.name_scopes().Add(
      class_inst_id, SemIR::NameId::None, class_info.parent_scope_id);
  context.name_scopes()
      .Get(class_info.scope_id)
      .set_clang_decl_context_id(clang_decl_id, /*is_cpp_scope=*/true);

  return class_inst_id;
}

// Determines the Carbon inheritance kind to use for a C++ class definition.
static auto GetInheritanceKind(clang::CXXRecordDecl* class_def)
    -> SemIR::Class::InheritanceKind {
  if (class_def->isUnion()) {
    // Treat all unions as final classes to match their C++ semantics. While we
    // could support this, the author of a C++ union has no way to mark their
    // type as `final` to prevent it, and so we assume the intent was to
    // disallow inheritance.
    return SemIR::Class::Final;
  }

  if (class_def->hasAttr<clang::FinalAttr>()) {
    // The class is final in C++; don't allow Carbon types to derive from it.
    // Note that such a type might also be abstract in C++; we treat final as
    // taking precedence.
    //
    // We could also treat classes with a final destructor as being final, as
    // Clang does when determining whether a class is "effectively final", but
    // to keep our rules simpler we do not.
    return SemIR::Class::Final;
  }

  if (class_def->getNumVBases()) {
    // TODO: We treat classes with virtual bases as final for now. We use the
    // layout of the class including its virtual bases as its Carbon type
    // layout, so we wouldn't behave correctly if we derived from it.
    return SemIR::Class::Final;
  }

  if (class_def->isAbstract()) {
    // If the class has any abstract members, it's abstract.
    return SemIR::Class::Abstract;
  }

  // Allow inheritance from any other C++ class type.
  return SemIR::Class::Base;
}

// Checks that the specified finished class definition is valid and builds and
// returns a corresponding complete type witness instruction.
static auto ImportClassObjectRepr(Context& context, SemIR::ClassId class_id,
                                  SemIR::ImportIRInstId import_ir_inst_id,
                                  SemIR::TypeInstId class_type_inst_id,
                                  const clang::CXXRecordDecl* clang_def)
    -> SemIR::TypeInstId {
  if (clang_def->isInvalidDecl()) {
    // Clang already diagnosed this error.
    return SemIR::ErrorInst::TypeInstId;
  }

  // For now, if the class is empty and an aggregate, produce an empty struct as
  // the object representation. This allows our tests to continue to pass while
  // we don't properly support initializing imported C++ classes. We only do
  // this for aggregates so that non-aggregate classes are not incorrectly
  // initializable from `{}`.
  // TODO: Remove this.
  if (clang_def->isEmpty() && !clang_def->getNumBases() &&
      clang_def->isAggregate()) {
    return context.types().GetAsTypeInstId(AddInst(
        context,
        SemIR::LocIdAndInst::RuntimeVerified(
            context.sem_ir(), import_ir_inst_id,
            SemIR::StructType{.type_id = SemIR::TypeType::TypeId,
                              .fields_id = SemIR::StructTypeFieldsId::Empty})));
  }

  const auto& clang_layout =
      context.ast_context().getASTRecordLayout(clang_def);

  llvm::SmallVector<SemIR::ObjectSize> layout;
  llvm::SmallVector<SemIR::StructTypeField> fields;

  static_assert(SemIR::CustomLayoutId::SizeIndex == 0);
  layout.push_back(
      SemIR::ObjectSize::Bytes(clang_layout.getSize().getQuantity()));

  static_assert(SemIR::CustomLayoutId::AlignIndex == 1);
  layout.push_back(
      SemIR::ObjectSize::Bytes(clang_layout.getAlignment().getQuantity()));

  static_assert(SemIR::CustomLayoutId::FirstFieldIndex == 2);

  if (context.ast_context().getASTRecordLayout(clang_def).hasOwnVFPtr()) {
    // Add a virtual function pointer to the beginning of the layout.
    layout.push_back(SemIR::ObjectSize::Bytes(0));
    fields.push_back(
        {.name_id = SemIR::NameId::Vptr,
         .type_inst_id = context.types().GetTypeInstId(
             GetPointerType(context, SemIR::VtableType::TypeInstId))});
  }

  // The kind of base class we've picked so far. These are ordered in increasing
  // preference order.
  enum class BaseKind {
    None,
    Empty,
    NonEmpty,
    Polymorphic,
  };
  BaseKind base_kind = BaseKind::None;

  // Import bases.
  for (const auto& base : clang_def->bases()) {
    if (base.isVirtual()) {
      // If the base is virtual, skip it from the layout. We don't know where it
      // will actually appear within the complete object layout, as a pointer to
      // this class might point to a derived type that puts the vbase in a
      // different place.
      // TODO: Track that the virtual base existed. Support derived-to-vbase
      // conversions by generating a clang AST fragment.
      continue;
    }

    auto [base_type_inst_id, base_type_id] =
        ImportCppType(context, import_ir_inst_id, base.getType());
    if (!base_type_id.has_value()) {
      // TODO: If the base class's type can't be mapped, skip it.
      continue;
    }

    auto base_decl_id = AddInst(
        context,
        SemIR::LocIdAndInst::RuntimeVerified(
            context.sem_ir(), import_ir_inst_id,
            SemIR::BaseDecl{.type_id = GetUnboundElementType(
                                context, class_type_inst_id, base_type_inst_id),
                            .base_type_inst_id = base_type_inst_id,
                            .index = SemIR::ElementIndex(fields.size())}));

    auto* base_class = base.getType()->getAsCXXRecordDecl();
    CARBON_CHECK(base_class, "Base class {0} is not a class",
                 base.getType().getAsString());

    // If there's a unique "best" base class, treat it as a Carbon base class
    // too.
    // TODO: Improve handling for the case where the class has multiple base
    // classes.
    BaseKind kind = base_class->isPolymorphic() ? BaseKind::Polymorphic
                    : base_class->isEmpty()     ? BaseKind::Empty
                                                : BaseKind::NonEmpty;
    auto& class_info = context.classes().Get(class_id);
    if (kind > base_kind) {
      // This base is better than the previous best.
      class_info.base_id = base_decl_id;
      base_kind = kind;
    } else if (kind == base_kind) {
      // Multiple base classes of this kind: no unique best.
      class_info.base_id = SemIR::InstId::None;
    }

    // TODO: If the base class has virtual bases, the size of the type that we
    // add to the layout here will be the full size of the class (including
    // virtual bases), whereas the size actually occupied by this base class is
    // only the nvsize (excluding virtual bases).
    auto base_offset = base.isVirtual()
                           ? clang_layout.getVBaseClassOffset(base_class)
                           : clang_layout.getBaseClassOffset(base_class);
    layout.push_back(SemIR::ObjectSize::Bytes(base_offset.getQuantity()));
    fields.push_back(
        {.name_id = SemIR::NameId::Base, .type_inst_id = base_type_inst_id});
  }

  // Import fields.
  for (auto* decl : clang_def->decls()) {
    auto* field = dyn_cast<clang::FieldDecl>(decl);

    // Track the chain of fields from the class to this field. This chain is
    // only one element long unless the field is a member of an anonymous struct
    // or union.
    clang::NamedDecl* single_field_chain[1] = {field};
    llvm::ArrayRef<clang::NamedDecl*> chain = single_field_chain;

    // If this isn't a field, it might be an indirect field in an anonymous
    // struct or union.
    if (!field) {
      auto* indirect_field = dyn_cast<clang::IndirectFieldDecl>(decl);
      if (!indirect_field) {
        continue;
      }
      chain = indirect_field->chain();
      field = indirect_field->getAnonField();
    }

    if (field->isBitField()) {
      // TODO: Add a representation for named bitfield members.
      continue;
    }

    if (field->isAnonymousStructOrUnion()) {
      // Fields within an anonymous structure or union will be added via their
      // IndirectFieldDecls.
      continue;
    }

    auto field_name_id = AddIdentifierName(context, field->getName());

    BeginExprRegionForPattern(context);

    auto [field_type_inst_id, field_type_id] =
        ImportCppType(context, import_ir_inst_id, field->getType());

    SemIR::ExprRegionId type_region_id =
        ConsumeExprRegionForPattern(context, field_type_inst_id);
    EndEmptyExprRegionForPattern(context);

    if (!field_type_inst_id.has_value()) {
      // TODO: For now, just skip over fields whose types we can't map.
      continue;
    }

    // Create a field now, as we know the index to use.
    // TODO: Consider doing this lazily instead.
    auto field_id =
        context.fields().Add({.index = SemIR::ElementIndex(fields.size()),
                              .name_id = field_name_id,
                              // TODO: import initializers.
                              .initializer_id = SemIR::InstId::None});
    auto field_decl_id = AddInst(
        context, SemIR::LocIdAndInst::RuntimeVerified(
                     context.sem_ir(), import_ir_inst_id,
                     SemIR::FieldDecl{
                         .type_id = GetUnboundElementType(
                             context, class_type_inst_id, field_type_inst_id),
                         .field_id = field_id,
                         .type_region_id = type_region_id

                     }));
    // The imported SemIR::FieldDecl represents the original declaration `decl`,
    // which is either the field or the indirect field declaration.
    auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(decl);
    context.clang_decls().Add(
        {.key = key, .inst_id = field_decl_id, .is_imported = true});

    // Compute the offset to the field that appears directly in the class.
    uint64_t offset = clang_layout.getFieldOffset(
        cast<clang::FieldDecl>(chain.front())->getFieldIndex());

    // If this is an indirect field, walk the path and accumulate the offset to
    // the named field.
    for (auto* inner_decl : chain.drop_front()) {
      auto* inner_field = cast<clang::FieldDecl>(inner_decl);
      const auto& inner_layout =
          context.ast_context().getASTRecordLayout(inner_field->getParent());
      offset += inner_layout.getFieldOffset(inner_field->getFieldIndex());
    }

    layout.push_back(SemIR::ObjectSize::Bits(offset));
    fields.push_back(
        {.name_id = field_name_id, .type_inst_id = field_type_inst_id});
  }

  // TODO: Add a field to prevent tail padding reuse if necessary.

  return AddTypeInst(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), import_ir_inst_id,
                   SemIR::CustomLayoutType{
                       .type_id = SemIR::TypeType::TypeId,
                       .fields_id = context.struct_type_fields().Add(fields),
                       .layout_id = context.custom_layouts().Add(layout)}));
}

// Returns the passing mode to use for a given virtual function's object
// parameter.
static auto GetVirtualFunctionSelfPassingMode(
    const clang::CXXMethodDecl* method_decl)
    -> SemIR::ClangDeclSignature::PassingMode {
  if (method_decl->getMethodQualifiers().hasConst()) {
    // Map these signatures to pass-by-value:
    //
    //   virtual void f() const;
    //   virtual void f() const&;
    //   virtual void f() const&&;
    //
    // In each case, we expect `self` to not be modified.
    return SemIR::ClangDeclSignature::PassingMode::ByValue;
  }

  // Map anything else to pass-by-reference. This includes `&&`-qualified
  // functions, which we can't map to pass-by-var since that would perform a
  // slicing copy at the call site, which would be disastrous for a virtual
  // function call.
  // TODO: Find a better way to handle such cases, perhaps with a library type
  // representing a `&&` parameter.
  return SemIR::ClangDeclSignature::PassingMode::ByRef;
}

// Returns the passing mode to use for a virtual function parameter of the given
// type.
static auto GetVirtualFunctionParamPassingMode(clang::QualType type)
    -> SemIR::ClangDeclSignature::PassingMode {
  if (type->isReferenceType() &&
      type.getNonReferenceType().isConstQualified()) {
    // For `const &`, `const &&`, use pass by value.
    return SemIR::ClangDeclSignature::PassingMode::ByValue;
  }

  if (type->isLValueReferenceType()) {
    // For non-const `&`, use pass by reference.
    return SemIR::ClangDeclSignature::PassingMode::ByRef;
  }

  // Map everything else to pass by var. That's the closest match we have to C++
  // parameter semantics, and is necessary to support parameters that are passed
  // by move.
  return SemIR::ClangDeclSignature::PassingMode::ByVar;
}

auto MakeVirtualFunctionSignature(Context& context,
                                  const clang::CXXMethodDecl* method_decl)
    -> SemIR::ClangDeclSignatureId {
  SemIR::ClangDeclSignature signature = {
      .kind = SemIR::ClangDeclSignature::Normal,
      // Include all parameters. Virtual calls do not support using default
      // arguments.
      .num_params = static_cast<int32_t>(method_decl->getNumNonObjectParams()),
      .self_passing_mode = GetVirtualFunctionSelfPassingMode(method_decl),
  };
  signature.passing_modes.reserve(signature.num_params);
  for (auto i : llvm::seq(signature.num_params)) {
    const auto* param = method_decl->getNonObjectParameter(i);
    signature.passing_modes.push_back(
        GetVirtualFunctionParamPassingMode(param->getType()));
  }

  return context.clang_decl_signatures().Add(signature);
}

// Creates a Carbon class definition based on the information in the given Clang
// class declaration, which is assumed to be for a class definition.
static auto BuildClassDefinition(Context& context,
                                 SemIR::ImportIRInstId import_ir_inst_id,
                                 SemIR::ClassId class_id,
                                 SemIR::TypeInstId class_inst_id,
                                 clang::CXXRecordDecl* clang_def) -> void {
  auto& class_info = context.classes().Get(class_id);
  CARBON_CHECK(!class_info.has_definition_started());
  class_info.definition_id = class_inst_id;

  context.inst_block_stack().Push();

  class_info.inheritance_kind = GetInheritanceKind(clang_def);

  // An imported C++ union is a Carbon union (docs/design/unions.md, "Importing
  // C++ unions"): the flag routes a struct literal to the designated
  // single-field initialization of `ConvertStructToUnion` (only for a C++
  // aggregate; see `IsImportedCppAggregate`). Its copy stays on the C++
  // copy-constructor path (`LookupCppImpl`), so Clang's deletions for a union
  // with a non-trivial member are preserved. The flag is set here, on
  // definition import only: a forward-declared-only imported union keeps
  // `is_union == false` (its `SemIR::Class` never reaches this function), and a
  // future class-versus-union redeclaration check must account for that.
  class_info.is_union = clang_def->isUnion();

  class_info.is_dynamic = clang_def->isDynamicClass();

  // Compute the class's object representation.
  auto object_repr_id = ImportClassObjectRepr(
      context, class_id, import_ir_inst_id, class_inst_id, clang_def);
  class_info.complete_type_witness_id =
      AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(
                           context.sem_ir(), import_ir_inst_id,
                           SemIR::CompleteTypeWitness{
                               .type_id = GetSingletonType(
                                   context, SemIR::WitnessType::TypeInstId),
                               .object_repr_type_inst_id = object_repr_id}));

  if (class_info.is_dynamic) {
    llvm::SmallVector<SemIR::InstId> vtable;
    auto& vtable_context = *cast<clang::ItaniumVTableContext>(
        context.ast_context().getVTableContext());
    const auto& vtable_layout = vtable_context.getVTableLayout(clang_def);
    // Number the slots as the Itanium ABI does: one per entry of the primary
    // vtable from its address point to its end. Destructor and unused entries
    // are holes, so that a virtual function a Carbon class adds gets the index
    // Clang gives it.
    auto address_point = vtable_layout.getAddressPoint(
        clang::BaseSubobject(clang_def, clang::CharUnits::Zero()));
    CARBON_CHECK(address_point.VTableIndex == 0);
    auto slots = vtable_layout.vtable_components()
                     .slice(vtable_layout.getVTableOffset(0),
                            vtable_layout.getVTableSize(0))
                     .drop_front(address_point.AddressPointIndex);
    vtable.reserve(slots.size());
    for (const auto& vtable_component : slots) {
      if (vtable_component.getKind() !=
          clang::VTableComponent::CK_FunctionPointer) {
        vtable.push_back(SemIR::InstId::None);
        continue;
      }
      const auto* method_decl = vtable_component.getFunctionDecl();
      // An override whose return type needs adjusting also fills the slot of
      // the function it overrides, through a thunk. Keep each function only at
      // its own slot.
      if (vtable_context.getMethodVTableIndex(method_decl) != vtable.size()) {
        vtable.push_back(SemIR::InstId::None);
        continue;
      }
      auto fn_decl_id = ImportCppFunctionDecl(
          context, SemIR::LocId(import_ir_inst_id),
          const_cast<clang::CXXMethodDecl*>(method_decl),
          MakeVirtualFunctionSignature(context, method_decl));
      // A function that can't be imported was diagnosed. It leaves a hole too.
      vtable.push_back(fn_decl_id == SemIR::ErrorInst::InstId
                           ? SemIR::InstId::None
                           : fn_decl_id);
    }
    auto vtable_id = context.vtables().Add(
        {{.class_id = class_id,
          .virtual_functions_id = context.inst_blocks().Add(vtable),
          .carbon_native_vtable = false}});
    auto vptr_type_id = GetPointerType(context, SemIR::VtableType::TypeInstId);
    class_info.vtable_decl_id =
        AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(
                             context.sem_ir(), import_ir_inst_id,
                             SemIR::VtableDecl{.type_id = vptr_type_id,
                                               .vtable_id = vtable_id}));
  }

  // Import friend declarations.
  for (const auto* f : clang_def->friends()) {
    if (const auto* type_source_info = f->getFriendType()) {
      auto [friend_type_inst_id, friend_type_id] =
          ImportCppType(context, SemIR::LocId(import_ir_inst_id),
                        type_source_info->getType());

      if (!friend_type_id.has_value()) {
        // TODO: For now, just skip over friends whose types we can't map.
        continue;
      }

      class_info.friend_scopes.Insert(
          context.types().GetConstantId(friend_type_id));
    } else {
      auto* friend_decl = f->getFriendDecl();
      // TODO: support function friend decls.
      if (!friend_decl->isFunctionOrFunctionTemplate()) {
        auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(friend_decl);
        auto inst_id =
            ImportCppDecl(context, SemIR::LocId(import_ir_inst_id), key);

        class_info.friend_scopes.Insert(context.constant_values().Get(inst_id));
      }
    }
  }

  class_info.body_block_id = context.inst_block_stack().Pop();
}

// Computes and returns the Carbon type to use as the object representation of
// the given C++ enum type. This is a builtin int type matching the enum's
// representation.
static auto ImportEnumObjectRepresentation(
    Context& context, SemIR::ImportIRInstId import_ir_inst_id,
    clang::EnumDecl* enum_decl) -> SemIR::TypeInstId {
  auto int_type = enum_decl->getIntegerType();
  CARBON_CHECK(!int_type.isNull(), "incomplete enum type {0}",
               enum_decl->getNameAsString());

  auto int_kind = int_type->isSignedIntegerType() ? SemIR::IntKind::Signed
                                                  : SemIR::IntKind::Unsigned;
  auto bit_width_id = GetOrAddInst(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), import_ir_inst_id,
                   SemIR::IntValue{
                       .type_id = GetSingletonType(
                           context, SemIR::IntLiteralType::TypeInstId),
                       .int_id = context.ints().AddUnsigned(llvm::APInt(
                           64, context.ast_context().getIntWidth(int_type)))}));
  return context.types().GetAsTypeInstId(
      GetOrAddInst(context, SemIR::LocIdAndInst::NoLoc(SemIR::IntType{
                                .type_id = SemIR::TypeType::TypeId,
                                .int_kind = int_kind,
                                .bit_width_id = bit_width_id})));
}

// Creates a Carbon class definition based on the information in the given Clang
// enum declaration.
static auto BuildEnumDefinition(Context& context,
                                SemIR::ImportIRInstId import_ir_inst_id,
                                SemIR::ClassId class_id,
                                SemIR::TypeInstId class_inst_id,
                                clang::EnumDecl* enum_decl) -> void {
  auto& class_info = context.classes().Get(class_id);
  CARBON_CHECK(!class_info.has_definition_started());
  class_info.definition_id = class_inst_id;

  context.inst_block_stack().Push();

  // Don't allow inheritance from C++ enums, to match the behavior in C++.
  class_info.inheritance_kind = SemIR::Class::Final;

  // Compute the enum type's object representation. An enum is an adapter for
  // the corresponding builtin integer type.
  auto object_repr_id =
      ImportEnumObjectRepresentation(context, import_ir_inst_id, enum_decl);
  class_info.adapt_id = AddInst(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), import_ir_inst_id,
                   SemIR::AdaptDecl{.adapted_type_inst_id = object_repr_id}));
  class_info.complete_type_witness_id =
      AddInst(context, SemIR::LocIdAndInst::RuntimeVerified(
                           context.sem_ir(), import_ir_inst_id,
                           SemIR::CompleteTypeWitness{
                               .type_id = GetSingletonType(
                                   context, SemIR::WitnessType::TypeInstId),
                               .object_repr_type_inst_id = object_repr_id}));

  class_info.body_block_id = context.inst_block_stack().Pop();
}

// Imports an enumerator declaration from Clang to Carbon.
static auto ImportEnumConstantDecl(Context& context,
                                   clang::EnumConstantDecl* enumerator_decl)
    -> SemIR::InstId {
  auto key = SemIR::ClangDeclKey(enumerator_decl);
  CARBON_CHECK(!IsImported(context, key));

  // Find the enclosing enum type.
  auto enum_key = SemIR::ClangDeclKey(
      cast<clang::EnumDecl>(enumerator_decl->getDeclContext()));
  auto type_inst_id = LookupClangDeclInstId(context, enum_key);
  auto type_id = context.types().GetTypeIdForTypeInstId(type_inst_id);

  // Build a corresponding IntValue.
  auto int_id = context.ints().Add(enumerator_decl->getInitVal());
  auto import_ir_inst_id =
      AddImportIRInst(context.sem_ir(), enumerator_decl->getLocation());
  auto inst_id = AddInstInNoBlock(
      context, SemIR::LocIdAndInst::RuntimeVerified(
                   context.sem_ir(), import_ir_inst_id,
                   SemIR::IntValue{.type_id = type_id, .int_id = int_id}));
  context.imports().push_back(inst_id);
  context.clang_decls().Add(
      {.key = key, .inst_id = inst_id, .is_imported = true});
  return inst_id;
}

// Mark the given `key` as failed in `clang_decls`.
static auto MarkFailedDecl(Context& context, SemIR::ClangDeclKey key) {
  context.clang_decls().Add(
      {.key = key, .inst_id = SemIR::ErrorInst::InstId, .is_imported = true});
}

// Creates an integer type of the given size.
static auto MakeIntType(Context& context, IntId size_id, bool is_signed)
    -> TypeExpr {
  auto type_inst_id = MakeIntTypeLiteral(
      context, Parse::NodeId::None,
      is_signed ? SemIR::IntKind::Signed : SemIR::IntKind::Unsigned, size_id);
  return ExprAsType(context, Parse::NodeId::None, type_inst_id);
}

static auto MakeCppCompatType(Context& context, SemIR::LocId loc_id,
                              CoreIdentifier name) -> TypeExpr {
  return ExprAsType(
      context, loc_id,
      LookupNameInCore(context, loc_id, {CoreIdentifier::CppCompat, name}));
}

auto GetIntNType(const clang::ASTContext& ast_context, unsigned width,
                 bool is_signed) -> clang::QualType {
  const auto& target_info = ast_context.getTargetInfo();

  // Work around Clang's getIntTypeForBitwidth being broken in various targets.
  auto target_type = clang::TargetInfo::IntType::NoInt;
  if (width == 64) {
    target_type =
        is_signed ? target_info.getInt64Type() : target_info.getUInt64Type();
  } else if (width == 16) {
    target_type =
        is_signed ? target_info.getInt16Type() : target_info.getUInt16Type();
  } else {
    target_type = target_info.getIntTypeByWidth(width, is_signed);
  }

  switch (target_type) {
    case clang::TargetInfo::NoInt:
      // Call getIntTypeForBitwidth to pick up its i128 handling.
      return ast_context.getIntTypeForBitwidth(width, is_signed);

    case clang::TargetInfo::SignedChar:
      return ast_context.SignedCharTy;
    case clang::TargetInfo::UnsignedChar:
      return ast_context.UnsignedCharTy;
    case clang::TargetInfo::SignedShort:
      return ast_context.ShortTy;
    case clang::TargetInfo::UnsignedShort:
      return ast_context.UnsignedShortTy;
    case clang::TargetInfo::SignedInt:
      return ast_context.IntTy;
    case clang::TargetInfo::UnsignedInt:
      return ast_context.UnsignedIntTy;
    case clang::TargetInfo::SignedLong:
      return ast_context.LongTy;
    case clang::TargetInfo::UnsignedLong:
      return ast_context.UnsignedLongTy;
    case clang::TargetInfo::SignedLongLong:
      return ast_context.LongLongTy;
    case clang::TargetInfo::UnsignedLongLong:
      return ast_context.UnsignedLongLongTy;
  }
}

// Maps a C++ builtin integer type to a Carbon type.
// TODO: Handle integer types that map to named aliases.
static auto MapBuiltinIntegerType(Context& context, SemIR::LocId loc_id,
                                  clang::QualType qual_type,
                                  const clang::BuiltinType& type) -> TypeExpr {
  clang::ASTContext& ast_context = context.ast_context();
  unsigned width = ast_context.getIntWidth(qual_type);
  bool is_signed = type.isSignedInteger();

  // Check whether the type is `intN_t` or `uintN_t`, and if so, map it to `iN`
  // or `uN` respectively.
  auto int_n_type = GetIntNType(ast_context, width, is_signed);
  if (clang::ASTContext::hasSameType(qual_type, int_n_type)) {
    TypeExpr type_expr =
        MakeIntType(context, context.ints().Add(width), is_signed);
    // Try to make sure integer types of 32 or 64 bits are complete so we can
    // check against them when deciding whether we need to generate a thunk.
    if (width == 32 || width == 64) {
      SemIR::TypeId type_id = type_expr.type_id;
      if (!context.types().IsComplete(type_id)) {
        TryToCompleteType(context, type_id, loc_id);
      }
    }
    return type_expr;
  }

  // Handle special cases for types that don't map to `iN` or `uN`.
  switch (type.getKind()) {
    case clang::BuiltinType::Char_S:
    case clang::BuiltinType::Char_U:
      return ExprAsType(context, Parse::NodeId::None,
                        MakeCharTypeLiteral(context, Parse::NodeId::None));
    case clang::BuiltinType::Long:
      if (width == 32) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::Long32);
      }
      if (width == 64) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::Long64);
      }
      break;
    case clang::BuiltinType::ULong:
      if (width == 32) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::ULong32);
      }
      if (width == 64) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::ULong64);
      }
      break;
    case clang::BuiltinType::LongLong:
      if (width == 64) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::LongLong64);
      }
      break;
    case clang::BuiltinType::ULongLong:
      if (width == 64) {
        return MakeCppCompatType(context, loc_id, CoreIdentifier::ULongLong64);
      }
      break;
    default:
      break;
  }
  return TypeExpr::None;
}

static auto MapNullptrType(Context& context, SemIR::LocId loc_id) -> TypeExpr {
  return MakeCppCompatType(context, loc_id, CoreIdentifier::NullptrT);
}

// Maps a C++ builtin type to a Carbon type.
// TODO: Support more builtin types.
static auto MapBuiltinType(Context& context, SemIR::LocId loc_id,
                           clang::QualType qual_type,
                           const clang::BuiltinType& type) -> TypeExpr {
  clang::ASTContext& ast_context = context.ast_context();
  if (type.isBooleanType()) {
    CARBON_CHECK(ast_context.hasSameType(qual_type, ast_context.BoolTy));
    return ExprAsType(context, Parse::NodeId::None,
                      context.types().GetTypeInstId(GetSingletonType(
                          context, SemIR::BoolType::TypeInstId)));
  }
  if (type.isInteger()) {
    return MapBuiltinIntegerType(context, loc_id, qual_type, type);
  }
  if (type.isFloatingPoint()) {
    if (type.isFloat16Type() || type.isFloat32Type() || type.isDoubleType() ||
        type.isFloat128Type()) {
      return ExprAsType(
          context, Parse::NodeId::None,
          MakeFloatTypeLiteral(
              context, Parse::NodeId::None,
              context.ints().Add(ast_context.getTypeSize(qual_type))));
    }
    // TODO: Handle floating-point types that map to named aliases.
  } else if (type.isVoidType()) {
    return MakeCppCompatType(context, loc_id, CoreIdentifier::VoidBase);
  } else if (type.isNullPtrType()) {
    return MapNullptrType(context, loc_id);
  }

  return TypeExpr::None;
}

// Returns whether the type `element_type_inst_id` satisfies the bound of
// `Core.Slice`'s element parameter (`T: Copy & Destroy`, slice.carbon), without
// diagnosing the bound. (Finding the witness for a C++ element may still
// require a complete type and diagnose that, as any `Copy` lookup does.) The
// bound is read from `Slice`'s own generic binding so that it cannot drift
// from the prelude. An element that fails it -- a Carbon class with no `Copy`
// impl, say -- leaves `std::span<T>` an ordinary class import rather than
// diagnosing at the header's `span` declaration; a C++ element whose copy
// constructor is deleted does NOT fail it (the deleted decl is imported as the
// `Copy` witness), so such a `std::span<T>` maps to a `Core.Slice(T)` whose
// element copies fail at the use site.
static auto SliceElementSatisfiesBound(Context& context, SemIR::LocId loc_id,
                                       SemIR::InstId element_type_inst_id)
    -> bool {
  auto slice_inst_id = LookupNameInCore(context, loc_id, CoreIdentifier::Slice);
  auto generic_class_type =
      context.types().TryGetAs<SemIR::ParameterizedClassType>(
          context.insts().Get(slice_inst_id).type_id());
  if (!generic_class_type) {
    return false;
  }
  const auto& generic = context.generics().Get(
      context.classes().Get(generic_class_type->class_id).generic_id);
  auto bindings = context.inst_blocks().GetOrEmpty(generic.bindings_id);
  if (bindings.size() != 1) {
    return false;
  }
  auto bound_type_id = context.insts().Get(bindings[0]).type_id();
  return TryConvertToValueOfType(context, loc_id, element_type_inst_id,
                                 bound_type_id) != SemIR::ErrorInst::InstId;
}

// Returns the type `Core.Slice(T)`, where `T` is described by
// `element_type_inst_id`. The shape of `MakeOptionalType` below.
static auto MakeSliceType(Context& context, SemIR::LocId loc_id,
                          SemIR::InstId element_type_inst_id) -> TypeExpr {
  auto fn_inst_id = LookupNameInCore(context, loc_id, CoreIdentifier::Slice);
  auto call_id =
      PerformCall(context, loc_id, fn_inst_id, {element_type_inst_id});
  return ExprAsType(context, loc_id, call_id);
}

// Determines whether `record_decl` is a C++ class with a non-wrapper custom
// mapping into Carbon, and if so, returns the corresponding Carbon type.
// Wrapper custom mappings such as `std::span<T>` are unwrapped iteratively by
// `MapType` instead.
static auto LookupCustomRecordType(Context& context,
                                   const clang::CXXRecordDecl* record_decl)
    -> TypeExpr {
  auto mapping = GetCustomCppTypeMapping(record_decl);
  switch (mapping.kind) {
    case CustomCppTypeMapping::None:
    case CustomCppTypeMapping::Span:
      return TypeExpr::None;

    case CustomCppTypeMapping::Str:
      return MakeStringType(
          context,
          AddImportIRInst(context.sem_ir(), record_decl->getLocation()));
  }
}

// Finishes mapping a dynamic-extent `std::span<T>` record once its element
// type has been mapped. Maps to `Core.Slice(T')` when the element maps and
// satisfies `Core.Slice`'s bound (`Copy & Destroy`); otherwise falls back to
// importing the specialization as an ordinary class.
static auto MapSpanType(Context& context, clang::CXXRecordDecl* record_decl,
                        TypeExpr element) -> TypeExpr {
  auto key = SemIR::ClangDeclKey(record_decl);
  auto loc_id = AddImportIRInst(context.sem_ir(), record_decl->getLocation());
  bool satisfies_bound =
      element.inst_id.has_value() &&
      SliceElementSatisfiesBound(context, loc_id, element.inst_id);
  // Checking `SliceElementSatisfiesBound` may complete the element class and
  // re-entrantly import this `std::span<T>` specialization (for example, a
  // self-referential class holding a `std::span<Self>` field). Reuse that
  // mapping rather than inserting a second distinct inst under the same key.
  if (SemIR::InstId existing_inst_id = LookupClangDeclInstId(context, key);
      existing_inst_id.has_value()) {
    SemIR::TypeInstId record_type_inst_id =
        context.types().GetAsTypeInstId(existing_inst_id);
    return {
        .inst_id = record_type_inst_id,
        .type_id = context.types().GetTypeIdForTypeInstId(record_type_inst_id)};
  }
  if (satisfies_bound) {
    auto slice_type = MakeSliceType(context, loc_id, element.inst_id);
    if (slice_type.inst_id.has_value()) {
      context.clang_decls().Add(
          {.key = key, .inst_id = slice_type.inst_id, .is_imported = true});
      return slice_type;
    }
  }

  SemIR::InstId tag_inst_id = ImportTagDecl(context, record_decl);
  SemIR::TypeInstId record_type_inst_id =
      context.types().GetAsTypeInstId(tag_inst_id);
  return {
      .inst_id = record_type_inst_id,
      .type_id = context.types().GetTypeIdForTypeInstId(record_type_inst_id)};
}

// Maps a C++ tag type (class, struct, union, enum) to a Carbon type.
static auto MapTagType(Context& context, const clang::TagType& type)
    -> TypeExpr {
  auto* tag_decl = type.getDecl();
  CARBON_CHECK(tag_decl);

  // Check if the declaration is already mapped.
  auto key = SemIR::ClangDeclKey(tag_decl);
  SemIR::InstId tag_inst_id = LookupClangDeclInstId(context, key);
  if (!tag_inst_id.has_value()) {
    if (auto* record_decl = dyn_cast<clang::CXXRecordDecl>(tag_decl)) {
      auto custom_type = LookupCustomRecordType(context, record_decl);
      if (custom_type.inst_id.has_value()) {
        context.clang_decls().Add(
            {.key = key, .inst_id = custom_type.inst_id, .is_imported = true});
        return custom_type;
      }
    }

    tag_inst_id = ImportTagDecl(context, tag_decl);
  }
  SemIR::TypeInstId record_type_inst_id =
      context.types().GetAsTypeInstId(tag_inst_id);
  return {
      // TODO: inst_id's location should be the location of the usage, not
      // the location of the type definition. Possibly we should synthesize a
      // NameRef inst, to match how this would work in Carbon code.
      .inst_id = record_type_inst_id,
      .type_id = context.types().GetTypeIdForTypeInstId(record_type_inst_id)};
}

static auto MapFunctionPointerType(Context& context, SemIR::LocId /*loc_id*/,
                                   clang::QualType type) -> TypeExpr {
  CARBON_CHECK(type->isFunctionPointerType() ||
               type->isMemberFunctionPointerType());

  auto clang_type_id = context.clang_function_pointer_types().Lookup(
      type.getCanonicalType().getTypePtr());
  CARBON_CHECK(clang_type_id.has_value());

  // TODO: wrap the pointer type in `Optional` unless it was marked
  // non-nullable.
  return TypeExpr::ForUnsugared(
      context, GetCppFunctionPointerType(context, clang_type_id));
}

// Maps a C++ type that is not a wrapper type such as a pointer to a Carbon
// type.
// TODO: Support more types.
static auto MapNonWrapperType(Context& context, SemIR::LocId loc_id,
                              clang::QualType type) -> TypeExpr {
  if (const auto* builtin_type = type->getAs<clang::BuiltinType>()) {
    return MapBuiltinType(context, loc_id, type, *builtin_type);
  }

  if (const auto* tag_type = type->getAs<clang::TagType>()) {
    return MapTagType(context, *tag_type);
  }

  if (type->isFunctionPointerType() || type->isMemberFunctionPointerType()) {
    return MapFunctionPointerType(context, loc_id, type);
  }

  CARBON_CHECK(!type.hasQualifiers() && !type->isPointerType(),
               "Should not see wrapper types here");

  return TypeExpr::None;
}

// Maps a qualified C++ type to a Carbon type.
static auto MapQualifiedType(Context& context, clang::QualType type,
                             TypeExpr type_expr) -> TypeExpr {
  auto quals = type.getQualifiers();

  if (quals.hasConst()) {
    auto type_id = GetConstType(context, type_expr.inst_id);
    type_expr = TypeExpr::ForUnsugared(context, type_id);
    quals.removeConst();
  }

  // TODO: Support other qualifiers.
  if (!quals.empty()) {
    return TypeExpr::None;
  }

  return type_expr;
}

// Returns true if the type has the `_Nonnull` attribute.
static auto IsClangTypeNonNull(clang::QualType type) -> bool {
  auto nullability = type->getNullability();
  return nullability.has_value() &&
         *nullability == clang::NullabilityKind::NonNull;
}

// Like `clang::QualType::getUnqualifiedType()`, retrieves the unqualified
// variant of the given type, but preserves `_Nonnull`. The qualifiers of an
// array type are those of its elements, so they are removed there.
static auto ClangGetUnqualifiedTypePreserveNonNull(
    Context& context, clang::QualType original_type) -> clang::QualType {
  auto& ast_context = context.ast_context();
  llvm::SmallVector<const clang::ConstantArrayType*> array_types;
  while (const auto* array_type =
             ast_context.getAsConstantArrayType(original_type)) {
    array_types.push_back(array_type);
    original_type = array_type->getElementType();
  }

  clang::QualType type = ast_context.getUnqualifiedArrayType(original_type);
  // Preserve non-nullability.
  if (IsClangTypeNonNull(original_type) && !IsClangTypeNonNull(type)) {
    type = ast_context.getAttributedType(clang::NullabilityKind::NonNull, type,
                                         type);
  }

  for (const auto* array_type : llvm::reverse(array_types)) {
    type = ast_context.getConstantArrayType(
        type, array_type->getSize(), array_type->getSizeExpr(),
        array_type->getSizeModifier(), /*IndexTypeQuals=*/0);
  }
  return type;
}

// Returns the type `Core.Optional(T)`, where  `T` is described by
// `inner_type_inst_id`.
static auto MakeOptionalType(Context& context, SemIR::LocId loc_id,
                             SemIR::InstId inner_type_inst_id) -> TypeExpr {
  auto fn_inst_id = LookupNameInCore(context, loc_id, CoreIdentifier::Optional);
  auto call_id = PerformCall(context, loc_id, fn_inst_id, {inner_type_inst_id});
  return ExprAsType(context, loc_id, call_id);
}

// Maps a C++ object pointer type to a Carbon pointer type.
static auto MapObjectPointerType(Context& context, SemIR::LocId loc_id,
                                 clang::QualType type,
                                 TypeExpr pointee_type_expr) -> TypeExpr {
  CARBON_CHECK(type->isObjectPointerType());

  bool optional =
      !IsClangTypeNonNull(type) &&
      // If the type was produced by C++ template substitution, then we assume
      // it was deduced from a Carbon pointer type, so it's non-null.
      !type->getAs<clang::SubstTemplateTypeParmType>();

  TypeExpr pointer_type_expr = TypeExpr::ForUnsugared(
      context, GetPointerType(context, pointee_type_expr.inst_id));
  if (optional) {
    pointer_type_expr =
        MakeOptionalType(context, loc_id, pointer_type_expr.inst_id);
  }
  return pointer_type_expr;
}

// Maps a C++ reference type to a Carbon type. We map all references to
// pointers for now. Note that when mapping function parameters and return
// types, a different rule is used; see MapParameterType for details.
// TODO: Revisit this and decide what we really want to do here.
static auto MapReferenceType(Context& context, clang::QualType type,
                             TypeExpr referenced_type_expr) -> TypeExpr {
  CARBON_CHECK(type->isReferenceType());
  SemIR::TypeId pointer_type_id =
      GetPointerType(context, referenced_type_expr.inst_id);
  pointer_type_id =
      GetConstType(context, context.types().GetTypeInstId(pointer_type_id));
  return TypeExpr::ForUnsugared(context, pointer_type_id);
}

// Maps a C++ array type to a Carbon array type, `Core.Array(T, N)`.
static auto MapArrayType(Context& context, SemIR::LocId loc_id,
                         const clang::ArrayType* array_type,
                         TypeExpr element_type_expr) -> TypeExpr {
  if (const auto* constant_array_type =
          llvm::dyn_cast<clang::ConstantArrayType>(array_type)) {
    auto bound_const_id = TryEvalInst(
        context,
        SemIR::IntValue{.type_id = GetSingletonType(
                            context, SemIR::IntLiteralType::TypeInstId),
                        .int_id = context.ints().AddUnsigned(
                            constant_array_type->getSize())});
    auto bound_inst_id = context.constant_values().GetInstId(bound_const_id);
    return MakeArrayType(context, loc_id, element_type_expr.inst_id,
                         bound_inst_id);
  }

  return TypeExpr::None;
}

// Maps a C++ type to a Carbon type. `type` should not be canonicalized because
// we check for pointer nullability and nullability will be lost by
// canonicalization.
static auto MapType(Context& context, SemIR::LocId loc_id, clang::QualType type)
    -> TypeExpr {
  // Unwrap any type modifiers and wrappers.
  llvm::SmallVector<clang::QualType> wrapper_types;
  while (true) {
    clang::QualType orig_type = type;
    if (type.hasQualifiers()) {
      type = ClangGetUnqualifiedTypePreserveNonNull(context, type);
    } else if (type->isObjectPointerType()) {
      type = type->getPointeeType();
    } else if (type->isReferenceType()) {
      type = type.getNonReferenceType();
    } else if (const auto* array_type = type->getAsArrayTypeUnsafe()) {
      type = array_type->getElementType();
    } else if (const auto* tag_type = type->getAs<clang::TagType>()) {
      if (auto* record_decl =
              dyn_cast<clang::CXXRecordDecl>(tag_type->getDecl());
          record_decl &&
          !LookupClangDeclInstId(context, SemIR::ClangDeclKey(record_decl))
               .has_value()) {
        auto mapping = GetCustomCppTypeMapping(record_decl);
        if (mapping.kind == CustomCppTypeMapping::Span) {
          type = mapping.element_type;
          wrapper_types.push_back(orig_type);
          continue;
        }
      }
      break;
    } else {
      break;
    }
    wrapper_types.push_back(orig_type);
  }

  auto mapped = MapNonWrapperType(context, loc_id, type);

  for (auto wrapper : llvm::reverse(wrapper_types)) {
    if (mapped.type_id == SemIR::ErrorInst::TypeId) {
      break;
    }

    if (!wrapper.hasQualifiers() && !wrapper->isObjectPointerType() &&
        !wrapper->isReferenceType() && !wrapper->getAsArrayTypeUnsafe()) {
      auto* record_decl = cast<clang::CXXRecordDecl>(
          wrapper->getAs<clang::TagType>()->getDecl());
      mapped = MapSpanType(context, record_decl, mapped);
      continue;
    }

    if (!mapped.inst_id.has_value()) {
      continue;
    }

    if (wrapper.hasQualifiers()) {
      mapped = MapQualifiedType(context, wrapper, mapped);
    } else if (wrapper->isObjectPointerType()) {
      mapped = MapObjectPointerType(context, loc_id, wrapper, mapped);
    } else if (wrapper->isReferenceType()) {
      mapped = MapReferenceType(context, wrapper, mapped);
    } else if (const auto* array_type = wrapper->getAsArrayTypeUnsafe()) {
      mapped = MapArrayType(context, loc_id, array_type, mapped);
    } else {
      CARBON_FATAL("Unexpected wrapper type {0}", wrapper.getAsString());
    }
  }

  return mapped;
}

namespace {
// Information about how to map a C++ parameter type into Carbon.
struct ParameterTypeInfo {
  // The type to use for the Carbon parameter.
  TypeExpr type;
  ParamPatternKind kind;
};
}  // namespace

// Maps a C++ parameter passing mode to a Carbon pattern kind.
static auto GetParamPatternKindForPassingMode(
    SemIR::ClangDeclSignature::PassingMode mode) -> ParamPatternKind {
  switch (mode) {
    case SemIR::ClangDeclSignature::PassingMode::ByValue:
      return ParamPatternKind::Value;
    case SemIR::ClangDeclSignature::PassingMode::ByVar:
      return ParamPatternKind::Var;
    case SemIR::ClangDeclSignature::PassingMode::ByRef:
      return ParamPatternKind::Ref;
  }
}

// Given the type of a C++ function parameter, returns information about the
// type to use for the corresponding Carbon parameter.
//
// Note that if the parameter has a type for which `IsSimpleAbiType` returns
// true, we must produce a parameter type that has the same calling convention
// as the C++ type.
static auto MapParameterType(
    Context& context, SemIR::LocId loc_id, clang::QualType param_type,
    SemIR::ClangDeclSignature::PassingMode passing_mode) -> ParameterTypeInfo {
  if (param_type->isReferenceType()) {
    // TODO: For now, we only remove `const`; any other qualifier will fail when
    // mapping the type.
    auto referenced_type = param_type.getNonReferenceType();
    auto quals = referenced_type.getQualifiers();
    quals.removeConst();
    param_type = context.ast_context().getQualifiedType(
        ClangGetUnqualifiedTypePreserveNonNull(context, referenced_type),
        quals);
  }
  return {.type = MapType(context, loc_id, param_type),
          .kind = GetParamPatternKindForPassingMode(passing_mode)};
}

// Creates a Carbon parameter pattern for a C++ parameter with the given type,
// passing mode, and parameter name. Returns the IDs of the pattern inst and
// the inst representing the parameter type.
static auto MakeParamPattern(
    Context& context, SemIR::LocId loc_id, SemIR::LocId param_loc_id,
    clang::QualType type, SemIR::ClangDeclSignature::PassingMode passing_mode,
    SemIR::NameId name_id) -> std::pair<SemIR::InstId, SemIR::TypeInstId> {
  // Mark the start of a region of insts, needed for the type expression
  // created later with the call of `ConsumeExprRegionForPattern()`.
  BeginExprRegionForPattern(context);

  auto param_info = MapParameterType(context, loc_id, type, passing_mode);
  auto [type_inst_id, type_id] = param_info.type;
  SemIR::ExprRegionId type_expr_region_id =
      ConsumeExprRegionForPattern(context, type_inst_id);

  EndEmptyExprRegionForPattern(context);

  if (!type_id.has_value()) {
    context.TODO(loc_id, llvm::formatv("Unsupported: parameter type: {0}",
                                       type.getAsString()));
    return {SemIR::ErrorInst::InstId, SemIR::ErrorInst::TypeInstId};
  }

  return {AddParamPattern(context, param_loc_id, name_id, type_expr_region_id,
                          type_id, param_info.kind),
          type_inst_id};
}

// Returns a block id for the explicit parameters of the given function
// declaration. If the function declaration has no parameters, it returns
// `SemIR::InstBlockId::Empty`. In the case of an unsupported parameter type, it
// produces an error and returns `SemIR::InstBlockId::None`. `signature`
// specifies how to convert the C++ signature to the Carbon signature.
// TODO: Consider refactoring to extract and reuse more logic from
// `HandleAnyBindingPattern()`.
static auto MakeParamPatternsBlockId(Context& context, SemIR::LocId loc_id,
                                     const CppCalleeFunctionInfo& function_info)
    -> SemIR::InstBlockId {
  // The `self` parameter of a method is the first entry in the explicit
  // parameter list. Build it (if any) first, then the remaining explicit
  // parameters.
  llvm::SmallVector<SemIR::InstId> param_ids;
  llvm::SmallVector<SemIR::InstId> param_type_ids;
  param_ids.reserve(function_info.num_carbon_params());
  param_type_ids.reserve(function_info.num_carbon_params());
  if (function_info.carbon_has_self_param()) {
    // TODO: Use a location associated with the object parameter instead of the
    // location of the function as a whole.
    auto [self_param_pattern_id, _] = MakeParamPattern(
        context, loc_id, function_info.sem_ir_loc,
        function_info.self_param_type,
        function_info.signature->self_passing_mode, SemIR::NameId::SelfValue);
    if (self_param_pattern_id == SemIR::ErrorInst::InstId) {
      return SemIR::InstBlockId::None;
    }
    param_ids.push_back(self_param_pattern_id);
    // We don't push to param_type_ids because the self parameter can't be part
    // of a parameter tuple, which is the only case where we use param_type_ids.
  }
  // The signature parameters always exclude the self parameter, like the callee
  // args, so we can use the callee args offset to index into the signature
  // params.
  for (auto signature_index :
       llvm::seq(function_info.num_callee_params -
                 function_info.callee_arg_to_callee_param_offset())) {
    int callee_index =
        signature_index + function_info.callee_arg_to_callee_param_offset();
    clang::QualType orig_param_type =
        function_info.function_type->getParamType(callee_index);

    // The parameter type is decayed but hasn't necessarily had its qualifiers
    // removed.
    // TODO: The presence of qualifiers here is probably a Clang bug.
    clang::QualType param_type =
        ClangGetUnqualifiedTypePreserveNonNull(context, orig_param_type);

    SemIR::NameId name_id = SemIR::NameId::Underscore;
    if (auto* identifier_info =
            function_info.GetCalleeParamIdentifier(callee_index)) {
      name_id = AddIdentifierName(context, identifier_info->getName());
    }

    SemIR::ImportIRInstId param_loc_id = AddImportIRInst(
        context.sem_ir(), function_info.GetCalleeParamLocation(callee_index));

    // TODO: Add template support.
    auto [pattern_id, type_inst_id] = MakeParamPattern(
        context, loc_id, param_loc_id, param_type,
        function_info.signature->GetPassingMode(signature_index), name_id);
    if (pattern_id == SemIR::ErrorInst::InstId) {
      return SemIR::InstBlockId::None;
    }
    param_ids.push_back(pattern_id);
    param_type_ids.push_back(type_inst_id);
  }

  switch (function_info.signature->kind) {
    case SemIR::ClangDeclSignature::Normal: {
      // Use the converted parameter list as-is.
      break;
    }

    case SemIR::ClangDeclSignature::TuplePattern: {
      // Replace the parameters with a single tuple pattern containing the
      // converted parameter list.
      CARBON_CHECK(!function_info.carbon_has_self_param());
      auto param_block_id = context.inst_blocks().Add(param_ids);
      auto tuple_pattern_type_id =
          GetPatternType(context, GetTupleType(context, param_type_ids));
      SemIR::InstId pattern_id = AddInst(
          context, SemIR::LocIdAndInst::RuntimeVerified(
                       context.sem_ir(), function_info.sem_ir_loc,
                       SemIR::TuplePattern{.type_id = tuple_pattern_type_id,
                                           .elements_id = param_block_id}));
      param_ids = {pattern_id};
      break;
    }
  }

  return context.inst_blocks().Add(param_ids);
}

// Returns the return `TypeExpr` of the given function declaration. In case of
// an unsupported return type, returns `SemIR::ErrorInst::InstId`. Constructors
// are treated as returning a class instance.
// TODO: Support more return types.
static auto GetReturnTypeExpr(Context& context, SemIR::LocId loc_id,
                              const CppCalleeFunctionInfo& function_info)
    -> Context::FormExpr {
  auto make_init_form = [&](SemIR::TypeInstId type_component_inst_id) {
    SemIR::InitForm inst = {.type_id = SemIR::FormType::TypeId,
                            .type_component_inst_id = type_component_inst_id};
    return context.constant_values().GetInstId(TryEvalInst(context, inst));
  };
  auto make_ref_form = [&](SemIR::TypeInstId type_component_inst_id) {
    SemIR::RefForm inst = {.type_id = SemIR::FormType::TypeId,
                           .type_component_inst_id = type_component_inst_id};
    return context.constant_values().GetInstId(TryEvalInst(context, inst));
  };
  clang::QualType orig_ret_type = function_info.function_type->getReturnType();
  if (!orig_ret_type->isVoidType()) {
    bool is_reference = orig_ret_type->isReferenceType();
    if (is_reference) {
      orig_ret_type = orig_ret_type->getPointeeType();
    }
    // TODO: We should eventually map reference returns to non-pointer types
    // here. We should return by `ref` for `T&` return types once `ref` return
    // is implemented.
    auto [orig_type_inst_id, type_id] = MapType(context, loc_id, orig_ret_type);
    if (!orig_type_inst_id.has_value()) {
      context.TODO(loc_id, llvm::formatv("Unsupported: return type: {0}",
                                         orig_ret_type.getAsString()));
      return Context::FormExpr::Error;
    }
    Context::FormExpr result = {
        .form_inst_id = is_reference ? make_ref_form(orig_type_inst_id)
                                     : make_init_form(orig_type_inst_id),
        .type_component_inst_id = orig_type_inst_id,
        .type_component_id = type_id};

    return result;
  }

  auto* ctor =
      dyn_cast_if_present<clang::CXXConstructorDecl>(function_info.decl);
  if (!ctor) {
    // void.
    return {.form_inst_id = SemIR::InstId::None,
            .type_component_inst_id = SemIR::TypeInstId::None,
            .type_component_id = SemIR::TypeId::None};
  }

  // TODO: Make this a `PartialType`.
  SemIR::TypeInstId record_type_inst_id = context.types().GetAsTypeInstId(
      LookupClangDeclInstId(context, SemIR::ClangDeclKey(ctor->getParent())));
  return {.form_inst_id = make_init_form(record_type_inst_id),
          .type_component_inst_id = record_type_inst_id,
          .type_component_id =
              context.types().GetTypeIdForTypeInstId(record_type_inst_id)};
}

// Information about a function's declared return type, corresponding to the
// fields of SemIR::Function with the same names.
struct ReturnInfo {
  SemIR::TypeInstId return_type_inst_id;
  SemIR::InstId return_form_inst_id;
  SemIR::InstId return_pattern_id;
};

// Returns information about the declared return type of the given function
// declaration. In case of an unsupported return type, it produces a diagnostic,
// and the returned return_type_inst_id will be `SemIR::ErrorInst::InstId`.
// Constructors are treated as returning a class instance.
static auto GetReturnInfo(Context& context, SemIR::LocId loc_id,
                          const CppCalleeFunctionInfo& function_info)
    -> ReturnInfo {
  auto [form_inst_id, type_inst_id, type_id] =
      GetReturnTypeExpr(context, loc_id, function_info);
  if (!form_inst_id.has_value()) {
    // void.
    return {.return_type_inst_id = SemIR::TypeInstId::None,
            .return_form_inst_id = SemIR::InstId::None,
            .return_pattern_id = SemIR::InstId::None};
  }
  if (form_inst_id == SemIR::ErrorInst::InstId) {
    return {.return_type_inst_id = SemIR::ErrorInst::TypeInstId,
            .return_form_inst_id = SemIR::ErrorInst::InstId,
            .return_pattern_id = SemIR::InstId::None};
  }
  auto pattern_type_id = GetPatternType(context, type_id);
  clang::SourceLocation return_type_loc;
  if (function_info.decl != nullptr) {
    return_type_loc = function_info.decl->getReturnTypeSourceRange().getBegin();
    if (return_type_loc.isInvalid()) {
      // TODO: While `getReturnTypeSourceRange()` should work, it seems broken
      // for trailing return type. See
      // https://github.com/llvm/llvm-project/issues/162649. Until this is
      // fixed, we fallback to `getTypeSpecStartLoc()`.
      return_type_loc = function_info.decl->getTypeSpecStartLoc();
    }
  }
  SemIR::ImportIRInstId return_type_import_ir_inst_id =
      AddImportIRInst(context.sem_ir(), return_type_loc);
  auto return_pattern_id = SemIR::InstId::None;
  if (auto init_form =
          context.insts().TryGetAs<SemIR::InitForm>(form_inst_id)) {
    auto param_pattern_id = AddInst(
        context, SemIR::LocIdAndInst::RuntimeVerified(
                     context.sem_ir(), return_type_import_ir_inst_id,
                     SemIR::OutParamPattern(
                         {.type_id = pattern_type_id,
                          .pretty_name_id = SemIR::NameId::ReturnSlot})));
    return_pattern_id =
        AddInst(context,
                SemIR::LocIdAndInst::RuntimeVerified(
                    context.sem_ir(), return_type_import_ir_inst_id,
                    SemIR::ReturnSlotPattern({.type_id = pattern_type_id,
                                              .subpattern_id = param_pattern_id,
                                              .type_inst_id = type_inst_id})));
  }
  return {.return_type_inst_id = type_inst_id,
          .return_form_inst_id = form_inst_id,
          .return_pattern_id = return_pattern_id};
}

namespace {
// Represents the insts and inst blocks associated with the parameters and
// returns of a function declaration, corresponding to the fields of
// SemIR::Function with the same names.
struct FunctionSignatureInsts {
  SemIR::InstBlockId implicit_param_patterns_id;
  SemIR::InstBlockId param_patterns_id;
  SemIR::TypeInstId return_type_inst_id;
  SemIR::InstId return_form_inst_id;
  SemIR::InstId return_pattern_id;
  SemIR::InstBlockId call_param_patterns_id;
  SemIR::InstBlockId call_params_id;
  SemIR::Function::CallParamIndexRanges param_ranges;
};
}  // namespace

// Creates the insts and inst blocks that represent the parameters and returns
// of the given C++ function's Carbon counterpart, including emitting a callee
// pattern match to create the `Call` parameters, and returns a
// FunctionSignatureInsts containing the results. Produces a diagnostic and
// returns `std::nullopt` if the function declaration has an unsupported
// parameter type. `signature` specifies how to convert the C++ function
// signature to the Carbon function signature.
static auto CreateFunctionSignatureInsts(
    Context& context, SemIR::LocId loc_id,
    const CppCalleeFunctionInfo& function_info)
    -> std::optional<FunctionSignatureInsts> {
  context.full_pattern_stack().StartExplicitParamList();
  auto param_patterns_id =
      MakeParamPatternsBlockId(context, loc_id, function_info);
  if (!param_patterns_id.has_value()) {
    return std::nullopt;
  }
  context.full_pattern_stack().EndExplicitParamList();

  auto [return_type_inst_id, return_form_inst_id, return_pattern_id] =
      GetReturnInfo(context, loc_id, function_info);
  if (return_type_inst_id == SemIR::ErrorInst::TypeInstId) {
    return std::nullopt;
  }

  // C++ functions have no implicit parameters. Use `None` rather than an empty
  // block so that the signature matches a Carbon function with no implicit
  // parameter list.
  auto match_results =
      CalleePatternMatch(context, loc_id, SemIR::InstBlockId::None,
                         param_patterns_id, return_pattern_id);

  return {{.implicit_param_patterns_id = SemIR::InstBlockId::None,
           .param_patterns_id = param_patterns_id,
           .return_type_inst_id = return_type_inst_id,
           .return_form_inst_id = return_form_inst_id,
           .return_pattern_id = return_pattern_id,
           .call_param_patterns_id = match_results.call_param_patterns_id,
           .call_params_id = match_results.call_params_id,
           .param_ranges = match_results.param_ranges}};
}

// Returns the Carbon function name for the given function.
static auto GetFunctionName(Context& context,
                            const CppCalleeFunctionInfo& function_info)
    -> SemIR::NameId {
  clang::DeclarationName decl_name = function_info.decl_name;
  switch (decl_name.getNameKind()) {
    case clang::DeclarationName::CXXConstructorName: {
      auto key = SemIR::ClangDeclKey(
          cast<clang::CXXConstructorDecl>(function_info.decl)->getParent());
      return context.classes()
          .Get(context.insts()
                   .GetAs<SemIR::ClassDecl>(LookupClangDeclInstId(context, key))
                   .class_id)
          .name_id;
    }

    case clang::DeclarationName::CXXDestructorName: {
      return SemIR::NameId::CppDestructor;
    }

    case clang::DeclarationName::CXXOperatorName:
    case clang::DeclarationName::CXXConversionFunctionName: {
      return SemIR::NameId::CppOperator;
    }

    default: {
      CARBON_CHECK(decl_name.isIdentifier());
      return AddIdentifierName(context,
                               decl_name.getAsIdentifierInfo()->getName());
    }
  }
}

// Creates a `FunctionDecl` and a `Function` that represents the given C++
// callee in Carbon, but does not create an ABI thunk for it, or add it to
// clang_decls. Returns the ID of the `FunctionDecl`, or `std::nullopt` on
// failure.
//
// The given callee is assumed to:
// * Have not been imported before.
// * Be of supported type (ignoring parameters).
static auto ImportFunction(Context& context, SemIR::LocId loc_id,
                           const CppCalleeFunctionInfo& function_info)
    -> std::optional<SemIR::InstId> {
  StartFunctionSignature(context);

  auto function_params_insts =
      CreateFunctionSignatureInsts(context, loc_id, function_info);

  auto [pattern_block_id, decl_block_id] =
      FinishFunctionSignature(context, /*check_unused=*/false);

  if (!function_params_insts.has_value()) {
    return std::nullopt;
  }

  auto virtual_modifier = SemIR::Function::VirtualModifier::None;
  int32_t virtual_index = -1;
  if (auto* method_decl =
          dyn_cast_if_present<clang::CXXMethodDecl>(function_info.decl)) {
    if (method_decl->isPureVirtual()) {
      virtual_modifier = SemIR::Function::VirtualModifier::Abstract;
    } else if (method_decl->size_overridden_methods()) {
      virtual_modifier = SemIR::Function::VirtualModifier::Override;
    } else if (method_decl->isVirtual()) {
      virtual_modifier = SemIR::Function::VirtualModifier::Virtual;
    }
    if (virtual_modifier != SemIR::Function::VirtualModifier::None) {
      // TODO: Add support for Microsoft/non-Itanium vtables.
      clang::GlobalDecl decl;
      if (auto* dtor_decl = dyn_cast<clang::CXXDestructorDecl>(method_decl)) {
        // TODO: Do we want the index of the complete or base destructor?
        decl = clang::GlobalDecl(dtor_decl, clang::Dtor_Complete);
      } else {
        decl = clang::GlobalDecl(method_decl);
      }
      virtual_index = dyn_cast<clang::ItaniumVTableContext>(
                          context.ast_context().getVTableContext())
                          ->getMethodVTableIndex(decl);
    }
  }

  SemIR::FunctionFields::EvaluationMode evaluation_mode =
      SemIR::FunctionFields::EvaluationMode::None;
  if (function_info.decl != nullptr) {
    if (function_info.decl->isConsteval()) {
      evaluation_mode = SemIR::FunctionFields::EvaluationMode::MustEval;
    } else if (function_info.decl->isConstexpr()) {
      evaluation_mode = SemIR::FunctionFields::EvaluationMode::Eval;
    }
  }

  auto [decl_id, function_id] = MakeFunctionDecl(
      context, function_info.sem_ir_loc, decl_block_id, /*build_generic=*/false,
      /*is_definition=*/false,
      SemIR::Function{
          {
              .name_id = GetFunctionName(context, function_info),
              .parent_scope_id =
                  GetParentNameScopeId(context, function_info.decl),
              .generic_id = SemIR::GenericId::None,
              .first_param_node_id = Parse::NodeId::None,
              .last_param_node_id = Parse::NodeId::None,
              .pattern_block_id = pattern_block_id,
              .implicit_param_patterns_id =
                  function_params_insts->implicit_param_patterns_id,
              .param_patterns_id = function_params_insts->param_patterns_id,
              .is_extern = false,
              .extern_library_id = SemIR::LibraryNameId::None,
              .non_owning_decl_id = SemIR::InstId::None,
              // Set by `MakeFunctionDecl`.
              .first_owning_decl_id = SemIR::InstId::None,
              .return_specifier_node_id = Parse::NodeId::None,
          },
          {
              .call_param_patterns_id =
                  function_params_insts->call_param_patterns_id,
              .call_params_id = function_params_insts->call_params_id,
              .call_param_ranges = function_params_insts->param_ranges,
              .return_type_inst_id = function_params_insts->return_type_inst_id,
              .return_form_inst_id = function_params_insts->return_form_inst_id,
              .return_pattern_id = function_params_insts->return_pattern_id,
              .virtual_modifier = virtual_modifier,
              .virtual_index = virtual_index,
              .evaluation_mode = evaluation_mode,
              .self_param_id = FindSelfPattern(
                  context, function_params_insts->param_patterns_id),
          }});
  context.imports().push_back(decl_id);
  return decl_id;
}

// Given a C++ callee and its imported Carbon function (as produced by
// `ImportFunction`), this builds a simple-ABI thunk that invokes the callee,
// and defines the imported function as calling it.
static auto DefineAsThunkCall(Context& context, SemIR::LocId loc_id,
                              const CppCalleeFunctionInfo& callee_info,
                              SemIR::Function& function) -> void {
  clang::FunctionDecl* thunk_clang_decl = BuildCppThunk(context, callee_info);
  if (thunk_clang_decl == nullptr) {
    return;
  }
  SemIR::ClangDeclSignature thunk_signature;
  thunk_signature.kind = SemIR::ClangDeclSignature::Normal;
  thunk_signature.num_params =
      static_cast<int32_t>(thunk_clang_decl->getNumParams());
  thunk_signature.passing_modes.assign(
      thunk_signature.num_params,
      SemIR::ClangDeclSignature::PassingMode::ByValue);
  SemIR::ClangDeclSignatureId thunk_signature_id =
      context.clang_decl_signatures().Add(std::move(thunk_signature));

  CppCalleeFunctionInfo thunk_callee_info(context, thunk_clang_decl,
                                          thunk_signature_id);
  auto thunk_decl_id = ImportFunction(context, loc_id, thunk_callee_info);
  if (thunk_decl_id == std::nullopt) {
    return;
  }
  context.clang_decls().Add({.key = SemIR::ClangDeclKey::ForFunctionDecl(
                                 thunk_clang_decl, thunk_signature_id),
                             .inst_id = *thunk_decl_id,
                             .is_imported = true});
  auto thunk_function_id =
      context.insts().GetAs<SemIR::FunctionDecl>(*thunk_decl_id).function_id;
  auto& thunk_function = context.functions().Get(thunk_function_id);
  thunk_function.SetCppThunk(
      context.thunks().Add({.callee_id = function.first_owning_decl_id}));
  function.SetHasCppThunk(*thunk_decl_id);
}

// Imports a C++ function, returning a corresponding Carbon function.
// `signature` specifies how to convert the C++ function signature to the Carbon
// function signature. `signature.num_params` may be less than the number of
// parameters that the C++ function has if default arguments are available for
// the trailing parameters.
auto NoteInCppThunk(DiagnosticBuilder& builder, SemIR::LocId loc_id) -> void {
  CARBON_DIAGNOSTIC_LABEL(InCppThunk, "in thunk for C++ function used here");
  builder.Attach(loc_id, InCppThunk);
}

auto ImportCppThunkFunctionDecl(Context& context, SemIR::LocId loc_id,
                                clang::FunctionDecl* thunk_clang_decl,
                                SemIR::ClangDeclSignatureId signature_id)
    -> std::optional<SemIR::FunctionId> {
  // The same bare import `DefineAsThunkCall` gives the fenced thunk.
  CppCalleeFunctionInfo thunk_callee_info(context, thunk_clang_decl,
                                          signature_id);
  auto thunk_decl_id = ImportFunction(context, loc_id, thunk_callee_info);
  if (thunk_decl_id == std::nullopt) {
    return std::nullopt;
  }
  context.clang_decls().Add({.key = SemIR::ClangDeclKey::ForFunctionDecl(
                                 thunk_clang_decl, signature_id),
                             .inst_id = *thunk_decl_id,
                             .is_imported = true});
  return context.insts().GetAs<SemIR::FunctionDecl>(*thunk_decl_id).function_id;
}

static auto ImportFunctionDecl(Context& context, SemIR::LocId loc_id,
                               clang::FunctionDecl* clang_decl,
                               SemIR::ClangDeclSignatureId signature_id)
    -> SemIR::InstId {
  auto key = SemIR::ClangDeclKey::ForFunctionDecl(clang_decl, signature_id);

  // Check if the declaration is already mapped.
  if (SemIR::InstId existing_inst_id = LookupClangDeclInstId(context, key);
      existing_inst_id.has_value()) {
    return existing_inst_id;
  }

  if (clang_decl->isVariadic()) {
    context.TODO(loc_id, "Unsupported: Variadic function");
    MarkFailedDecl(context, key);
    return SemIR::ErrorInst::InstId;
  }

  if (clang_decl->getTemplatedKind() ==
      clang::FunctionDecl::TK_FunctionTemplate) {
    context.TODO(loc_id, "Unsupported: Template function");
    MarkFailedDecl(context, key);
    return SemIR::ErrorInst::InstId;
  }

  CARBON_CHECK(clang_decl->getFunctionType()->isFunctionProtoType(),
               "Not Prototype function (non-C++ code)");
  CppCalleeFunctionInfo callee_info(context, clang_decl, key.signature_id);
  auto function_decl_id = ImportFunction(context, loc_id, callee_info);
  if (!function_decl_id) {
    MarkFailedDecl(context, key);
    return SemIR::ErrorInst::InstId;
  }
  context.clang_decls().Add(
      {.key = key, .inst_id = *function_decl_id, .is_imported = true});

  auto function_id =
      context.insts().GetAs<SemIR::FunctionDecl>(*function_decl_id).function_id;
  SemIR::Function& imported_function = context.functions().Get(function_id);
  if (IsCppThunkRequired(context, callee_info)) {
    Diagnostics::ContextScope diagnostic_context(
        &context.emitter(),
        [&](auto& builder) { NoteInCppThunk(builder, loc_id); });
    DefineAsThunkCall(context, loc_id, callee_info, imported_function);
    // A potentially-throwing callee must not fall back to an unfenced
    // direct call
    // (docs/design/error_handling.md#the-fenced-boundary-terminate-semantics),
    // so a failed fence-thunk build is an error, not a fallback.
    //
    // Reachability: for a fence-only thunk (callee otherwise thunk-exempt),
    // no reachable failure is known and this branch is defense-in-depth.
    // `BuildCppThunk` fails only when `BuildThunkBody` (thunk.cpp) produces
    // an invalid body, and each failure return there is excluded for
    // fence-only shapes: constructors always need an ABI thunk (their
    // effective return type is the class type, never a simple ABI type), the
    // member-callee path builds its `MemberExpr` with an explicit public
    // access pair, and otherwise the body is an argument-type-exact call
    // (each thunk parameter type equals the callee's simple ABI parameter
    // type per `GetThunkParameterType`), so Sema performs only identity
    // conversions on a callee this import already accepted: unsupported
    // parameter/object/return types failed `ImportFunction` above, variadic
    // and template callees were rejected earlier in this function, and
    // deleted callees are diagnosed during overload resolution before import
    // (overload_resolution.cpp). Importing the thunk itself reuses those
    // same already-accepted types. A callee that also needs an ABI thunk can
    // still hit the pre-existing ABI-thunk build failures; those now surface
    // here (previously a silent unthunked fallback). Concrete reachable
    // shape (fail_fence_thunk_unbuildable.carbon): a by-value parameter of a
    // class with deleted copy and move constructors — the thunk body
    // forwards the parameter through a deref-of-pointer lvalue (ByValue) or
    // an xvalue cast (ByVar), and either initialization needs a constructor
    // the class deletes, while decl import checks only type mappability.
    // Shapes attempted and excluded: non-simple return types (the placement
    // `new (ret) T(call())` parens-init is guaranteed elision, no copy
    // needed); member callees (explicit public `DeclAccessPair` bypasses
    // access control); classes with a deleted move constructor but an
    // explicitly defaulted/provided copy constructor (the ByValue lvalue
    // copy still succeeds; note a user-declared move ctor deletes the
    // IMPLICIT copy ctor, so this exclusion needs the copy ctor spelled).
    if (!imported_function.cpp_thunk_decl_id().has_value() &&
        IsCppThunkFenceRequired(context, clang_decl)) {
      context.TODO(loc_id,
                   "Unsupported: fenced thunk for potentially-throwing C++ "
                   "function could not be built");
    }
  } else {
    // Inform Clang that the function has been referenced. This will trigger
    // instantiation if needed.
    context.clang_sema().MarkFunctionReferenced(GetCppLocation(context, loc_id),
                                                clang_decl);

    // If the function is trivial, mark it as being a builtin if possible.
    if (clang_decl->isTrivial()) {
      // Trivial destructors map to a "no_op" builtin.
      if (isa<clang::CXXDestructorDecl>(clang_decl)) {
        imported_function.SetBuiltinFunction(SemIR::BuiltinFunctionKind::NoOp);
      }
      // TODO: Should we model a trivial default constructor as performing
      // value-initialization (zero-initializing all fields) or
      // default-initialization (leaving fields uniniitalized)? Either way we
      // could model that effect as a builtin.
      // TODO: Add a builtin to model trivial copies.
    }
  }

  return *function_decl_id;
}

// Imports a C++ function pointer type, and prepares to import its `__invoke`
// function. The function itself must be imported separately with
// `ImportFunctionPointerInvoke` when it's called, because that requires the
// types in the signature to be complete.
static auto ImportFunctionPointer(Context& context,
                                  const clang::Type* pointer_type)
    -> SemIR::InstId {
  CARBON_CHECK(pointer_type->isFunctionPointerType() ||
               pointer_type->isMemberFunctionPointerType());
  // Allocate an ID for the function pointer type and return it.
  pointer_type = clang::QualType(pointer_type, /*Quals=*/0)
                     .getCanonicalType()
                     .getTypePtr();
  auto clang_type_id =
      context.clang_function_pointer_types().Lookup(pointer_type);
  if (!clang_type_id.has_value()) {
    clang_type_id = context.clang_function_pointer_types().Add(
        {.clang_type = pointer_type,
         .decl_id = SemIR::InstId::None,
         .function_id = SemIR::FunctionId::None});
  }
  return context.types().GetTypeInstId(
      GetCppFunctionPointerType(context, clang_type_id));
}

auto ImportFunctionPointerInvoke(
    Context& context, SemIR::LocId loc_id,
    SemIR::ClangFunctionPointerTypeId clang_type_id)
    -> SemIR::ClangFunctionPointerTypeInfo {
  const auto& info = context.clang_function_pointer_types().Get(clang_type_id);
  if (info.decl_id.has_value()) {
    return info;
  }
  if (info.clang_type->isMemberFunctionPointerType()) {
    context.TODO(loc_id,
                 "invoking a C++ member function pointer is unsupported");
  }
  Diagnostics::ContextScope diagnostic_context(
      &context.emitter(), [&](auto& builder) {
        CARBON_DIAGNOSTIC_LABEL(
            InCppFunctionPointerThunk,
            "in thunk for C++ function pointer type used here");
        builder.Attach(loc_id, InCppFunctionPointerThunk);
      });

  CppCalleeFunctionInfo callee_info(context, info.clang_type);
  SemIR::ClangFunctionPointerTypeInfo result = {
      .clang_type = info.clang_type,
      .decl_id = SemIR::ErrorInst::InstId,
      .function_id = SemIR::FunctionId::None};
  auto function_decl_id = ImportFunction(context, loc_id, callee_info);
  if (function_decl_id.has_value()) {
    result.decl_id = *function_decl_id;
    result.function_id = context.insts()
                             .GetAs<SemIR::FunctionDecl>(*function_decl_id)
                             .function_id;
    auto& invoke_function = context.functions().Get(result.function_id);
    DefineAsThunkCall(context, loc_id, callee_info, invoke_function);
    // The pointer's `__invoke` is fenced through its thunk
    // (`CreateThunkFunctionDecl`'s `noexcept` spec and `BuildThunkBody`'s
    // boundary wrap key on `callee_info.function_type`, with no declaration).
    // Lowering calls the pointer DIRECTLY when the thunk is absent
    // (lower/handle_call.cpp, `CppFunctionPointerThunk`), which for a
    // potentially-throwing pointer type would be the unfenced call the design
    // forbids — so, as for a declared callee, a failed fence-thunk build is
    // an error, never a fallback. The error is the TODO itself: nothing is
    // lowered after it, so the imported `__invoke` is kept rather than
    // replaced by `ErrorInst`, and the call site's own diagnosis of the
    // shape that made the thunk unbuildable still runs (upstream's
    // `IncompleteTypeInFunctionReturnType` for a pointer returning an
    // incomplete class, function_ptr.carbon `fail_use_forward_decl`;
    // `CallArgCountMismatch` after the member-pointer TODO above,
    // method_ptr.carbon `fail_todo_call_method_ptr`). Both shapes fail
    // upstream's thunk build the same way (the same Clang error is in its
    // goldens), so no fenced thunk is lost here; the TODO only replaces
    // upstream's silent fallback.
    if (!invoke_function.cpp_thunk_decl_id().has_value() &&
        IsCppThunkFenceRequired(context, callee_info.function_type,
                                /*decl_or_null=*/nullptr)) {
      context.TODO(loc_id,
                   "Unsupported: fenced thunk for potentially-throwing C++ "
                   "function pointer could not be built");
    }
  }
  context.clang_function_pointer_types().Update(clang_type_id, result);
  return result;
}

namespace {
// An item to be imported in an import worklist.
// TODO: If worklists ever become particularly large, consider changing this
// to use a `PointerUnion` and/or `PointerIntPair`.
struct ImportItem {
  // A declaration that we want to import.
  ImportKey key;
  // Whether we have added `decl`'s dependencies to the worklist.
  bool added_dependencies;
};
// A worklist of declarations to import.
using ImportWorklist = llvm::SmallVector<ImportItem>;
}  // namespace

// Adds the given declaration to the worklist. As an optimization, does nothing
// if the declaration has already been imported.
static auto PushDecl(Context& context, SemIR::ClangDeclKey decl,
                     ImportWorklist& worklist) -> void {
  if (!IsImported(context, decl)) {
    worklist.push_back({.key = decl, .added_dependencies = false});
  }
}

// Adds the declarations that the given type directly depends on to the
// worklist.
static auto PushType(Context& context, clang::QualType type,
                     ImportWorklist& worklist) -> void {
  while (true) {
    if (type->isFunctionPointerType() || type->isMemberFunctionPointerType()) {
      const clang::Type* type_ptr = type.getCanonicalType().getTypePtr();
      if (!IsImported(context, type_ptr)) {
        worklist.push_back({.key = type_ptr, .added_dependencies = false});
      }
      return;
    }
    if (type->isPointerType() || type->isReferenceType()) {
      type = type->getPointeeType();
    } else if (const clang::ArrayType* array_type =
                   type->getAsArrayTypeUnsafe()) {
      type = array_type->getElementType();
    } else {
      break;
    }
  }

  if (const auto* tag_type = type->getAs<clang::TagType>()) {
    PushDecl(context, SemIR::ClangDeclKey(tag_type->getDecl()), worklist);
  }
}

// Finds all decls that need to be imported before importing the given type,
// which must be a `FunctionProtoType`, and adds them to the worklist. If
// `num_params` is non-negative, only the first `num_params` parameter types
// will be added.
static auto AddUnimportedDependenciesForFunctionType(Context& context,
                                                     clang::QualType type,
                                                     int num_params,
                                                     ImportWorklist& worklist)
    -> void {
  const auto* function_type = type->castAs<clang::FunctionProtoType>();
  if (num_params < 0) {
    num_params = function_type->getNumParams();
  }
  for (int i : llvm::seq(num_params)) {
    PushType(context, function_type->getParamType(i), worklist);
  }
  PushType(context, function_type->getReturnType(), worklist);
}

// Finds all decls that need to be imported before importing the given
// declaration and adds them to the worklist.
static auto AddUnimportedDependencies(Context& context, ImportKey key,
                                      ImportWorklist& worklist) -> void {
  CARBON_KIND_SWITCH(key) {
    case CARBON_KIND(SemIR::ClangDeclKey decl_key): {
      clang::Decl* clang_decl = decl_key.decl;
      if (auto* clang_function_decl = clang_decl->getAsFunction()) {
        const auto& signature =
            context.clang_decl_signatures().Get(decl_key.signature_id);
        int num_params =
            clang_function_decl->hasCXXExplicitFunctionObjectParameter() +
            signature.num_params;
        AddUnimportedDependenciesForFunctionType(
            context, clang_function_decl->getType(), num_params, worklist);
      } else if (auto* type_decl = dyn_cast<clang::TypeDecl>(clang_decl)) {
        if (auto* record_decl = dyn_cast<clang::CXXRecordDecl>(clang_decl)) {
          auto mapping = GetCustomCppTypeMapping(record_decl);
          if (mapping.kind == CustomCppTypeMapping::Span) {
            PushType(context, mapping.element_type, worklist);
          }
        } else if (!isa<clang::TagDecl>(clang_decl)) {
          PushType(context,
                   type_decl->getASTContext().getTypeDeclType(type_decl),
                   worklist);
        }
      } else if (auto* var_decl = dyn_cast<clang::VarDecl>(clang_decl)) {
        PushType(context, var_decl->getType(), worklist);
      }
      auto* parent = GetParentDecl(clang_decl);
      if (llvm::isa_and_nonnull<clang::TagDecl, clang::NamespaceDecl,
                                clang::TranslationUnitDecl>(parent)) {
        PushDecl(context, SemIR::ClangDeclKey::ForNonFunctionDecl(parent),
                 worklist);
      }
      break;
    }
    case CARBON_KIND(const clang::Type* type): {
      if (type->isFunctionPointerType()) {
        AddUnimportedDependenciesForFunctionType(
            context, type->getPointeeType(), -1, worklist);
      }
      break;
    }
  }
}

static auto ImportVarDecl(Context& context, SemIR::LocId loc_id,
                          clang::VarDecl* var_decl) -> SemIR::InstId {
  if (SemIR::InstId existing_inst_id =
          LookupClangDeclInstId(context, SemIR::ClangDeclKey(var_decl));
      existing_inst_id.has_value()) {
    return existing_inst_id;
  }

  // Extract type and name.
  clang::QualType var_type = var_decl->getType();
  SemIR::TypeId var_type_id = MapType(context, loc_id, var_type).type_id;
  if (!var_type_id.has_value()) {
    context.TODO(loc_id, llvm::formatv("Unsupported: var type: {0}",
                                       var_type.getAsString()));
    return SemIR::ErrorInst::InstId;
  }
  SemIR::NameId var_name_id = AddIdentifierName(context, var_decl->getName());

  // Create an entity name to identify this variable.
  SemIR::EntityNameId entity_name_id = context.entity_names().Add(
      {.name_id = var_name_id,
       .parent_scope_id = GetParentNameScopeId(context, var_decl),
       .is_unused = false});

  // Create `RefBindingPattern` and `VarPattern`. Mirror the behavior of
  // import_ref and don't create a `NameBindingDecl` here; we'd never use it for
  // anything.
  SemIR::TypeId pattern_type_id = GetPatternType(context, var_type_id);
  SemIR::InstId binding_pattern_inst_id =
      AddInstInNoBlock<SemIR::RefBindingPattern>(
          context, loc_id,
          {.type_id = pattern_type_id, .entity_name_id = entity_name_id});
  context.imports().push_back(binding_pattern_inst_id);
  auto pattern_id = AddInstInNoBlock<SemIR::VarPattern>(
      context, Parse::VariablePatternId::None,
      {.type_id = pattern_type_id, .subpattern_id = binding_pattern_inst_id});
  context.imports().push_back(pattern_id);

  // Create the imported storage for the global. We intentionally use the
  // untyped form of `AddInstInNoBlock` to bypass the check on adding an
  // instruction that requires a cleanup, because we don't want a cleanup here!
  SemIR::InstId var_storage_inst_id = AddInstInNoBlock(
      context, {loc_id, SemIR::VarStorage{.type_id = var_type_id,
                                          .pattern_id = pattern_id}});
  context.imports().push_back(var_storage_inst_id);

  // Register the variable so we don't create it again.
  context.clang_decls().Add({.key = SemIR::ClangDeclKey(var_decl),
                             .inst_id = pattern_id,
                             .var_storage_inst_id = var_storage_inst_id,
                             .is_imported = true});

  // Inform Clang that the variable has been referenced.
  context.clang_sema().MarkVariableReferenced(GetCppLocation(context, loc_id),
                                              var_decl);

  return var_storage_inst_id;
}

static auto ImportTemplateDecl(Context& context,
                               clang::TemplateDecl* template_decl)
    -> SemIR::InstId {
  auto key = SemIR::ClangDeclKey(template_decl);

  // TODO: Avoid doing this lookup both here and in the insertion below.
  if (SemIR::InstId existing_inst_id = LookupClangDeclInstId(context, key);
      existing_inst_id.has_value()) {
    return existing_inst_id;
  }

  // Add a placeholder instruction to resolve cycle between the clang
  // declaration and the type.
  auto import_loc_id =
      AddImportIRInst(context.sem_ir(), template_decl->getLocation());
  SemIR::StructValue value = {.type_id = SemIR::TypeId::None,
                              .elements_id = SemIR::InstBlockId::Empty};
  auto inst_id = AddPlaceholderImportedInstInNoBlock(
      context, SemIR::LocIdAndInst::RuntimeVerified(context.sem_ir(),
                                                    import_loc_id, value));

  // Create a type for the constant value.
  auto name_id = context.entity_names().Add(
      {.name_id = AddIdentifierName(context, template_decl->getName()),
       .parent_scope_id = GetParentNameScopeId(context, template_decl)});
  auto decl_id = context.clang_decls().Add(
      {.key = key, .inst_id = inst_id, .is_imported = true});
  value.type_id = GetCppTemplateNameType(context, name_id, decl_id);

  // Update the value with its type.
  ReplaceInstBeforeConstantUse(context, inst_id, value);
  return inst_id;
}

// Imports a declaration from Clang to Carbon. Returns the instruction for the
// new Carbon declaration, which will be an ErrorInst on failure. Assumes all
// dependencies have already been imported.
static auto ImportAfterDependencies(Context& context, SemIR::LocId loc_id,
                                    ImportKey key) -> SemIR::InstId {
  CARBON_KIND_SWITCH(key) {
    case CARBON_KIND(SemIR::ClangDeclKey decl_key): {
      clang::Decl* clang_decl = decl_key.decl;
      if (auto* clang_function_decl = clang_decl->getAsFunction()) {
        return ImportFunctionDecl(context, loc_id, clang_function_decl,
                                  decl_key.signature_id);
      }
      if (auto* clang_namespace_decl =
              dyn_cast<clang::NamespaceDecl>(clang_decl)) {
        return ImportNamespaceDecl(context, clang_namespace_decl);
      }
      if (auto* type_decl = dyn_cast<clang::TypeDecl>(clang_decl)) {
        auto type = clang_decl->getASTContext().getTypeDeclType(type_decl);
        auto type_inst_id = MapType(context, loc_id, type).inst_id;
        if (!type_inst_id.has_value()) {
          context.TODO(
              AddImportIRInst(context.sem_ir(), type_decl->getLocation()),
              llvm::formatv("Unsupported: Type declaration: {0}",
                            type.getAsString()));
          return SemIR::ErrorInst::InstId;
        }
        context.clang_decls().Add(
            {.key = decl_key, .inst_id = type_inst_id, .is_imported = true});
        return type_inst_id;
      }
      if (isa<clang::FieldDecl, clang::IndirectFieldDecl>(clang_decl)) {
        // Usable fields get imported as a side effect of importing the class.
        if (SemIR::InstId existing_inst_id =
                LookupClangDeclInstId(context, decl_key);
            existing_inst_id.has_value()) {
          return existing_inst_id;
        }
        context.TODO(
            AddImportIRInst(context.sem_ir(), clang_decl->getLocation()),
            "Unsupported: field declaration has unhandled type or kind");
        return SemIR::ErrorInst::InstId;
      }
      if (auto* enum_const_decl =
              dyn_cast<clang::EnumConstantDecl>(clang_decl)) {
        return ImportEnumConstantDecl(context, enum_const_decl);
      }
      if (auto* var_decl = dyn_cast<clang::VarDecl>(clang_decl)) {
        return ImportVarDecl(context, loc_id, var_decl);
      }
      if (auto* template_decl = dyn_cast<clang::TemplateDecl>(clang_decl)) {
        return ImportTemplateDecl(context, template_decl);
      }

      context.TODO(AddImportIRInst(context.sem_ir(), clang_decl->getLocation()),
                   llvm::formatv("Unsupported: Declaration type {0}",
                                 clang_decl->getDeclKindName()));
      return SemIR::ErrorInst::InstId;
    }
    case CARBON_KIND(const clang::Type* type): {
      if (type->isFunctionPointerType() ||
          type->isMemberFunctionPointerType()) {
        return ImportFunctionPointer(context, type);
      }

      context.TODO(loc_id,
                   llvm::formatv("Unsupported: type {0}",
                                 clang::QualType(type, 0).getAsString()));
      return SemIR::ErrorInst::InstId;
    }
  }
}

// Attempts to import a set of declarations. Returns `false` if an error was
// produced, `true` otherwise.
static auto ImportDeclSet(Context& context, SemIR::LocId loc_id,
                          ImportWorklist& worklist) -> bool {
  // Walk the dependency graph in depth-first order, and import declarations
  // once we've imported all of their dependencies.
  while (!worklist.empty()) {
    auto& item = worklist.back();
    if (!item.added_dependencies) {
      // Skip items we've already imported. We checked this when initially
      // adding the item to the worklist, but it might have been added to the
      // worklist twice before the first time we visited it. For example, this
      // happens for `fn F(a: Cpp.T, b: Cpp.T)`.
      if (IsImported(context, item.key)) {
        worklist.pop_back();
        continue;
      }

      // First time visiting this declaration (preorder): add its dependencies
      // to the work list.
      item.added_dependencies = true;
      AddUnimportedDependencies(context, item.key, worklist);
    } else {
      // Second time visiting this declaration (postorder): its dependencies are
      // already imported, so we can import it now.
      auto decl_key = worklist.pop_back_val().key;
      auto inst_id = ImportAfterDependencies(context, loc_id, decl_key);
      CARBON_CHECK(inst_id.has_value());
      if (inst_id == SemIR::ErrorInst::InstId) {
        return false;
      }
      CARBON_CHECK(IsImported(context, decl_key));
    }
  }

  return true;
}

auto ImportCppDecl(Context& context, SemIR::LocId loc_id,
                   SemIR::ClangDeclKey key) -> SemIR::InstId {
  // Collect dependencies by walking the dependency graph in depth-first order.
  ImportWorklist worklist;
  PushDecl(context, key, worklist);
  if (!ImportDeclSet(context, loc_id, worklist)) {
    return SemIR::ErrorInst::InstId;
  }
  return LookupClangDeclInstId(context, key);
}

auto ImportCppType(Context& context, SemIR::LocId loc_id, clang::QualType type)
    -> TypeExpr {
  // Collect dependencies by walking the dependency graph in depth-first order.
  ImportWorklist worklist;
  PushType(context, type, worklist);
  if (!ImportDeclSet(context, loc_id, worklist)) {
    return {.inst_id = SemIR::ErrorInst::TypeInstId,
            .type_id = SemIR::ErrorInst::TypeId};
  }
  return MapType(context, loc_id, type);
}

// Imports a Clang declaration into Carbon and adds that name into the
// `NameScope`.
static auto ImportNameDeclIntoScope(Context& context, SemIR::LocId loc_id,
                                    SemIR::NameScopeId scope_id,
                                    SemIR::NameId name_id,
                                    SemIR::ClangDeclKey key,
                                    SemIR::AccessKind access_kind)
    -> SemIR::ScopeLookupResult {
  SemIR::InstId inst_id = ImportCppDecl(context, loc_id, key);
  if (!inst_id.has_value()) {
    return SemIR::ScopeLookupResult::MakeNotFound();
  }
  AddNameToScope(context, scope_id, name_id, access_kind, inst_id);
  return SemIR::ScopeLookupResult::MakeWrappedLookupResult(inst_id,
                                                           access_kind);
}

// Returns true if the scope is the top `Cpp` scope.
static auto IsTopCppScope(Context& context, SemIR::NameScopeId scope_id)
    -> bool {
  const SemIR::NameScope& name_scope = context.name_scopes().Get(scope_id);
  CARBON_CHECK(name_scope.is_cpp_scope());
  return name_scope.parent_scope_id() == SemIR::NameScopeId::Package;
}

// For a builtin name like `Cpp.long`, returns the associated type.
static auto LookupBuiltinName(Context& context, SemIR::LocId loc_id,
                              SemIR::NameScopeId scope_id,
                              SemIR::NameId name_id) -> SemIR::InstId {
  if (!IsTopCppScope(context, scope_id)) {
    return SemIR::InstId::None;
  }

  auto name = context.names().GetAsStringIfIdentifier(name_id);
  if (!name) {
    return SemIR::InstId::None;
  }

  const clang::ASTContext& ast_context = context.ast_context();

  // List of types based on
  // https://github.com/carbon-language/carbon-lang/blob/trunk/proposals/p005448-carbon-c-interop-primitive-types.md#details
  auto builtin_type =
      llvm::StringSwitch<clang::QualType>(*name)
          .Case("signed_char", ast_context.SignedCharTy)
          .Case("short", ast_context.ShortTy)
          .Case("int", ast_context.IntTy)
          .Case("long", ast_context.LongTy)
          .Case("long_long", ast_context.LongLongTy)
          .Case("unsigned_char", ast_context.UnsignedCharTy)
          .Case("unsigned_short", ast_context.UnsignedShortTy)
          .Case("unsigned_int", ast_context.UnsignedIntTy)
          .Case("unsigned_long", ast_context.UnsignedLongTy)
          .Case("unsigned_long_long", ast_context.UnsignedLongLongTy)
          .Case("float", ast_context.FloatTy)
          .Case("double", ast_context.DoubleTy)
          .Case("long_double", ast_context.LongDoubleTy)
          .Case("void", ast_context.VoidTy)
          .Default(clang::QualType());
  if (builtin_type.isNull()) {
    if (*name == "nullptr") {
      // Map `Cpp.nullptr` to an uninitialized value of type `Core.CppNullptrT`.
      auto type_id = MapNullptrType(context, loc_id).type_id;
      return GetOrAddInst<SemIR::UninitializedValue>(
          context, SemIR::LocId::None, {.type_id = type_id});
    }
    if (*name == "Exception") {
      // `Cpp.Exception` is the synthesized, file-less representation of a
      // caught C++ exception (docs/design/error_handling.md,
      // "`Cpp.Exception`"): the prelude class `Core.CppCompat.Exception`, an
      // adapter over the Itanium primary exception object pointer.
      // `ImportNameFromCpp` reserves this name before Clang lookup, so a
      // header's own `Exception` never reaches here.
      return MakeCppCompatType(context, loc_id, CoreIdentifier::Exception)
          .inst_id;
    }
    return SemIR::InstId::None;
  }

  SemIR::InstId inst_id =
      MapNonWrapperType(context, loc_id, builtin_type).inst_id;
  if (!inst_id.has_value()) {
    context.TODO(loc_id, llvm::formatv("Unsupported: builtin type: {0}",
                                       builtin_type.getAsString()));
    return SemIR::ErrorInst::InstId;
  }
  return inst_id;
}

auto ImportCppOverloadSet(
    Context& context, SemIR::LocId loc_id, SemIR::NameScopeId scope_id,
    SemIR::NameId name_id, clang::CXXRecordDecl* naming_class,
    clang::UnresolvedSet<4>&& overload_set,
    SemIR::CppOverloadSet::OperatorRewriteInfo operator_rewrite_info)
    -> SemIR::InstId {
  SemIR::CppOverloadSetId overload_set_id = context.cpp_overload_sets().Add(
      SemIR::CppOverloadSet{.name_id = name_id,
                            .parent_scope_id = scope_id,
                            .naming_class = naming_class,
                            .candidate_functions = std::move(overload_set),
                            .operator_rewrite_info = operator_rewrite_info});
  auto overload_set_inst_id = AddInstInNoBlock<SemIR::CppOverloadSetValue>(
      context, loc_id,
      {.type_id = GetCppOverloadSetType(context, overload_set_id,
                                        SemIR::SpecificId::None),
       .overload_set_id = overload_set_id});

  context.imports().push_back(overload_set_inst_id);
  return overload_set_inst_id;
}

// Gets the best access for an overloaded function set. This is the access that
// we use for the overload set as a whole. More fine-grained checking is done
// after overload resolution.
static auto GetOverloadSetAccess(const clang::UnresolvedSet<4>& overload_set)
    -> SemIR::AccessKind {
  SemIR::AccessKind access_kind = SemIR::AccessKind::Private;
  for (clang::DeclAccessPair overload : overload_set.pairs()) {
    access_kind = std::min(access_kind, MapCppAccess(overload));
    if (access_kind == SemIR::AccessKind::Public) {
      break;
    }
  }
  return access_kind;
}

// Imports an overload set from Clang to Carbon and adds the name into the
// `NameScope`.
static auto ImportOverloadSetIntoScope(Context& context, SemIR::LocId loc_id,
                                       SemIR::NameScopeId scope_id,
                                       SemIR::NameId name_id,
                                       clang::CXXRecordDecl* naming_class,
                                       clang::UnresolvedSet<4>&& overload_set)
    -> SemIR::ScopeLookupResult {
  SemIR::AccessKind access_kind = GetOverloadSetAccess(overload_set);
  SemIR::InstId inst_id = ImportCppOverloadSet(
      context, loc_id, scope_id, name_id, naming_class, std::move(overload_set),
      /*operator_rewrite_info=*/{});
  AddNameToScope(context, scope_id, name_id, access_kind, inst_id);
  return SemIR::ScopeLookupResult::MakeWrappedLookupResult(inst_id,
                                                           access_kind);
}

// Imports the constructors for a given class name. The found constructors are
// imported as part of an overload set into the scope. Currently copy/move
// constructors are not imported.
static auto ImportConstructorsIntoScope(Context& context, SemIR::LocId loc_id,
                                        SemIR::NameScopeId scope_id,
                                        SemIR::NameId name_id)
    -> SemIR::ScopeLookupResult {
  auto* naming_class =
      cast<clang::CXXRecordDecl>(GetDeclContext(context, scope_id));
  clang::DeclContextLookupResult constructors_lookup =
      context.clang_sema().LookupConstructors(naming_class);

  clang::UnresolvedSet<4> overload_set;
  for (auto* decl : constructors_lookup) {
    auto info = clang::getConstructorInfo(decl);
    if (!info.Constructor || info.Constructor->isCopyOrMoveConstructor()) {
      continue;
    }
    overload_set.addDecl(info.FoundDecl, info.FoundDecl.getAccess());
  }
  if (overload_set.empty()) {
    return SemIR::ScopeLookupResult::MakeNotFound();
  }

  return ImportOverloadSetIntoScope(context, loc_id, scope_id, name_id,
                                    naming_class, std::move(overload_set));
}

// Attempts to import a builtin name from Clang to Carbon and adds the name into
// the scope.
static auto ImportBuiltinNameIntoScope(Context& context, SemIR::LocId loc_id,
                                       SemIR::NameScopeId scope_id,
                                       SemIR::NameId name_id)
    -> SemIR::ScopeLookupResult {
  SemIR::InstId builtin_inst_id =
      LookupBuiltinName(context, loc_id, scope_id, name_id);
  if (builtin_inst_id.has_value()) {
    AddNameToScope(context, scope_id, name_id, SemIR::AccessKind::Public,
                   builtin_inst_id);
    return SemIR::ScopeLookupResult::MakeWrappedLookupResult(
        builtin_inst_id, SemIR::AccessKind::Public);
  }
  return SemIR::ScopeLookupResult::MakeNotFound();
}

// Checks if the name scope is a class that is not complete.
static auto IsIncompleteClass(Context& context, SemIR::NameScopeId scope_id)
    -> bool {
  auto class_decl = context.insts().TryGetAs<SemIR::ClassDecl>(
      context.name_scopes().Get(scope_id).inst_id());
  return class_decl.has_value() &&
         !context.types().IsComplete(
             context.classes().Get(class_decl->class_id).self_type_id);
}

// Imports a macro definition into the scope. Currently supports only simple
// object-like macros that expand to a constant integer value.
// TODO: Add support for other macro types and non-integer literal values.
static auto ImportMacro(Context& context, SemIR::LocId loc_id,
                        SemIR::NameScopeId scope_id, SemIR::NameId name_id,
                        clang::IdentifierInfo* identifier_info,
                        clang::MacroInfo* macro_info)
    -> SemIR::ScopeLookupResult {
  auto inst_id = TryEvaluateMacro(context, loc_id, identifier_info, macro_info);
  if (inst_id == SemIR::ErrorInst::InstId) {
    return SemIR::ScopeLookupResult::MakeNotFound();
  }

  AddNameToScope(context, scope_id, name_id, SemIR::AccessKind::Public,
                 inst_id);
  return SemIR::ScopeLookupResult::MakeWrappedLookupResult(
      inst_id, SemIR::AccessKind::Public);
}

// Looks up a macro definition in the top-level `Cpp` scope. Returns nullptr if
// the macro is not found or if it is a builtin macro, function-like macro or a
// macro used for header guards.
// TODO: Function-like and builtin macros are currently not supported and their
// support still needs to be clarified.
static auto LookupMacro(Context& context, SemIR::NameScopeId scope_id,
                        clang::IdentifierInfo* identifier_info)
    -> clang::MacroInfo* {
  if (!IsTopCppScope(context, scope_id)) {
    return nullptr;
  }
  CARBON_CHECK(identifier_info, "Identifier info is empty");
  clang::MacroInfo* macro_info =
      context.clang_sema().getPreprocessor().getMacroInfo(identifier_info);
  if (macro_info && !macro_info->isUsedForHeaderGuard() &&
      !macro_info->isFunctionLike() && !macro_info->isBuiltinMacro()) {
    return macro_info;
  }

  return nullptr;
}

auto GetClangIdentifierInfo(Context& context, SemIR::NameId name_id)
    -> clang::IdentifierInfo* {
  std::optional<llvm::StringRef> string_name =
      context.names().GetAsStringIfIdentifier(name_id);
  if (!string_name) {
    return nullptr;
  }
  clang::IdentifierInfo* identifier_info =
      context.clang_sema().getPreprocessor().getIdentifierInfo(*string_name);
  return identifier_info;
}

auto ImportNameFromCpp(Context& context, SemIR::LocId loc_id,
                       SemIR::NameScopeId scope_id, SemIR::NameId name_id)
    -> SemIR::ScopeLookupResult {
  Diagnostics::ContextScope diagnostic_context(
      &context.emitter(), [&](auto& builder) {
        CARBON_DIAGNOSTIC_LABEL(
            InCppNameLookup, "in `Cpp` name lookup for `{0}`", SemIR::NameId);
        builder.Attach(loc_id, InCppNameLookup, name_id);
      });
  if (IsIncompleteClass(context, scope_id)) {
    return SemIR::ScopeLookupResult::MakeError();
  }

  clang::IdentifierInfo* identifier_info =
      GetClangIdentifierInfo(context, name_id);
  if (!identifier_info) {
    return SemIR::ScopeLookupResult::MakeNotFound();
  }

  // `Exception` is a compiler-reserved name at the top level of the `Cpp`
  // package (docs/design/error_handling.md, "`Cpp.Exception`"): the built-in
  // type is imported unconditionally, BEFORE the macro and Clang lookups
  // below, so a header's global `struct Exception` or `#define Exception`
  // cannot shadow it. The colliding C++ entity is then unreachable under this
  // name, which is reported as a warning at the use; the interop workaround
  // is a C++-side alias in bridge code. No other builtin name needs this:
  // `long`, `nullptr` and friends cannot be declared by a header.
  if (IsTopCppScope(context, scope_id) &&
      context.names().GetAsStringIfIdentifier(name_id) == "Exception") {
    auto result =
        ImportBuiltinNameIntoScope(context, loc_id, scope_id, name_id);
    if (LookupMacro(context, scope_id, identifier_info) ||
        ClangLookupName(context, scope_id, identifier_info)) {
      CARBON_DIAGNOSTIC(
          CppReservedNameShadowed, Warning,
          "C++ entity `Exception` declared at global scope is not reachable "
          "as `Cpp.Exception`, which names the Carbon built-in type; name it "
          "through a C++-side alias in bridge code");
      context.emitter().Emit(loc_id, CppReservedNameShadowed);
    }
    return result;
  }

  if (clang::MacroInfo* macro_info =
          LookupMacro(context, scope_id, identifier_info)) {
    return ImportMacro(context, loc_id, scope_id, name_id, identifier_info,
                       macro_info);
  }
  auto lookup = ClangLookupName(context, scope_id, identifier_info);
  if (!lookup) {
    return ImportBuiltinNameIntoScope(context, loc_id, scope_id, name_id);
  }
  // Access checks are performed separately by the Carbon name lookup logic.
  lookup->suppressAccessDiagnostics();

  if (lookup->isOverloadedResult() ||
      (lookup->isSingleResult() &&
       lookup->getFoundDecl()->isFunctionOrFunctionTemplate())) {
    clang::UnresolvedSet<4> overload_set;
    overload_set.append(lookup->begin(), lookup->end());
    return ImportOverloadSetIntoScope(context, loc_id, scope_id, name_id,
                                      lookup->getNamingClass(),
                                      std::move(overload_set));
  }

  if (!lookup->isSingleResult()) {
    // Clang will diagnose ambiguous lookup results for us.
    if (!lookup->isAmbiguous()) {
      context.TODO(loc_id,
                   llvm::formatv("Unsupported: Lookup succeeded but couldn't "
                                 "find a single result; LookupResultKind: {0}",
                                 static_cast<int>(lookup->getResultKind())));
    }
    context.name_scopes().AddRequiredName(scope_id, name_id,
                                          SemIR::ErrorInst::InstId);
    return SemIR::ScopeLookupResult::MakeError();
  }
  if (IsDeclInjectedClassName(context, scope_id, name_id,
                              lookup->getFoundDecl())) {
    return ImportConstructorsIntoScope(context, loc_id, scope_id, name_id);
  }
  // A field is imported when its class is completed. Completing a class
  // completes the classes of its non-virtual bases, but not of its virtual
  // bases, which import leaves out of the layout, so complete the class of a
  // field found by name before importing the field.
  if (isa<clang::FieldDecl, clang::IndirectFieldDecl>(lookup->getFoundDecl())) {
    if (auto* record_decl = dyn_cast<clang::RecordDecl>(
            lookup->getFoundDecl()->getDeclContext())) {
      auto record_type_id =
          ImportCppType(context, loc_id,
                        context.ast_context().getCanonicalTagType(record_decl))
              .type_id;
      if (record_type_id.has_value()) {
        TryToCompleteType(context, record_type_id, loc_id);
      }
    }
  }
  auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(lookup->getFoundDecl());
  return ImportNameDeclIntoScope(context, loc_id, scope_id, name_id, key,
                                 MapCppAccess(lookup->begin().getPair()));
}

auto ImportClassDefinitionForClangDecl(Context& context,
                                       SemIR::ClassId class_id,
                                       SemIR::ClangDeclId clang_decl_id)
    -> bool {
  SemIR::CppFile* cpp_file = context.sem_ir().cpp_file();
  CARBON_CHECK(cpp_file);

  auto* clang_decl =
      cast<clang::TagDecl>(context.clang_decls().Get(clang_decl_id).decl());
  auto class_inst_id = context.types().GetAsTypeInstId(
      context.classes().Get(class_id).first_owning_decl_id);

  clang::SourceLocation loc = clang_decl->getLocation();
  // Ask Clang whether the type is complete. This triggers template
  // instantiation if necessary.
  clang::DiagnosticErrorTrap trap(cpp_file->diagnostics());
  if (!context.cpp_context()->sema().isCompleteType(
          loc, context.ast_context().getCanonicalTagType(clang_decl))) {
    // Type is incomplete. Nothing more to do, but tell the caller if we
    // produced an error.
    return !trap.hasErrorOccurred();
  }

  auto import_ir_inst_id =
      context.insts().GetCanonicalLocId(class_inst_id).import_ir_inst_id();

  if (auto* class_decl = dyn_cast<clang::CXXRecordDecl>(clang_decl)) {
    auto* class_def = class_decl->getDefinition();
    CARBON_CHECK(class_def, "Complete type has no definition");

    BuildClassDefinition(context, import_ir_inst_id, class_id, class_inst_id,
                         class_def);
  } else if (auto* enum_decl = dyn_cast<clang::EnumDecl>(clang_decl)) {
    BuildEnumDefinition(context, import_ir_inst_id, class_id, class_inst_id,
                        enum_decl);
  }
  return true;
}

auto GetAsClangVarDecl(Context& context, SemIR::InstId inst_id)
    -> clang::VarDecl* {
  if (const auto& var_storage =
          context.insts().TryGetAs<SemIR::VarStorage>(inst_id)) {
    if (const auto* clang_decl =
            context.clang_decls().Lookup(var_storage->pattern_id)) {
      return cast<clang::VarDecl>(clang_decl->decl());
    }
  }

  return nullptr;
}

// Returns the Clang declaration of `class_info` when it is a class, struct or
// union imported from C++, and null otherwise. An imported C++ enum is also a
// class in a C++ scope, and its declaration is not a record.
static auto GetImportedCppRecordDecl(Context& context,
                                     const SemIR::Class& class_info)
    -> clang::CXXRecordDecl* {
  if (!class_info.scope_id.has_value() ||
      !context.name_scopes().Get(class_info.scope_id).is_cpp_scope()) {
    return nullptr;
  }
  // An imported class maps its first declaration to the Clang declaration
  // (`ImportTagDecl`).
  const auto* clang_decl =
      context.clang_decls().Lookup(class_info.first_decl_id());
  if (!clang_decl) {
    return nullptr;
  }
  return dyn_cast<clang::CXXRecordDecl>(clang_decl->decl());
}

auto IsImportedCppAggregate(Context& context, const SemIR::Class& class_info)
    -> bool {
  auto* record_decl = GetImportedCppRecordDecl(context, class_info);
  if (!record_decl) {
    return false;
  }
  auto* record_def = record_decl->getDefinition();
  return record_def && record_def->isAggregate();
}

auto AddImportedCppRecordLayout(Context& context,
                                const SemIR::Class& class_info,
                                SemIR::ObjectLayout& layout) -> void {
  auto* record_decl = GetImportedCppRecordDecl(context, class_info);
  auto* record_def = record_decl ? record_decl->getDefinition() : nullptr;
  if (!record_def || record_def->isInvalidDecl()) {
    return;
  }
  layout.has_nontrivial_move = !record_def->canPassInRegisters();
  if (record_def->isEmpty()) {
    // An empty base class can have the address of another subobject.
    layout.tail_padding = layout.size;
    return;
  }
  const auto& clang_layout =
      context.ast_context().getASTRecordLayout(record_def);
  layout.tail_padding = SemIR::ObjectSize::Bytes(
      (clang_layout.getSize() - clang_layout.getDataSize()).getQuantity());
}

auto IsImportedCppRecord(Context& context, SemIR::TypeId type_id) -> bool {
  return GetImportedCppRecordDecl(context, type_id) != nullptr;
}

auto GetImportedCppRecordDecl(Context& context, SemIR::TypeId type_id)
    -> clang::CXXRecordDecl* {
  auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id);
  if (!class_type) {
    return nullptr;
  }
  return GetImportedCppRecordDecl(context,
                                  context.classes().Get(class_type->class_id));
}

}  // namespace Carbon::Check
