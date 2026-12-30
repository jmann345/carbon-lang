// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/cpp/type_mapping.h"

#include <cstddef>
#include <cstdint>
#include <functional>
#include <iostream>
#include <optional>
#include <utility>
#include <variant>

#include "clang/AST/DeclCXX.h"
#include "clang/AST/DeclTemplate.h"
#include "clang/AST/Expr.h"
#include "clang/AST/TemplateBase.h"
#include "clang/AST/Type.h"
#include "clang/Basic/TargetInfo.h"
#include "clang/Lex/Preprocessor.h"
#include "clang/Sema/Lookup.h"
#include "clang/Sema/Sema.h"
#include "clang/Sema/Template.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/Support/Casting.h"
#include "toolchain/base/int.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/base/value_ids.h"
#include "toolchain/check/context.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/cpp/export.h"
#include "toolchain/check/cpp/import.h"
#include "toolchain/check/cpp/location.h"
#include "toolchain/check/cpp/sum_type.h"
#include "toolchain/check/literal.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/inst_kind.h"
#include "toolchain/sem_ir/type.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

// A function that wraps a C++ type to form another C++ type. Note that this is
// a std::function to allow lambda captures.
using WrapFn = std::function<clang::QualType(Context& context,
                                             clang::QualType inner_type)>;

// Represents a type that requires a subtype to be mapped into a Clang type
// before it can be mapped.
struct WrappedType {
  // The type contained in this wrapped type.
  SemIR::TypeId inner_type_id;
  // A function to construct the wrapped type from the mapped unwrapped type.
  WrapFn wrap_fn;
};

// A function that combines two mapped C++ types into another C++ type.
using CombineBinaryFn = std::function<clang::QualType(
    Context& context, clang::QualType first_type, clang::QualType second_type)>;

// Represents a type that requires two subtypes to be mapped into Clang types
// before it can be mapped.
struct BinaryWrappedType {
  // The two types contained in this wrapped type.
  SemIR::TypeId first_type_id;
  SemIR::TypeId second_type_id;
  // A function to construct the wrapped type from the mapped subtypes.
  CombineBinaryFn combine_fn;
};

// Possible results from attempting to map a type. A null QualType indicates
// that the type couldn't be mapped.
using TryMapTypeResult =
    std::variant<clang::QualType, WrappedType, BinaryWrappedType>;

// Find the bit width of an integer literal. Following the C++ standard rules
// for assigning a type to a decimal integer literal, the first signed integer
// in which the value could fit among bit widths of 32, 64 and 128 is selected.
// If the value can't fit into a signed integer with width of 128-bits, then a
// diagnostic is emitted and the function returns IntId::None. Returns
// IntId::None also if the argument is not a constant integer, if it is an
// error constant, or if it is a symbolic constant.
static auto FindIntLiteralBitWidth(Context& context, SemIR::LocId loc_id,
                                   SemIR::ConstantId arg_const_id) -> IntId {
  if (!arg_const_id.is_constant() ||
      arg_const_id == SemIR::ErrorInst::ConstantId ||
      arg_const_id.is_symbolic()) {
    // TODO: Add tests for these cases.
    return IntId::None;
  }
  auto arg =
      context.constant_values().TryGetInstAs<SemIR::IntValue>(arg_const_id);
  if (!arg) {
    return IntId::None;
  }
  llvm::APInt arg_val = context.ints().Get(arg->int_id);
  int arg_non_sign_bits = arg_val.getSignificantBits() - 1;

  if (arg_non_sign_bits >= 128) {
    CARBON_DIAGNOSTIC(IntTooLargeForCppType, Error,
                      "integer value {0} too large to fit in a signed C++ "
                      "integer type; requires {1} bits, but max is 128",
                      TypedInt, int);
    context.emitter().Emit(loc_id, IntTooLargeForCppType,
                           {.type = arg->type_id, .value = arg_val},
                           arg_non_sign_bits + 1);
    return IntId::None;
  }

  return (arg_non_sign_bits < 32)
             ? IntId::MakeRaw(32)
             : ((arg_non_sign_bits < 64) ? IntId::MakeRaw(64)
                                         : IntId::MakeRaw(128));
}

// Attempts to look up a declaration by name, and returns it, or `nullptr` if
// lookup fails. `name_components` is the full path of the declaration,
// including any namespaces or nested types, separated into separate strings.
static auto LookupCppDecl(
    Context& context, std::initializer_list<llvm::StringRef> name_components)
    -> clang::Decl* {
  clang::Sema& sema = context.clang_sema();

  clang::Decl* decl = sema.getASTContext().getTranslationUnitDecl();
  for (auto name_component : name_components) {
    auto* scope = dyn_cast<clang::DeclContext>(decl);
    if (!scope) {
      return nullptr;
    }

    // TODO: Map the LocId of the lookup to a clang SourceLocation and provide
    // it here so that clang's diagnostics can point into the carbon code that
    // uses the name.
    auto* identifier = sema.getPreprocessor().getIdentifierInfo(name_component);
    clang::LookupResult lookup(
        sema, clang::DeclarationNameInfo(identifier, clang::SourceLocation()),
        clang::Sema::LookupNameKind::LookupOrdinaryName);
    if (!sema.LookupQualifiedName(lookup, scope) || !lookup.isSingleResult()) {
      return nullptr;
    }
    decl = lookup.getFoundDecl();
  }
  return decl;
}

// Attempts to look up a type by name, and returns the corresponding `QualType`,
// or a null type if lookup fails. `name_components` is the full path of the
// type, including any namespaces or nested types, separated into separate
// strings.
auto LookupCppType(Context& context,
                   std::initializer_list<llvm::StringRef> name_components)
    -> clang::QualType {
  auto* type_decl = dyn_cast_or_null<clang::TypeDecl>(
      LookupCppDecl(context, name_components));
  return type_decl ? context.ast_context().getTypeDeclType(type_decl)
                   : clang::QualType();
}

