// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/base_path.h"

#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/CXXInheritance.h"
#include "clang/AST/DeclCXX.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/type_completion.h"

namespace Carbon::Check {

// Finds the `base` field of the layout of the C++ class `derived_type_id` that
// holds its base subobject of class `base_decl`. Returns the field's position
// and type, or `None` for both when there is no such field, as for a base whose
// type import did not map.
static auto FindCppBaseField(Context& context, SemIR::LocId loc_id,
                             SemIR::TypeId derived_type_id,
                             const clang::CXXRecordDecl* base_decl)
    -> std::pair<SemIR::ElementIndex, SemIR::TypeId> {
  std::pair<SemIR::ElementIndex, SemIR::TypeId> none = {
      SemIR::ElementIndex::None, SemIR::TypeId::None};
  if (!TryToCompleteType(context, derived_type_id, loc_id)) {
    return none;
  }
  auto class_type = context.types().GetAs<SemIR::ClassType>(derived_type_id);
  auto repr_id = context.classes()
                     .Get(class_type.class_id)
                     .GetObjectRepr(context.sem_ir(), class_type.specific_id);
  auto layout = context.types().TryGetAs<SemIR::CustomLayoutType>(repr_id);
  if (!layout) {
    return none;
  }
  for (auto [i, field] :
       llvm::enumerate(context.struct_type_fields().Get(layout->fields_id))) {
    if (field.name_id != SemIR::NameId::Base) {
      continue;
    }
    auto field_type_id =
        context.types().GetTypeIdForTypeInstId(field.type_inst_id);
    auto* field_decl = GetImportedCppRecordDecl(context, field_type_id);
    if (field_decl &&
        field_decl->getCanonicalDecl() == base_decl->getCanonicalDecl()) {
      return {SemIR::ElementIndex(i), field_type_id};
    }
  }
  return none;
}

auto ComputeCppBasePath(Context& context, SemIR::LocId loc_id,
                        SemIR::TypeId derived_type_id,
                        SemIR::TypeId base_type_id)
    -> std::optional<llvm::SmallVector<CppBaseStep>> {
  auto* derived_decl = GetImportedCppRecordDecl(context, derived_type_id);
  auto* base_decl = GetImportedCppRecordDecl(context, base_type_id);
  if (!derived_decl || !base_decl ||
      !TryToCompleteType(context, derived_type_id, loc_id)) {
    return std::nullopt;
  }
  derived_decl = derived_decl->getDefinition();
  if (!derived_decl) {
    return std::nullopt;
  }

  clang::CXXBasePaths paths(/*FindAmbiguities=*/true, /*RecordPaths=*/true,
                            /*DetectVirtual=*/false);
  if (!derived_decl->isDerivedFrom(base_decl, paths) ||
      paths.isAmbiguous(context.ast_context().getCanonicalTagType(base_decl))) {
    return std::nullopt;
  }

  // A base that is not ambiguous has one subobject. When more than one path
  // reaches it, they meet at a virtual base, so every path has a virtual step
  // and checking the first is enough.
  llvm::SmallVector<CppBaseStep> steps;
  auto step_type_id = derived_type_id;
  for (const auto& element : paths.front()) {
    if (element.Base->isVirtual()) {
      return std::nullopt;
    }
    auto [index, next_type_id] =
        FindCppBaseField(context, loc_id, step_type_id,
                         element.Base->getType()->getAsCXXRecordDecl());
    if (!index.has_value()) {
      return std::nullopt;
    }
    steps.push_back({.derived_type_id = step_type_id,
                     .index = index,
                     .base_type_id = next_type_id});
    step_type_id = next_type_id;
  }
  return steps;
}

}  // namespace Carbon::Check
