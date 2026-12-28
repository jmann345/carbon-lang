// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/read_only_ast_source.h"

#include <optional>

#include "clang/AST/Decl.h"
#include "clang/AST/DeclBase.h"
#include "clang/AST/DeclContextInternals.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/sem_ir/cpp_domain.h"

namespace Carbon::SemIR {

char ReadOnlyASTSource::id;

auto ReadOnlyASTSource::GetCarbonOwnedDeclAsLookupContext(
    clang::DeclContext* decl_context) const -> std::optional<ClangDecl> {
  auto* decl = cast<clang::Decl>(
      const_cast<clang::DeclContext*>(decl_context->getPrimaryContext()));
  if (isa<clang::FunctionDecl>(decl)) {
    // We can't perform name lookups into a function, and they don't have
    // `ClangDeclKey`s in the abstract anyway.
    return std::nullopt;
  }
  auto key = SemIR::ClangDeclKey::ForNonFunctionDecl(decl);
  auto decl_id = sem_ir_.clang_decls().LookupId(key);
  if (!decl_id.has_value()) {
    return std::nullopt;
  }
  auto clang_decl = sem_ir_.clang_decls().Get(decl_id);
  if (clang_decl.is_imported) {
    // This is imported from C++, presumably from a Clang AST file, so it's not
    // our responsibility to provide its name lookup results.
    return std::nullopt;
  }
  return clang_decl;
}

auto ReadOnlyASTSource::completeVisibleDeclsMap(
    const clang::DeclContext* const_decl_context) -> void {
  // Clang expects us to modify the DeclContext but passes it as `const`.
  // TODO: Fix clang to pass in a mutable DeclContext.
  auto* decl_context = const_cast<clang::DeclContext*>(const_decl_context);

  if (!GetCarbonOwnedDeclAsLookupContext(decl_context)) {
    return;
  }

  // `ASTReader::completeVisibleDeclsMap` unconditionally clears external
  // visible storage, even for DeclContexts it does not own. Restore it for
  // Carbon-owned DeclContexts so future lookups continue to query us.
  auto* primary_context = decl_context->getPrimaryContext();
  primary_context->setHasExternalVisibleStorage(true);

  if (auto* lookup_map = primary_context->getLookupPtr();
      lookup_map && !lookup_map->empty()) {
    // `setHasExternalVisibleStorage(true)` sets
    // `NeedToReconcileExternalVisibleStorage`, which would otherwise mark all
    // already-resolved entries as needing another external lookup. Trigger
    // reconciliation now and clear `hasExternalDecls` on all existing entries
    // so we don't re-export or re-diagnose them.
    //
    // Note that this only clears out external decls from an AST file, despite
    // its name. External visible decls already added by other AST sources, such
    // as this one, are retained.
    SetNoExternalVisibleDeclsForName(primary_context,
                                     lookup_map->begin()->first);
    for (auto& [_, decls] : *lookup_map) {
      decls.removeExternalDecls();
    }
  }
}

// Get the offset for each field in a class, and the offset of its base class,
// if any.
//
// Returns true on success, false if any error occurs.
static auto CalculateCppSubobjectOffsets(
    const File& sem_ir, ClassType class_type,
    llvm::DenseMap<const clang::FieldDecl*, uint64_t>& field_offsets,
    clang::CharUnits& base_offset) -> bool {
  auto class_info = sem_ir.classes().Get(class_type.class_id);
  const auto& class_scope = sem_ir.name_scopes().Get(class_info.scope_id);

  // Every field of a `union` is at offset zero; the layout is not advanced
  // between fields (docs/design/unions.md, "Layout"). The record's size and
  // alignment come from `GetCompleteTypeInfo` in `layoutRecordType`, which
  // for a union reads the `CustomLayoutType` block.
  auto class_layout = SemIR::ObjectLayout::Empty();
  for (const auto& struct_field :
       class_info.GetStructTypeFields(sem_ir, class_type.specific_id)) {
    auto field_type_id =
        sem_ir.types().GetTypeIdForTypeInstId(struct_field.type_inst_id);
    auto field_layout =
        sem_ir.types().GetCompleteTypeInfo(field_type_id).object_layout;
    auto offset = class_info.is_union ? ObjectSize::Zero()
                                      : class_layout.FieldOffset(field_layout);

    if (struct_field.name_id == NameId::Base) {
      // This isn't zero if the class adds the pointer to the vtable.
      base_offset = clang::CharUnits::fromQuantity(offset.bytes());
    }

    // Use the field's name to look up the corresponding entry in the
    // class. If it's a `FieldDecl`, write out the offset of the
    // corresponding `clang::FieldDecl`.
    auto class_field =
        LookupClassFieldByStructField(sem_ir, class_scope, struct_field);
    if (class_field) {
      const auto* clang_decl = sem_ir.clang_decls().Lookup(
          class_field->inst_id, class_type.specific_id);
      if (!clang_decl) {
        return false;
      }

      auto* cpp_field_decl = cast<clang::FieldDecl>(clang_decl->decl());
      field_offsets.insert({cpp_field_decl, offset.bits()});
    }

    if (!class_info.is_union) {
      class_layout.AppendField(field_layout);
    }
  }

  return true;
}

auto ReadOnlyASTSource::layoutRecordType(
    const clang::RecordDecl* record_decl, uint64_t& size, uint64_t& alignment,
    llvm::DenseMap<const clang::FieldDecl*, uint64_t>& field_offsets,
    llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>& base_offsets,
    llvm::DenseMap<const clang::CXXRecordDecl*, clang::CharUnits>&
    /*vbase_offsets*/) -> bool {
  auto carbon_class_info = GetAsCarbonOwnedClass(sem_ir_, record_decl);
  if (!carbon_class_info) {
    return false;
  }
  auto& [class_type_id, class_type] = *carbon_class_info;
  if (sem_ir_.cpp_file()) {
    if (auto* exported = sem_ir_.cpp_file()->cpp_domain()->exported_decls()) {
      const auto* file = exported->GetCompletingFile(record_decl->getFirstDecl());
      if (file && file != &sem_ir_) {
        return false;
      }
    }
  }

  const auto* class_decl = dyn_cast<clang::CXXRecordDecl>(record_decl);
  if (class_decl && class_decl->getNumVBases() != 0) {
    // TODO: Support deriving from a C++ class with virtual bases. Such a class
    // is final in Carbon for now, so this class has been diagnosed, and any
    // layout will do. Clang makes one.
    return false;
  }

  // Set the overall size and alignment.
  auto layout =
      sem_ir_.types().GetCompleteTypeInfo(class_type_id).object_layout;
  size = layout.size.bits();
  alignment = layout.alignment.bits();

  // Fill in `field_offsets`.
  auto base_offset = clang::CharUnits::Zero();
  CalculateCppSubobjectOffsets(sem_ir_, class_type, field_offsets, base_offset);

  // Fill in the offsets of the members that are no Carbon fields: a bit-field
  // for each byte of tail padding at the end of the class, see
  // `ExportTailPaddingToCpp`, or one member that covers the object, see
  // `ExportObjectBytesToCpp`.
  llvm::SmallVector<const clang::FieldDecl*> padding_bytes;
  for (const auto* decl : record_decl->noload_decls()) {
    const auto* field_decl = dyn_cast<clang::FieldDecl>(decl);
    if (!field_decl) {
      continue;
    }
    if (field_decl->isUnnamedBitField()) {
      padding_bytes.push_back(field_decl);
    } else {
      field_offsets.insert({field_decl, 0});
    }
  }
  uint64_t padding_offset =
      size - ObjectSize::Bytes(padding_bytes.size()).bits();
  for (const auto* field_decl : padding_bytes) {
    field_offsets.insert({field_decl, padding_offset});
    padding_offset += ObjectSize::Bytes(1).bits();
  }

  // Add offset for base class, if any.
  if (class_decl && !class_decl->bases().empty()) {
    CARBON_CHECK(class_decl->getNumBases() == 1,
                 "Carbon class with multiple bases");
    const auto& base = *class_decl->bases_begin();
    base_offsets.insert(
        {base.getType()->getAsCXXRecordDecl()->getCanonicalDecl(),
         base_offset});
  }

  return true;
}

}  // namespace Carbon::SemIR