auto LookupCppClassTemplate(
    Context& context, std::initializer_list<llvm::StringRef> name_components)
    -> clang::ClassTemplateDecl* {
  return dyn_cast_or_null<clang::ClassTemplateDecl>(
      LookupCppDecl(context, name_components));
}

namespace {
// Outcome of validating one argument of a `Core.Result(T, E)` specific before
// iteratively mapping any non-unit argument to a C++ type.
struct PreparedResultArg {
  enum Kind : int8_t { Invalid, Void, Type } kind = Invalid;
  SemIR::TypeId type_id = SemIR::TypeId::None;
};
}  // namespace

// Validates one argument of a `Core.Result(T, E)` specific for crossing the
// boundary inside `Carbon::expected<T', E'>`: `()` maps to `void`, and a
// Carbon class must satisfy the trivially-copyable-and-trivially-destructible
// export predicate.
static auto PrepareResultArg(Context& context, SemIR::InstId arg_id)
    -> PreparedResultArg {
  if (auto facet = context.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
    arg_id = facet->type_inst_id;
  }
  auto arg_type_id = context.types().GetTypeIdForTypeConstantId(
      context.constant_values().Get(arg_id));
  if (!arg_type_id.has_value() || arg_type_id == SemIR::ErrorInst::TypeId) {
    return {};
  }
  auto arg_type_inst = context.types().GetAsInst(arg_type_id);
  if (auto tuple_type = arg_type_inst.TryAs<SemIR::TupleType>();
      tuple_type &&
      context.inst_blocks().Get(tuple_type->type_elements_id).empty()) {
    return {.kind = PreparedResultArg::Void};
  }
  if (auto class_type = arg_type_inst.TryAs<SemIR::ClassType>()) {
    const auto& class_info = context.classes().Get(class_type->class_id);
    if (!SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *class_type)
             .is_valid() &&
        !IsTriviallyCopyableForExport(context,
                                      SemIR::LocId(class_info.first_decl_id()),
                                      class_info, *class_type)) {
      return {};
    }
  }
  return {.kind = PreparedResultArg::Type, .type_id = arg_type_id};
}

// Instantiates `Carbon::expected<value_type, error_type>`.
static auto BuildExpectedType(Context& context,
                              clang::ClassTemplateDecl* template_decl,
                              clang::QualType value_type,
                              clang::QualType error_type) -> clang::QualType {
  clang::ASTContext& ast_context = context.ast_context();
  clang::TemplateArgumentListInfo arg_list;
  for (clang::QualType cpp_arg_type : {value_type, error_type}) {
    arg_list.addArgument(clang::TemplateArgumentLoc(
        clang::TemplateArgument(cpp_arg_type),
        ast_context.getTrivialTypeSourceInfo(cpp_arg_type)));
  }
  clang::TemplateName template_name(template_decl);
  return context.clang_sema().CheckTemplateIdType(
      clang::ElaboratedTypeKeyword::None, template_name,
      /*TemplateLoc=*/clang::SourceLocation(), arg_list,
      /*Scope=*/nullptr, /*ForNestedNameSpecifier=*/false);
}

// Returns the given integer type if its width is as expected. Otherwise returns
// the null type.
static auto VerifyIntegerTypeWidth(Context& context, clang::QualType type,
                                   unsigned int expected_width)
    -> clang::QualType {
  if (context.ast_context().getIntWidth(type) == expected_width) {
    return type;
  }
  return clang::QualType();
}

// Maps a Carbon array type with the given bound and element type to a C++
// array type.
static auto TryMapArrayType(Context& context, SemIR::InstId bound_id,
                            SemIR::TypeInstId element_type_inst_id)
    -> TryMapTypeResult {
  auto bound_const_id = context.constant_values().Get(bound_id);
  if (!bound_const_id.is_constant()) {
    return clang::QualType();
  }
  auto bound_val_inst =
      context.constant_values().TryGetInstAs<SemIR::IntValue>(bound_const_id);
  if (!bound_val_inst) {
    return clang::QualType();
  }
  return WrappedType{
      .inner_type_id =
          context.types().GetTypeIdForTypeInstId(element_type_inst_id),
      .wrap_fn = [int_id = bound_val_inst->int_id](Context& context,
                                                   clang::QualType inner_type) {
        return context.ast_context().getConstantArrayType(
            inner_type, context.ints().Get(int_id), /*SizeExpr=*/nullptr,
            clang::ArraySizeModifier::Normal, /*IndexTypeQuals=*/0);
      }};
}

