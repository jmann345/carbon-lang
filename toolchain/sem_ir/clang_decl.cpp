// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/clang_decl.h"

#include <memory>
#include <string>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "clang/AST/DeclBase.h"
#include "clang/AST/DeclTemplate.h"
#include "clang/AST/DeclarationName.h"
#include "clang/AST/Mangle.h"
#include "clang/AST/TextNodeDumper.h"
#include "clang/AST/Type.h"
#include "clang/Basic/TargetCXXABI.h"
#include "common/hashtable_key_context.h"
#include "common/ostream.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/canonical_value_store_impl.h"
#include "toolchain/base/value_store_impl.h"

namespace Carbon::SemIR {

// The recursion is as deep as the nesting in the C++ source, and Clang's
// mangler recurses in the same way.

// NOLINTBEGIN(misc-no-recursion)

// These check that the mangled name of a C++ declaration, type or template
// argument is made only from entities with external linkage, and only from the
// kinds that are listed here. The answer for any other kind is false.
static auto IsExternalDecl(const clang::Decl* decl) -> bool;

static auto IsExternalType(clang::QualType type) -> bool {
  type = type.getCanonicalType();
  if (isa<clang::PointerType, clang::ReferenceType>(type)) {
    return IsExternalType(type->getPointeeType());
  }
  if (const auto* function = dyn_cast<clang::FunctionProtoType>(type)) {
    return IsExternalType(function->getReturnType()) &&
           llvm::all_of(function->param_types(), IsExternalType);
  }
  const auto* tag_decl = type->getAsTagDecl();
  return tag_decl ? IsExternalDecl(tag_decl) : type->isBuiltinType();
}

static auto IsExternalArg(const clang::TemplateArgument& arg) -> bool {
  switch (arg.getKind()) {
    case clang::TemplateArgument::Type:
      return IsExternalType(arg.getAsType());
    case clang::TemplateArgument::Integral:
      return IsExternalType(arg.getIntegralType());
    case clang::TemplateArgument::NullPtr:
      return IsExternalType(arg.getNullPtrType());
    case clang::TemplateArgument::Declaration:
      return IsExternalDecl(arg.getAsDecl());
    case clang::TemplateArgument::Pack:
      return llvm::all_of(arg.pack_elements(), IsExternalArg);
    default:
      return false;
  }
}

static auto IsExternalDecl(const clang::Decl* decl) -> bool {
  if (const auto* named_decl = dyn_cast<clang::NamedDecl>(decl);
      named_decl && !named_decl->isExternallyVisible()) {
    return false;
  }
  switch (decl->getKind()) {
    case clang::Decl::TranslationUnit:
      return true;
    case clang::Decl::LinkageSpec:
    case clang::Decl::Namespace:
    case clang::Decl::Enum:
      break;
    case clang::Decl::CXXRecord:
      if (cast<clang::CXXRecordDecl>(decl)->isLambda()) {
        return false;
      }
      break;
    case clang::Decl::ClassTemplateSpecialization:
      if (!llvm::all_of(cast<clang::ClassTemplateSpecializationDecl>(decl)
                            ->getTemplateArgs()
                            .asArray(),
                        IsExternalArg)) {
        return false;
      }
      break;
    case clang::Decl::Function:
    case clang::Decl::CXXMethod: {
      // The name of a function has the types of its parameters. If it is made
      // from a template, or has a constraint, it can also have expressions.
      const auto* function = cast<clang::FunctionDecl>(decl);
      if (function->getPrimaryTemplate() ||
          function->getTrailingRequiresClause() ||
          !llvm::all_of(function->parameters(),
                        [](const clang::ParmVarDecl* param) {
                          return IsExternalType(param->getType());
                        })) {
        return false;
      }
      break;
    }
    default:
      return false;
  }
  return IsExternalDecl(cast<clang::Decl>(decl->getDeclContext()));
}

// NOLINTEND(misc-no-recursion)

auto HasExternalCppName(const clang::TagDecl* tag_decl) -> bool {
  if (!IsExternalDecl(tag_decl)) {
    return false;
  }
  // Let the name prove it, in a context of its own, so that asking changes no
  // number for others. A `clang::MangleContext` numbers the unnamed entities
  // without external linkage in the order in which it is asked, and writes them
  // as `$_0`. An unnamed namespace is `_GLOBAL__N_1` in each file. The rest of
  // a name is from the source, or a number that the parser gave out. It doesn't
  // always show internal linkage: that is an `L`, as in the name of a value,
  // and a class in a function that isn't inline has nothing. So the checks
  // above look for that.
  auto& ast_context = tag_decl->getASTContext();
  std::unique_ptr<clang::MangleContext> mangle_context(
      ast_context.createMangleContext());
  RawStringOstream out;
  mangle_context->mangleCanonicalTypeName(
      ast_context.getCanonicalTagType(tag_decl), out);
  std::string name = out.TakeStr();
  return name.find("$_") == std::string::npos &&
         name.find("_GLOBAL__N_") == std::string::npos;
}

auto ClangDeclSignature::Print(llvm::raw_ostream& out) const -> void {
  out << "{kind: ";
  switch (kind) {
    case Normal:
      out << "normal";
      break;
    case TuplePattern:
      out << "tuple";
      break;
  }
  out << ", num_params: " << num_params;

  auto print_mode = [&](PassingMode mode) {
    switch (mode) {
      case PassingMode::ByValue:
        out << "value";
        break;
      case PassingMode::ByVar:
        out << "var";
        break;
      case PassingMode::ByRef:
        out << "ref";
        break;
      case PassingMode::ByPrepared:
        out << "prepared";
        break;
    }
  };

  if (!passing_modes.empty() && llvm::any_of(passing_modes, [](auto mode) {
        return mode != PassingMode::ByVar;
      })) {
    out << ", modes: [";
    llvm::ListSeparator sep;
    for (auto mode : passing_modes) {
      out << sep;
      print_mode(mode);
    }
    out << "]";
  }
  if (self_passing_mode != PassingMode::ByRef) {
    out << ", self_mode: ";
    print_mode(self_passing_mode);
  }
  if (!converted_result_type.isNull()) {
    out << ", converted_result_type: " << converted_result_type.getAsString();
  }
  out << "}";
}

auto ClangDeclKey::ForFunctionDecl(clang::FunctionDecl* decl,
                                   ClangDeclSignatureId signature_id)
    -> ClangDeclKey {
  return ClangDeclKey(decl, signature_id, UncheckedTag());
}

auto ClangDeclKey::ForNonFunctionDecl(clang::Decl* decl) -> ClangDeclKey {
  CARBON_CHECK(!isa<clang::FunctionDecl>(decl));
  return ClangDeclKey(decl, ClangDeclSignatureId::None, UncheckedTag());
}

ClangDeclKey::ClangDeclKey(clang::Decl* decl, ClangDeclSignatureId signature_id,
                           UncheckedTag /*_*/)
    : decl(decl->getCanonicalDecl()), signature_id(signature_id) {}

auto ClangDeclKey::Print(llvm::raw_ostream& out) const -> void {
  RawStringOstream decl_stream;
  auto policy = decl->getASTContext().getPrintingPolicy();
  policy.TerseOutput = true;
  if (isa<clang::TranslationUnitDecl>(decl)) {
    decl_stream << "<translation unit>";
  } else {
    decl->print(decl_stream, policy);
  }

  out << "{decl: \"" << FormatEscaped(decl_stream.TakeStr()) << "\"";
  if (signature_id != ClangDeclSignatureId::None) {
    out << ", clang_decl_signature_id: " << signature_id;
  }
  out << "}";
}

auto ClangDecl::Print(llvm::raw_ostream& out) const -> void {
  out << "{key: " << key << ", inst_id: " << inst_id;
  if (specific_id.has_value()) {
    out << ", specific_id: " << specific_id;
  }
  if (var_storage_inst_id.has_value()) {
    out << ", var_storage_inst_id: " << var_storage_inst_id;
  }
  out << ", is_imported: " << (is_imported ? "true" : "false");
  out << "}";
}

auto ClangDecl::decl() const -> clang::Decl* {
  if (auto* tag_decl = dyn_cast<clang::TagDecl>(key.decl)) {
    return tag_decl->getDefinitionOrSelf();
  }
  return key.decl;
}

class ClangDeclStore::KeyContext : public TranslatingKeyContext<KeyContext> {
 public:
  // A lookup key for a clang declaration.
  struct Key {
    InstId inst_id;
    SpecificId specific_id;

