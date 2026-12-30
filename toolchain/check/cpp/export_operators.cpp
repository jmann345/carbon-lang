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
#include "clang/Sema/Sema.h"
#include "common/set.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/context.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_structure.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/impl.h"
#include "toolchain/sem_ir/import_ir.h"
#include "toolchain/sem_ir/type_info.h"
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

// Returns the member that the C++ operator `op_kind` has in the `Core`
// interface of an impl, or `nullopt` if the interface is not for this operator.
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
// Returns whether `impl` is for `canonical_class`, a result of
// `GetCanonicalClass`.
static auto IsImplForClass(
    const SemIR::File& file, const SemIR::Impl& impl,
    std::pair<const SemIR::File*, SemIR::ClassId> canonical_class) -> bool {
  auto class_id = GetSelfClassId(file, impl);
  return class_id.has_value() &&
         GetCanonicalClass(file, file.classes().Get(class_id)) ==
             canonical_class;
}

static auto GetFunctionPointerType(const SemIR::File& file,
                                   SemIR::ClangFunctionPointerTypeId type_id)
    -> clang::QualType {
  return clang::QualType(
      file.clang_function_pointer_types().Get(type_id).clang_type,
      /*Quals=*/0);
}

namespace {
// Looks for a type that C++ declares in another file, and that this file's C++
// code doesn't declare. Importing it from there is an error.
class MissingCppTypeFinder {
 public:
  explicit MissingCppTypeFinder(Context& context, const SemIR::File& file,
                                const SemIR::Impl& impl)
      : context_(&context), file_(&file), impl_(&impl) {}

  // Returns whether the operator needs one: the import of the impl, or of `Op`.
  auto IsNeededForOperator() -> bool {
    if (IsNeededForOperands()) {
      return true;
    }
    // `Op` has the result type, which is an associated constant of the impl.
    // The types in the body of `Op` are not needed.
    if (auto witness = TryGetConstant<SemIR::ImplWitness>(impl_->witness_id)) {
      auto table =
          TryGetConstant<SemIR::ImplWitnessTable>(witness->witness_table_id);
      for (auto entry_id : file_->inst_blocks().Get(table->elements_id)) {
        if (file_->types().Is<SemIR::FacetType>(
                file_->insts().Get(entry_id).type_id())) {
          result_type_id_ = entry_id;
          VisitType(entry_id);
        }
      }
    }
    return IsMissing();
  }

  // Returns whether the import of the types of the operands needs one.
  auto IsNeededForOperands() -> bool {
    // This also visits the arguments of the interface.
    VisitType(impl_->self_id);
    return IsMissing();
  }

  // The type of the result, or `None` if the interface has none.
  auto result_type_id() const -> SemIR::InstId { return result_type_id_; }

  // What is missing. This is empty for a class that has no name.
  auto missing_name() const -> llvm::StringRef { return *missing_name_; }

 private:
  // Returns the value of an instruction, if it is an `InstT`. `file_` can have
  // an import that it didn't load, which has no value.
  template <typename InstT>
  auto TryGetConstant(SemIR::InstId inst_id) const -> std::optional<InstT> {
    if (!inst_id.has_value()) {
      return std::nullopt;
    }
    auto const_id = file_->constant_values().GetAttached(inst_id);
    return const_id.has_value()
               ? file_->constant_values().TryGetInstAs<InstT>(const_id)
               : std::nullopt;
  }

  // Visits the classes that were found. The import of a class brings along the
  // types of its fields and its base, an adapted type, the types of its
  // parameters, and an enclosing class. It doesn't load the members and the
  // virtual functions, so a type that only they need is not missing here.
  auto IsMissing() -> bool {
    while (!missing_name_ && !class_ids_.empty()) {
      const auto& class_info = file_->classes().Get(class_ids_.pop_back_val());
      auto witness = TryGetConstant<SemIR::CompleteTypeWitness>(
          class_info.complete_type_witness_id);
      auto adapt_decl = TryGetConstant<SemIR::AdaptDecl>(class_info.adapt_id);
      if ((class_info.is_complete() && !witness) ||
          (class_info.adapt_id.has_value() && !adapt_decl)) {
        // The class has an error in `file_`, and its import could crash.
        missing_name_ = file_->names().GetFormatted(class_info.name_id);
      }
      if (witness) {
        VisitType(witness->object_repr_type_inst_id);
      }
      if (adapt_decl) {
        VisitType(adapt_decl->adapted_type_inst_id);
      }
      if (class_info.generic_id.has_value()) {
        for (auto inst_id : file_->inst_blocks().Get(
                 file_->generics().Get(class_info.generic_id).bindings_id)) {
          VisitType(file_->types().GetTypeInstId(
              file_->insts().Get(inst_id).type_id()));
        }
      }
      if (class_info.parent_scope_id.has_value()) {
        VisitClassDecl(
            file_->name_scopes().Get(class_info.parent_scope_id).inst_id());
      }
    }
    return missing_name_.has_value();
  }

  auto VisitType(SemIR::InstId type_inst_id) -> void {
    if (!type_inst_id.has_value()) {
      return;
    }
    // What this doesn't look into, the import has to decide.
    VisitNamesInTypeStructure(
        *file_, file_->constant_values().GetConstantInstId(type_inst_id),
        impl_->interface,
        [&](const SemIR::EntityWithParamsBase* entity,
            SemIR::ClangFunctionPointerTypeId function_pointer_type_id) {
          if (entity) {
            VisitEntity(*entity);
            return;
          }
          auto type = GetFunctionPointerType(*file_, function_pointer_type_id);
          if (FindCorrespondingCppType(*context_, *file_, type).isNull()) {
            missing_name_ = type.getAsString();
          }
        });
  }

