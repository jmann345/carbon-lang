// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/impl_lookup.h"

#include <utility>

#include "clang/AST/DeclCXX.h"
#include "clang/Basic/SourceLocation.h"
#include "clang/Basic/Specifiers.h"
#include "clang/Lex/Preprocessor.h"
#include "clang/Sema/Lookup.h"
#include "clang/Sema/Overload.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/StringRef.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/core_identifier.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/operators.h"
#include "toolchain/check/cpp/overload_resolution.h"
#include "toolchain/check/cpp/type_mapping.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/impl.h"
#include "toolchain/check/impl_lookup.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/sem_ir/builtin_function_kind.h"
#include "toolchain/sem_ir/clang_decl.h"
#include "toolchain/sem_ir/core_interface.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// Given a type constant, return the corresponding class scope if there is one.
static auto GetClassScope(Context& context,
                          SemIR::ConstantId query_self_const_id)
    -> SemIR::NameScopeId {
  auto class_type = context.constant_values().TryGetInstAs<SemIR::ClassType>(
      query_self_const_id);
  if (!class_type) {
    // Not a class.
    return SemIR::NameScopeId::None;
  }

  return context.classes().Get(class_type->class_id).scope_id;
}

// If the given type is a C++ tag (class or enumeration) type, returns the
// corresponding tag declaration. Otherwise returns nullptr.
// TODO: Handle qualified types.
static auto TypeAsTagDecl(Context& context,
                          SemIR::ConstantId query_self_const_id)
    -> clang::TagDecl* {
  SemIR::NameScopeId class_scope_id =
      GetClassScope(context, query_self_const_id);
  if (!class_scope_id.has_value()) {
    return nullptr;
  }

  const auto& scope = context.name_scopes().Get(class_scope_id);
  auto decl_id = scope.clang_decl_context_id();
  if (!decl_id.has_value()) {
    return nullptr;
  }

  return dyn_cast<clang::TagDecl>(context.clang_decls().Get(decl_id).decl());
}

// If the given type is a C++ class type, returns the corresponding class
// declaration. Otherwise returns nullptr.
static auto TypeAsClassDecl(Context& context,
                            SemIR::ConstantId query_self_const_id)
    -> clang::CXXRecordDecl* {
  return dyn_cast_or_null<clang::CXXRecordDecl>(
      TypeAsTagDecl(context, query_self_const_id));
}

// Returns the C++ class declaration for the given type, completed so that
// `LookupCppMethod` can look into it, or nullptr if the type is not a C++ class
// or cannot be completed. Completing a class template specialization
// instantiates it, and an ill-formed instantiation is diagnosed by Clang. A
// type for which this returns nullptr implements none of the interfaces whose
// witnesses read its members: `Core.CppRangeForIterate`,
// `Core.CppContiguousRange`, `Core.CppUnsafeDeref` and `Core.Default`. That is
// not diagnosed, as an incomplete type is not destroyable in
// `custom_witness.cpp`.
static auto TryGetCompleteCppClassDecl(Context& context, SemIR::LocId loc_id,
                                       SemIR::ConstantId query_self_const_id)
    -> clang::CXXRecordDecl* {
  auto* class_decl = TypeAsClassDecl(context, query_self_const_id);
  if (!class_decl) {
    return nullptr;
  }
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  if (!TryToCompleteType(context, self_type_id, loc_id)) {
    return nullptr;
  }
  return class_decl;
}

namespace {
struct DeclInfo {
  // If null, no C++ decl was found and no witness can be created.
  clang::NamedDecl* decl = nullptr;
  SemIR::ClangDeclSignatureId signature_id;
};
}  // namespace

