// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/export_operators.h"

#include <algorithm>
#include <optional>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/DeclTemplate.h"
#include "common/set.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_structure.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/impl.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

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

// Returns whether an impl is for a `Core` interface that the C++ operator
// `op_kind` implements. If so, C++ can have its function as the operator.
static auto FindOperatorMember(const SemIR::File& file, const SemIR::Impl& impl,
                               clang::OverloadedOperatorKind op_kind)
    -> std::optional<CoreOperatorMember> {
  if (!impl.interface.interface_id.has_value()) {
    return std::nullopt;
  }
  const auto& interface = file.interfaces().Get(impl.interface.interface_id);
  if (!file.name_scopes().IsCorePackage(interface.parent_scope_id)) {
    return std::nullopt;
  }
  auto name = file.names().GetAsStringIfIdentifier(interface.name_id);
  // `-` is both unary `Core.Negate` and binary `Core.SubWith`; C++ overload
  // resolution picks between their exports by the number of operands.
  for (auto member : GetCoreOperatorMembers(op_kind)) {
    if (name == member.interface_name.name()) {
      return member;
    }
  }
  return std::nullopt;
}

// If C++ declares the entity that `decl_id` declares in `file`, returns the
// file that imported it from C++, and the declaration there.
static auto TryGetCppImport(const SemIR::File& file, SemIR::InstId decl_id)
    -> std::optional<std::pair<const SemIR::File*, SemIR::InstId>> {
  auto [cpp_file, cpp_decl_id] =
      SemIR::GetCanonicalFileAndInstId(&file, decl_id);
  auto source_id = cpp_file->insts().GetImportSource(cpp_decl_id);
  if (!source_id.has_value() ||
      cpp_file->import_ir_insts().Get(source_id).ir_id() !=
          SemIR::ImportIRId::Cpp) {
    return std::nullopt;
  }
  return std::pair(cpp_file, cpp_decl_id);
}

// Returns whether `class_info` is declared or defined in `file`. An API file
// and an impl file are different files.
static auto IsClassOfFile(const SemIR::File& file,
                          const SemIR::Class& class_info) -> bool {
  return llvm::any_of(
      llvm::ArrayRef(
          {class_info.first_owning_decl_id, class_info.definition_id}),
      [&](SemIR::InstId decl_id) {
        return decl_id.has_value() && !TryGetCppImport(file, decl_id) &&
               SemIR::GetCanonicalFileAndInstId(&file, decl_id).first == &file;
      });
}

// Returns the class that an impl is for, if C++ can have its operators.
static auto GetSelfClassId(const SemIR::File& file, const SemIR::Impl& impl)
    -> SemIR::ClassId {
  // TODO: Export generic impls, and those for a specific of a generic class.
  if (impl.generic_id.has_value()) {
    return SemIR::ClassId::None;
  }
  auto self_type = file.constant_values().TryGetInstAs<SemIR::ClassType>(
      GetCanonicalFacet(file, file.constant_values().Get(impl.self_id)));
  if (!self_type || self_type->specific_id.has_value()) {
    return SemIR::ClassId::None;
  }
  const auto& class_info = file.classes().Get(self_type->class_id);
  // TODO: Export an impl for a C++ class or a number to the file of the other
  // operand's class, as in `1 + x`.
  if (class_info.generic_id.has_value() ||
      !class_info.first_owning_decl_id.has_value() ||
      TryGetCppImport(file, class_info.first_owning_decl_id)) {
    return SemIR::ClassId::None;
  }
  return self_type->class_id;
}

