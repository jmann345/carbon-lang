// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/name_scope.h"

#include <optional>
#include <tuple>
#include <utility>

#include "toolchain/base/kind_switch.h"
#include "toolchain/base/value_store_impl.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/impl.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/interface.h"
#include "toolchain/sem_ir/named_constraint.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::SemIR {

NameScopeStore::NameScopeStore(const File* file)
    // 1 reserved untagged id because the Package NameScope is used across
    // Files.
    : file_(file), values_(file->check_ir_id(), 1) {}

auto NameScope::Print(llvm::raw_ostream& out) const -> void {
  out << "{inst: " << inst_id_ << ", parent_scope: " << parent_scope_id_
      << ", has_error: " << (has_error_ ? "true" : "false");

  out << ", extended_scopes: [";
  llvm::ListSeparator scope_sep;
  for (auto id : extended_scopes_) {
    out << scope_sep << id;
  }
  out << "]";

  out << ", names: {";
  llvm::ListSeparator sep;
  for (auto entry : names_) {
    if (entry.result.is_poisoned()) {
      continue;
    }
    out << sep << entry.name_id << ": " << entry.result.target_inst_id();
  }
  out << "}";

  out << "}";
}

auto NameScope::AddRequired(Entry name_entry) -> void {
  CARBON_CHECK(!name_entry.result.is_poisoned(),
               "Cannot add a poisoned name: {0}.", name_entry.name_id);
  auto add_name = [&] {
    EntryId index(names_.size());
    names_.push_back(name_entry);
    return index;
  };
  auto result = name_map_.Insert(name_entry.name_id, add_name);
  if (!result.is_inserted()) {
    // A required name can overwrite poison.
    auto& name = names_[result.value().index];
    CARBON_CHECK(name.result.is_poisoned(), "Failed to add required name: {0}",
                 name_entry.name_id);
    name = name_entry;
  }
}

auto NameScope::LookupOrAdd(NameId name_id, InstId inst_id,
                            AccessKind access_kind)
    -> std::pair<bool, EntryId> {
  auto insert_result = name_map_.Insert(name_id, EntryId(names_.size()));
  if (!insert_result.is_inserted()) {
    return {false, EntryId(insert_result.value())};
  }

  names_.push_back({.name_id = name_id,
                    .result = ScopeLookupResult::MakeWrappedLookupResult(
                        inst_id, access_kind)});
  return {true, EntryId(names_.size() - 1)};
}

auto NameScope::LookupOrPoison(LocId loc_id, NameId name_id)
    -> std::optional<EntryId> {
  if (!name_id.AsIdentifierId().has_value()) {
    return Lookup(name_id);
  }

  auto insert_result = name_map_.Insert(name_id, EntryId(names_.size()));
  if (insert_result.is_inserted()) {
    names_.push_back({.name_id = name_id,
                      .result = ScopeLookupResult::MakePoisoned(loc_id)});
    return std::nullopt;
  }
  return insert_result.value();
}

auto NameScopeStore::GetInstIfValid(NameScopeId scope_id) const
    -> std::pair<InstId, std::optional<Inst>> {
  if (!scope_id.has_value()) {
    return {InstId::None, std::nullopt};
  }
  auto inst_id = Get(scope_id).inst_id();
  if (!inst_id.has_value()) {
    return {InstId::None, std::nullopt};
  }
  return {inst_id, file_->insts().Get(inst_id)};
}

auto NameScopeStore::IsPrivateWithinNamespace(NameId name_id,
                                              NameScopeId parent_scope_id) const
    -> bool {
  if (!name_id.has_value() || !parent_scope_id.has_value()) {
    return false;
  }
  const auto& scope = Get(parent_scope_id);
  if (auto entry_id = scope.Lookup(name_id)) {
    return scope.GetEntry(*entry_id).result.access_kind() ==
               AccessKind::Private &&
           InstIs<Namespace>(parent_scope_id);
  }
  return false;
}

auto NameScopeStore::GetDeclNameAndParent(InstId decl_id) const
    -> std::pair<NameId, NameScopeId> {
  auto inst = file_->insts().Get(decl_id);
  CARBON_KIND_SWITCH(inst) {
    case CARBON_KIND(SemIR::ClassDecl class_decl): {
      const auto& class_info = file_->classes().Get(class_decl.class_id);
      return {class_info.name_id, class_info.parent_scope_id};
    }
    case CARBON_KIND(SemIR::FunctionDecl function_decl): {
      const auto& function = file_->functions().Get(function_decl.function_id);
      return {function.name_id, function.parent_scope_id};
    }
    case CARBON_KIND(SemIR::InterfaceDecl interface_decl): {
      const auto& interface =
          file_->interfaces().Get(interface_decl.interface_id);
      return {interface.name_id, interface.parent_scope_id};
    }
    case CARBON_KIND(SemIR::InterfaceWithSelfDecl interface_with_self_decl): {
      // This scope has no name of its own. The interface itself encloses it.
      return {NameId::None, file_->interfaces()
                                .Get(interface_with_self_decl.interface_id)
                                .scope_without_self_id};
    }
    case CARBON_KIND(SemIR::NamedConstraintDecl named_constraint_decl): {
      const auto& constraint = file_->named_constraints().Get(
          named_constraint_decl.named_constraint_id);
      return {constraint.name_id, constraint.parent_scope_id};
    }
    case CARBON_KIND(
        SemIR::NamedConstraintWithSelfDecl named_constraint_with_self_decl): {
      return {NameId::None,
              file_->named_constraints()
                  .Get(named_constraint_with_self_decl.named_constraint_id)
                  .scope_without_self_id};
    }
    case CARBON_KIND(SemIR::ImplDecl impl_decl): {
      const auto& impl = file_->impls().Get(impl_decl.impl_id);
      return {impl.name_id, impl.parent_scope_id};
    }
    case CARBON_KIND(SemIR::Namespace ns): {
      const auto& scope = Get(ns.name_scope_id);
      return {scope.name_id(), scope.parent_scope_id()};
    }
    default: {
      CARBON_FATAL("Unexpected declaration {0}", inst);
    }
  }
}

auto NameScopeStore::IsPrivateToLibrary(NameId name_id,
                                        NameScopeId parent_scope_id) const
    -> bool {
  const auto* name_scopes = this;
  while (!name_scopes->IsPrivateWithinNamespace(name_id, parent_scope_id)) {
    if (!parent_scope_id.has_value()) {
      // This is declared in a function.
      return true;
    }
    if (name_scopes->InstIs<Namespace>(parent_scope_id)) {
      return false;
    }
    // Look at the enclosing scope next, in the file that declares it.
    auto [file, scope_decl_id] = GetCanonicalFileAndInstId(
        name_scopes->file_, name_scopes->Get(parent_scope_id).inst_id());
    name_scopes = &file->name_scopes();
    std::tie(name_id, parent_scope_id) =
        name_scopes->GetDeclNameAndParent(scope_decl_id);
  }
  return true;
}

}  // namespace Carbon::SemIR

namespace Carbon {
template class ValueStore<SemIR::NameScopeId, SemIR::NameScope,
                          Tag<SemIR::CheckIRId>>;
}
