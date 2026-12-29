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
#include "clang/AST/ExprCXX.h"
#include "clang/AST/TypeLoc.h"
#include "clang/Sema/Lookup.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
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

// Returns the file that `class_info` of `file` comes from, and the class in it.
// An import can refer to any declaration of the class, so its declarations are
// not compared.
static auto GetCanonicalClass(const SemIR::File& file,
                              const SemIR::Class& class_info)
    -> std::pair<const SemIR::File*, SemIR::ClassId> {
  auto decl_id = class_info.latest_decl_id();
  if (!decl_id.has_value()) {
    return {&file, SemIR::ClassId::None};
  }
  auto [class_file, inst_id] = SemIR::GetCanonicalFileAndInstId(&file, decl_id);
  auto class_decl = class_file->insts().TryGetAs<SemIR::ClassDecl>(inst_id);
  return {class_file, class_decl ? class_decl->class_id : SemIR::ClassId::None};
}

// Returns whether an impl of another file is for the class `class_info` of this
// file, and not generic.
static auto IsImplForClass(Context& context, const SemIR::File& impl_file,
                           const SemIR::Impl& impl,
                           const SemIR::Class& class_info) -> bool {
  auto self_const_id = GetCanonicalFacet(
      impl_file, impl_file.constant_values().Get(impl.self_id));
  auto self_type =
      impl_file.constant_values().TryGetInstAs<SemIR::ClassType>(self_const_id);
  if (!self_type || impl.generic_id.has_value()) {
    return false;
  }
  auto impl_class = GetCanonicalClass(
      impl_file, impl_file.classes().Get(self_type->class_id));
  return impl_class.second.has_value() &&
         impl_class == GetCanonicalClass(context.sem_ir(), class_info);
}

// Returns the impls that are for this class alone and that `is_wanted` accepts
// with the file they are in. Only the impls in this IR or in the class's own IR
// are found, so the result does not depend on which other impls happen to be
// imported. Those in the class's own IR are imported here, so they are found
// however the class reached this IR.
static auto FindClassImpls(
    Context& context, SemIR::ClassType class_type,
    llvm::function_ref<auto(const SemIR::File&, const SemIR::Impl&)->bool>
        is_wanted) -> llvm::SmallVector<SemIR::ImplId> {
  const auto& class_info = context.classes().Get(class_type.class_id);
  auto class_ir = GetClassDefiningIR(context, class_info);
  if (class_ir.has_value() && class_ir != SemIR::ImportIRId::Local &&
      class_ir != SemIR::ImportIRId::Cpp) {
    const auto& import_ir = *context.import_irs().Get(class_ir).sem_ir;
    for (auto [impl_id, impl] : import_ir.impls().enumerate()) {
      if (impl.interface.interface_id.has_value() &&
          is_wanted(import_ir, impl) &&
          IsImplForClass(context, import_ir, impl, class_info)) {
        ImportId(context, class_ir, impl_id);
      }
    }
  }

  auto class_type_id =
      GetClassType(context, class_type.class_id, class_type.specific_id);
  auto class_const_id =
      GetCanonicalFacet(context.sem_ir(), class_type_id.AsConstantId());
  llvm::SmallVector<SemIR::ImplId> impl_ids;
  for (auto [impl_id, impl] : context.impls().enumerate()) {
    if (impl.generic_id.has_value() ||
        !impl.interface.interface_id.has_value() ||
        impl.witness_id == SemIR::ErrorInst::InstId ||
        !is_wanted(context.sem_ir(), impl)) {
      continue;
    }
    auto impl_ir =
        GetCanonicalImportIRInst(context, impl.latest_decl_id()).ir_id();
    if (impl_ir != SemIR::ImportIRId::Local && impl_ir != class_ir) {
      continue;
    }
    if (GetCanonicalFacet(context.sem_ir(),
                          context.constant_values().Get(impl.self_id)) ==
        class_const_id) {
      impl_ids.push_back(impl_id);
    }
  }
  return impl_ids;
}

// Returns the canonical type of the C++ parameter for an operand, without
// `const`, or a null type if there is no C++ type.
static auto MapOperandTypeToCpp(Context& context, SemIR::TypeId type_id)
    -> clang::QualType {
  auto& ast_context = context.ast_context();
  auto cpp_type = MapToCppType(context, type_id, /*diagnose=*/false);
  if (!cpp_type.isNull() &&
      (cpp_type->isRecordType() || cpp_type->isArrayType())) {
    cpp_type =
        ast_context.getLValueReferenceType(ast_context.getConstType(cpp_type));
  }
  return cpp_type.isNull() ? cpp_type
                           : cpp_type.getCanonicalType().getUnqualifiedType();
}