// Maps a Carbon class type to a C++ type. Returns a null `QualType` if the
// type is not supported.
static auto TryMapClassType(Context& context, SemIR::ClassType class_type,
                            bool diagnose) -> TryMapTypeResult {
  clang::ASTContext& ast_context = context.ast_context();

  // If the class represents a Carbon type literal, map it to the corresponding
  // C++ builtin type.
  auto type_info =
      SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), class_type);
  switch (type_info.kind) {
    case SemIR::RecognizedTypeInfo::None: {
      break;
    }
    case SemIR::RecognizedTypeInfo::Numeric: {
      // Carbon supports large bit width beyond C++ builtins; we don't translate
      // those into integer types.
      if (!type_info.numeric.bit_width_id.is_embedded_value()) {
        break;
      }
      int bit_width = type_info.numeric.bit_width_id.AsValue();

      switch (type_info.numeric.kind) {
        case SemIR::NumericTypeLiteralInfo::None: {
          CARBON_FATAL("Unexpected invalid numeric type literal");
        }
        case SemIR::NumericTypeLiteralInfo::Float: {
          return ast_context.getRealTypeForBitwidth(
              bit_width, clang::FloatModeKind::NoFloat);
        }
        case SemIR::NumericTypeLiteralInfo::Int: {
          return GetIntNType(ast_context, bit_width, true);
        }
        case SemIR::NumericTypeLiteralInfo::UInt: {
          return GetIntNType(ast_context, bit_width, false);
        }
      }
    }
    case SemIR::RecognizedTypeInfo::Char: {
      return ast_context.CharTy;
    }
    case SemIR::RecognizedTypeInfo::CppLong32: {
      return VerifyIntegerTypeWidth(context, ast_context.LongTy, 32);
    }
    case SemIR::RecognizedTypeInfo::CppLong64: {
      return VerifyIntegerTypeWidth(context, ast_context.LongTy, 64);
    }
    case SemIR::RecognizedTypeInfo::CppULong32: {
      return VerifyIntegerTypeWidth(context, ast_context.UnsignedLongTy, 32);
    }
    case SemIR::RecognizedTypeInfo::CppULong64: {
      return VerifyIntegerTypeWidth(context, ast_context.UnsignedLongTy, 64);
    }
    case SemIR::RecognizedTypeInfo::CppLongLong64: {
      return VerifyIntegerTypeWidth(context, ast_context.LongLongTy, 64);
    }
    case SemIR::RecognizedTypeInfo::CppULongLong64: {
      return VerifyIntegerTypeWidth(context, ast_context.UnsignedLongLongTy,
                                    64);
    }
    case SemIR::RecognizedTypeInfo::CppNullptrT: {
      return ast_context.NullPtrTy;
    }
    case SemIR::RecognizedTypeInfo::CppVoidBase: {
      return ast_context.VoidTy;
    }
    case SemIR::RecognizedTypeInfo::CppException: {
      // `Cpp.Exception` crosses the boundary as the support header's
      // layout-identical wrapper `Carbon::Exception`, whose `.ptr()` is the
      // `std::exception_ptr` (docs/design/error_handling.md, "Exporting
      // fallible Carbon functions").
      return LookupCppType(context, {"Carbon", "Exception"});
    }
    case SemIR::RecognizedTypeInfo::Optional: {
      auto args = context.inst_blocks().GetOrEmpty(type_info.args_id);
      if (args.size() == 1) {
        auto arg_id = args[0];
        if (auto facet = context.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
          arg_id = facet->type_inst_id;
        }
        if (auto pointer_type =
                context.insts().TryGetAs<SemIR::PointerType>(arg_id)) {
          return WrappedType{
              .inner_type_id = context.types().GetTypeIdForTypeInstId(
                  pointer_type->pointee_id),
              .wrap_fn = [](Context& context, clang::QualType inner_type) {
                return context.ast_context().getPointerType(inner_type);
              }};
        }
      }
      break;
    }
    case SemIR::RecognizedTypeInfo::Result: {
      // `Core.Result(T, E)` maps to the support header's class template
      // `Carbon::expected<T', E'>` (`<carbon/expected.h>`), found by name in
      // the TU and instantiated on the iteratively mapped arguments. The
      // header mirrors the choice's object representation, so the mapping is
      // a reinterpretation, not a conversion. A missing template is reported
      // by export.cpp (`CppExportResultNeedsExpectedHeader`).
      auto args = context.inst_blocks().GetOrEmpty(type_info.args_id);
      if (args.size() != 2) {
        break;
      }
      auto* template_decl =
          LookupCppClassTemplate(context, {"Carbon", "expected"});
      if (!template_decl) {
        return clang::QualType();
      }
      auto value_arg = PrepareResultArg(context, args[0]);
      auto error_arg = PrepareResultArg(context, args[1]);
      if (value_arg.kind == PreparedResultArg::Invalid ||
          error_arg.kind == PreparedResultArg::Invalid) {
        return clang::QualType();
      }
      if (value_arg.kind == PreparedResultArg::Void &&
          error_arg.kind == PreparedResultArg::Void) {
        return BuildExpectedType(context, template_decl, ast_context.VoidTy,
                                 ast_context.VoidTy);
      }
      if (value_arg.kind == PreparedResultArg::Void) {
        return WrappedType{
            .inner_type_id = error_arg.type_id,
            .wrap_fn = [template_decl](Context& ctx,
                                       clang::QualType error_type) {
              return BuildExpectedType(ctx, template_decl,
                                       ctx.ast_context().VoidTy, error_type);
            }};
      }
      if (error_arg.kind == PreparedResultArg::Void) {
        return WrappedType{
            .inner_type_id = value_arg.type_id,
            .wrap_fn = [template_decl](Context& ctx,
                                       clang::QualType value_type) {
              return BuildExpectedType(ctx, template_decl, value_type,
                                       ctx.ast_context().VoidTy);
            }};
      }
      return BinaryWrappedType{
          .first_type_id = value_arg.type_id,
          .second_type_id = error_arg.type_id,
          .combine_fn = [template_decl](Context& ctx,
                                        clang::QualType value_type,
                                        clang::QualType error_type) {
            return BuildExpectedType(ctx, template_decl, value_type,
                                     error_type);
          }};
    }
    case SemIR::RecognizedTypeInfo::Slice: {
      // `Core.Slice(T)` maps to the dynamic-extent `std::span<T'>` found by
      // name in the TU and instantiated on the recursively mapped element
      // type: both are a pointer followed by a size, so the mapping is a
      // reinterpretation, as for `str` and `std::string_view`. A TU without
      // `<span>` maps to the null type, which the callers' existing "failed to
      // map Carbon type to C++" paths report.
      auto args = context.inst_blocks().GetOrEmpty(type_info.args_id);
      if (args.size() != 1) {
        break;
      }
      auto arg_id = args[0];
      if (auto facet = context.insts().TryGetAs<SemIR::FacetValue>(arg_id)) {
        arg_id = facet->type_inst_id;
      }
      auto element_type_id = context.types().GetTypeIdForTypeConstantId(
          context.constant_values().Get(arg_id));
      if (!element_type_id.has_value() ||
          element_type_id == SemIR::ErrorInst::TypeId) {
        break;
      }
      return WrappedType{
          .inner_type_id = element_type_id,
          .wrap_fn = [](Context& context, clang::QualType inner_type) {
            auto* template_decl =
                LookupCppClassTemplate(context, {"std", "span"});
            if (!template_decl) {
              return clang::QualType();
            }
            clang::TemplateArgumentListInfo arg_list;
            arg_list.addArgument(clang::TemplateArgumentLoc(
                clang::TemplateArgument(inner_type),
                context.ast_context().getTrivialTypeSourceInfo(inner_type)));
            clang::TemplateName template_name(template_decl);
            return context.clang_sema().CheckTemplateIdType(
                clang::ElaboratedTypeKeyword::None, template_name,
                /*TemplateLoc=*/clang::SourceLocation(), arg_list,
                /*Scope=*/nullptr, /*ForNestedNameSpecifier=*/false);
          }};
    }
    case SemIR::RecognizedTypeInfo::Str: {
      return LookupCppType(context, {"std", "string_view"});
    }
    case SemIR::RecognizedTypeInfo::Array: {
      auto args = context.inst_blocks().Get(type_info.args_id);
      if (args.size() == 2) {
        return TryMapArrayType(context, args[1],
                               context.types().GetAsTypeInstId(args[0]));
      }
      break;
    }
  }

  // Otherwise, find the existing C++ declaration or create a new one.
  auto* tag_decl = ExportClassToCpp(context, class_type, diagnose);
  if (!tag_decl) {
    return clang::QualType();
  }

  // If the decl is a `ClassTemplateSpecializationDecl` where some of the
  // template args are dependent, it must be represented as a
  // `TemplateSpecializationType` instead of a `TagType`.
  if (auto* specialization_decl =
          llvm::dyn_cast<clang::ClassTemplateSpecializationDecl>(tag_decl)) {
    auto args = specialization_decl->getTemplateArgs().asArray();
    auto is_dependent =
        llvm::any_of(args, [](const auto& arg) { return arg.isDependent(); });

    if (is_dependent) {
      llvm::SmallVector<clang::TemplateArgument> canonical_args(
          llvm::map_range(args, [&ast_context](auto& arg) {
            return ast_context.getCanonicalTemplateArgument(arg);
          }));

      return ast_context.getTemplateSpecializationType(
          clang::ElaboratedTypeKeyword::None,
          clang::TemplateName(specialization_decl->getSpecializedTemplate()),
          args, canonical_args);
    }
  }

  return ast_context.getCanonicalTagType(tag_decl);
}