  auto VisitEntity(const SemIR::EntityWithParamsBase& entity) -> void {
    if (auto cpp_import = TryGetCppImport(*file_, entity.first_decl_id())) {
      auto [file, decl_id] = *cpp_import;
      const auto* clang_decl = file->clang_decls().Lookup(decl_id);
      if (!clang_decl || !HasCorrespondingClangDecl(
                             *context_, *file,
                             file->clang_decls().LookupId(clang_decl->key))) {
        missing_name_ = file_->names().GetFormatted(entity.name_id);
      }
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
  const SemIR::Impl* impl_;
  SemIR::InstId result_type_id_ = SemIR::InstId::None;
  std::optional<std::string> missing_name_;
  llvm::SmallVector<SemIR::ClassId> class_ids_;
  Set<SemIR::ClassId> seen_class_ids_;
};

// An impl in the file of its class with a type that this file's C++ code
// doesn't declare, and the name of the type.
struct ImplWithMissingType {
  SemIR::ImportIRId ir_id;
  SemIR::ImplId impl_id;
  SemIR::InstId decl_id;
  std::string missing_name;
  // Whether C++ can call it in a file that declares the type. This is `nullopt`
  // if this file can't tell.
  std::optional<bool> is_callable;
  // Whether the impl is there because of the class of another operand.
  bool is_exact = false;
};
}  // namespace

// Adds the types that C++ needs for the class `class_type` of the file `ir_id`
// to `worklist`. Returns whether C++ has a type for the class if it has one for
// each of them, or `nullopt` if this file can't tell.
static auto AppendPartsOfClass(Context& context, SemIR::ImportIRId ir_id,
                               SemIR::InstId class_type_id,
                               llvm::SmallVector<SemIR::InstId>& worklist)
    -> std::optional<bool> {
  const auto& file = *context.import_irs().Get(ir_id).sem_ir;
  auto class_type = file.insts().GetAs<SemIR::ClassType>(class_type_id);
  const auto& class_info = file.classes().Get(class_type.class_id);
  if (TryGetCppImport(file, class_info.first_decl_id())) {
    return true;
  }

  // Some types of `Core` need a type of a C++ library. If this file doesn't
  // declare that, the other file can do so.
  auto true_if = [](bool is_declared) -> std::optional<bool> {
    return is_declared ? std::optional(true) : std::nullopt;
  };
  auto info = SemIR::RecognizedTypeInfo::ForType(file, class_type);
  auto args = file.inst_blocks().GetOrEmpty(info.args_id);
  switch (info.kind) {
    case SemIR::RecognizedTypeInfo::None: {
      break;
    }
    case SemIR::RecognizedTypeInfo::Optional: {
      auto arg_id = args.front();
      if (auto facet = file.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
        arg_id = facet->type_inst_id;
      }
      worklist.push_back(arg_id);
      return file.insts().Is<SemIR::PointerType>(arg_id);
    }
    case SemIR::RecognizedTypeInfo::Array: {
      worklist.push_back(args.front());
      return true;
    }
    case SemIR::RecognizedTypeInfo::Slice: {
      worklist.push_back(args.front());
      return true_if(LookupCppClassTemplate(context, {"std", "span"}));
    }
    case SemIR::RecognizedTypeInfo::Result: {
      auto result =
          true_if(LookupCppClassTemplate(context, {"Carbon", "expected"}));
      for (auto arg_id : args) {
        if (auto facet = file.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
          arg_id = facet->type_inst_id;
        }
        auto arg_tuple = file.insts().TryGetAs<SemIR::TupleType>(arg_id);
        if (arg_tuple &&
            file.inst_blocks().Get(arg_tuple->type_elements_id).empty()) {
          continue;
        }
        worklist.push_back(arg_id);
        auto arg_class = file.insts().TryGetAs<SemIR::ClassType>(arg_id);
        if (!arg_class ||
            SemIR::RecognizedTypeInfo::ForType(file, *arg_class).is_valid()) {
          continue;
        }
        if (TryGetCppImport(
                file,
                file.classes().Get(arg_class->class_id).first_decl_id())) {
          return false;
        }
        // This depends on how the class is copied and destroyed.
        result = std::nullopt;
      }
      return result;
    }
    default: {
      // The others name no type that can be missing.
      auto type_id = context.types().GetTypeIdForTypeConstantId(
          ImportId(context, ir_id, file.constant_values().Get(class_type_id)));
      return true_if(
          !MapToCppType(context, type_id, /*diagnose=*/false).isNull());
    }
  }

  // C++ has no namespace for the package `Core`, and no class for one that is
  // nested in a generic class.
  auto [class_file, class_id] = GetCanonicalClass(file, class_info);
  if (!class_id.has_value()) {
    return std::nullopt;
  }
  auto scope_id = class_file->classes().Get(class_id).parent_scope_id;
  while (scope_id.has_value()) {
    const auto& scope = class_file->name_scopes().Get(scope_id);
    auto scope_type_id = class_file->insts().Get(scope.inst_id()).type_id();
    if (class_file->name_scopes().IsCorePackage(scope_id) ||
        class_file->types().Is<SemIR::ParameterizedClassType>(scope_type_id)) {
      return false;
    }
    scope_id = scope.parent_scope_id();
  }
  for (auto arg_id : file.inst_blocks().Get(
           file.specifics().GetArgsOrEmpty(class_type.specific_id))) {
    auto type_id = file.insts().Get(arg_id).type_id();
    if (file.types().Is<SemIR::FacetType>(type_id)) {
      worklist.push_back(arg_id);
    } else if (IsNonTypeTemplateParamType(file, type_id)) {
      worklist.push_back(file.types().GetTypeInstId(type_id));
    } else {
      return false;
    }
  }
  return true;
}

// Returns whether `MapToCppType` has a C++ type for the type `type_inst_id` of
// the file `ir_id`, in a file that has the same C++ code as this one and also
// declares each type that is missing here. Returns `nullopt` if this file can't
// tell. Importing the type is an error here.
static auto CanHaveCppType(Context& context, SemIR::ImportIRId ir_id,
                           SemIR::InstId type_inst_id) -> std::optional<bool> {
  const auto& file = *context.import_irs().Get(ir_id).sem_ir;
  std::optional<bool> result = true;
  llvm::SmallVector<SemIR::InstId> worklist = {type_inst_id};
  while (!worklist.empty()) {
    auto inst_id =
        file.constant_values().GetConstantInstId(worklist.pop_back_val());
    CARBON_KIND_SWITCH(file.insts().Get(inst_id)) {
      case CARBON_KIND(SemIR::FacetValue facet_value): {
        worklist.push_back(facet_value.type_inst_id);
        break;
      }
      case CARBON_KIND(SemIR::ConstType const_type): {
        worklist.push_back(const_type.inner_id);
        break;
      }
      case CARBON_KIND(SemIR::PointerType pointer_type): {
        worklist.push_back(pointer_type.pointee_id);
        break;
      }
      case CARBON_KIND(SemIR::ArrayType array_type): {
        worklist.push_back(array_type.element_type_inst_id);
        break;
      }
      case SemIR::BoolType::Kind:
      case SemIR::CharLiteralType::Kind:
      case SemIR::FloatLiteralType::Kind:
      case SemIR::CppFunctionPointerType::Kind: {
        break;
      }
      case SemIR::ClassType::Kind: {
        auto class_result =
            AppendPartsOfClass(context, ir_id, inst_id, worklist);
        if (class_result == false) {
          return false;
        }
        if (!class_result) {
          result = std::nullopt;
        }
        break;
      }
      default: {
        return false;
      }
    }
  }
  return result;
}

// The interfaces of these operators have `ref self`, and the others `self`.
static auto IsRefSelfOperator(clang::OverloadedOperatorKind op_kind) -> bool {
  return clang::CXXOperatorCallExpr::isAssignmentOp(op_kind) ||
         op_kind == clang::OO_PlusPlus || op_kind == clang::OO_MinusMinus;
}

// Returns the body of an operator with the parameters `params`, of which the
// last one is a pack. It calls the member `callee` of the first operand.
static auto BuildMemberCall(clang::ASTContext& ast_context,
                            clang::SourceLocation loc,
                            llvm::ArrayRef<clang::ParmVarDecl*> params,
                            clang::CXXMethodDecl* callee) -> clang::Stmt* {
  auto make_ref = [&](clang::ParmVarDecl* param) {
    return clang::DeclRefExpr::Create(
        ast_context, clang::NestedNameSpecifierLoc(), loc, param,
        /*RefersToEnclosingVariableOrCapture=*/false, loc,
        param->getType().getNonPackExpansionType().getNonReferenceType(),
        clang::VK_LValue);
  };
  llvm::SmallVector<clang::Expr*> args;
  if (params.size() == 2) {
    // This is only `volatile` for the overload resolution.
    auto self_type = ast_context.getLValueReferenceType(
        ast_context.getCanonicalTagType(callee->getParent()));
    args.push_back(clang::CXXConstCastExpr::Create(
        ast_context, self_type.getNonReferenceType(), clang::VK_LValue,
        make_ref(params.front()),
        ast_context.getTrivialTypeSourceInfo(self_type, loc), loc, loc, loc));
  }
  auto size_type = ast_context.getSizeType();
  for (uint64_t i = 0; args.size() <= callee->getNumParams(); ++i) {
    args.push_back(clang::PackIndexingExpr::Create(
        ast_context, loc, loc, make_ref(params.back()),
        clang::IntegerLiteral::Create(ast_context,
                                      ast_context.MakeIntValue(i, size_type),
                                      size_type, loc),
        /*Index=*/std::nullopt));
  }
  auto* member = clang::MemberExpr::Create(
      ast_context, args.front(), /*IsArrow=*/false, loc,
      clang::NestedNameSpecifierLoc(), loc, callee,
      clang::DeclAccessPair::make(callee, clang::AS_public),
      {callee->getDeclName(), loc}, /*TemplateArgs=*/nullptr,
      ast_context.BoundMemberTy, clang::VK_PRValue, clang::OK_Ordinary,
      clang::NOUR_None);
  auto* call = clang::CXXMemberCallExpr::Create(
      ast_context, member, llvm::ArrayRef(args).drop_front(),
      ast_context.DependentTy, clang::VK_PRValue, loc,
      clang::FPOptionsOverride());
  return clang::CompoundStmt::Create(
      ast_context, {clang::ReturnStmt::Create(ast_context, loc, call, nullptr)},
      clang::FPOptionsOverride(), loc, loc);
}

// Returns the type `void(X&, Operand&)` for operands of the types `X` and
// `Operand`. A function type would change types that are not references.
static auto GetSignature(clang::ASTContext& ast_context,
                         llvm::ArrayRef<clang::QualType> operand_types)
    -> clang::QualType {
  llvm::SmallVector<clang::QualType> param_types;
  for (auto type : operand_types) {
    param_types.push_back(ast_context.getLValueReferenceType(type));
  }
  return ast_context.getCanonicalType(
      ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                  clang::FunctionProtoType::ExtProtoInfo()));
}

// Declares the operator `op_kind` with operands of exactly the types in
// `signature` as a function that calls `callee`, or if that is null, as one
// that C++ can't call:
//
//   template <typename... Ts>
//     requires __is_same(void(X&, Operand&), void(Ts&...))
//   auto operator+(const Ts&...) -> void = delete;
//
// If `self` is a reference:
//
//   template <typename T0, typename... Ts>
//     requires __is_same(void(X&, Operand&), void(T0&, Ts&...))
//   auto operator+=(volatile T0&, const Ts&...) -> void = delete;
//
// That also takes a `volatile X`, which `callee` must not get. If the first
// type is `volatile`, this declares a function for it with the parameters `T0&,
// const T1&, const Ts&...`. C++ takes each of the two for more specialized in
// one parameter, so the use is ambiguous.
//
// This is in the namespace of the class `X`, where only argument-dependent
// lookup finds it. So it doesn't hide a member of a base class.
//
// C++ prefers each other function that is as good for these types. The pack
// makes other templates more specialized, whether their parameters are values
// or references. With a `T0&` for `self`, this function would still be better
// than one with a `const T&` or a `T&&` in this place.
static auto CreateOperatorTemplate(Context& context, clang::SourceLocation loc,
                                   clang::OverloadedOperatorKind op_kind,
                                   clang::QualType signature,
                                   clang::CXXMethodDecl* callee,
                                   llvm::StringRef deleted_message)
    -> clang::FunctionTemplateDecl* {
  auto self_type = signature->castAs<clang::FunctionProtoType>()
                       ->getParamType(0)
                       .getNonReferenceType();
  auto* decl_context =
      self_type->getAsCXXRecordDecl()->getEnclosingNamespaceContext();
  auto& ast_context = context.ast_context();
  auto name = ast_context.DeclarationNames.getCXXOperatorName(op_kind);

  llvm::SmallVector<clang::NamedDecl*> template_params;
  auto add_template_param = [&](llvm::StringRef name, bool is_pack) {
    template_params.push_back(clang::TemplateTypeParmDecl::Create(
        ast_context, decl_context, loc, loc, /*D=*/0,
        /*P=*/template_params.size(), &ast_context.Idents.get(name),
        /*Typename=*/true, is_pack));
    return ast_context.getTypeDeclType(
        cast<clang::TypeDecl>(template_params.back()));
  };
  llvm::SmallVector<clang::QualType> param_types;
  llvm::SmallVector<clang::QualType> deduced_types;
  if (IsRefSelfOperator(op_kind)) {
    auto type = add_template_param("T0", /*is_pack=*/false);
    bool is_for_volatile = self_type.isVolatileQualified();
    param_types.push_back(ast_context.getLValueReferenceType(
        is_for_volatile ? type : ast_context.getVolatileType(type)));
    deduced_types.push_back(ast_context.getLValueReferenceType(type));
    if (is_for_volatile) {
      type = add_template_param("T1", /*is_pack=*/false);
      param_types.push_back(
          ast_context.getLValueReferenceType(ast_context.getConstType(type)));
      deduced_types.push_back(ast_context.getLValueReferenceType(type));
    }
  }
  auto pack_type = add_template_param("Ts", /*is_pack=*/true);
  param_types.push_back(ast_context.getPackExpansionType(
      ast_context.getLValueReferenceType(ast_context.getConstType(pack_type)),
      /*NumExpansions=*/std::nullopt));
  deduced_types.push_back(ast_context.getPackExpansionType(
      ast_context.getLValueReferenceType(pack_type),
      /*NumExpansions=*/std::nullopt));

  auto deduced_signature =
      ast_context.getFunctionType(ast_context.VoidTy, deduced_types,
                                  clang::FunctionProtoType::ExtProtoInfo());
  auto* condition = clang::TypeTraitExpr::Create(
      ast_context, ast_context.BoolTy, loc, clang::TypeTrait::BTT_IsSame,
      {ast_context.getTrivialTypeSourceInfo(signature, loc),
       ast_context.getTrivialTypeSourceInfo(deduced_signature, loc)},
      loc,
      /*Value=*/false);

  auto type = ast_context.getFunctionType(
      callee ? callee->getReturnType() : ast_context.VoidTy, param_types,
      clang::FunctionProtoType::ExtProtoInfo());
  auto* type_info = ast_context.getTrivialTypeSourceInfo(type, loc);
  auto* function_decl = clang::FunctionDecl::Create(
      ast_context, decl_context, loc, loc, name, type, type_info,
      clang::SC_None, /*UsesFPIntrin=*/false, /*isInlineSpecified=*/true);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  auto type_loc = type_info->getTypeLoc().castAs<clang::FunctionProtoTypeLoc>();
  for (auto [i, param_type] : llvm::enumerate(param_types)) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, function_decl, loc, loc, /*Id=*/nullptr, param_type,
        ast_context.getTrivialTypeSourceInfo(param_type, loc), clang::SC_None,
        /*DefArg=*/nullptr));
    params.back()->setScopeInfo(/*scopeDepth=*/0, /*parameterIndex=*/i);
    // An instantiation takes the parameters from here.
    type_loc.setParam(i, params.back());
  }
  function_decl->setParams(params);
  if (callee) {
    function_decl->setBody(BuildMemberCall(ast_context, loc, params, callee));
  } else {
    function_decl->setDeletedAsWritten(
        true, ast_context.getPredefinedStringLiteralFromCache(deleted_message));
  }

  auto* template_decl = clang::FunctionTemplateDecl::Create(
      ast_context, decl_context, loc, name,
      clang::TemplateParameterList::Create(ast_context, loc, loc,
                                           template_params, loc, condition),
      function_decl);
  function_decl->setDescribedFunctionTemplate(template_decl);
  decl_context->addDecl(template_decl);
  return template_decl;
}