// Returns the operands that the interface of an operator impl names, or
// `nullopt` if one has no C++ type. The signature of the operator, which C++
// needs to call it, can have other types that C++ doesn't have.
static auto MapInterfaceOperandsToCpp(Context& context, const SemIR::Impl& impl)
    -> std::optional<ExportedOperatorOperands> {
  ExportedOperatorOperands operands = {.cpp_types = {}, .has_const = false};
  auto specific_id = impl.interface.specific_id;
  if (!specific_id.has_value()) {
    return operands;
  }
  for (auto arg_id : context.inst_blocks().Get(
           context.specifics().Get(specific_id).args_id)) {
    auto type_id = context.types().GetTypeIdForTypeInstId(arg_id);
    auto cpp_type = MapOperandTypeToCpp(context, type_id);
    if (cpp_type.isNull()) {
      return std::nullopt;
    }
    operands.cpp_types.push_back(cpp_type);
    operands.has_const |= context.types().Is<SemIR::ConstType>(type_id);
  }
  return operands;
}

// Returns the Carbon class of an operand of the C++ type `type`, or of the
// elements if it is an array.
static auto GetOperandClass(Context& context, clang::QualType type)
    -> std::optional<std::pair<SemIR::TypeId, SemIR::ClassType>> {
  auto* record_decl = type.getNonReferenceType()
                          ->getBaseElementTypeUnsafe()
                          ->getAsCXXRecordDecl();
  return record_decl
             ? SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record_decl)
             : std::nullopt;
}

// Returns those of the operand types `other_types` that are classes derived
// from the Carbon class of an operand of the type `type`, if it has one.
static auto FindDerivedClasses(Context& context, clang::QualType type,
                               llvm::ArrayRef<clang::QualType> other_types)
    -> llvm::SmallVector<clang::QualType> {
  llvm::SmallVector<clang::QualType> derived_types;
  auto operand_class = GetOperandClass(context, type);
  if (!operand_class) {
    return derived_types;
  }
  for (auto other_type : other_types) {
    auto other_class = GetOperandClass(context, other_type);
    auto base_type_id = other_class ? other_class->first : SemIR::TypeId::None;
    while (base_type_id.has_value() && base_type_id != operand_class->first) {
      auto class_type = context.types().GetAs<SemIR::ClassType>(base_type_id);
      base_type_id = context.classes()
                         .Get(class_type.class_id)
                         .GetBaseType(context.sem_ir(), class_type.specific_id);
    }
    if (base_type_id.has_value() &&
        other_type.getNonReferenceType()->isRecordType()) {
      derived_types.push_back(other_type.getNonReferenceType());
    }
  }
  return derived_types;
}

// Returns the condition that the template parameter `param_type` is the operand
// type `type` or a class that is derived from it, but not from one of
// `derived_types`.
static auto BuildOperandCondition(Context& context, clang::SourceLocation loc,
                                  clang::QualType param_type,
                                  clang::QualType type,
                                  llvm::ArrayRef<clang::QualType> derived_types)
    -> clang::Expr* {
  auto& ast_context = context.ast_context();
  auto build_trait = [&](clang::QualType operand_type) -> clang::Expr* {
    return clang::TypeTraitExpr::Create(
        ast_context, ast_context.BoolTy, loc,
        operand_type->isRecordType() ? clang::TypeTrait::BTT_IsBaseOf
                                     : clang::TypeTrait::BTT_IsSame,
        {ast_context.getTrivialTypeSourceInfo(operand_type, loc),
         ast_context.getTrivialTypeSourceInfo(param_type, loc)},
        loc, /*Value=*/false);
  };
  auto& sema = context.clang_sema();
  clang::ExprResult condition = build_trait(type);
  for (auto derived_type : derived_types) {
    auto is_other = sema.CreateBuiltinUnaryOp(loc, clang::UO_LNot,
                                              build_trait(derived_type));
    condition = sema.CreateBuiltinBinOp(loc, clang::BO_LAnd, condition.get(),
                                        is_other.get());
  }
  return condition.get();
}