// Maps a symbolic Carbon type to a C++ template parameter type.
static auto TryMapSymbolicType(Context& context,
                               SemIR::InstId symbolic_inst_id) {
  const auto* clang_decl = context.clang_decls().Lookup(symbolic_inst_id);
  if (!clang_decl) {
    return clang::QualType();
  }
  // A non-type template parameter has no type to map to.
  auto* param_decl =
      llvm::dyn_cast<clang::TemplateTypeParmDecl>(clang_decl->decl());
  if (!param_decl) {
    return clang::QualType();
  }
  return context.ast_context().getTemplateTypeParmType(
      param_decl->getDepth(), param_decl->getIndex(), /*ParameterPack=*/false,
      param_decl);
}

// Maps a Carbon type to a C++ type. Either returns the mapped type, a null type
// as a placeholder indicating the type can't be mapped, or a `WrappedType` /
// `BinaryWrappedType` representing a type that needs more work before it can
// be mapped.
// TODO: Have both Carbon -> C++ and C++ -> Carbon mappings in a single place
// to keep them in sync.
static auto TryMapType(Context& context, SemIR::TypeId type_id, bool diagnose)
    -> TryMapTypeResult {
  auto type_inst = context.types().GetAsInst(type_id);

  CARBON_KIND_SWITCH(type_inst) {
    case SemIR::BoolType::Kind: {
      return context.ast_context().BoolTy;
    }
    case Carbon::SemIR::CharLiteralType::Kind: {
      return context.ast_context().CharTy;
    }
    case CARBON_KIND(SemIR::ClassType class_type): {
      return TryMapClassType(context, class_type, diagnose);
    }
    case CARBON_KIND(SemIR::ConstType const_type): {
      return WrappedType{
          .inner_type_id =
              context.types().GetTypeIdForTypeInstId(const_type.inner_id),
          .wrap_fn = [](Context& /*context*/, clang::QualType inner_type) {
            return inner_type.withConst();
          }};
    }
    case CARBON_KIND(SemIR::CppFunctionPointerType fn_type): {
      return clang::QualType(context.clang_function_pointer_types()
                                 .Get(fn_type.clang_type_id)
                                 .clang_type,
                             /*Quals=*/0);
    }
    case SemIR::FloatLiteralType::Kind: {
      return context.ast_context().DoubleTy;
    }
    case CARBON_KIND(SemIR::FunctionType function_type): {
      const auto& function = context.functions().Get(function_type.function_id);
      // A generic function (or a specific of one) exports as a
      // `clang::FunctionTemplateDecl`, which has no function type and no
      // pointer form: `Decl::getFunctionType()` is null for it and
      // `getPointerType(null)` would assert. The mapping fails instead, so the
      // caller's "cannot map" path diagnoses (`CppCallArgTypeNotSupported`
      // for a call argument), matching `ExportFunctionToCppPointerConversion`,
      // which also leaves generic functions unsupported.
      if (function.generic_id.has_value() ||
          function_type.specific_id.has_value() || !diagnose) {
        return clang::QualType();
      }
      auto decl_id = function.first_decl_id();
      const auto* clang_decl =
          llvm::dyn_cast_or_null<clang::FunctionDecl>(GetOrExportFunctionToCpp(
              context, SemIR::LocId(decl_id), function_type.function_id));
      if (clang_decl == nullptr) {
        return clang::QualType();
      }
      clang::QualType clang_fn_type(clang_decl->getFunctionType(), /*Quals=*/0);
      if (clang_fn_type.isNull()) {
        return clang::QualType();
      }
      clang::QualType clang_ptr_type;
      if (const auto* method_decl =
              llvm::dyn_cast<clang::CXXMethodDecl>(clang_decl)) {
        clang_ptr_type = context.ast_context().getMemberPointerType(
            clang_fn_type, std::nullopt, method_decl->getParent());
      } else {
        clang_ptr_type = context.ast_context().getPointerType(clang_fn_type);
      }
      return context.ast_context().getAttributedType(
          clang::attr::TypeNonNull, clang_ptr_type, clang_ptr_type);
    }
    case CARBON_KIND(SemIR::PointerType pointer_type): {
      return WrappedType{
          .inner_type_id =
              context.types().GetTypeIdForTypeInstId(pointer_type.pointee_id),
          .wrap_fn = [](Context& context, clang::QualType inner_type) {
            auto pointer_type =
                context.ast_context().getPointerType(inner_type);
            return context.ast_context().getAttributedType(
                clang::attr::TypeNonNull, pointer_type, pointer_type);
          }};
    }
    case CARBON_KIND(SemIR::ArrayType array_type): {
      return TryMapArrayType(context, array_type.bound_id,
                             array_type.element_type_inst_id);
    }
    case SemIR::SymbolicBinding::Kind: {
      auto type_inst_id = context.types().GetTypeInstId(type_id);
      return TryMapSymbolicType(context, type_inst_id);
    }
    case CARBON_KIND(SemIR::FacetAccessType facet_access_type): {
      return TryMapSymbolicType(context, facet_access_type.facet_value_inst_id);
    }

    default: {
      return clang::QualType();
    }
  }

  return clang::QualType();
}

