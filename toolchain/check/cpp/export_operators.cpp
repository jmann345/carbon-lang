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
    VisitType(impl_->self_id);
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
  std::string missing_name;
  // Whether C++ can call it in a file that declares the type. This is `nullopt`
  // if this file can't tell.
  std::optional<bool> is_callable;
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

// Returns the impls that are for this class alone and that `is_wanted` accepts
// with the file they are in. Only the impls in this IR or in the class's own IR
// are found, so the result does not depend on which other impls happen to be
// imported. Those in the class's own IR are imported here, so they are found
// however the class reached this IR. Those of them with a type that this file's
// C++ code doesn't declare go to `missing` instead.
static auto FindClassImpls(
    Context& context, SemIR::ClassType class_type,
    llvm::function_ref<auto(const SemIR::File&, const SemIR::Impl&)->bool>
        is_wanted,
    llvm::SmallVector<ImplWithMissingType>& missing)
    -> llvm::SmallVector<SemIR::ImplId> {
  const auto& class_info = context.classes().Get(class_type.class_id);
  auto class_ir = GetClassDefiningIR(context, class_info);
  if (class_ir.has_value() && class_ir != SemIR::ImportIRId::Local &&
      class_ir != SemIR::ImportIRId::Cpp) {
    const auto& import_ir = *context.import_irs().Get(class_ir).sem_ir;
    for (auto [impl_id, impl] : import_ir.impls().enumerate()) {
      if (impl.interface.interface_id.has_value() &&
          is_wanted(import_ir, impl) &&
          IsImplForClass(context, import_ir, impl, class_info)) {
        MissingCppTypeFinder finder(context, import_ir, impl);
        if (finder.IsNeededForOperator()) {
          // Without a result, the missing type is that of an operand. Then each
          // use is an error.
          auto is_callable =
              finder.result_type_id().has_value()
                  ? CanHaveCppType(context, class_ir, finder.result_type_id())
                  : std::nullopt;
          missing.push_back({.ir_id = class_ir,
                             .impl_id = impl_id,
                             .missing_name = finder.missing_name().str(),
                             .is_callable = is_callable});
        } else {
          ImportId(context, class_ir, impl_id);
        }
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
    auto impl_decl = GetCanonicalImportIRInst(context, impl.latest_decl_id());
    if (impl_decl.ir_id() != SemIR::ImportIRId::Local &&
        impl_decl.ir_id() != class_ir) {
      continue;
    }
    // Something else can have imported an impl with a missing type, such as
    // Carbon code. C++ has the deleted operator for it all the same.
    if (llvm::any_of(missing, [&](const ImplWithMissingType& item) {
          return item.ir_id == impl_decl.ir_id() &&
                 context.import_irs()
                         .Get(item.ir_id)
                         .sem_ir->impls()
                         .Get(item.impl_id)
                         .latest_decl_id() == impl_decl.inst_id();
        })) {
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

// The interfaces of these operators have `ref self`, and the others `self`.
static auto IsRefSelfOperator(clang::OverloadedOperatorKind op_kind) -> bool {
  return clang::CXXOperatorCallExpr::isAssignmentOp(op_kind) ||
         op_kind == clang::OO_PlusPlus || op_kind == clang::OO_MinusMinus;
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
  return clang::ASTContext::getCanonicalType(
      ast_context.getFunctionType(ast_context.VoidTy, param_types,
                                  clang::FunctionProtoType::ExtProtoInfo()));
}

// Declares the operator `op_kind` with operands of exactly the types in
// `signature` as a function that C++ can't call:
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
// This is in the namespace of the class `X`, where only argument-dependent
// lookup finds it. So it doesn't hide a member of a base class.
//
// C++ prefers each other function that is as good for these types. The pack
// makes other templates more specialized, whether their parameters are values
// or references. With a `T0&` for `self`, this function would still be better
// than one with a `const T&` or a `T&&` in this place.
static auto CreateDeletedOperator(Context& context, clang::SourceLocation loc,
                                  clang::DeclContext* decl_context,
                                  clang::OverloadedOperatorKind op_kind,
                                  clang::QualType signature)
    -> clang::FunctionTemplateDecl* {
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
    param_types.push_back(
        ast_context.getLValueReferenceType(ast_context.getVolatileType(type)));
    deduced_types.push_back(ast_context.getLValueReferenceType(type));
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

  auto type =
      ast_context.getFunctionType(ast_context.VoidTy, param_types,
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
  function_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(
                "C++ can't call this operator of a Carbon impl"));

  auto* template_decl = clang::FunctionTemplateDecl::Create(
      ast_context, decl_context, loc, name,
      clang::TemplateParameterList::Create(ast_context, loc, loc,
                                           template_params, loc, condition),
      function_decl);
  function_decl->setDescribedFunctionTemplate(template_decl);
  decl_context->addDecl(template_decl);
  return template_decl;
}

// Gives C++ a deleted function for the operator `op_kind` of an impl for the
// class of `record_decl`, which C++ can't call. The operands have the types
// `type_ids`. Impls with the same C++ types share a function. Does nothing if
// C++ doesn't have the type of an operand.
static auto ExportUncallableOperator(Context& context, SemIR::LocId loc_id,
                                     llvm::ArrayRef<SemIR::TypeId> type_ids,
                                     clang::CXXRecordDecl* record_decl,
                                     clang::OverloadedOperatorKind op_kind)
    -> void {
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
  if (op_kind == clang::OO_EqualEqual) {
    op_kinds.push_back(clang::OO_ExclaimEqual);
  }
  auto& state = context.cpp_context()->exported_operators();
  for (auto kind : op_kinds) {
    std::pair key(signature.getTypePtr(), kind);
    auto& template_decl = state.deleted_functions.Insert(key, nullptr).value();
    if (!template_decl) {
      template_decl = CreateDeletedOperator(
          context, GetCppLocation(context, loc_id),
          record_decl->getEnclosingNamespaceContext(), kind, signature);
    }
    auto& operands =
        state.operands_of_deleted_functions
            .Insert(template_decl, ExportedOperators::OperandLists())
            .value();
    if (!llvm::is_contained(operands, type_ids)) {
      operands.push_back(llvm::to_vector(type_ids));
    }
  }
}

// The same for an impl of this file, or one that it has imported.
static auto ExportUncallableOperator(Context& context, SemIR::ImplId impl_id,
                                     clang::CXXRecordDecl* record_decl,
                                     clang::OverloadedOperatorKind op_kind)
    -> void {
  const auto& impl = context.impls().Get(impl_id);
  llvm::SmallVector<SemIR::TypeId> type_ids = {
      context.types().GetTypeIdForTypeInstId(impl.self_id)};
  for (auto arg_id : context.inst_blocks().Get(
           context.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    type_ids.push_back(context.types().GetTypeIdForTypeInstId(arg_id));
  }
  ExportUncallableOperator(context, SemIR::LocId(impl.latest_decl_id()),
                           type_ids, record_decl, op_kind);
}

// Returns the types of the operands of an operator impl of another file for the
// class `class_type`.
//
// TODO: Importing the type of an operand is an error if this is the missing
// type. No object has it here, but some operands can convert to it: a list in
// braces, a class with a conversion function template, and a function template.
static auto ImportOperandTypes(Context& context,
                               const ImplWithMissingType& missing,
                               SemIR::ClassType class_type)
    -> llvm::SmallVector<SemIR::TypeId> {
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  const auto& impl = file.impls().Get(missing.impl_id);
  llvm::SmallVector<SemIR::TypeId> type_ids = {
      GetClassType(context, class_type.class_id, class_type.specific_id)};
  for (auto arg_id : file.inst_blocks().Get(
           file.specifics().GetArgsOrEmpty(impl.interface.specific_id))) {
    type_ids.push_back(context.types().GetTypeIdForTypeConstantId(
        ImportId(context, missing.ir_id, file.constant_values().Get(arg_id))));
  }
  return type_ids;
}

// The same for an impl of the file of its class with a missing type.
static auto ExportUncallableOperator(Context& context,
                                     const ImplWithMissingType& missing,
                                     SemIR::ClassType class_type,
                                     clang::CXXRecordDecl* record_decl,
                                     clang::OverloadedOperatorKind op_kind)
    -> void {
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  SemIR::LocId loc_id(context.import_ir_insts().Add(SemIR::ImportIRInst(
      missing.ir_id, file.impls().Get(missing.impl_id).latest_decl_id())));
  ExportUncallableOperator(context, loc_id,
                           ImportOperandTypes(context, missing, class_type),
                           record_decl, op_kind);
}

// Returns the operands after `self` that C++ has for an operator impl of
// another file, or `nullopt` if one has no C++ type.
static auto MapMissingOperandsToCpp(Context& context,
                                    const ImplWithMissingType& missing,
                                    SemIR::ClassType class_type)
    -> std::optional<ExportedOperatorOperands> {
  ExportedOperatorOperands operands = {.cpp_types = {}, .has_const = false};
  auto type_ids = ImportOperandTypes(context, missing, class_type);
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
  const auto& file = *context.import_irs().Get(missing.ir_id).sem_ir;
  auto loc = GetCppLocation(
      context,
      SemIR::LocId(context.import_ir_insts().Add(SemIR::ImportIRInst(
          missing.ir_id, file.impls().Get(missing.impl_id).latest_decl_id()))));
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
  std::string message = "C++ can't call this operator of a Carbon impl";
  if (!missing.missing_name.empty()) {
    message +=
        ", because this file doesn't declare `" + missing.missing_name + "`";
  }
  method_decl->setDeletedAsWritten(
      true, ast_context.getPredefinedStringLiteralFromCache(message));
  record_decl->addHiddenDecl(method_decl);
  return method_decl;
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
    // This is `nullopt` if `deleted_decl` stands for the operator.
    std::optional<ExportedOperator> op;
    ExportedOperatorOperands operands;
    clang::FunctionDecl* deleted_decl = nullptr;
    const ImplWithMissingType* missing = nullptr;
  };

  ExportedOperators::Answer answer;
  // Returns the operator that an impl has, or `nullopt` if C++ doesn't see it.
  auto make_candidate = [&](SemIR::ImplId impl_id) -> std::optional<Candidate> {
    const auto& impl = context.impls().Get(impl_id);
    if (!impl.is_complete()) {
      answer.unseen_impl_ids.push_back(impl_id);
      ExportUncallableOperator(context, impl_id, record_decl, op_kind);
      return std::nullopt;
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
      ExportUncallableOperator(context, impl_id, record_decl, op_kind);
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
    // C++ can't call an operator if an operand or the result has no C++ type.
    auto operands = MapOperatorOperandsToCpp(context, loc_id, op);
    if (!operands) {
      answer.unseen_impl_ids.push_back(impl_id);
      ExportUncallableOperator(context, impl_id, record_decl, op_kind);
      return std::nullopt;
    }
    return Candidate{.impl_id = impl_id,
                     .loc_id = loc_id,
                     .op = op,
                     .operands = std::move(*operands)};
  };

  int num_impls = static_cast<int>(context.impls().size());
  if (auto last = state.answers.Lookup(question);
      last && last.value().num_impls == num_impls) {
    auto unseen_impl_ids = last.value().unseen_impl_ids;
    if (llvm::none_of(unseen_impl_ids, make_candidate)) {
      return std::nullopt;
    }
    answer.unseen_impl_ids.clear();
  }

  llvm::SmallVector<Candidate> candidates;
  llvm::SmallVector<ImplWithMissingType> missing;
  auto impl_ids =
      FindClassImpls(context, class_type, is_operator_impl, missing);
  // The import of the class's impls can have added some.
  answer.num_impls = static_cast<int>(context.impls().size());
  for (auto impl_id : impl_ids) {
    if (auto candidate = make_candidate(impl_id)) {
      candidates.push_back(std::move(*candidate));
    }
  }
  for (const auto& item : missing) {
    // The C++ code can declare the type before the next time.
    answer.num_impls = -1;
    if (item.is_callable == false && op_kind != clang::OO_Subscript) {
      ExportUncallableOperator(context, item, class_type, record_decl, op_kind);
      continue;
    }
    if (auto operands = MapMissingOperandsToCpp(context, item, class_type)) {
      auto* deleted_decl =
          GetDeletedMember(context, item, record_decl, op_kind, *operands);
      candidates.push_back({.impl_id = SemIR::ImplId::None,
                            .loc_id = SemIR::LocId::None,
                            .op = std::nullopt,
                            .operands = std::move(*operands),
                            .deleted_decl = deleted_decl,
                            .missing = &item});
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
  for (auto& candidate : candidates) {
    // Those that C++ can call in a file that declares each type, those of which
    // this file can't tell it, and the first one that is not callable for sure.
    llvm::SmallVector<const Candidate*> same;
    llvm::SmallVector<const Candidate*> same_or_unknown;
    const Candidate* unsure = nullptr;
    for (const auto& other : candidates) {
      if (other.operands.cpp_types != candidate.operands.cpp_types) {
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
    const auto* chosen = same.empty() ? unsure : choose(same);
    if (!same.empty() && choose(same_or_unknown) != chosen) {
      chosen = unsure;
    }
    if (!chosen) {
      // C++ can't tell which of these Carbon would call.
      if (!candidate.missing) {
        ExportUncallableOperator(context, candidate.impl_id, record_decl,
                                 op_kind);
      } else if (op_kind != clang::OO_Subscript) {
        ExportUncallableOperator(context, *candidate.missing, class_type,
                                 record_decl, op_kind);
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
    if (candidate.deleted_decl) {
      exported.push_back(candidate.deleted_decl);
      continue;
    }
    clang::FunctionDecl* function_decl = nullptr;
    std::pair key(candidate.impl_id, op_kind);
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
    }
  }
  state.answers.Update(question, std::move(answer));
  return exported;
}

auto GetOperandsOfDeletedOperator(Context& context,
                                  const clang::FunctionDecl* function_decl)
    -> llvm::ArrayRef<llvm::SmallVector<SemIR::TypeId>> {
  auto* template_decl =
      function_decl ? function_decl->getPrimaryTemplate() : nullptr;
  if (function_decl && !template_decl) {
    template_decl = function_decl->getDescribedFunctionTemplate();
  }
  auto lookup = context.cpp_context()
                    ->exported_operators()
                    .operands_of_deleted_functions.Lookup(template_decl);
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