// Calls `visit` with each C++ class that argument-dependent lookup associates
// with the type of an operand and that Carbon exported.
static auto VisitAssociatedCarbonClasses(
    const SemIR::File& file, clang::QualType type,
    llvm::function_ref<auto(clang::CXXRecordDecl*, SemIR::ClassId)->void> visit)
    -> void {
  llvm::SmallVector<clang::TemplateArgument> args = {
      clang::TemplateArgument(type)};
  while (!args.empty()) {
    auto arg = args.pop_back_val();
    if (arg.getKind() == clang::TemplateArgument::Pack) {
      llvm::append_range(args, arg.pack_elements());
    }
    if (arg.getKind() != clang::TemplateArgument::Type) {
      continue;
    }
    type = arg.getAsType().getNonReferenceType();
    while (type->isAnyPointerType() || type->isArrayType()) {
      type = clang::QualType(type->getPointeeOrArrayElementType(), /*Quals=*/0);
    }
    auto* record_decl = type->getAsCXXRecordDecl();
    if (!record_decl) {
      continue;
    }
    if (auto owned = SemIR::GetAsCarbonOwnedClass(file, record_decl)) {
      visit(record_decl, owned->second.class_id);
    }
    if (auto* specialization =
            dyn_cast<clang::ClassTemplateSpecializationDecl>(record_decl)) {
      llvm::append_range(args, specialization->getTemplateArgs().asArray());
    }
  }
}

// Calls `visit` with each class of `file` that the type of an operand of an
// impl names, other than `Self`.
static auto VisitOperandClassesOfFile(
    const SemIR::File& file, const SemIR::Impl& impl,
    llvm::function_ref<auto(SemIR::ClassId)->void> visit) -> void {
  VisitNamesInTypeStructure(
      file, SemIR::InstId::None, impl.interface,
      [&](const SemIR::EntityWithParamsBase* entity) {
        if (!entity) {
          return;
        }
        auto visit_class = [&](SemIR::ClassId class_id) {
          if (IsClassOfFile(file, file.classes().Get(class_id))) {
            visit(class_id);
          }
        };
        if (auto class_decl = file.insts().TryGetAs<SemIR::ClassDecl>(
                entity->first_decl_id())) {
          visit_class(class_decl->class_id);
        }
        // A specialization of a C++ template has its arguments only there.
        if (const auto* clang_decl =
                file.clang_decls().Lookup(entity->first_decl_id())) {
          if (const auto* record_decl =
                  dyn_cast<clang::CXXRecordDecl>(clang_decl->decl())) {
            VisitAssociatedCarbonClasses(
                file,
                record_decl->getASTContext().getCanonicalTagType(record_decl),
                [&](clang::CXXRecordDecl* /*record_decl*/,
                    SemIR::ClassId class_id) { visit_class(class_id); });
          }
        }
      });
}

// Returns the classes of this file that C++ knows.
static auto GetClassesInCpp(Context& context)
    -> llvm::SmallVector<SemIR::ClassId> {
  llvm::SmallVector<SemIR::ClassId> class_ids;
  for (auto [class_id, class_info] : context.classes().enumerate()) {
    if (class_info.first_owning_decl_id.has_value() &&
        context.clang_decls().Lookup(class_info.first_decl_id())) {
      class_ids.push_back(class_id);
    }
  }
  return class_ids;
}

namespace {
// Where C++ finds the operator of an impl. That only depends on where the impl
// is, so that it is the same for each file that asks.
enum class OperatorScope : uint8_t {
  // The impl is in the file of the class that it is for. C++ has a member of
  // this class.
  SelfClass,
  // The impl is in the file of the class of another operand. C++ has a friend
  // of
  // this class, which argument-dependent lookup finds for such an operand.
  OperandClass,
  // The impl is allowed because an operand is a C++ class. As in Carbon, only
  // the file that has the impl finds it.
  File,
};
}  // namespace

// Returns the scope of an operator that `impl` has in its own file, for a class
// with the ID `self_class_id`.
static auto GetOperatorScope(const SemIR::File& file, const SemIR::Impl& impl,
                             SemIR::ClassId self_class_id) -> OperatorScope {
  if (IsClassOfFile(file, file.classes().Get(self_class_id))) {
    return OperatorScope::SelfClass;
  }
  auto scope = OperatorScope::File;
  VisitOperandClassesOfFile(file, impl, [&](SemIR::ClassId /*class_id*/) {
    scope = OperatorScope::OperandClass;
  });
  return scope;
}

namespace {
// Looks for a type that C++ declares in another file, and that this file's C++
// code doesn't declare. Importing it from there is an error.
class MissingCppTypeFinder {
 public:
  explicit MissingCppTypeFinder(Context& context, const SemIR::File& file)
      : context_(&context), file_(&file) {}