// Returns a new member operator of `record_decl` that C++ can't call:
//
//   template <typename T = void>
//   auto operator+(Operand) const -> void = delete;
//
// It is a template so that C++ prefers each other operator that is as good for
// the operands. C++ completes the class of a parameter for an operand of any
// type, which can be an error for a Carbon class. So for such a class, or an
// array of it, the template is
//
//   template <typename T> requires __is_base_of(Operand, T)
//   auto operator+(const T&) const -> void = delete;
//
// This excludes an object of one of `derived_types`.
static auto CreateDeletedOperator(
    Context& context, SemIR::LocId loc_id, clang::CXXRecordDecl* record_decl,
    clang::OverloadedOperatorKind op_kind,
    llvm::SmallVector<clang::QualType, 1> param_types,
    llvm::ArrayRef<clang::QualType> derived_types)
    -> clang::FunctionTemplateDecl* {
  auto& ast_context = context.ast_context();
  auto clang_loc = GetCppLocation(context, loc_id);
  auto name = ast_context.DeclarationNames.getCXXOperatorName(op_kind);

  auto* type_param = clang::TemplateTypeParmDecl::Create(
      ast_context, record_decl, clang_loc, clang_loc, /*D=*/0, /*P=*/0,
      &ast_context.Idents.get("T"), /*Typename=*/true, /*ParameterPack=*/false);
  clang::Expr* condition = nullptr;
  if (!param_types.empty() && GetOperandClass(context, param_types.front())) {
    auto param_type = ast_context.getTypeDeclType(type_param);
    condition =
        BuildOperandCondition(context, clang_loc, param_type,
                              ast_context.getUnqualifiedArrayType(
                                  param_types.front().getNonReferenceType()),
                              derived_types);
    param_types.front() = ast_context.getLValueReferenceType(
        ast_context.getConstType(param_type));
  } else {
    auto void_type = ast_context.VoidTy;
    type_param->setDefaultArgument(
        ast_context,
        clang::TemplateArgumentLoc(
            clang::TemplateArgument(void_type),
            ast_context.getTrivialTypeSourceInfo(void_type, clang_loc)));
  }

  // The interfaces of these operators have `ref self`, and the others `self`.
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  if (clang::CXXOperatorCallExpr::isAssignmentOp(op_kind) ||
      op_kind == clang::OO_PlusPlus || op_kind == clang::OO_MinusMinus) {
    ext_proto_info.RefQualifier = clang::RQ_LValue;
  } else {
    ext_proto_info.TypeQuals.addConst();
  }
  auto type = ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                          ext_proto_info);
  auto* type_info = ast_context.getTrivialTypeSourceInfo(type, clang_loc);
  auto* method_decl = clang::CXXMethodDecl::Create(
      ast_context, record_decl, clang_loc, {name, clang_loc}, type, type_info,
      clang::SC_None, /*UsesFPIntrin=*/false, /*isInline=*/true,
      clang::ConstexprSpecKind::Unspecified, clang_loc);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  auto type_loc = type_info->getTypeLoc().castAs<clang::FunctionProtoTypeLoc>();
  for (auto [i, param_type] : llvm::enumerate(param_types)) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, method_decl, clang_loc, clang_loc, /*Id=*/nullptr,
        param_type, ast_context.getTrivialTypeSourceInfo(param_type, clang_loc),
        clang::SC_None, /*DefArg=*/nullptr));
    // An instantiation takes the parameters from here.
    type_loc.setParam(i, params.back());
  }
  method_decl->setParams(params);
  method_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(
                "C++ can't call this operator of a Carbon impl"));

  clang::NamedDecl* template_param = type_param;
  auto* template_decl = clang::FunctionTemplateDecl::Create(
      ast_context, record_decl, clang_loc, name,
      clang::TemplateParameterList::Create(ast_context, clang_loc, clang_loc,
                                           {template_param}, clang_loc,
                                           condition),
      method_decl);
  method_decl->setDescribedFunctionTemplate(template_decl);
  method_decl->setAccess(clang::AS_public);
  template_decl->setAccess(clang::AS_public);
  record_decl->addHiddenDecl(template_decl);
  return template_decl;
}

auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          SemIR::ClassType class_type,
                          clang::OverloadedOperatorKind op_kind)
    -> std::optional<llvm::SmallVector<clang::NamedDecl*>> {
  auto& state = context.cpp_context()->exported_operators();
  std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>
      question(record_decl, op_kind);

  llvm::SmallVector<clang::NamedDecl*> exported;
  // `-` is both unary `Core.Negate` and binary `Core.SubWith`; C++ overload
  // resolution picks between their exports by the number of operands.
  struct MemberNames {
    CoreOperatorMember member;
    SemIR::NameId interface_name_id;
    SemIR::NameId op_name_id;
  };
  llvm::SmallVector<MemberNames, 2> members;
  for (auto member : GetCoreOperatorMembers(op_kind)) {
    members.push_back(
        {.member = member,
         .interface_name_id =
             context.core_identifiers().AddNameId(member.interface_name),
         .op_name_id = context.core_identifiers().AddNameId(member.op_name)});
  }
  CARBON_CHECK(!members.empty(), "Not an exported operator: {0}",
               static_cast<int>(op_kind));

  const auto& class_info = context.classes().Get(class_type.class_id);
  if (class_info.generic_id.has_value() || class_type.specific_id.has_value()) {
    // Only concrete non-generic classes are supported here.
    return exported;
  }

  auto is_operator_impl = [&](const SemIR::File& file,
                              const SemIR::Impl& impl) {
    const auto& interface = file.interfaces().Get(impl.interface.interface_id);
    return file.name_scopes().IsCorePackage(interface.parent_scope_id) &&
           llvm::any_of(members, [&](const MemberNames& names) {
             return file.names().GetAsStringIfIdentifier(interface.name_id) ==
                    names.member.interface_name.name();
           });
  };

  struct Candidate {
    SemIR::ImplId impl_id;
    SemIR::LocId loc_id;
    // This is `nullopt` if C++ can't call the operator.
    std::optional<ExportedOperator> op;
    ExportedOperatorOperands operands;
  };

  ExportedOperators::Answer answer;
  auto make_uncallable_candidate =
      [&](SemIR::ImplId impl_id) -> std::optional<Candidate> {
    const auto& impl = context.impls().Get(impl_id);
    auto operands = MapInterfaceOperandsToCpp(context, impl);
    answer.uncallable.push_back({impl_id, operands});
    if (!operands) {
      return std::nullopt;
    }
    return Candidate{.impl_id = impl_id,
                     .loc_id = SemIR::LocId(impl.latest_decl_id()),
                     .op = std::nullopt,
                     .operands = std::move(*operands)};
  };
  // Returns the operator that an impl has, or `nullopt` if C++ doesn't see it.
  auto make_candidate = [&](SemIR::ImplId impl_id) -> std::optional<Candidate> {
    const auto& impl = context.impls().Get(impl_id);
    if (!impl.is_complete()) {
      return make_uncallable_candidate(impl_id);
    }
    const auto& interface =
        context.interfaces().Get(impl.interface.interface_id);
    const auto* names_it =
        llvm::find_if(members, [&](const MemberNames& names) {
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

    if (!context.functions()
             .Get(fn_type->function_id)
             .self_param_id.has_value()) {
      return std::nullopt;
    }

    ExportedOperator op = {.kind = op_kind,
                           .fn_type = *fn_type,
                           .member_name_id = names_it->op_name_id,
                           .impl_scope_id = impl.scope_id,
                           .record_decl = record_decl};
    auto operands = MapOperatorOperandsToCpp(context, loc_id, op);
    if (!operands) {
      return make_uncallable_candidate(impl_id);
    }
    return Candidate{.impl_id = impl_id,
                     .loc_id = loc_id,
                     .op = op,
                     .operands = std::move(*operands)};
  };

  int num_impls = static_cast<int>(context.impls().size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls) {
    auto uncallable = last.value().uncallable;
    if (llvm::none_of(uncallable, [&](const auto& last) {
          auto candidate = make_candidate(last.first);
          return candidate ? candidate->op || last.second != candidate->operands
                           : last.second.has_value();
        })) {
      return std::nullopt;
    }
    answer.uncallable.clear();
  }

  llvm::SmallVector<Candidate> candidates;
  auto impl_ids = FindClassImpls(context, class_type, is_operator_impl);
  // The import of the class's impls can have added some.
  answer.num_impls = static_cast<int>(context.impls().size());
  for (auto impl_id : impl_ids) {
    if (auto candidate = make_candidate(impl_id)) {
      candidates.push_back(std::move(*candidate));
    }
  }

  auto is_exported = [&](const Candidate* candidate) {
    return state.functions.Contains(std::pair(candidate->impl_id, op_kind));
  };
  // C++ can't have two members with the same signature. Of these, it has the
  // one that has no `const` operand. If there is not exactly one, it keeps what
  // it has, which can be none.
  auto choose = [&](llvm::ArrayRef<const Candidate*> same) -> const Candidate* {
    if (same.size() == 1) {
      return same.front();
    }
    const Candidate* kept = nullptr;
    llvm::SmallVector<const Candidate*> non_const;
    for (const auto* candidate : same) {
      if (!candidate->operands.has_const) {
        non_const.push_back(candidate);
      }
      if (is_exported(candidate) && (!kept || kept->operands.has_const)) {
        kept = candidate;
      }
    }
    return non_const.size() == 1 ? non_const.front() : kept;
  };
  bool has_callable = false;
  for (auto& candidate : candidates) {
    const Candidate* first = nullptr;
    llvm::SmallVector<const Candidate*> same;
    llvm::SmallVector<clang::QualType> other_types;
    for (const auto& other : candidates) {
      if (other.operands.cpp_types != candidate.operands.cpp_types) {
        llvm::append_range(other_types, other.operands.cpp_types);
        continue;
      }
      first = first ? first : &other;
      if (other.op) {
        same.push_back(&other);
      }
    }
    // Without one, C++ can call none of them, or can't tell which of them
    // Carbon would call.
    const auto* chosen = choose(same);
    if (&candidate != (chosen ? chosen : first)) {
      continue;
    }
    std::pair key(candidate.impl_id, op_kind);
    if (!chosen) {
      const auto& cpp_types = candidate.operands.cpp_types;
      llvm::SmallVector<clang::QualType> derived_types;
      if (!cpp_types.empty()) {
        derived_types =
            FindDerivedClasses(context, cpp_types.front(), other_types);
      }
      // Other impls can only add to these types.
      std::pair deleted_key(key, derived_types.size());
      auto& decl = state.deleted_functions.Insert(deleted_key, nullptr).value();
      if (!decl) {
        decl = CreateDeletedOperator(context, candidate.loc_id, record_decl,
                                     op_kind, cpp_types, derived_types);
        state.impls_of_deleted_functions.Insert(decl, candidate.impl_id);
      }
      exported.push_back(decl);
      continue;
    }
    clang::FunctionDecl* function_decl = nullptr;
    if (auto lookup = state.functions.Lookup(key)) {
      function_decl = lookup.value();
    } else {
      candidate.op->is_replacement = llvm::any_of(same, is_exported);
      function_decl =
          ExportOperatorFunctionToCpp(context, candidate.loc_id, *candidate.op);
      state.functions.Insert(key, function_decl);
      if (function_decl) {
        state.undefined.push_back({.loc_id = candidate.loc_id,
                                   .op = *candidate.op,
                                   .function_decl = function_decl});
      }
    }
    if (function_decl) {
      exported.push_back(function_decl);
      has_callable = true;
    }
  }
  // An operator that C++ can't call must not hide those of a base class, or be
  // ambiguous with one of another base class of a derived class.
  if (!exported.empty() && !has_callable) {
    if (class_info.inheritance_kind == SemIR::Class::Final &&
        record_decl->hasDefinition()) {
      clang::LookupResult lookup(
          context.clang_sema(),
          context.ast_context().DeclarationNames.getCXXOperatorName(op_kind),
          clang::SourceLocation(), clang::Sema::LookupOrdinaryName);
      lookup.suppressDiagnostics();
      context.clang_sema().LookupInSuper(lookup, record_decl);
      llvm::append_range(exported, lookup);
      // The answer for the base class can change.
      answer.num_impls = -1;
    } else {
      // TODO: C++ can still convert the operands for another operator.
      exported.clear();
    }
  }
  state.answers.Update(question, std::move(answer));
  return exported;
}

auto GetImplOfDeletedOperator(Context& context,
                              const clang::FunctionDecl* function_decl)
    -> SemIR::ImplId {
  if (!function_decl) {
    return SemIR::ImplId::None;
  }
  auto* template_decl = function_decl->getPrimaryTemplate();
  if (!template_decl) {
    template_decl = function_decl->getDescribedFunctionTemplate();
  }
  auto lookup = context.cpp_context()
                    ->exported_operators()
                    .impls_of_deleted_functions.Lookup(template_decl);
  return lookup ? lookup.value() : SemIR::ImplId::None;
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