// Gives C++ the operator `op_kind` of an impl for an exported class as a
// function for operands of exactly the types `type_ids`. This calls `callee`,
// or if that is null, C++ can't call it, because of `deleted_message`. Impls
// with the same C++ types share a function. Does nothing if C++ doesn't have
// the type of an operand.
static auto ExportOperatorTemplate(
    Context& context, SemIR::LocId loc_id,
    llvm::ArrayRef<SemIR::TypeId> type_ids,
    clang::OverloadedOperatorKind op_kind, clang::CXXMethodDecl* callee,
    llvm::StringRef deleted_message =
        "C++ can't call this operator of a Carbon impl") -> void {
  // TODO: `[]` has to be a member, which would hide those of a base class.
  if (op_kind == clang::OO_Subscript) {
    return;
  }
  auto& ast_context = context.ast_context();
  llvm::SmallVector<clang::QualType> operand_types;
  for (auto type_id : type_ids) {
    auto type = MapToCppType(context, type_id, /*diagnose=*/false);
    if (type.isNull()) {
      return;
    }
    operand_types.push_back(ast_context.getUnqualifiedArrayType(type));
  }
  auto signature = GetSignature(ast_context, operand_types);

  // Without its `!=`, C++ would also use a `==` with the operands exchanged.
  llvm::SmallVector<clang::OverloadedOperatorKind> op_kinds = {op_kind};
  if (op_kind == clang::OO_EqualEqual && !callee) {
    op_kinds.push_back(clang::OO_ExclaimEqual);
  }
  auto& state = context.cpp_context()->exported_operators();
  auto loc = GetCppLocation(context, loc_id);
  for (auto kind : op_kinds) {
    std::pair key(signature.getTypePtr(), kind);
    auto& template_decl = state.templates.Insert(key, nullptr).value();
    ExportedOperators::OperandLists operands;
    if (template_decl) {
      operands = state.operands_of_templates.Lookup(template_decl).value();
    }
    if (!template_decl ||
        (callee && template_decl->getTemplatedDecl()->isDeleted())) {
      if (template_decl) {
        // C++ couldn't call it before.
        template_decl->getDeclContext()->removeDecl(template_decl);
      }
      template_decl = CreateOperatorTemplate(context, loc, kind, signature,
                                             callee, deleted_message);
      if (callee && IsRefSelfOperator(kind)) {
        operand_types.front().addVolatile();
        CreateOperatorTemplate(
            context, loc, kind, GetSignature(ast_context, operand_types),
            /*callee=*/nullptr, "the impl doesn't take a `volatile` object");
      }
    }
    if (!llvm::is_contained(operands, type_ids)) {
      operands.push_back(llvm::to_vector(type_ids));
    }
    state.operands_of_templates.Update(template_decl, std::move(operands));
  }
}