  // Returns whether the import of an operator impl of `file_` needs one. These
  // are the types that the signature of the operator names.
  auto IsNeededForOperator(const SemIR::Impl& impl) -> bool {
    VisitType(impl, impl.self_id);
    // The type of the result is an associated constant.
    if (auto witness = file_->insts().TryGetAs<SemIR::ImplWitness>(
            file_->constant_values().GetConstantInstId(impl.witness_id))) {
      auto table = file_->insts().GetAs<SemIR::ImplWitnessTable>(
          file_->constant_values().GetConstantInstId(
              witness->witness_table_id));
      for (auto entry_id : file_->inst_blocks().Get(table.elements_id)) {
        if (file_->types().Is<SemIR::FacetType>(
                file_->insts().Get(entry_id).type_id())) {
          VisitType(impl, entry_id);
        }
      }
    }
    // The import of a class brings along its definition and an enclosing class.
    while (!is_missing_ && !class_ids_.empty()) {
      const auto& class_info = file_->classes().Get(class_ids_.pop_back_val());
      if (class_info.is_complete()) {
        auto witness =
            file_->insts().TryGetAsIfValid<SemIR::CompleteTypeWitness>(
                file_->constant_values().GetConstantInstId(
                    class_info.complete_type_witness_id));
        if (!witness) {
          // The class has an error in `file_`.
          return true;
        }
        VisitType(impl, witness->object_repr_type_inst_id);
      }
      if (class_info.adapt_id.has_value()) {
        auto adapt_decl = file_->insts().TryGetAsIfValid<SemIR::AdaptDecl>(
            file_->constant_values().GetConstantInstId(class_info.adapt_id));
        if (!adapt_decl) {
          return true;
        }
        VisitType(impl, adapt_decl->adapted_type_inst_id);
      }
      if (class_info.parent_scope_id.has_value()) {
        VisitClassDecl(
            file_->name_scopes().Get(class_info.parent_scope_id).inst_id());
      }
    }
    return is_missing_;
  }

 private:
  auto VisitType(const SemIR::Impl& impl, SemIR::InstId type_inst_id) -> void {
    // What this doesn't look into, the import has to decide.
    VisitNamesInTypeStructure(
        *file_, file_->constant_values().GetConstantInstId(type_inst_id),
        impl.interface, [&](const SemIR::EntityWithParamsBase* entity) {
          if (entity) {
            VisitEntity(*entity);
          } else {
            // TODO: Support C++ function pointer types of another file.
            is_missing_ = true;
          }
        });
  }

  auto VisitEntity(const SemIR::EntityWithParamsBase& entity) -> void {
    if (auto cpp_import = TryGetCppImport(*file_, entity.first_decl_id())) {
      auto [file, decl_id] = *cpp_import;
      const auto* clang_decl = file->clang_decls().Lookup(decl_id);
      is_missing_ |=
          !clang_decl ||
          !HasCorrespondingClangDecl(
              *context_, *file, file->clang_decls().LookupId(clang_decl->key));
      return;
    }
    VisitClassDecl(entity.first_decl_id());
  }

  auto VisitClassDecl(SemIR::InstId decl_id) -> void {
    if (auto class_decl = file_->insts().TryGetAs<SemIR::ClassDecl>(decl_id);
        class_decl &&
        seen_class_ids_.Insert(class_decl->class_id).is_inserted()) {
      class_ids_.push_back(class_decl->class_id);
    }
  }

  Context* context_;
  const SemIR::File* file_;
  bool is_missing_ = false;
  llvm::SmallVector<SemIR::ClassId> class_ids_;
  Set<SemIR::ClassId> seen_class_ids_;
};
}  // namespace

namespace {
// The operator of an impl, as C++ can have it.
struct Candidate {
  SemIR::ImplId impl_id;
  SemIR::ClassId self_class_id;
  SemIR::LocId loc_id;
  ExportedOperator op;
  ExportedOperatorOperands operands;
};

// Finds the operators `op_kind` that C++ has. C++ doesn't look for a `[]` that
// is no member, but an expression in Carbon does.
class OperatorFinder {
 public:
  explicit OperatorFinder(Context& context,
                          clang::OverloadedOperatorKind op_kind)
      : context_(&context), op_kind_(op_kind) {}