namespace {
struct MapToCppFrame {
  WrapFn wrap_fn;
  CombineBinaryFn combine_fn;
  SemIR::TypeId second_type_id = SemIR::TypeId::None;
  clang::QualType first_type;
  bool has_first = false;
};
}  // namespace

auto MapToCppType(Context& context, SemIR::TypeId type_id, bool diagnose)
    -> clang::QualType {
  // TODO: unify this with the C++ to Carbon type mapping function.
  llvm::SmallVector<MapToCppFrame> frames;
  while (true) {
    clang::QualType mapped_type;
    bool have_type = false;

    CARBON_KIND_SWITCH(TryMapType(context, type_id, diagnose)) {
      case CARBON_KIND(clang::QualType type): {
        mapped_type = type;
        have_type = true;
        break;
      }

      case CARBON_KIND(WrappedType wrapped): {
        frames.push_back({.wrap_fn = wrapped.wrap_fn});
        type_id = wrapped.inner_type_id;
        break;
      }

      case CARBON_KIND(BinaryWrappedType binary): {
        frames.push_back({.combine_fn = binary.combine_fn,
                          .second_type_id = binary.second_type_id});
        type_id = binary.first_type_id;
        break;
      }
    }

    if (!have_type) {
      continue;
    }

    bool mapping_next_arg = false;
    while (!frames.empty()) {
      if (mapped_type.isNull()) {
        return clang::QualType();
      }
      auto& top = frames.back();
      if (top.wrap_fn) {
        auto wrap_fn = std::move(top.wrap_fn);
        frames.pop_back();
        mapped_type = wrap_fn(context, mapped_type);
        continue;
      }
      if (!top.has_first) {
        top.first_type = mapped_type;
        top.has_first = true;
        type_id = top.second_type_id;
        mapping_next_arg = true;
        break;
      }
      auto combine_fn = std::move(top.combine_fn);
      clang::QualType first_type = top.first_type;
      frames.pop_back();
      mapped_type = combine_fn(context, first_type, mapped_type);
    }
    if (!mapping_next_arg) {
      return mapped_type;
    }
  }
}

// Returns the type that a pointer points to or that the elements of an array
// have, or null for any other type.
static auto GetPointeeOrElementType(clang::QualType type) -> clang::QualType {
  if (type.isNull()) {
    return type;
  }
  if (const auto* array_type = type->getAsArrayTypeUnsafe()) {
    return array_type->getElementType();
  }
  return type->getPointeeType();
}

auto WithNullabilityOf(clang::ASTContext& ast_context, clang::QualType type,
                       clang::QualType source) -> clang::QualType {
  llvm::SmallVector<std::pair<clang::QualType, clang::QualType>> outer_types;
  while (type->isObjectPointerType() || type->isReferenceType() ||
         ast_context.getAsConstantArrayType(type)) {
    outer_types.push_back({type, source.isNull() ? type : source});
    // An array in `source` is in the place of the pointer that it decays to.
    type = GetPointeeOrElementType(type);
    source = GetPointeeOrElementType(source);
  }
  type = type.getCanonicalType();
  for (auto [outer, annotated] : llvm::reverse(outer_types)) {
    if (const auto* array_type = ast_context.getAsConstantArrayType(outer)) {
      type = ast_context.getConstantArrayType(
          type, array_type->getSize(), array_type->getSizeExpr(),
          array_type->getSizeModifier(), /*IndexTypeQuals=*/0);
    } else if (outer->isReferenceType()) {
      type = outer->isLValueReferenceType()
                 ? ast_context.getLValueReferenceType(type)
                 : ast_context.getRValueReferenceType(type);
    } else {
      type = ast_context.getPointerType(type);
      if (annotated->getNullability() == clang::NullabilityKind::NonNull) {
        type = ast_context.getAttributedType(clang::NullabilityKind::NonNull,
                                             type, type);
      }
      type = ast_context.getQualifiedType(type, outer.getQualifiers());
    }
  }
  return type;
}