// The same for an impl of this file, or one that it has imported.
static auto ExportOperatorTemplate(Context& context, SemIR::ImplId impl_id,
                                   clang::OverloadedOperatorKind op_kind,
                                   clang::CXXMethodDecl* callee = nullptr)
    -> void {
  const auto& impl = context.impls().Get(impl_id);
  llvm::SmallVector<SemIR::TypeId> type_ids = {
      context.types().GetTypeIdForTypeInstId(impl.self_id)};
  for (auto arg_id : context.inst_blocks().Get(
           context.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    type_ids.push_back(context.types().GetTypeIdForTypeInstId(arg_id));
  }
  ExportOperatorTemplate(context, SemIR::LocId(impl.latest_decl_id()), type_ids,
                         op_kind, callee);
}

// Returns the types of the operands of an operator impl of another file for the
// class `class_id`.
//
// TODO: Importing the type of an operand is an error if this is the missing
// type. No object has it here, but some operands can convert to it: a list in
// braces, a class with a conversion function template, and a function template.
static auto ImportOperandTypes(Context& context,
                               const ImplWithMissingType& missing,
                               SemIR::ClassId class_id)
    -> llvm::SmallVector<SemIR::TypeId> {
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  const auto& impl = file.impls().Get(missing.impl_id);
  llvm::SmallVector<SemIR::TypeId> type_ids = {
      context.classes().Get(class_id).self_type_id};
  for (auto arg_id : file.inst_blocks().Get(
           file.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    type_ids.push_back(context.types().GetTypeIdForTypeConstantId(
        ImportId(context, missing.ir_id, file.constant_values().Get(arg_id))));
  }
  return type_ids;
}

// Returns why C++ can't call the operator of an impl with a missing type.
static auto GetDeletedMessage(const ImplWithMissingType& missing)
    -> std::string {
  std::string message = "C++ can't call this operator of a Carbon impl";
  if (missing.is_callable != false && !missing.missing_name.empty()) {
    message +=
        ", because this file doesn't declare `" + missing.missing_name + "`";
  }
  return message;
}

// The same for an impl of another file with a missing type, which C++ can't
// call.
static auto ExportOperatorTemplate(Context& context,
                                   const ImplWithMissingType& missing,
                                   SemIR::ClassId class_id,
                                   clang::OverloadedOperatorKind op_kind)
    -> void {
  SemIR::LocId loc_id(context.import_ir_insts().Add(
      SemIR::ImportIRInst(missing.ir_id, missing.decl_id)));
  ExportOperatorTemplate(
      context, loc_id, ImportOperandTypes(context, missing, class_id), op_kind,
      /*callee=*/nullptr, GetDeletedMessage(missing));
}

// Returns the operands after `self` that C++ has for an operator impl of
// another file, or `nullopt` if one has no C++ type.
static auto MapMissingOperandsToCpp(Context& context,
                                    const ImplWithMissingType& missing,
                                    SemIR::ClassId class_id)
    -> std::optional<ExportedOperatorOperands> {
  ExportedOperatorOperands operands = {.cpp_types = {}, .has_const = false};
  auto type_ids = ImportOperandTypes(context, missing, class_id);
  for (auto type_id : llvm::drop_begin(type_ids)) {
    auto cpp_type = MapToCppOperandType(context, type_id, /*diagnose=*/false);
    if (cpp_type.isNull()) {
      return std::nullopt;
    }
    operands.cpp_types.push_back(
        cpp_type.getCanonicalType().getUnqualifiedType());
    operands.has_const |= context.types().Is<SemIR::ConstType>(type_id);
  }
  return operands;
}

// Returns why C++ can't call the operator of an impl with a missing type.
static auto GetDeletedMessage(const ImplWithMissingType& missing)
    -> std::string {
  std::string message = "C++ can't call this operator of a Carbon impl";
  if (missing.is_callable != false && !missing.missing_name.empty()) {
    message +=
        ", because this file doesn't declare `" + missing.missing_name + "`";
  }
  return message;
}

// Returns the operator `op_kind` of an impl with a missing type as a member of
// `record_decl` that C++ can't call. It has the same operands as in a file that
// declares the type. So C++ finds the same operators in both files, and it is
// an error to use this one here.
static auto GetDeletedMember(Context& context,
                             const ImplWithMissingType& missing,
                             clang::CXXRecordDecl* record_decl,
                             clang::OverloadedOperatorKind op_kind,
                             const ExportedOperatorOperands& operands)
    -> clang::FunctionDecl* {
  std::pair key(std::pair(missing.ir_id, missing.impl_id), op_kind);
  auto& state = context.cpp_context()->exported_operators();
  auto& method_decl = state.deleted_members.Insert(key, nullptr).value();
  if (method_decl) {
    return method_decl;
  }

  auto& ast_context = context.ast_context();
  auto loc = GetCppLocation(
      context, SemIR::LocId(context.import_ir_insts().Add(
                   SemIR::ImportIRInst(missing.ir_id, missing.decl_id))));
  clang::FunctionProtoType::ExtProtoInfo ext_proto_info;
  if (IsRefSelfOperator(op_kind)) {
    ext_proto_info.RefQualifier = clang::RQ_LValue;
  } else {
    ext_proto_info.TypeQuals.addConst();
  }
  auto type = ast_context.getFunctionType(ast_context.VoidTy,
                                          operands.cpp_types, ext_proto_info);
  method_decl = clang::CXXMethodDecl::Create(
      ast_context, record_decl, loc,
      {ast_context.DeclarationNames.getCXXOperatorName(op_kind), loc}, type,
      ast_context.getTrivialTypeSourceInfo(type, loc), clang::SC_None,
      /*UsesFPIntrin=*/false, /*isInline=*/true,
      clang::ConstexprSpecKind::Unspecified, loc);
  llvm::SmallVector<clang::ParmVarDecl*> params;
  for (auto param_type : operands.cpp_types) {
    params.push_back(clang::ParmVarDecl::Create(
        ast_context, method_decl, loc, loc, /*Id=*/nullptr, param_type,
        /*TInfo=*/nullptr, clang::SC_None, /*DefArg=*/nullptr));
  }
  method_decl->setParams(params);
  method_decl->setAccess(clang::AS_public);
  method_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(
                GetDeletedMessage(missing)));
  record_decl->addHiddenDecl(method_decl);
  return method_decl;
}

// Returns the classes that this file and C++ know.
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
// The operator of an impl, as C++ can have it.
struct Candidate {
  // This is `None` for an impl that is not imported.
  SemIR::ImplId impl_id;
  SemIR::LocId loc_id;
  // This is `nullopt` if `missing` is given.
  std::optional<ExportedOperator> op;
  ExportedOperatorOperands operands;
  const ImplWithMissingType* missing = nullptr;
  // Whether C++ only has this for operands of exactly the types of the impl.
  bool is_exact = false;
};

// Finds the operators `op_kind` that C++ has.
class OperatorFinder {
 public:
  explicit OperatorFinder(Context& context,
                          clang::OverloadedOperatorKind op_kind)
      : context_(&context), op_kind_(op_kind) {}

  // Returns the operators of an exported class. The impls in this file and in
  // the file of the class are members. Those in the file of another operand's
  // class are only for operands of exactly their types. So the result does not
  // depend on which other impls happen to be imported.
  auto Find(SemIR::ClassId class_id, clang::CXXRecordDecl* record_decl)
      -> llvm::SmallVector<Candidate>;

  // Returns the operator of an impl that this file knows. If C++ can't call it,
  // returns `nullopt`, gives C++ a deleted function for operands of exactly its
  // types, and adds the impl to `unseen_impl_ids` if C++ can call it later.
  auto MakeCandidate(SemIR::ImplId impl_id, clang::CXXRecordDecl* record_decl)
      -> std::optional<Candidate>;

  // Returns the impls that C++ didn't see, but can see without a new impl.
  auto unseen_impl_ids() const -> llvm::ArrayRef<SemIR::ImplId> {
    return unseen_impl_ids_;
  }

  // Returns whether there are impls in the files of other operands' classes.
  auto has_other_operands() const -> bool { return has_other_operands_; }

  // Returns whether there are impls with a type that this file's C++ code
  // doesn't declare.
  auto has_missing() const -> bool { return has_missing_; }

 private:
  // Imports an impl of another file. If it has a type which this file's C++
  // code doesn't declare, that would be an error, so this adds it to `missing_`
  // instead and returns `None`.
  auto ImportImpl(SemIR::ImportIRId ir_id, SemIR::ImplId impl_id, bool is_exact)
      -> SemIR::ImplId;

  // Imports the impls for a class that the file of the class has. They are
  // found then however the class reached this file.
  auto ImportImpls(SemIR::ClassId class_id) -> void;

  // Returns whether an impl of `file` is there because of the class of an
  // operand, and C++ knows all classes that it names, which are
  // `known_classes`. Without that, C++ has no such operands. To export a class
  // only to look for its operators can be an error.
  auto IsForKnownClasses(
      const SemIR::File& file, const SemIR::Impl& impl,
      llvm::ArrayRef<std::pair<const SemIR::File*, SemIR::ClassId>>
          known_classes) -> bool;

  // Imports the impls for a class that other files have, because the class of
  // another operand is there, and returns them.
  auto ImportImplsForOtherOperands(SemIR::ClassId class_id)
      -> llvm::SmallVector<SemIR::ImplId>;

  // Adds the operators of the impls in `missing_`, as `MakeCandidate` does.
  auto AppendMissingCandidates(SemIR::ClassId class_id,
                               llvm::SmallVector<Candidate>& candidates)
      -> void;

  Context* context_;
  clang::OverloadedOperatorKind op_kind_;
  llvm::SmallVector<SemIR::ImplId> unseen_impl_ids_;
  llvm::SmallVector<ImplWithMissingType> missing_;
  bool has_missing_ = false;
  bool has_other_operands_ = false;
};
}  // namespace