  // Returns the operators that are members of an exported class. Those that
  // this file has for a class of another file are members too, but only here.
  //
  // TODO: This is another operator than the friend that other files have, so a
  // C++ template from a header can differ between the files.
  auto FindMembers(SemIR::ClassId class_id, clang::CXXRecordDecl* record_decl)
      -> llvm::SmallVector<Candidate>;

  // Returns the operators that are functions in the namespace `namespace_decl`:
  // the friends of the classes in it that other files have.
  auto FindNonMembers(clang::NamespaceDecl* namespace_decl)
      -> llvm::SmallVector<Candidate>;

  // Returns whether C++ can see one of these impls now.
  auto CanSeeAny(llvm::ArrayRef<ExportedOperators::UnseenImpl> impls,
                 clang::DeclContext* decl_context) -> bool;

  // Returns the impls that can change the answers without a new impl.
  auto unseen() && -> llvm::SmallVector<ExportedOperators::UnseenImpl> {
    return std::move(unseen_);
  }

 private:
  struct FoundImpl {
    SemIR::ImplId impl_id;
    SemIR::ClassId self_class_id;
    OperatorScope scope;
    // Whether the impl is in this file.
    bool is_local;
  };

  // Imports the impls that the file of a class has, if they belong to this
  // class: as members or as friends. They are found then however the class
  // reached this file, except for one that has a type which this file can't
  // have.
  auto ImportImpls(SemIR::ClassId class_id, OperatorScope scope) -> void;

  // Imports the impls that are friends of a class which C++ knows. No other
  // class can be that of an operand.
  auto ImportFriends() -> void;

  // Returns the complete impls that this file knows.
  auto FindImpls() -> llvm::SmallVector<FoundImpl>;

  // Returns the operator that an impl has, or `nullopt` if C++ can't have it.
  // The caller can change where C++ has it.
  auto MakeCandidate(const FoundImpl& found, clang::DeclContext* decl_context)
      -> std::optional<Candidate>;

  // Makes the operator `candidate` a friend of the class of its operand, unless
  // argument-dependent lookup looks for no class with an operand of this type.
  auto MakeFriend(Candidate& candidate) -> void;

  // Returns whether C++ knows each class that an impl names. Without that, it
  // has no such operands. To export a class only to look for its operators can
  // be an error.
  auto AreOperandsInCpp(const FoundImpl& found) -> bool;

  Context* context_;
  clang::OverloadedOperatorKind op_kind_;
  llvm::SmallVector<ExportedOperators::UnseenImpl> unseen_;
};
}  // namespace

auto OperatorFinder::ImportImpls(SemIR::ClassId class_id, OperatorScope scope)
    -> void {
  auto ir_id = GetClassDefiningIR(*context_, context_->classes().Get(class_id));
  // The impls of the API file of this file are always imported.
  if (!ir_id.has_value() || ir_id == SemIR::ImportIRId::Local ||
      ir_id == SemIR::ImportIRId::ApiForImpl ||
      ir_id == SemIR::ImportIRId::Cpp) {
    return;
  }
  const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
  auto decl = SemIR::GetCanonicalFileAndInstId(
      &context_->sem_ir(),
      context_->classes().Get(class_id).first_owning_decl_id);
  auto is_same_class = [&](SemIR::ClassId file_class_id) {
    return SemIR::GetCanonicalFileAndInstId(
               &file, file.classes().Get(file_class_id).first_owning_decl_id) ==
           decl;
  };

  auto& imported = context_->cpp_context()->exported_operators().imported_impls;
  for (auto [impl_id, impl] : file.impls().enumerate()) {
    std::pair key(ir_id, impl_id);
    if (imported.Contains(key) || !FindOperatorMember(file, impl, op_kind_) ||
        SemIR::GetCanonicalFileAndInstId(&file, impl.latest_decl_id()).first !=
            &file) {
      continue;
    }
    auto self_class_id = GetSelfClassId(file, impl);
    if (!self_class_id.has_value() ||
        GetOperatorScope(file, impl, self_class_id) != scope) {
      continue;
    }
    bool is_for_class = false;
    if (scope == OperatorScope::SelfClass) {
      is_for_class = is_same_class(self_class_id);
    } else {
      VisitOperandClassesOfFile(file, impl, [&](SemIR::ClassId operand_id) {
        is_for_class |= is_same_class(operand_id);
      });
    }
    if (!is_for_class) {
      continue;
    }
    if (MissingCppTypeFinder(*context_, file).IsNeededForOperator(impl)) {
      // The C++ code of this file can still declare it.
      unseen_.push_back(key);
      continue;
    }
    ImportId(*context_, ir_id, impl_id);
    imported.Insert(key);
  }
}