// With several expansions, let Clang count the parameters produced by each
// expansion. Keep the primary's reference pattern for the forwarding check.
static auto GetCppParameterPatternWithMultiplePacks(
    clang::Sema& sema, const clang::FunctionDecl& fn, unsigned index)
    -> clang::QualType {
  auto* primary = fn.getPrimaryTemplate();
  const auto* args = fn.getTemplateSpecializationArgs();
  if (!args || llvm::any_of(fn.parameters(), [](const auto* p) {
        return p->isParameterPack() || p->getType()->isDependentType();
      })) {
    return {};
  }

  // Only the innermost level belongs to this function template. Retain
  // enclosing levels so Clang indexes these arguments at the correct depth.
  clang::MultiLevelTemplateArgumentList template_args(primary, args->asArray(),
                                                      /*Final=*/true);
  template_args.addOuterRetainedLevels(
      primary->getTemplateParameters()->getDepth());
  if (template_args.isAnyArgInstantiationDependent()) {
    return {};
  }

  llvm::SmallDenseMap<const clang::NamedDecl*, unsigned> local_widths;
  clang::QualType result;
  unsigned offset = 0;
  for (const auto* param : primary->getTemplatedDecl()->parameters()) {
    auto pattern = param->getType();
    unsigned width = 1;
    if (const auto* expansion = pattern->getAs<clang::PackExpansionType>()) {
      auto count = expansion->getNumExpansions();
      if (!count) {
        // An expansion like decltype(g)... refers to a preceding function
        // parameter pack. Its instantiation scope is gone, but we have
        // already counted that pack, including when it was empty.
        llvm::SmallVector<clang::UnexpandedParameterPack, 2> packs;
        sema.collectUnexpandedParameterPacks(expansion->getPattern(), packs);
        llvm::SmallVector<clang::UnexpandedParameterPack, 2> template_packs;
        for (const auto& pack : packs) {
          const auto* decl =
              llvm::dyn_cast_if_present<clang::NamedDecl*>(pack.first);
          if (!decl || decl->isTemplateParameter()) {
            template_packs.push_back(pack);
            continue;
          }
          auto it = local_widths.find(decl);
          if (it == local_widths.end() || (count && *count != it->second)) {
            return {};
          }
          count = it->second;
        }
        if (!count) {
          count = sema.getNumArgumentsInExpansion(pattern, template_args);
        } else if (!template_packs.empty()) {
          // Never pass local declarations to Sema outside their scope.
          auto other = sema.getNumArgumentsInExpansionFromUnexpanded(
              template_packs, template_args);
          if (other != count) {
            return {};
          }
        }
        if (!count) {
          return {};
        }
      }
      width = *count;
      pattern = expansion->getPattern();
    } else if (param->isParameterPack()) {
      return {};
    }

    if (width > fn.getNumParams() - offset) {
      return {};
    }
    if (param->isParameterPack()) {
      local_widths.try_emplace(param, width);
    }
    if (index >= offset && index - offset < width) {
      result = pattern;
    }
    offset += width;
  }
  // Validate the entire correspondence even if the index matched early.
  return offset == fn.getNumParams() ? result : clang::QualType();
}

// Find the primary template's parameter corresponding to a specialization's
// parameter. A single pack consumes all positions before the fixed suffix.
static auto GetCppParameterPattern(Context& context,
                                   const clang::FunctionDecl& fn,
                                   unsigned index) -> clang::QualType {
  auto params = fn.getPrimaryTemplate()->getTemplatedDecl()->parameters();
  for (auto [i, param] : llvm::enumerate(params)) {
    auto type = param->getType();
    if (const auto* pack = type->getAs<clang::PackExpansionType>()) {
      auto suffix = params.drop_front(i + 1);
      if (llvm::any_of(suffix, [](auto* p) { return p->isParameterPack(); })) {
        return GetCppParameterPatternWithMultiplePacks(context.clang_sema(), fn,
                                                       index);
      }
      unsigned remaining = fn.getNumParams() - index;
      if (remaining > suffix.size()) {
        return pack->getPattern();
      }
      return suffix[suffix.size() - remaining]->getType();
    }
    if (i == index) {
      return type;
    }
  }
  return {};
}

// Returns the C++ parameter for argument `index` of a call to `callee`, or null
// if there is none, as for the object of an instance method.
static auto GetCppParameter(const SemIR::ClangDecl& callee, unsigned index)
    -> const clang::ParmVarDecl* {
  auto* fn = callee.decl()->getAsFunction();
  if (!fn) {
    return nullptr;
  }
  if (IsObjectMemberFunction(*fn) &&
      !fn->hasCXXExplicitFunctionObjectParameter()) {
    // The object's index becomes larger than any other.
    --index;
  }
  return index < fn->getNumParams()
             ? fn->getMostRecentDecl()->getParamDecl(index)
             : nullptr;
}

// Returns whether a pointer in `source` can be null, but the one in its place
// in `dest` can't.
static auto IsNullableWhereNonNull(clang::QualType source, clang::QualType dest)
    -> bool {
  while (!source.isNull() && !dest.isNull()) {
    if (dest->isObjectPointerType() &&
        dest->getNullability() == clang::NullabilityKind::NonNull &&
        source->getNullability() != clang::NullabilityKind::NonNull) {
      return true;
    }
    source = GetPointeeOrElementType(source);
    dest = GetPointeeOrElementType(dest);
  }
  return false;
}

auto GetCppParameterType(Context& context, SemIR::LocId loc_id,
                         const SemIR::ClangDecl& callee, unsigned index,
                         SemIR::TypeId arg_type_id, SemIR::TypeId param_type_id)
    -> SemIR::TypeId {
  const auto* param = GetCppParameter(callee, index);
  auto type =
      param ? param->getType().getNonReferenceType() : clang::QualType();
  if (type.isNull() || (!type->isObjectPointerType() && !type->isArrayType())) {
    return SemIR::TypeId::None;
  }
  auto& ast_context = context.ast_context();
  clang::Qualifiers quals;
  type = ast_context.getUnqualifiedArrayType(
      WithNullabilityOf(ast_context, type, type), quals);
  auto imported_type = MapToCppType(context, param_type_id, /*diagnose=*/false);
  auto arg_type = MapToCppType(context, arg_type_id, /*diagnose=*/false);
  // For a class or a tuple, a conversion function can give a null pointer.
  bool is_pointer = !arg_type.isNull() && !arg_type->isRecordType();
  if (!IsNullableWhereNonNull(type, imported_type) ||
      (is_pointer && !IsNullableWhereNonNull(arg_type, imported_type))) {
    return param_type_id;
  }
  return ImportCppType(context, loc_id, type).type_id;
}

auto IsSameCppPointer(Context& context, SemIR::TypeId source_type_id,
                      SemIR::TypeId dest_type_id) -> bool {
  auto source = MapToCppType(context, source_type_id, /*diagnose=*/false);
  auto dest = MapToCppType(context, dest_type_id, /*diagnose=*/false);
  return !source.isNull() && !dest.isNull() && source->isObjectPointerType() &&
         clang::ASTContext::hasSameUnqualifiedType(source, dest) &&
         !IsNullableWhereNonNull(source, dest);
}