auto OperatorFinder::ImportImpl(SemIR::ImportIRId ir_id, SemIR::ImplId impl_id,
                                bool is_exact) -> SemIR::ImplId {
  const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
  const auto& impl = file.impls().Get(impl_id);
  MissingCppTypeFinder finder(*context_, file, impl);
  bool is_operand_missing = finder.IsNeededForOperands();
  if (!finder.IsNeededForOperator()) {
    return ImportId(*context_, ir_id, impl_id);
  }
  has_missing_ = true;
  // If the type of an operand is missing, each use of a member is an error, and
  // C++ has no operand of exactly this type.
  if (!is_operand_missing || !is_exact) {
    missing_.push_back(
        {.ir_id = ir_id,
         .impl_id = impl_id,
         .decl_id = impl.latest_decl_id(),
         .missing_name = finder.missing_name().str(),
         .is_callable =
             is_operand_missing
                 ? std::nullopt
                 : CanHaveCppType(*context_, ir_id, finder.result_type_id()),
         .is_exact = is_exact});
  }
  return SemIR::ImplId::None;
}

auto OperatorFinder::ImportImpls(SemIR::ClassId class_id) -> void {
  const auto& class_info = context_->classes().Get(class_id);
  auto ir_id = GetClassDefiningIR(*context_, class_info);
  if (!ir_id.has_value() || ir_id == SemIR::ImportIRId::Local ||
      ir_id == SemIR::ImportIRId::Cpp) {
    return;
  }
  const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
  auto canonical_class = GetCanonicalClass(context_->sem_ir(), class_info);
  for (auto [impl_id, impl] : file.impls().enumerate()) {
    if (FindOperatorMember(file, impl, op_kind_) &&
        IsImplForClass(file, impl, canonical_class)) {
      ImportImpl(ir_id, impl_id, /*is_exact=*/false);
    }
  }
}