// Finds the InstId for the C++ function that is called by a specific interface.
// Returns SemIR::InstId::None if a C++ function is not found, and
// SemIR::ErrorInst::InstId if an error occurs.
static auto GetFunctionId(Context& context, SemIR::LocId loc_id,
                          DeclInfo decl_info) -> SemIR::InstId {
  if (!decl_info.decl) {
    // The C++ type is not able to implement the interface.
    return SemIR::InstId::None;
  }

  auto* cpp_fn = cast<clang::FunctionDecl>(decl_info.decl);

  if (context.clang_sema().DiagnoseUseOfOverloadedDecl(
          cpp_fn, GetCppLocation(context, loc_id))) {
    return SemIR::ErrorInst::InstId;
  }

  auto fn_id =
      ImportCppFunctionDecl(context, loc_id, cpp_fn, decl_info.signature_id);
  if (fn_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  CheckCppOverloadAccess(
      context, loc_id, clang::DeclAccessPair::make(cpp_fn, cpp_fn->getAccess()),
      context.insts().GetAsKnownInstId<SemIR::FunctionDecl>(fn_id));

  return fn_id;
}

// Creates a signature with `Normal` kind and the given parameter passing
// modes, and adds it to the value store.
static auto MakeSignature(
    Context& context,
    std::initializer_list<SemIR::ClangDeclSignature::PassingMode> modes,
    SemIR::ClangDeclSignature::PassingMode self_passing_mode =
        SemIR::ClangDeclSignature::PassingMode::ByRef)
    -> SemIR::ClangDeclSignatureId {
  return context.clang_decl_signatures().Add(SemIR::ClangDeclSignature::Make(
      modes, SemIR::ClangDeclSignature::Normal, self_passing_mode));
}

static auto BuildCopyWitness(Context& context, SemIR::LocId loc_id,
                             SemIR::ConstantId query_self_const_id,
                             SemIR::SpecificInterface query_specific_interface)
    -> SemIR::InstId {
  auto& clang_sema = context.clang_sema();

  if (context.constant_values().InstIs<SemIR::CppFunctionPointerType>(
          query_self_const_id)) {
    return BuildPrimitiveCopyWitness(context, loc_id, query_self_const_id,
                                     query_specific_interface);
  }

  auto* tag_decl = TypeAsTagDecl(context, query_self_const_id);
  if (!tag_decl) {
    return SemIR::InstId::None;
  }
  if (auto* class_decl = dyn_cast<clang::CXXRecordDecl>(tag_decl)) {
    auto class_type_id = SemIR::TypeId::ForTypeConstant(query_self_const_id);
    if (!Check::RequireCompleteType(
            context, class_type_id, SemIR::LocId::None, [&] {
              CARBON_DIAGNOSTIC(IncompleteTypeInCopyWitness, Error,
                                "argument to C++ call has incomplete type {0}",
                                SemIR::TypeId);
              return context.emitter().Build(
                  loc_id, IncompleteTypeInCopyWitness, class_type_id);
            })) {
      return SemIR::ErrorInst::InstId;
    }

    // A Core.Copy witness must be usable in any scope. A deleted or
    // inaccessible constructor can still win overload resolution. Let a
    // match_first fallback apply without diagnosing a use of that winner.
    auto* ctor = clang_sema.LookupCopyingConstructor(class_decl,
                                                     clang::Qualifiers::Const);
    if (!ctor || ctor->isDeleted() || ctor->getAccess() != clang::AS_public) {
      return SemIR::InstId::None;
    }
    auto decl_info = DeclInfo{
        .decl = ctor,
        .signature_id = MakeSignature(
            context, {SemIR::ClangDeclSignature::PassingMode::ByValue})};
    auto fn_id = GetFunctionId(context, loc_id, decl_info);
    if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
      return fn_id;
    }
    return BuildCustomWitness(context, loc_id, query_self_const_id,
                              query_specific_interface, {fn_id});
  }
  // Otherwise it's an enum (or eventually a C struct type). Perform a primitive
  // copy.
  return BuildPrimitiveCopyWitness(context, loc_id, query_self_const_id,
                                   query_specific_interface);
}

static auto BuildCppUnsafeDerefWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto& clang_sema = context.clang_sema();

  auto* class_decl =
      TryGetCompleteCppClassDecl(context, loc_id, query_self_const_id);
  if (!class_decl) {
    return SemIR::InstId::None;
  }
  auto candidates = class_decl->lookup(
      clang_sema.getASTContext().DeclarationNames.getCXXOperatorName(
          clang::OO_Star));
  if (candidates.empty()) {
    return SemIR::InstId::None;
  }
  if (!candidates.isSingleResult()) {
    context.TODO(loc_id, "operator* overload sets not implemented yet");
    return SemIR::ErrorInst::InstId;
  }

  // TODO: Parameterize the interface by the form of the operand and compute the
  // appropriate passing mode here.
  SemIR::ClangDeclSignatureId signature_id = MakeSignature(
      context, {}, SemIR::ClangDeclSignature::PassingMode::ByValue);

  auto decl_info =
      DeclInfo{.decl = *candidates.begin(), .signature_id = signature_id};
  auto fn_id = GetFunctionId(context, loc_id, decl_info);
  if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
    return fn_id;
  }

  auto result_type_inst_id =
      context.functions()
          .Get(context.insts().GetAs<SemIR::FunctionDecl>(fn_id).function_id)
          .return_type_inst_id;
  return BuildCustomWitness(
      context, loc_id, query_self_const_id, query_specific_interface,
      {context.types().GetTypeInstId(context.types().GetUnqualifiedType(
           context.types().GetTypeIdForTypeInstId(result_type_inst_id))),
       fn_id});
}

static auto BuildDefaultWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto& clang_sema = context.clang_sema();

  auto* class_decl =
      TryGetCompleteCppClassDecl(context, loc_id, query_self_const_id);
  if (!class_decl) {
    return SemIR::InstId::None;
  }
  // Clang would produce a warning for classes with uninitialized
  // [[clang::requires_init]] fields for which default initialization is
  // performed, and we don't have a good place to produce that warning.
  // That happens if class_decl->hasUninitializedExplicitInitFields() is true.
  //
  // TODO: Consider treating such types as not implementing `Default`.
  SemIR::ClangDeclSignatureId signature_id = MakeSignature(context, {});

  auto decl_info =
      DeclInfo{.decl = clang_sema.LookupDefaultConstructor(class_decl),
               .signature_id = signature_id};
  auto fn_id = GetFunctionId(context, loc_id, decl_info);
  if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
    return fn_id;
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

static auto BuildCppSubobjectDestroyWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto& clang_sema = context.clang_sema();

  auto* tag_decl = TypeAsTagDecl(context, query_self_const_id);
  if (!tag_decl) {
    return SemIR::InstId::None;
  }
  // The destructor of a class can be looked up only once the class is
  // complete. An incomplete type is not destroyable.
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  if (!TryToCompleteType(context, self_type_id, loc_id)) {
    return SemIR::InstId::None;
  }

  // TODO: handle class types that are trivially destructible.
  auto* class_decl = dyn_cast<clang::CXXRecordDecl>(tag_decl);
  if (!class_decl) {
    return BuildTrivialSubobjectDestroyWitness(
        context, loc_id, query_self_const_id, query_specific_interface);
  }
  SemIR::ClangDeclSignatureId signature_id = MakeSignature(context, {});

  auto decl_info = DeclInfo{.decl = clang_sema.LookupDestructor(class_decl),
                            .signature_id = signature_id};
  auto fn_id = GetFunctionId(context, loc_id, decl_info);
  if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
    return fn_id;
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

// Returns the category in which a C++ operator lookup models the object of an
// interface whose `Op` takes `ref self`. A class, struct or union imported from
// C++ is a non-const lvalue, the object that `ref self` binds, so a member
// operator takes it by reference and a non-member that takes `C&` is viable.
// Any other `Self` keeps the prvalue model of the type-based
// `LookupCppOperator`.
static auto GetRefSelfCategory(Context& context, SemIR::TypeId self_type_id)
    -> CppOperandCategory {
  return IsImportedCppRecord(context, self_type_id)
             ? CppOperandCategory::NonConstLValue
             : CppOperandCategory::AsMappedPRValue;
}