    friend auto operator==(const Key&, const Key&) -> bool = default;
  };

  explicit KeyContext(const ClangDeclStore* store) : store_(store) {}

  auto TranslateKey(ClangDeclId id) const -> Key {
    const auto& clang_decl = store_->Get(id);
    return {.inst_id = clang_decl.inst_id,
            .specific_id = clang_decl.specific_id};
  }

 private:
  const ClangDeclStore* store_;
};

ClangDeclStore::ClangDeclStore(CheckIRId check_ir_id) : values_(check_ir_id) {}

auto ClangDeclStore::Add(ClangDecl value) -> ClangDeclId {
  auto id = values_.Add(value);
  reverse_lookup_.Insert(
      KeyContext::Key{.inst_id = value.inst_id,
                      .specific_id = value.specific_id},
      [&] { return id; }, KeyContext(this));
  return id;
}

auto ClangDeclStore::LookupId(ClangDeclKey key) const -> ClangDeclId {
  return values_.Lookup(key);
}

auto ClangDeclStore::LookupId(InstId inst_id, SpecificId specific_id) const
    -> ClangDeclId {
  if (auto result = reverse_lookup_.Lookup(
          KeyContext::Key{.inst_id = inst_id, .specific_id = specific_id},
          KeyContext(this))) {
    return result.key();
  }
  return ClangDeclId::None;
}

auto ClangDeclStore::OutputYaml() const -> Yaml::OutputMapping {
  return values_.OutputYaml();
}

auto ClangDeclStore::CollectMemUsage(MemUsage& mem_usage,
                                     llvm::StringRef label) const -> void {
  values_.CollectMemUsage(mem_usage, label);
  mem_usage.Collect(MemUsage::ConcatLabel(label, "reverse_lookup_"),
                    reverse_lookup_, KeyContext(this));
}

auto ClangFunctionPointerTypeInfo::HasThisAdjustment(
    const clang::ASTContext& ast_context) const -> bool {
  return clang_type->isMemberFunctionPointerType() &&
         clang::TargetCXXABI(ast_context.getCXXABIKind()).isItaniumFamily();
}

}  // namespace Carbon::SemIR

namespace Carbon {
template class CanonicalValueStore<SemIR::ClangDeclId, SemIR::ClangDeclKey,
                                   Tag<SemIR::CheckIRId>, SemIR::ClangDecl>;
template class ValueStore<SemIR::ClangDeclId, SemIR::ClangDecl,
                          Tag<SemIR::CheckIRId>>;
template class CanonicalValueStore<
    SemIR::ClangDeclSignatureId, SemIR::ClangDeclSignature,
    Tag<SemIR::CheckIRId>, SemIR::ClangDeclSignature>;
template class ValueStore<SemIR::ClangDeclSignatureId,
                          SemIR::ClangDeclSignature, Tag<SemIR::CheckIRId>>;
}  // namespace Carbon