auto OperatorFinder::ImportFriends() -> void {
  for (auto class_id : GetClassesInCpp(*context_)) {
    ImportImpls(class_id, OperatorScope::OperandClass);
  }
}

auto OperatorFinder::FindImpls() -> llvm::SmallVector<FoundImpl> {
  llvm::SmallVector<FoundImpl> found;
  for (auto [impl_id, impl] : context_->impls().enumerate()) {
    if (!FindOperatorMember(context_->sem_ir(), impl, op_kind_) ||
        impl.witness_id == SemIR::ErrorInst::InstId) {
      continue;
    }
    auto self_class_id = GetSelfClassId(context_->sem_ir(), impl);
    if (!self_class_id.has_value()) {
      continue;
    }
    if (!impl.is_complete()) {
      unseen_.push_back({SemIR::ImportIRId::Local, impl_id});
      continue;
    }
    // The file that has the impl decides about its scope.
    auto [file, decl_id] = SemIR::GetCanonicalFileAndInstId(
        &context_->sem_ir(), impl.latest_decl_id());
    const auto& file_impl = file->impls().Get(
        file->insts().GetAs<SemIR::ImplDecl>(decl_id).impl_id);
    auto file_class_id = GetSelfClassId(*file, file_impl);
    if (file_class_id.has_value()) {
      found.push_back(
          {.impl_id = impl_id,
           .self_class_id = self_class_id,
           .scope = GetOperatorScope(*file, file_impl, file_class_id),
           .is_local = file == &context_->sem_ir()});
    }
  }
  return found;
}

auto OperatorFinder::MakeCandidate(const FoundImpl& found,
                                   clang::DeclContext* decl_context)
    -> std::optional<Candidate> {
  const auto& impl = context_->impls().Get(found.impl_id);
  const auto& interface =
      context_->interfaces().Get(impl.interface.interface_id);
  auto member = FindOperatorMember(context_->sem_ir(), impl, op_kind_);
  CARBON_CHECK(member);
  auto op_name_id = context_->core_identifiers().AddNameId(member->op_name);

  // Find the member in the impl's witness table. An imported impl's scope has
  // no members, so name lookup cannot find it there.
  SemIR::LocId loc_id(impl.definition_id.has_value() ? impl.definition_id
                                                     : impl.latest_decl_id());
  auto op_lookup = LookupNameInExactScope(
      *context_, loc_id, op_name_id, interface.scope_with_self_id,
      context_->name_scopes().Get(interface.scope_with_self_id));
  auto assoc_entity = op_lookup.is_found()
                          ? context_->insts().TryGetAs<SemIR::AssociatedEntity>(
                                context_->constant_values().GetConstantInstId(
                                    op_lookup.target_inst_id()))
                          : std::nullopt;
  if (!assoc_entity) {
    return std::nullopt;
  }
  auto fn_type = TryGetImplMemberFunction(*context_, impl, assoc_entity->index);
  if (!fn_type || !context_->functions()
                       .Get(fn_type->function_id)
                       .self_param_id.has_value()) {
    return std::nullopt;
  }

  ExportedOperator op = {.kind = op_kind_,
                         .fn_type = *fn_type,
                         .member_name_id = op_name_id,
                         .impl_scope_id = impl.scope_id,
                         .decl_context = decl_context};
  // C++ does not see an impl whose operand or result type has no C++ type.
  auto operands = MapOperatorOperandsToCpp(*context_, loc_id, op);
  if (!operands) {
    unseen_.push_back({SemIR::ImportIRId::Local, found.impl_id});
    return std::nullopt;
  }
  return Candidate{.impl_id = found.impl_id,
                   .self_class_id = found.self_class_id,
                   .loc_id = loc_id,
                   .op = op,
                   .operands = std::move(*operands)};
}