auto OperatorFinder::IsForKnownClasses(
    const SemIR::File& file, const SemIR::Impl& impl,
    llvm::ArrayRef<std::pair<const SemIR::File*, SemIR::ClassId>> known_classes)
    -> bool {
  bool is_in_class_file = false;
  bool are_all_known = true;
  VisitNamesInTypeStructure(
      file, file.constant_values().GetConstantInstId(impl.self_id),
      impl.interface,
      [&](const SemIR::EntityWithParamsBase* entity,
          SemIR::ClangFunctionPointerTypeId /*type_id*/) {
        auto class_decl = entity ? file.insts().TryGetAs<SemIR::ClassDecl>(
                                       entity->first_decl_id())
                                 : std::nullopt;
        if (!class_decl || TryGetCppImport(file, entity->first_decl_id())) {
          return;
        }
        auto canonical_class =
            GetCanonicalClass(file, file.classes().Get(class_decl->class_id));
        is_in_class_file |= canonical_class.first == &file;
        // A class of `Core` can have another type in C++, such as `int`.
        are_all_known &=
            llvm::is_contained(known_classes, canonical_class) ||
            canonical_class.first->package_id() == PackageNameId::Core;
      });
  return is_in_class_file && are_all_known;
}

auto OperatorFinder::ImportImplsForOtherOperands(SemIR::ClassId class_id)
    -> llvm::SmallVector<SemIR::ImplId> {
  llvm::SmallVector<SemIR::ImplId> impl_ids;
  // TODO: `[]` has to be a member, which would hide those of a base class.
  if (op_kind_ == clang::OO_Subscript) {
    return impl_ids;
  }
  auto self_class =
      GetCanonicalClass(context_->sem_ir(), context_->classes().Get(class_id));
  llvm::SmallVector<std::pair<const SemIR::File*, SemIR::ClassId>>
      known_classes;
  llvm::SmallVector<SemIR::ImportIRId> ir_ids;
  for (auto known_class_id : GetClassesInCpp(*context_)) {
    const auto& class_info = context_->classes().Get(known_class_id);
    known_classes.push_back(GetCanonicalClass(context_->sem_ir(), class_info));
    auto ir_id = GetClassDefiningIR(*context_, class_info);
    if (ir_id != SemIR::ImportIRId::Local && ir_id != SemIR::ImportIRId::Cpp &&
        known_classes.back().first != self_class.first &&
        !llvm::is_contained(ir_ids, ir_id)) {
      ir_ids.push_back(ir_id);
    }
  }

  for (auto ir_id : ir_ids) {
    const auto& file = *context_->import_irs().Get(ir_id).sem_ir;
    for (auto [file_impl_id, impl] : file.impls().enumerate()) {
      if (!FindOperatorMember(file, impl, op_kind_) ||
          !IsImplForClass(file, impl, self_class) ||
          !IsForKnownClasses(file, impl, known_classes)) {
        continue;
      }
      has_other_operands_ = true;
      if (auto impl_id = ImportImpl(ir_id, file_impl_id, /*is_exact=*/true);
          impl_id.has_value()) {
        impl_ids.push_back(impl_id);
      }
    }
  }
  return impl_ids;
}