// Attempts to build a witness table entry for a C++ unary operator. The object
// is modeled as `ref_self` says: `Core.Inc` and `Core.Dec` take `ref self`, and
// `Core.Negate` takes `self` by value.
static auto BuildCppUnaryOperatorWitness(
    Context& context, SemIR::LocId loc_id, SemIR::CoreInterface core_interface,
    bool has_associated_result_type, bool ref_self,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  auto self_category = ref_self ? GetRefSelfCategory(context, self_type_id)
                                : CppOperandCategory::AsMappedPRValue;
  auto fn_id = LookupCppOperatorRequiringCompleteOperands(
      context, loc_id, {.interface_name = AsCoreIdentifier(core_interface)},
      {{.type_id = self_type_id, .category = self_category}});
  if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
    return fn_id;
  }

  if (has_associated_result_type) {
    auto result_type_id =
        context.functions()
            .Get(context.insts().GetAs<SemIR::FunctionDecl>(fn_id).function_id)
            .return_type_inst_id;
    if (result_type_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }

    return BuildCustomWitness(context, loc_id, query_self_const_id,
                              query_specific_interface,
                              {result_type_id, fn_id});
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

// Attempts to build a witness table entry for a C++ binary operator. The object
// is modeled as `ref_self` says: the compound assignments take `ref self`, and
// the arithmetic operators take `self` by value. The other operand is an
// `AsMappedPRValue` either way.
static auto BuildCppBinaryOperatorWitness(
    Context& context, SemIR::LocId loc_id, SemIR::CoreInterface core_interface,
    bool has_associated_result_type, bool ref_self,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  auto args = context.inst_blocks().Get(
      context.specifics().Get(query_specific_interface.specific_id).args_id);
  CARBON_CHECK(args.size() == 1, "Binary operator missing an argument");
  auto arg_type_id = context.types().GetTypeIdForTypeInstId(args.front());
  auto self_category = ref_self ? GetRefSelfCategory(context, self_type_id)
                                : CppOperandCategory::AsMappedPRValue;
  auto fn_id = LookupCppOperatorRequiringCompleteOperands(
      context, loc_id, {.interface_name = AsCoreIdentifier(core_interface)},
      {{.type_id = self_type_id, .category = self_category},
       {.type_id = arg_type_id,
        .category = CppOperandCategory::AsMappedPRValue}});
  if (fn_id == SemIR::ErrorInst::InstId || fn_id == SemIR::InstId::None) {
    return fn_id;
  }
  if (has_associated_result_type) {
    auto result_type_id =
        context.functions()
            .Get(context.insts().GetAs<SemIR::FunctionDecl>(fn_id).function_id)
            .return_type_inst_id;
    if (result_type_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::InstId;
    }
    return BuildCustomWitness(context, loc_id, query_self_const_id,
                              query_specific_interface,
                              {result_type_id, fn_id});
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

static auto BuildCppComparisonWitness(
    Context& context, SemIR::LocId loc_id, CoreIdentifier interface,
    llvm::ArrayRef<CoreIdentifier> operator_names,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  auto args = context.inst_blocks().Get(
      context.specifics().Get(query_specific_interface.specific_id).args_id);
  CARBON_CHECK(args.size() == 1, "Binary operator missing an argument");

  auto arg_type_id = context.types().GetTypeIdForTypeInstId(args[0]);
  auto operators = llvm::SmallVector<SemIR::InstId, 4>();
  for (auto operator_name : operator_names) {
    auto lookup_id = LookupCppOperator(
        context, loc_id,
        {.interface_name = interface, .op_name = operator_name},
        {self_type_id, arg_type_id});
    if (lookup_id == SemIR::ErrorInst::InstId ||
        lookup_id == SemIR::InstId::None) {
      // `T.(Core.EqWith(U))` is only valid if both `t == u` and `t != u` are
      // valid expressions. Looking for `t != u` is pointless if we're unable to
      // find a valid `t == u`, because `t != u` won't provide further useful
      // information at this point.
      //
      // The behavior is dependent on which expression is checked first: no
      // diagnostic will be emitted for an erroneous `operator!=` if lookup for
      // `operator==` produces `SemIR::InstId::None`.
      return lookup_id;
    }

    auto return_type_id = context.functions()
                              .Get(context.insts()
                                       .GetAs<SemIR::FunctionDecl>(lookup_id)
                                       .function_id)
                              .return_type_inst_id;
    if (!return_type_id.has_value()) {
      return SemIR::InstId::None;
    }

    operators.push_back(lookup_id);
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, operators);
}

// Looks up the member function `name_info` of `class_decl`. `class_decl` must
// be a complete class, as `TryGetCompleteCppClassDecl` returns, because Clang's
// qualified lookup requires one.
static auto LookupCppMethod(Context& context, clang::Sema& clang_sema,
                            SemIR::LocId loc_id,
                            const clang::DeclarationNameInfo& name_info,
                            clang::CXXRecordDecl* class_decl,
                            SemIR::ConstantId /*query_self_const_id*/)
    -> SemIR::InstId {
  CARBON_CHECK(class_decl && class_decl->hasDefinition(),
               "C++ member lookup in a class that is not complete");
  constexpr auto LookupKind = clang::Sema::LookupMemberName;
  auto lookup_info = clang::LookupResult(clang_sema, name_info, LookupKind);
  clang_sema.LookupQualifiedName(lookup_info, class_decl);

  // If we found multiple results, drop anything that's not a const-qualified
  // method and try again.
  if (!lookup_info.isSingleResult()) {
    auto filter = lookup_info.makeFilter();
    while (filter.hasNext()) {
      auto* decl = filter.next();
      if (auto* method = dyn_cast<clang::CXXMethodDecl>(decl)) {
        if (!method->getMethodQualifiers().hasConst()) {
          filter.erase();
        }
      } else {
        filter.erase();
      }
    }
    filter.done();
  }

  if (lookup_info.empty()) {
    return SemIR::InstId::None;
  }

  if (!lookup_info.isSingleResult()) {
    context.TODO(loc_id, "overload sets unsupported");
    return SemIR::ErrorInst::InstId;
  }

  if (lookup_info.begin()->getKind() != clang::Decl::CXXMethod) {
    return SemIR::InstId::None;
  }

  auto decl_info = DeclInfo{
      .decl = *lookup_info.begin(),
      .signature_id = MakeSignature(
          context, {}, SemIR::ClangDeclSignature::PassingMode::ByValue)};
  return GetFunctionId(context, loc_id, decl_info);
}

// Resolves the unqualified call `name(arg, ..., arg)`, with `num_args` lvalues
// of the type `query_self_const_id`, over the candidates that
// argument-dependent lookup alone finds. Returns the imported function, or
// `InstId::None` when no candidate is viable, or the call or the conversion of
// an argument is ambiguous. A deleted best candidate is diagnosed, and then
// `ErrorInst::InstId` is returned.
static auto LookupCppAdlCall(Context& context, clang::Sema& clang_sema,
                             SemIR::LocId loc_id,
                             const clang::DeclarationNameInfo& name_info,
                             SemIR::ConstantId query_self_const_id,
                             int num_args) -> SemIR::InstId {
  // Argument-dependent lookup can instantiate an associated class template
  // specialization, such as `Holder<int>` for an argument of type
  // `Holder<Holder<int>>`, which needs a valid point of instantiation.
  auto loc = GetCppLocation(context, loc_id);
  auto candidate_set = clang::OverloadCandidateSet(
      loc, clang::OverloadCandidateSet::CandidateSetKind::CSK_Normal);

  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  auto type = MapToCppType(context, self_type_id);
  if (type.isNull()) {
    return SemIR::InstId::None;
  }

  auto synthesised_expr =
      clang::OpaqueValueExpr({}, type, clang::ExprValueKind::VK_LValue);
  // Every argument is an lvalue of the same type, so one expression serves for
  // all of them.
  llvm::SmallVector<clang::Expr*, 2> args(num_args, &synthesised_expr);
  clang_sema.AddArgumentDependentLookupCandidates(name_info.getName(), loc,
                                                  args, {}, candidate_set);

  if (candidate_set.empty()) {
    return SemIR::InstId::None;
  }

  auto* best_candidate = clang::OverloadCandidateSet::iterator();
  auto overload_result =
      candidate_set.BestViableFunction(clang_sema, loc, best_candidate);
  switch (overload_result) {
    case clang::OR_No_Viable_Function:
    case clang::OR_Ambiguous:
      return SemIR::InstId::None;
    case clang::OR_Deleted: {
      clang_sema.DiagnoseUseOfDeletedFunction(
          loc, clang::SourceRange(loc, loc), name_info.getName(), candidate_set,
          best_candidate->Function, args);
      return SemIR::ErrorInst::InstId;
    }
    case clang::OR_Success: {
      // Treat a call that converts an argument ambiguously like an ambiguous
      // one.
      // TODO: The call is valid if the initialization of the parameter finds a
      // better conversion. See `DiagnoseAmbiguousArgument`.
      if (llvm::any_of(best_candidate->Conversions,
                       [](const clang::ImplicitConversionSequence& conversion) {
                         return conversion.isAmbiguous();
                       })) {
        return SemIR::InstId::None;
      }
      using enum SemIR::ClangDeclSignature::PassingMode;
      auto decl_info = DeclInfo{
          .decl = best_candidate->Function,
          .signature_id = ComputeClangDeclSignatureFromBestViableFunction(
              context, loc, best_candidate, nullptr, args),
      };
      return GetFunctionId(context, loc_id, decl_info);
    }
  }
}

static auto LookupCppUnqualified(Context& context, clang::Sema& clang_sema,
                                 SemIR::LocId loc_id,
                                 const clang::DeclarationNameInfo& name_info,
                                 clang::CXXRecordDecl* /*class_decl*/,
                                 SemIR::ConstantId query_self_const_id)
    -> SemIR::InstId {
  return LookupCppAdlCall(context, clang_sema, loc_id, name_info,
                          query_self_const_id, /*num_args=*/1);
}

using LookupBeginEndCallees = auto(Context&, clang::Sema&, SemIR::LocId,
                                   const clang::DeclarationNameInfo&,
                                   clang::CXXRecordDecl*, SemIR::ConstantId)
    -> SemIR::InstId;

static auto BuildCppRangeForIterateWitnessImpl(
    Context& context, SemIR::LocId loc_id,
    LookupBeginEndCallees range_for_lookup, clang::CXXRecordDecl* class_decl,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto& clang_sema = context.clang_sema();
  auto begin_name_info = clang::DeclarationNameInfo(
      &clang_sema.PP.getIdentifierTable().get("begin"),
      clang::SourceLocation());
  auto begin_fn_id =
      range_for_lookup(context, clang_sema, loc_id, begin_name_info, class_decl,
                       query_self_const_id);
  if (begin_fn_id == SemIR::InstId::None ||
      begin_fn_id == SemIR::ErrorInst::InstId) {
    return begin_fn_id;
  }

  auto begin_result_type_id =
      context.functions()
          .Get(context.insts()
                   .GetAs<SemIR::FunctionDecl>(begin_fn_id)
                   .function_id)
          .return_type_inst_id;
  CARBON_CHECK(begin_result_type_id != SemIR::ErrorInst::InstId &&
               begin_result_type_id != SemIR::InstId::None);

  auto end_name_info = clang::DeclarationNameInfo(
      &clang_sema.PP.getIdentifierTable().get("end"), clang::SourceLocation());
  auto end_fn_id = range_for_lookup(context, clang_sema, loc_id, end_name_info,
                                    class_decl, query_self_const_id);
  if (end_fn_id == SemIR::InstId::None ||
      end_fn_id == SemIR::ErrorInst::InstId) {
    return end_fn_id;
  }

  auto end_result_type_id =
      context.functions()
          .Get(
              context.insts().GetAs<SemIR::FunctionDecl>(end_fn_id).function_id)
          .return_type_inst_id;
  CARBON_CHECK(end_result_type_id != SemIR::ErrorInst::InstId &&
               end_result_type_id != SemIR::InstId::None);

  return BuildCustomWitness(
      context, loc_id, query_self_const_id, query_specific_interface,
      {begin_result_type_id, end_result_type_id, begin_fn_id, end_fn_id});
}

static auto BuildCppRangeForIterateWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto* class_decl =
      TryGetCompleteCppClassDecl(context, loc_id, query_self_const_id);
  if (!class_decl) {
    return SemIR::InstId::None;
  }
  if (auto with_members = BuildCppRangeForIterateWitnessImpl(
          context, loc_id, LookupCppMethod, class_decl, query_self_const_id,
          query_specific_interface);
      with_members != SemIR::InstId::None) {
    return with_members;
  }

  return BuildCppRangeForIterateWitnessImpl(
      context, loc_id, LookupCppUnqualified, class_decl, query_self_const_id,
      query_specific_interface);
}

// Looks up the C++ member function `name` of `class_decl` and returns the
// `FunctionDecl` inst for it together with its return type inst, or
// `InstId::None`/`ErrorInst::InstId` in the two components when no single
// such member exists (`LookupCppMethod` reports an unresolvable overload set),
// when the member returns `void` (no result type; `None`, so the class is not
// a contiguous range and a conversion through it fails gracefully), or when
// its result type has no Carbon mapping (the import already diagnosed it;
// `ErrorInst` propagates). Unlike `BuildCppRangeForIterateWitnessImpl`'s
// CHECKs, this path is reached from every `ImplicitAs(Slice(...))` conversion
// of a C++ class, so it must not be an ICE for `void data();`.
static auto LookupCppMemberWithResultType(Context& context, SemIR::LocId loc_id,
                                          llvm::StringRef name,
                                          clang::CXXRecordDecl* class_decl,
                                          SemIR::ConstantId query_self_const_id)
    -> std::pair<SemIR::InstId, SemIR::InstId> {
  auto& clang_sema = context.clang_sema();
  auto name_info = clang::DeclarationNameInfo(
      &clang_sema.PP.getIdentifierTable().get(name), clang::SourceLocation());
  auto fn_id = LookupCppMethod(context, clang_sema, loc_id, name_info,
                               class_decl, query_self_const_id);
  if (fn_id == SemIR::InstId::None || fn_id == SemIR::ErrorInst::InstId) {
    return {fn_id, fn_id};
  }
  auto result_type_id =
      context.functions()
          .Get(context.insts().GetAs<SemIR::FunctionDecl>(fn_id).function_id)
          .return_type_inst_id;
  if (!result_type_id.has_value()) {
    return {SemIR::InstId::None, SemIR::InstId::None};
  }
  if (result_type_id == SemIR::ErrorInst::InstId) {
    return {SemIR::ErrorInst::InstId, SemIR::ErrorInst::InstId};
  }
  return {fn_id, result_type_id};
}

// Builds the witness for `Core.CppContiguousRange`: a complete C++ class with
// member functions `data()` and `size()`, such as the owning containers
// `std::vector`, `std::array` and `std::string`, is a contiguous range whose
// elements the prelude views as a `Core.Slice`.
// Members only: when several overloads exist `LookupCppMethod` keeps the
// `const`-qualified one, so a `std::vector<int>` yields `data() const` and
// `Core.Slice(const i32)`. ADL `data`/`size` sources are not consulted (a
// filed residue; the design's owning containers all have members). The
// witness table follows the interface's member order: `DataType`, `SizeType`,
// `Data`, `Size`.
static auto BuildCppContiguousRangeWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto* class_decl =
      TryGetCompleteCppClassDecl(context, loc_id, query_self_const_id);
  if (!class_decl) {
    return SemIR::InstId::None;
  }

  auto [data_fn_id, data_result_type_id] = LookupCppMemberWithResultType(
      context, loc_id, "data", class_decl, query_self_const_id);
  if (data_fn_id == SemIR::InstId::None ||
      data_fn_id == SemIR::ErrorInst::InstId) {
    return data_fn_id;
  }

  auto [size_fn_id, size_result_type_id] = LookupCppMemberWithResultType(
      context, loc_id, "size", class_decl, query_self_const_id);
  if (size_fn_id == SemIR::InstId::None ||
      size_fn_id == SemIR::ErrorInst::InstId) {
    return size_fn_id;
  }

  return BuildCustomWitness(
      context, loc_id, query_self_const_id, query_specific_interface,
      {data_result_type_id, size_result_type_id, data_fn_id, size_fn_id});
}

// Builds the witness for `Core.Swap`. A complete C++ class or enumeration type
// implements it when the unqualified call `swap(a, b)` on two lvalues of the
// type, with the candidates that argument-dependent lookup alone finds,
// selects one function that returns `void`. A member `swap` is not consulted,
// as C++'s swappable requirements do not consult one. An incomplete type does
// not implement it, and that is not diagnosed here.
static auto BuildCppSwapWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  if (!TypeAsTagDecl(context, query_self_const_id)) {
    return SemIR::InstId::None;
  }
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  if (!TryToCompleteType(context, self_type_id, loc_id)) {
    return SemIR::InstId::None;
  }

  auto& clang_sema = context.clang_sema();
  auto name_info = clang::DeclarationNameInfo(
      &clang_sema.PP.getIdentifierTable().get("swap"), clang::SourceLocation());
  auto fn_id = LookupCppAdlCall(context, clang_sema, loc_id, name_info,
                                query_self_const_id, /*num_args=*/2);
  if (fn_id == SemIR::InstId::None || fn_id == SemIR::ErrorInst::InstId) {
    return fn_id;
  }

  // `Op` returns `()`, so a `swap` that returns a value is not used.
  auto return_type_id =
      context.functions()
          .Get(context.insts().GetAs<SemIR::FunctionDecl>(fn_id).function_id)
          .return_type_inst_id;
  if (return_type_id == SemIR::ErrorInst::InstId) {
    return SemIR::ErrorInst::InstId;
  }
  if (return_type_id.has_value()) {
    return SemIR::InstId::None;
  }

  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

// Builds the witness for `Core.AssignWith(U)`. A class, struct or union
// imported from C++ implements it when C++ overload resolution for `c = u`
// selects an `operator=`, where `c` is a non-const lvalue of the class type and
// `u` is a Carbon value of type `U`. Both types are completed first, and if
// either cannot be completed there is no impl and no diagnostic. A deleted,
// inaccessible or ambiguous selection is diagnosed, as for the compound
// assignments. Any other `Self`, including a Carbon class exported to C++,
// gets no C++ witness here, so that its Carbon or prelude impl is used.
static auto BuildCppAssignWithWitness(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface) -> SemIR::InstId {
  auto self_type_id =
      context.types().GetTypeIdForTypeConstantId(query_self_const_id);
  if (!IsImportedCppRecord(context, self_type_id)) {
    return SemIR::InstId::None;
  }
  auto args = context.inst_blocks().Get(
      context.specifics().Get(query_specific_interface.specific_id).args_id);
  CARBON_CHECK(args.size() == 1, "`AssignWith` missing an argument");
  auto arg_type_id = context.types().GetTypeIdForTypeInstId(args.front());
  if (!TryToCompleteType(context, self_type_id, loc_id) ||
      !TryToCompleteType(context, arg_type_id, loc_id)) {
    return SemIR::InstId::None;
  }

  auto fn_id = LookupCppOperatorForOperands(
      context, loc_id, {.interface_name = CoreIdentifier::AssignWith},
      {{.type_id = self_type_id,
        .category = CppOperandCategory::NonConstLValue},
       {.type_id = arg_type_id, .category = CppOperandCategory::Value}});
  if (fn_id == SemIR::InstId::None || fn_id == SemIR::ErrorInst::InstId) {
    return fn_id;
  }
  return BuildCustomWitness(context, loc_id, query_self_const_id,
                            query_specific_interface, {fn_id});
}

auto LookupCppMoveConstructor(Context& context, SemIR::TypeId type_id)
    -> clang::CXXConstructorDecl* {
  auto* class_decl =
      TypeAsClassDecl(context, context.types().GetConstantId(type_id));
  if (!class_decl) {
    return nullptr;
  }
  auto is_usable = [](const clang::CXXMethodDecl* decl) {
    return decl && !decl->isDeleted() && !decl->isUnavailable() &&
           decl->getAccess() == clang::AS_public;
  };
  auto& clang_sema = context.clang_sema();
  auto* ctor = clang_sema.LookupMovingConstructor(class_decl, /*Quals=*/0);
  if (!is_usable(ctor) || ctor->isVariadic() ||
      ctor->getParamDecl(0)
          ->getType()
          .getNonReferenceType()
          .isVolatileQualified() ||
      !is_usable(clang_sema.LookupDestructor(class_decl))) {
    return nullptr;
  }
  return ctor;
}

auto CanReplaceCppBase(Context& context, SemIR::TypeId type_id) -> bool {
  const auto* ctor = LookupCppMoveConstructor(context, type_id);
  if (!ctor || ctor->getParent()->isDynamicClass()) {
    return false;
  }
  // Clang implements a trivial constructor with a copy of the whole object.
  // Lowering leaves out the tail padding only for a copy constructor with a
  // `const` parameter.
  unsigned quals = 0;
  return !ctor->isTrivial() ||
         context.types()
                 .GetCompleteTypeInfo(type_id)
                 .object_layout.tail_padding.bytes() == 0 ||
         (ctor->isCopyConstructor(quals) && quals == clang::Qualifiers::Const);
}

auto ImportCppMoveConstructor(Context& context, SemIR::LocId loc_id,
                              SemIR::TypeId type_id) -> SemIR::InstId {
  auto* ctor = LookupCppMoveConstructor(context, type_id);
  CARBON_CHECK(ctor);
  using enum SemIR::ClangDeclSignature::PassingMode;
  auto mode =
      ctor->getParamDecl(0)->getType().getNonReferenceType().isConstQualified()
          ? ByValue
          : ByRef;
  return GetFunctionId(
      context, loc_id,
      {.decl = ctor, .signature_id = MakeSignature(context, {mode})});
}

auto LookupCppImpl(Context& context, SemIR::LocId loc_id,
                   SemIR::CoreInterface core_interface,
                   SemIR::ConstantId query_self_const_id,
                   SemIR::SpecificInterface query_specific_interface,
                   const TypeStructure* best_impl_type_structure,
                   SemIR::LocId best_impl_loc_id) -> SemIR::InstId {
  // TODO: Infer a C++ type structure and check whether it's less strict than
  // the best Carbon type structure.
  static_cast<void>(best_impl_type_structure);
  static_cast<void>(best_impl_loc_id);

  switch (core_interface) {
    case SemIR::CoreInterface::Inc:
    case SemIR::CoreInterface::Dec:
      return BuildCppUnaryOperatorWitness(
          context, loc_id, core_interface,
          /*has_associated_result_type=*/false,
          /*ref_self=*/true, query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::Negate:
      return BuildCppUnaryOperatorWitness(
          context, loc_id, core_interface, /*has_associated_result_type=*/true,
          /*ref_self=*/false, query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::AddWith:
    case SemIR::CoreInterface::SubWith:
    case SemIR::CoreInterface::MulWith:
    case SemIR::CoreInterface::DivWith:
    case SemIR::CoreInterface::ModWith:
      return BuildCppBinaryOperatorWitness(
          context, loc_id, core_interface,
          /*has_associated_result_type=*/true,
          /*ref_self=*/false, query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::AddAssignWith:
    case SemIR::CoreInterface::SubAssignWith:
    case SemIR::CoreInterface::MulAssignWith:
    case SemIR::CoreInterface::DivAssignWith:
    case SemIR::CoreInterface::ModAssignWith:
      return BuildCppBinaryOperatorWitness(
          context, loc_id, core_interface,
          /*has_associated_result_type=*/false,
          /*ref_self=*/true, query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::AssignWith:
      return BuildCppAssignWithWitness(context, loc_id, query_self_const_id,
                                       query_specific_interface);
    case SemIR::CoreInterface::EqWith:
      return BuildCppComparisonWitness(
          context, loc_id, CoreIdentifier::EqWith,
          {CoreIdentifier::Equal, CoreIdentifier::NotEqual},
          query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::OrderedWith:
      return BuildCppComparisonWitness(
          context, loc_id, CoreIdentifier::OrderedWith,
          {CoreIdentifier::Less, CoreIdentifier::LessOrEquivalent,
           CoreIdentifier::Greater, CoreIdentifier::GreaterOrEquivalent},
          query_self_const_id, query_specific_interface);
    case SemIR::CoreInterface::Copy:
      return BuildCopyWitness(context, loc_id, query_self_const_id,
                              query_specific_interface);
    case SemIR::CoreInterface::CppUnsafeDeref:
      return BuildCppUnsafeDerefWitness(context, loc_id, query_self_const_id,
                                        query_specific_interface);
    case SemIR::CoreInterface::Default:
      return BuildDefaultWitness(context, loc_id, query_self_const_id,
                                 query_specific_interface);
    case SemIR::CoreInterface::SubobjectDestroy:
      return BuildCppSubobjectDestroyWitness(
          context, loc_id, query_self_const_id, query_specific_interface);

    case SemIR::CoreInterface::DestroyImpl:
      // A C++ destructor runs through `SubobjectDestroy`, so the default
      // `DestroyImpl` applies.
      return SemIR::InstId::None;

    case SemIR::CoreInterface::TrivialDestroyImpl:
      // MakeTrivialDestroyWitness checks both SubobjectDestroy (provided
      // above) and the selected DestroyImpl, which can be user-defined even
      // for a C++ enum.
      return SemIR::InstId::None;

    case SemIR::CoreInterface::CompleteMovableImpl:
    case SemIR::CoreInterface::MovableImpl:
      // The custom witnesses ask Clang about a C++ class wherever it occurs in
      // a type.
      return SemIR::InstId::None;

    case SemIR::CoreInterface::CppRangeForIterate:
      return BuildCppRangeForIterateWitness(
          context, loc_id, query_self_const_id, query_specific_interface);

    case SemIR::CoreInterface::CppContiguousRange:
      return BuildCppContiguousRangeWitness(
          context, loc_id, query_self_const_id, query_specific_interface);

    case SemIR::CoreInterface::Swap:
      return BuildCppSwapWitness(context, loc_id, query_self_const_id,
                                 query_specific_interface);

    // *FitsIn are implemented only by Carbon primitive types.
    case SemIR::CoreInterface::IntFitsIn:
    case SemIR::CoreInterface::FloatFitsIn:
      return SemIR::InstId::None;

    // `UnformedInit` is synthesized only for native `union`s
    // (`LookupCustomWitness`); an imported C++ class reaches
    // `DefaultOrUnformed` through `Default` (its default constructor).
    case SemIR::CoreInterface::UnformedInit:
      return SemIR::InstId::None;

    // The constructor of a C++ class stores its virtual table pointers.
    case SemIR::CoreInterface::VtablePtrInit:
      return SemIR::InstId::None;

    case SemIR::CoreInterface::Unknown:
      CARBON_FATAL("unexpected CoreInterface `{0}`", core_interface);
  }
}

}  // namespace Carbon::Check