auto OperatorFinder::MakeFriend(Candidate& candidate) -> void {
  VisitAssociatedCarbonClasses(
      context_->sem_ir(), candidate.operands.cpp_types.front(),
      [&](clang::CXXRecordDecl* record_decl, SemIR::ClassId /*class_id*/) {
        if (!candidate.op.friend_class) {
          candidate.op.friend_class = record_decl;
          candidate.op.decl_context =
              record_decl->getEnclosingNamespaceContext();
        }
      });
}

auto OperatorFinder::FindMembers(SemIR::ClassId class_id,
                                 clang::CXXRecordDecl* record_decl)
    -> llvm::SmallVector<Candidate> {
  ImportImpls(class_id, OperatorScope::SelfClass);

  llvm::SmallVector<Candidate> candidates;
  for (const auto& found : FindImpls()) {
    if (found.self_class_id != class_id ||
        (!found.is_local && found.scope != OperatorScope::SelfClass)) {
      continue;
    }
    if (auto candidate = MakeCandidate(found, record_decl)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  return candidates;
}

auto OperatorFinder::AreOperandsInCpp(const FoundImpl& found) -> bool {
  const auto& impl = context_->impls().Get(found.impl_id);
  bool all_known = true;
  VisitNamesInTypeStructure(
      context_->sem_ir(),
      context_->constant_values().GetConstantInstId(impl.self_id),
      impl.interface, [&](const SemIR::EntityWithParamsBase* entity) {
        // A class of `Core` can have another type in C++, such as `int`.
        if (entity &&
            !context_->clang_decls().Lookup(entity->first_decl_id()) &&
            SemIR::GetCanonicalFileAndInstId(&context_->sem_ir(),
                                             entity->first_decl_id())
                    .first->package_id() != PackageNameId::Core) {
          all_known = false;
        }
      });
  return all_known;
}

auto OperatorFinder::FindNonMembers(clang::NamespaceDecl* namespace_decl)
    -> llvm::SmallVector<Candidate> {
  ImportFriends();

  llvm::SmallVector<Candidate> candidates;
  for (const auto& found : FindImpls()) {
    if (found.is_local || found.scope != OperatorScope::OperandClass ||
        !AreOperandsInCpp(found)) {
      continue;
    }
    auto candidate = MakeCandidate(found, namespace_decl);
    if (!candidate) {
      continue;
    }
    MakeFriend(*candidate);
    if (candidate->op.friend_class &&
        candidate->op.decl_context->getPrimaryContext() ==
            namespace_decl->getPrimaryContext()) {
      candidates.push_back(std::move(*candidate));
    }
  }
  return candidates;
}

auto OperatorFinder::CanSeeAny(
    llvm::ArrayRef<ExportedOperators::UnseenImpl> impls,
    clang::DeclContext* decl_context) -> bool {
  return llvm::any_of(impls, [&](ExportedOperators::UnseenImpl unseen) {
    auto [ir_id, impl_id] = unseen;
    if (ir_id != SemIR::ImportIRId::Local) {
      const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
      return !MissingCppTypeFinder(*context_, file)
                  .IsNeededForOperator(file.impls().Get(impl_id));
    }
    const auto& impl = context_->impls().Get(impl_id);
    return impl.is_complete() && MakeCandidate({.impl_id = impl_id,
                                                .self_class_id = GetSelfClassId(
                                                    context_->sem_ir(), impl)},
                                               decl_context)
                                     .has_value();
  });
}

// C++ can't have two operators with the same signature. Returns the one of
// these that it has: the one with no `const` operand. If there is not exactly
// one, C++ keeps what it has, which can be none.
static auto ChooseOperator(
    llvm::ArrayRef<const Candidate*> same,
    llvm::function_ref<auto(const Candidate&)->bool> is_exported)
    -> const Candidate* {
  if (same.size() == 1) {
    return same.front();
  }
  const Candidate* kept = nullptr;
  llvm::SmallVector<const Candidate*> non_const;
  for (const auto* candidate : same) {
    if (!candidate->operands.has_const) {
      non_const.push_back(candidate);
    }
    if (is_exported(*candidate) && (!kept || kept->operands.has_const)) {
      kept = candidate;
    }
  }
  return non_const.size() == 1 ? non_const.front() : kept;
}

auto ExportOperatorsToCpp(Context& context, clang::DeclContext* decl_context,
                          clang::OverloadedOperatorKind op_kind)
    -> ExportedOperatorDecls {
  ExportedOperatorDecls result;
  auto& state = context.cpp_context()->exported_operators();
  auto* record_decl = dyn_cast<clang::CXXRecordDecl>(decl_context);
  std::pair<const clang::DeclContext*, clang::OverloadedOperatorKind> question(
      decl_context, op_kind);
  // The import of an impl can add others, so count them before.
  auto num_impls = static_cast<int>(context.impls().size());
  // The friends in a namespace also depend on the classes.
  auto num_classes =
      record_decl ? 0 : static_cast<int>(GetClassesInCpp(context).size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls &&
      last.value().num_classes == num_classes) {
    auto unseen = last.value().unseen;
    if (!OperatorFinder(context, op_kind).CanSeeAny(unseen, decl_context)) {
      return result;
    }
  }

  OperatorFinder finder(context, op_kind);
  llvm::SmallVector<Candidate> candidates;
  if (record_decl) {
    auto class_info =
        SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record_decl);
    // TODO: Support generic classes.
    if (!class_info || class_info->second.specific_id.has_value() ||
        context.classes()
            .Get(class_info->second.class_id)
            .generic_id.has_value()) {
      return result;
    }
    candidates = finder.FindMembers(class_info->second.class_id, record_decl);
  } else {
    candidates =
        finder.FindNonMembers(cast<clang::NamespaceDecl>(decl_context));
  }

  auto is_exported = [&](const Candidate& candidate) {
    return state.functions.Contains(std::pair(candidate.impl_id, op_kind));
  };
  for (auto& candidate : candidates) {
    llvm::SmallVector<const Candidate*> same;
    for (const auto& other : candidates) {
      if (other.self_class_id == candidate.self_class_id &&
          other.operands.cpp_types == candidate.operands.cpp_types) {
        same.push_back(&other);
      }
    }
    std::pair key(candidate.impl_id, op_kind);
    bool is_visible = ChooseOperator(same, is_exported) == &candidate;
    if (is_visible && !is_exported(candidate)) {
      candidate.op.is_replacement = llvm::any_of(
          same, [&](const Candidate* other) { return is_exported(*other); });
      auto* function_decl =
          ExportOperatorFunctionToCpp(context, candidate.loc_id, candidate.op);
      state.functions.Insert(key, function_decl);
      if (function_decl) {
        state.undefined.push_back({.loc_id = candidate.loc_id,
                                   .op = candidate.op,
                                   .function_decl = function_decl});
      }
    }
    if (auto lookup = state.functions.Lookup(key); lookup && lookup.value()) {
      (is_visible ? result.visible : result.hidden).push_back(lookup.value());
    }
  }
  state.answers.Update(question, {.num_impls = num_impls,
                                  .num_classes = num_classes,
                                  .unseen = std::move(finder).unseen()});
  return result;
}

auto DefineUsedOperators(Context& context) -> bool {
  auto& undefined = context.cpp_context()->exported_operators().undefined;
  auto* used_begin =
      std::stable_partition(undefined.begin(), undefined.end(),
                            [](const ExportedOperators::Undefined& item) {
                              return !item.function_decl->isUsed();
                            });
  llvm::SmallVector<ExportedOperators::Undefined> used(used_begin,
                                                       undefined.end());
  undefined.erase(used_begin, undefined.end());
  for (const auto& item : used) {
    DefineExportedOperatorFunction(context, item.loc_id, item.op,
                                   item.function_decl);
  }
  return !used.empty();
}

}  // namespace Carbon::Check