auto OperatorFinder::AppendMissingCandidates(
    SemIR::ClassId class_id, llvm::SmallVector<Candidate>& candidates) -> void {
  for (const auto& item : missing_) {
    if (item.is_callable == false && op_kind_ != clang::OO_Subscript) {
      ExportOperatorTemplate(*context_, item, class_id, op_kind_);
      continue;
    }
    if (auto operands = MapMissingOperandsToCpp(*context_, item, class_id)) {
      candidates.push_back({.impl_id = SemIR::ImplId::None,
                            .loc_id = SemIR::LocId::None,
                            .op = std::nullopt,
                            .operands = std::move(*operands),
                            .missing = &item,
                            .is_exact = item.is_exact});
    }
  }
}

auto OperatorFinder::Find(SemIR::ClassId class_id,
                          clang::CXXRecordDecl* record_decl)
    -> llvm::SmallVector<Candidate> {
  ImportImpls(class_id);
  auto exact_impl_ids = ImportImplsForOtherOperands(class_id);
  auto class_ir =
      GetClassDefiningIR(*context_, context_->classes().Get(class_id));

  llvm::SmallVector<SemIR::ImplId> impl_ids;
  for (auto [impl_id, impl] : context_->impls().enumerate()) {
    auto decl = GetCanonicalImportIRInst(*context_, impl.latest_decl_id());
    // Something else can have imported an impl with a missing type, such as
    // Carbon code. C++ has the deleted operator for it all the same.
    bool is_missing = llvm::any_of(missing_, [&](const auto& item) {
      return item.ir_id == decl.ir_id() && item.decl_id == decl.inst_id();
    });
    if (!is_missing &&
        (decl.ir_id() == SemIR::ImportIRId::Local ||
         decl.ir_id() == class_ir) &&
        impl.witness_id != SemIR::ErrorInst::InstId &&
        FindOperatorMember(context_->sem_ir(), impl, op_kind_) &&
        GetSelfClassId(context_->sem_ir(), impl) == class_id) {
      impl_ids.push_back(impl_id);
    }
  }

  llvm::SmallVector<Candidate> candidates;
  for (auto impl_id : impl_ids) {
    if (auto candidate = MakeCandidate(impl_id, record_decl)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  for (auto impl_id : exact_impl_ids) {
    if (auto candidate = MakeCandidate(impl_id, record_decl)) {
      candidate->is_exact = true;
      candidates.push_back(std::move(*candidate));
    }
  }
  AppendMissingCandidates(class_id, candidates);
  return candidates;
}

auto OperatorFinder::MakeCandidate(SemIR::ImplId impl_id,
                                   clang::CXXRecordDecl* record_decl)
    -> std::optional<Candidate> {
  const auto& impl = context_->impls().Get(impl_id);
  if (!impl.is_complete()) {
    unseen_impl_ids_.push_back(impl_id);
    ExportOperatorTemplate(*context_, impl_id, op_kind_);
    return std::nullopt;
  }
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
  if (!fn_type) {
    ExportOperatorTemplate(*context_, impl_id, op_kind_);
    return std::nullopt;
  }

  if (!context_->functions()
           .Get(fn_type->function_id)
           .self_param_id.has_value()) {
    return std::nullopt;
  }

  ExportedOperator op = {.kind = op_kind_,
                         .fn_type = *fn_type,
                         .member_name_id = op_name_id,
                         .impl_scope_id = impl.scope_id,
                         .record_decl = record_decl};
  // C++ can't call an operator if an operand or the result has no C++ type.
  auto operands = MapOperatorOperandsToCpp(*context_, loc_id, op);
  if (!operands) {
    unseen_impl_ids_.push_back(impl_id);
    ExportOperatorTemplate(*context_, impl_id, op_kind_);
    return std::nullopt;
  }
  return Candidate{.impl_id = impl_id,
                   .loc_id = loc_id,
                   .op = op,
                   .operands = std::move(*operands)};
}

// C++ can't have two members with the same signature. Returns the one of these
// that it has: the one with no `const` operand. If there is not exactly one, it
// keeps what it has, which can be none.
static auto ChooseOperator(
    llvm::ArrayRef<const Candidate*> same,
    llvm::function_ref<auto(const Candidate*)->bool> is_exported)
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
    if (is_exported(candidate) && (!kept || kept->operands.has_const)) {
      kept = candidate;
    }
  }
  return non_const.size() == 1 ? non_const.front() : kept;
}