auto IsCppForwardedPointer(Context& context, const SemIR::ClangDecl& callee,
                           unsigned index, SemIR::TypeId arg_type_id,
                           SemIR::TypeId param_type_id) -> bool {
  if (!context.types().Is<SemIR::PointerType>(arg_type_id)) {
    return false;
  }
  auto param_class = context.types().TryGetAs<SemIR::ClassType>(param_type_id);
  if (!param_class ||
      SemIR::RecognizedTypeInfo::ForType(context.sem_ir(), *param_class).kind !=
          SemIR::RecognizedTypeInfo::Optional) {
    return false;
  }

  const auto* param = GetCppParameter(callee, index);
  if (!param) {
    return false;
  }
  const auto* fn = callee.decl()->getAsFunction();
  if (!fn->getPrimaryTemplate()) {
    return false;
  }
  const auto* ref = param->getType()->getAs<clang::LValueReferenceType>();
  if (!ref) {
    return false;
  }
  auto nullability = ref->getPointeeType()->getNullability();
  if (nullability && *nullability != clang::NullabilityKind::NonNull) {
    return false;
  }

  // Look at the primary template. A forwarding reference T&& collapses
  // to an lvalue reference, even spelled int*& in an explicit specialization.
  // Other rvalue references can also collapse, such as Alias<int*&>&&.
  auto pattern =
      GetCppParameterPattern(context, *fn, param->getFunctionScopeIndex());
  if (pattern.isNull()) {
    return false;
  }
  const auto* rref = pattern->getAs<clang::RValueReferenceType>();
  if (!rref || rref->getPointeeType().hasQualifiers() ||
      !rref->getPointeeType()->isTemplateTypeParmType()) {
    return false;
  }
  auto arg_type = MapToCppType(context, arg_type_id, /*diagnose=*/false);
  return !arg_type.isNull() &&
         clang::ASTContext::hasSameType(arg_type, ref->getPointeeType());
}

// Invent a primitive Clang argument given the form of the corresponding Carbon
// expression.
static auto InventPrimitiveClangArg(Context& context, SemIR::FormInfo form)
    -> clang::Expr* {
  clang::ExprValueKind value_kind;
  switch (form.category) {
    case SemIR::ExprCategory::Error:
      // The argument error has already been diagnosed.
      return nullptr;

    case SemIR::ExprCategory::Pattern:
      CARBON_FATAL("Passing a pattern as a function argument");

    case SemIR::ExprCategory::DurableRef:
    case SemIR::ExprCategory::RefTagged:
      value_kind = clang::ExprValueKind::VK_LValue;
      break;

    case SemIR::ExprCategory::EphemeralRef:
      value_kind = clang::ExprValueKind::VK_XValue;
      break;

    case SemIR::ExprCategory::NotExpr:
      // A call using this expression as an argument won't be valid, but we
      // don't diagnose that until we convert the expression to the parameter
      // type.
      value_kind = clang::ExprValueKind::VK_PRValue;
      break;

    case SemIR::ExprCategory::Value:
      value_kind = clang::ExprValueKind::VK_PRValue;
      break;

    case SemIR::ExprCategory::ReprInitializing:
    case SemIR::ExprCategory::InPlaceInitializing:
      // A Carbon initializing expression is much more similar to a C++ prvalue
      // than a C++ xvalue, but we encode it as an xvalue expression to request
      // that it be passed through the thunk by move rather than by copy.
      value_kind = clang::ExprValueKind::VK_XValue;
      break;

    case SemIR::ExprCategory::Mixed:
    case SemIR::ExprCategory::Dependent:
      CARBON_FATAL("Argument does not have primitive form");
  }

  clang::QualType arg_cpp_type;

  // Special case: if the argument is an integer literal, look at its value.
  // TODO: Consider producing a `clang::IntegerLiteral` in this case instead, so
  // that C++ overloads that behave differently for zero-valued int literals can
  // recognize it.
  if (context.types().Is<SemIR::IntLiteralType>(form.type_id)) {
    IntId bit_width_id =
        FindIntLiteralBitWidth(context, form.loc_id, form.constant_id);
    if (bit_width_id != IntId::None) {
      arg_cpp_type = context.ast_context().getIntTypeForBitwidth(
          bit_width_id.AsValue(), true);
    }
  }

  // A `Core.CppCompat` sum type argument, or a `Core.Optional(T)` with a mapped
  // non-pointer payload, is offered to overload resolution as the C++ class it
  // converts to; the argument is converted by value when the call converts it
  // to the parameter's type, which must be that class. Before `MapToCppType`,
  // which would try, and diagnose, exporting the prelude type itself.
  if (arg_cpp_type.isNull()) {
    arg_cpp_type = MapCarbonSumTypeToCpp(context, form.loc_id, form.type_id);
  }

  if (arg_cpp_type.isNull()) {
    arg_cpp_type = MapToCppType(context, form.type_id);
  }

  if (arg_cpp_type.isNull()) {
    CARBON_DIAGNOSTIC(CppCallArgTypeNotSupported, Error,
                      "call argument of type {0} is not supported",
                      SemIR::TypeId);
    context.emitter().Emit(form.loc_id, CppCallArgTypeNotSupported,
                           form.type_id);
    return nullptr;
  }

  // Map a value expression to a const-qualified prvalue so that overload
  // resolution doesn't think it's a suitable argument for a non-const-qualified
  // object parameter or a `T&&` parameter. We can only do this for class
  // prvalues, because non-class non-array prvalues can't be qualified in C++.
  if (form.category == SemIR::ExprCategory::Value &&
      arg_cpp_type->isRecordType()) {
    arg_cpp_type = context.ast_context().getConstType(arg_cpp_type);
  }

  // TODO: Avoid heap allocating more of these on every call. Either cache them
  // somewhere or put them on the stack.
  return new (context.ast_context())
      clang::OpaqueValueExpr(GetCppLocation(context, form.loc_id),
                             arg_cpp_type.getNonReferenceType(), value_kind);
}