// Returns the C++ function of an operator, which is null if there was an error.
static auto GetOrExportOperator(Context& context, const Candidate& candidate,
                                clang::CXXRecordDecl* record_decl,
                                clang::OverloadedOperatorKind op_kind,
                                bool is_replacement) -> clang::FunctionDecl* {
  if (candidate.missing) {
    return GetDeletedMember(context, *candidate.missing, record_decl, op_kind,
                            candidate.operands);
  }
  auto& state = context.cpp_context()->exported_operators();
  std::pair key(candidate.impl_id, op_kind);
  if (auto lookup = state.functions.Lookup(key)) {
    return lookup.value();
  }
  auto op = *candidate.op;
  op.is_replacement = is_replacement;
  auto* function_decl =
      ExportOperatorFunctionToCpp(context, candidate.loc_id, op);
  state.functions.Insert(key, function_decl);
  if (function_decl) {
    state.undefined.push_back(
        {.loc_id = candidate.loc_id, .op = op, .function_decl = function_decl});
  }
  return function_decl;
}

auto ExportOperatorsToCpp(Context& context, clang::CXXRecordDecl* record_decl,
                          clang::OverloadedOperatorKind op_kind)
    -> std::optional<llvm::SmallVector<clang::NamedDecl*>> {
  auto& state = context.cpp_context()->exported_operators();
  std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>
      question(record_decl, op_kind);

  int num_impls = static_cast<int>(context.impls().size());
  int num_classes = static_cast<int>(GetClassesInCpp(context).size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls &&
      last.value().num_classes == num_classes) {
    auto unseen_impl_ids = last.value().unseen_impl_ids;
    OperatorFinder finder(context, op_kind);
    if (llvm::none_of(unseen_impl_ids, [&](SemIR::ImplId impl_id) {
          return finder.MakeCandidate(impl_id, record_decl);
        })) {
      return std::nullopt;
    }
  }

  llvm::SmallVector<clang::NamedDecl*> exported;
  auto owned = SemIR::GetAsCarbonOwnedClass(context.sem_ir(), record_decl);
  if (!owned || owned->second.specific_id.has_value() ||
      context.classes().Get(owned->second.class_id).generic_id.has_value()) {
    // Only concrete non-generic classes are supported here.
    return exported;
  }
  OperatorFinder finder(context, op_kind);
  auto candidates = finder.Find(owned->second.class_id, record_decl);

  auto is_exported = [&](const Candidate* candidate) {
    return state.functions.Contains(std::pair(candidate->impl_id, op_kind));
  };
  for (const auto& candidate : candidates) {
    // Those that C++ can call in a file that declares each type, those of which
    // this file can't tell it, and the first one that is not callable for sure.
    llvm::SmallVector<const Candidate*> same;
    llvm::SmallVector<const Candidate*> same_or_unknown;
    const Candidate* unsure = nullptr;
    for (const auto& other : candidates) {
      if (other.is_exact != candidate.is_exact ||
          other.operands.cpp_types != candidate.operands.cpp_types) {
        continue;
      }
      auto is_callable = other.missing ? other.missing->is_callable : true;
      if (is_callable == true) {
        same.push_back(&other);
      } else if (!unsure) {
        unsure = &other;
      }
      if (is_callable != false) {
        same_or_unknown.push_back(&other);
      }
    }
    // It is an error to use the operator if this file can't tell which one C++
    // would call.
    const auto* chosen =
        same.empty() ? unsure : ChooseOperator(same, is_exported);
    if (!same.empty() &&
        ChooseOperator(same_or_unknown, is_exported) != chosen) {
      chosen = unsure;
    }
    if (!chosen || (candidate.is_exact && chosen != &candidate)) {
      // C++ can't tell which of these Carbon would call. If this is not a
      // member, the function has to know the types of each impl.
      if (!candidate.missing) {
        ExportOperatorTemplate(context, candidate.impl_id, op_kind);
      } else if (op_kind != clang::OO_Subscript) {
        ExportOperatorTemplate(context, *candidate.missing,
                               owned->second.class_id, op_kind);
      } else if (same.front() == &candidate &&
                 llvm::all_of(same, [](const Candidate* other) {
                   return other->missing != nullptr;
                 })) {
        chosen = &candidate;
      }
    }
    if (chosen != &candidate) {
      continue;
    }
    if (candidate.is_exact && candidate.missing) {
      ExportOperatorTemplate(context, *candidate.missing,
                             owned->second.class_id, op_kind);
    } else if (auto* function_decl =
                   GetOrExportOperator(context, candidate, record_decl, op_kind,
                                       llvm::any_of(same, is_exported))) {
      if (candidate.is_exact) {
        // Only the template can call this.
        ExportOperatorTemplate(context, candidate.impl_id, op_kind,
                               cast<clang::CXXMethodDecl>(function_decl));
      } else {
        exported.push_back(function_decl);
      }
    }
  }
  state.answers.Update(
      question,
      // The C++ code can declare a missing type before the next time.
      {.num_impls =
           finder.has_missing() ? -1 : static_cast<int>(context.impls().size()),
       .unseen_impl_ids = llvm::to_vector(finder.unseen_impl_ids()),
       .num_classes = num_classes});
  if (op_kind == clang::OO_EqualEqual && finder.has_other_operands()) {
    // Without its `!=`, C++ would also use a `==` with the operands exchanged.
    ExportOperatorsToCpp(context, record_decl, clang::OO_ExclaimEqual);
    // Clang didn't get the members.
    state.answers.Erase(
        std::pair<const clang::CXXRecordDecl*, clang::OverloadedOperatorKind>(
            record_decl, clang::OO_ExclaimEqual));
  }
  return exported;
}

auto GetOperandsOfOperatorTemplate(Context& context,
                                   const clang::FunctionDecl* function_decl)
    -> llvm::ArrayRef<llvm::SmallVector<SemIR::TypeId>> {
  auto* template_decl =
      function_decl ? function_decl->getPrimaryTemplate() : nullptr;
  if (function_decl && !template_decl) {
    template_decl = function_decl->getDescribedFunctionTemplate();
  }
  auto lookup =
      context.cpp_context()->exported_operators().operands_of_templates.Lookup(
          template_decl);
  if (!lookup) {
    return {};
  }
  return lookup.value();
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