// Invent an initializer list Clang argument given the form of the corresponding
// Carbon expression, which is a compound form. The initializers for the
// elements are taken from the end of `results`.
static auto InventCompoundClangArg(Context& context, SemIR::FormInfo form,
                                   llvm::SmallVectorImpl<clang::Expr*>& results)
    -> clang::Expr* {
  auto make_init_list = [&](llvm::ArrayRef<clang::Expr*> inits) {
    // TODO: Compute the `(` and `)` locations for a tuple literal or the `{`
    // and `}` locations for a struct literal.
    auto compound_loc = GetCppLocation(context, form.loc_id);
    auto lbrace_loc = compound_loc;
    auto rbrace_loc = compound_loc;

    auto* init_list = new (context.ast_context()) clang::InitListExpr(
        context.ast_context(), lbrace_loc, inits, rbrace_loc,
        /* isExplicit= */ true);
    init_list->setType(context.ast_context().VoidTy);
    return init_list;
  };

  switch (form.kind) {
    case SemIR::FormInfo::Primitive:
    case SemIR::FormInfo::Dependent:
      CARBON_FATAL("Not a compound form");

    case SemIR::FormInfo::Tuple: {
      // For a tuple, form a non-designated init list containing the
      // corresponding initializers.
      auto num_elements = context.inst_blocks()
                              .Get(context.types()
                                       .GetAs<SemIR::TupleType>(form.type_id)
                                       .type_elements_id)
                              .size();
      CARBON_CHECK(results.size() >= num_elements);

      auto* init_list =
          make_init_list(llvm::ArrayRef(results).take_back(num_elements));
      results.truncate(results.size() - num_elements);
      return init_list;
    }

    case SemIR::FormInfo::Struct: {
      // For a struct, form a designated initializer list, converting the struct
      // field names into designator names.
      auto fields = context.struct_type_fields().Get(
          context.types().GetAs<SemIR::StructType>(form.type_id).fields_id);
      llvm::SmallVector<clang::Expr*> field_inits;
      field_inits.reserve(fields.size());

      for (auto [field, init] : llvm::zip(
               fields, llvm::ArrayRef(results).take_back(fields.size()))) {
        auto loc = init->getExprLoc();
        auto* field_name = GetClangIdentifierInfo(context, field.name_id);
        if (!field_name) {
          CARBON_DIAGNOSTIC(CppCallFieldNameNotSupported, Error,
                            "field name `{0}` cannot be mapped into C++",
                            SemIR::NameId);
          context.emitter().Emit(form.loc_id, CppCallFieldNameNotSupported,
                                 field.name_id);
          return nullptr;
        }

        auto designator =
            clang::DesignatedInitExpr::Designator::CreateFieldDesignator(
                field_name, /*DotLoc=*/loc, /*FieldLoc=*/loc);
        field_inits.push_back(clang::DesignatedInitExpr::Create(
            context.ast_context(), designator, /*IndexExprs*/ {},
            /*EqualOrColonLoc=*/loc, /*GNUSyntax=*/false, init));
      }

      results.truncate(results.size() - fields.size());

      return make_init_list(field_inits);
    }
  }
}

auto InventClangArg(Context& context, SemIR::InstId arg_id) -> clang::Expr* {
  enum Phase { Initial, AfterSubexpressions };
  llvm::SmallVector<std::pair<SemIR::FormInfo, Phase>> worklist = {
      {SemIR::GetFormInfo(context.sem_ir(), arg_id), Initial}};
  llvm::SmallVector<clang::Expr*> pending_results = {};

  while (!worklist.empty()) {
    auto [form, phase] = worklist.pop_back_val();

    switch (phase) {
      case Initial: {
        form = SemIR::DecomposeForm(context.sem_ir(), form);
        switch (form.kind) {
          case SemIR::FormInfo::Primitive: {
            auto* expr = InventPrimitiveClangArg(context, form);
            if (!expr) {
              return nullptr;
            }
            pending_results.push_back(expr);
            break;
          }

          case SemIR::FormInfo::Tuple:
          case SemIR::FormInfo::Struct: {
            worklist.push_back({form, AfterSubexpressions});
            auto initial_size = worklist.size();
            auto visitor = [&](SemIR::FormInfo element) {
              worklist.push_back({element, Initial});
            };
            if (form.kind == SemIR::FormInfo::Tuple) {
              SemIR::VisitTupleElementForms(context.sem_ir(), form, visitor);
            } else {
              SemIR::VisitStructElementForms(context.sem_ir(), form, visitor);
            }
            // Reverse the added elements so that we pop them in element order.
            std::reverse(worklist.begin() + initial_size, worklist.end());
            break;
          }
          case SemIR::FormInfo::Dependent: {
            context.TODO(
                arg_id,
                "Support passing form-dependent args to C++ functions.");
            pending_results.push_back(nullptr);
            break;
          }
        }
        break;
      }

      case AfterSubexpressions: {
        auto* expr = InventCompoundClangArg(context, form, pending_results);
        if (!expr) {
          return nullptr;
        }
        pending_results.push_back(expr);
        break;
      }
    }
  }

  CARBON_CHECK(pending_results.size() == 1);
  return pending_results.back();
}

auto InventClangArgs(Context& context, llvm::ArrayRef<SemIR::InstId> arg_ids)
    -> std::optional<llvm::SmallVector<clang::Expr*>> {
  std::optional<llvm::SmallVector<clang::Expr*>> arg_exprs;
  arg_exprs.emplace();
  arg_exprs->reserve(arg_ids.size());
  for (SemIR::InstId arg_id : arg_ids) {
    auto* arg_expr = InventClangArg(context, arg_id);
    if (!arg_expr) {
      arg_exprs = std::nullopt;
      return arg_exprs;
    }
    arg_exprs->push_back(arg_expr);
  }
  return arg_exprs;
}

}  // namespace Carbon::Check
