// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <utility>

#include "toolchain/base/kind_switch.h"
#include "toolchain/check/action.h"
#include "toolchain/check/class.h"
#include "toolchain/check/context.h"
#include "toolchain/check/control_flow.h"
#include "toolchain/check/convert.h"
#include "toolchain/check/facet_type.h"
#include "toolchain/check/handle.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/interface.h"
#include "toolchain/check/name_lookup.h"
#include "toolchain/check/pattern.h"
#include "toolchain/check/period_self.h"
#include "toolchain/check/return.h"
#include "toolchain/check/structural_conformance.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/check/unused.h"
#include "toolchain/diagnostics/diagnostic.h"
#include "toolchain/diagnostics/format_providers.h"
#include "toolchain/parse/node_ids.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

auto HandleParseNode(Context& context, Parse::UnderscoreNameId node_id)
    -> bool {
  context.node_stack().Push(node_id, SemIR::NameId::Underscore);
  return true;
}

// Returns the `InstKind` corresponding to the pattern's `NodeKind`.
static auto GetLeafBindingPatternInstKind(Parse::NodeKind node_kind,
                                          bool is_ref) -> SemIR::InstKind {
  switch (node_kind) {
    case Parse::NodeKind::CompileTimeBindingPattern:
      return SemIR::InstKind::SymbolicBindingPattern;
    case Parse::NodeKind::LetBindingPattern:
    case Parse::NodeKind::StructPatternFieldLetBindingPattern:
      return is_ref ? SemIR::InstKind::RefBindingPattern
                    : SemIR::InstKind::ValueBindingPattern;
    case Parse::NodeKind::VarBindingPattern:
    case Parse::NodeKind::StructPatternFieldVarBindingPattern:
      return SemIR::InstKind::RefBindingPattern;
    default:
      CARBON_FATAL("Unexpected node kind: {0}", node_kind);
  }
}

// Returns true if a parameter is valid in the given `introducer_kind`.
// `is_deduced` is whether this is a deduced (`[...]`) parameter.
static auto IsValidParamForIntroducer(Context& context, SemIR::LocId loc_id,
                                      SemIR::NameId name_id,
                                      Lex::TokenKind introducer_kind,
                                      bool is_generic, bool is_deduced,
                                      bool is_var) -> bool {
  switch (introducer_kind) {
    case Lex::TokenKind::Fn: {
      // `self` in the implicit parameter list is diagnosed separately (see
      // `SelfInImplicitParamList`), so skip it here to avoid a redundant
      // diagnostic.
      if (is_deduced && !(is_generic || name_id == SemIR::NameId::SelfValue)) {
        CARBON_DIAGNOSTIC(ImplictParamMustBeConstant, Error,
                          "implicit parameters of functions must be constant");
        context.emitter().Emit(loc_id, ImplictParamMustBeConstant);
        return false;
      }
      // Parameters can have incomplete types in a function declaration, but not
      // in a function definition. We don't know which kind we have here, so
      // don't validate it.
      return true;
    }
    case Lex::TokenKind::Choice:
      // A choice alternative's parameter patterns are checked in a scope
      // carrying the choice's `ClassDecl` (see
      // `ScopeStack::PushForChoiceAlternative`); the choice type's own
      // parameter list is instead checked in an instruction-less
      // declaration-name scope.
      if (context.scope_stack().PeekInstId().has_value()) {
        // We are building a pattern for a choice alternative, not the
        // choice type itself.

        // Implicit param lists are prevented during parse.
        CARBON_CHECK(!is_deduced,
                     "choice alternative with implicit parameters");
        // Don't fall through to the `Class` logic for choice alternatives.
        return true;
      }
      [[fallthrough]];
    case Lex::TokenKind::Class:
    case Lex::TokenKind::Impl:
    case Lex::TokenKind::Interface: {
      if (name_id == SemIR::NameId::SelfValue) {
        CARBON_DIAGNOSTIC(SelfParameterNotAllowed, Error,
                          "`self` parameter only allowed on functions");
        context.emitter().Emit(loc_id, SelfParameterNotAllowed);
        return false;
      }
      if (!is_generic) {
        if (is_var) {
          CARBON_DIAGNOSTIC(VarParamIsRuntime, Error,
                            "`var` parameter of a generic type; parameters of "
                            "generic types must be constant");
          context.emitter().Emit(loc_id, VarParamIsRuntime);
        } else {
          CARBON_DIAGNOSTIC(GenericParamMustBeConstant, Error,
                            "parameters of generic types must be constant");
          context.emitter().Emit(loc_id, GenericParamMustBeConstant);
        }
        return false;
      }
      return true;
    }
    default:
      return true;
  }
}

namespace {
// Information about the expression in the type position of a binding pattern,
// i.e. the position following the `:` or `:?` separator. Note that this
// expression may be interpreted as a type or a form, depending on the binding
// kind.
struct BindingPatternTypeInfo {
  // The parse node representing the expression. For a `self` binding with an
  // omitted type this is the binding pattern node itself, since there is no
  // separate type expression.
  Parse::NodeId node_id;
  // The inst representing the converted value of that expression. For a `:?`
  // binding the expression is converted to type `Core.Form`; otherwise it is
  // converted to type `type`.
  SemIR::InstId inst_id;
  // For a `:?` binding this is the type component of the form denoted by
  // `inst_id`. Otherwise this is the type denoted by `inst_id`.
  SemIR::TypeId type_component_id;
  // The instruction describing `type_component_id` as it was written. For a
  // `:?` binding this is a `TypeComponentOf` the form; otherwise it is
  // `inst_id` itself.
  SemIR::TypeInstId type_component_inst_id;
};
}  // namespace

static auto FindInvalidWhere(Context& context, SemIR::InstId first_inst_id)
    -> SemIR::LocId {
  llvm::SmallVector<SemIR::InstId> work = {first_inst_id};

  while (!work.empty()) {
    auto next_id = work.pop_back_val();
    if (auto where = context.insts().TryGetAs<SemIR::WhereExpr>(next_id)) {
      // Harder case. We have a `where` but need to look for an invalid `where`
      // on the LHS of it.
      for (auto req_id : context.inst_blocks().Get(where->requirements_id)) {
        if (auto base =
                context.insts().TryGetAs<SemIR::RequirementBaseFacetType>(
                    req_id)) {
          work.push_back(base->base_type_inst_id);
        }
      }
      continue;
    }

    auto const_next_id = context.constant_values().Get(next_id);
    if (!const_next_id.is_constant()) {
      continue;
    }

    // Other facet types can be formed through evaluation. Having a `where` is
    // fine, but we have to look for an invalid `where` in specific arguments on
    // the LHS of it.
    if (auto facet_type =
            context.constant_values().TryGetInstAs<SemIR::FacetType>(
                const_next_id)) {
      const auto& decl_facet_type = context.declared_facet_types().Get(
          facet_type->declared_facet_type_id);
      for (auto extend : decl_facet_type.extend_constraints) {
        for (auto arg_id : context.inst_blocks().Get(
                 context.specifics().GetArgsOrEmpty(extend.specific_id))) {
          if (FindWhere(context, context.constant_values().Get(arg_id))) {
            return SemIR::LocId(next_id);
          }
        }
      }
      for (auto extend : decl_facet_type.extend_named_constraints) {
        for (auto arg_id : context.inst_blocks().Get(
                 context.specifics().GetArgsOrEmpty(extend.specific_id))) {
          if (FindWhere(context, context.constant_values().Get(arg_id))) {
            return SemIR::LocId(next_id);
          }
        }
      }
      continue;
    }

    // Simpler case. The top level expression is not a facet type so any `where`
    // inside it would come from a specific argument, and is invalid.
    if (FindWhere(context, const_next_id)) {
      return SemIR::LocId(next_id);
    }
  }
  return SemIR::LocId::None;
}

// Either the node kind of the pattern type's start node, or the type of Self
// for a `self` binding with an omitted type.
using TypeStartOrSelfType = std::variant<Parse::NodeKind, SemIR::InstId>;

// Handle the type position of a binding pattern. For a `self` binding with an
// omitted type, `self_type_inst_id` is the synthesized `Self` type expression
// and there is no type expression on the node stack to pop.
static auto HandleAnyBindingPatternType(
    Context& context, Parse::NodeId binding_node_id, Parse::NodeKind node_kind,
    TypeStartOrSelfType type_start_or_self_type, bool is_generic)
    -> BindingPatternTypeInfo {
  if (auto* self_type_inst_id =
          std::get_if<SemIR::InstId>(&type_start_or_self_type)) {
    auto as_type = ExprAsType(context, binding_node_id, *self_type_inst_id);
    return {.node_id = binding_node_id,
            .inst_id = as_type.inst_id,
            .type_component_id = as_type.type_id,
            .type_component_inst_id = as_type.inst_id};
  }

  auto [node_id, original_inst_id] = context.node_stack().PopExprWithNodeId();

  if (is_generic) {
    // We are leaving the scope of the `.Self`; they should no longer be frozen
    // in the binding's type.
    auto thawed_inst_id =
        ThawPeriodSelf(context, binding_node_id, original_inst_id);
    if (thawed_inst_id != original_inst_id) {
      // If ThawPeriodSelf changed the instruction, it means there is a `.Self`
      // reference in the type. Diagnose if the type is not a facet type.
      auto const_inst_id =
          context.constant_values().GetConstantInstId(original_inst_id);
      if (!context.insts().Is<SemIR::FacetType>(const_inst_id) &&
          const_inst_id != SemIR::ErrorInst::InstId) {
        CARBON_DIAGNOSTIC(PeriodSelfInNonFacetType, Error,
                          "`.Self` used in a type that is not a facet type");
        context.emitter().Emit(node_id, PeriodSelfInNonFacetType);
        original_inst_id = SemIR::ErrorInst::InstId;
      } else {
        original_inst_id = thawed_inst_id;
      }
    }
  }

  // Determine how many `where` expressions are present in the binding's type.
  auto before_where_count = 0;
  switch (std::get<Parse::NodeKind>(type_start_or_self_type)) {
    case Parse::NodeKind::BindingPatternTypeStart:
      before_where_count = context.node_stack()
                               .Pop<Parse::NodeKind::BindingPatternTypeStart>()
                               .index;
      break;
    case Parse::NodeKind::CompileTimeBindingPatternTypeStart:
      before_where_count =
          context.node_stack()
              .Pop<Parse::NodeKind::CompileTimeBindingPatternTypeStart>()
              .index;
      break;
    default:
      CARBON_FATAL("unexpected node kind {0}",
                   std::get<Parse::NodeKind>(type_start_or_self_type));
  }
  auto where_count = context.binding_type_where_count() - before_where_count;
  if (where_count > 0) {
    if (auto where_loc_id = FindInvalidWhere(context, original_inst_id);
        where_loc_id.has_value()) {
      if (context.constant_values().Get(original_inst_id) !=
          SemIR::ErrorInst::ConstantId) {
        CARBON_DIAGNOSTIC(
            InvalidWhereInsideBinding, Error,
            "found `where` expression in binding's type that does "
            "not constrain the binding");
        auto builder =
            context.emitter().Build(where_loc_id, InvalidWhereInsideBinding);
        builder.Emit();
      }
      original_inst_id = SemIR::ErrorInst::InstId;
    }
  }

  if (node_kind == Parse::FormBindingPattern::Kind) {
    auto as_form = FormExprAsForm(context, node_id, original_inst_id);
    return {.node_id = node_id,
            .inst_id = as_form.form_inst_id,
            .type_component_id = as_form.type_component_id,
            .type_component_inst_id = as_form.type_component_inst_id};
  } else {
    auto as_type = ExprAsType(context, node_id, original_inst_id);
    return {.node_id = node_id,
            .inst_id = as_type.inst_id,
            .type_component_id = as_type.type_id,
            .type_component_inst_id = as_type.inst_id};
  }
}

// Start with fixed-width integers. Object representation alone would
// also accept an arbitrary adapter with its own conversions and destructor.
static auto IsCheckedLetInteger(Context& context, SemIR::TypeId type_id)
    -> bool {
  if (!type_id.is_concrete() ||
      context.types().GetUnqualifiedType(type_id) != type_id) {
    return false;
  }
  auto integer = context.types().TryGetIntTypeInfo(type_id);
  return integer && integer->bit_width.has_value() &&
         (!context.types().Is<SemIR::ClassType>(type_id) ||
          context.types().TryGetAsIfValid<SemIR::IntType>(
              context.types().GetAdaptedType(type_id)));
}

// Only a binding from the source pattern can declare a field. Checking
// its type can synthesize function parameters while the field's pattern
// is still on the stack. Those parameters use AddBindingPattern directly.
static auto AddParsedBinding(Context& context, SemIR::LocId name_loc,
                             SemIR::ExprRegionId type_region_id,
                             SemIR::TypeId expected_type_id,
                             SemIR::AnyBindingPattern pattern)
    -> BindingPatternInfo {
  if (!InNonStaticFieldDecl(context)) {
    return AddBindingPattern(context, name_loc, type_region_id,
                             expected_type_id, pattern);
  }

  auto class_decl =
      context.scope_stack().TryGetCurrentScopeAs<SemIR::ClassDecl>();
  auto name_id = context.entity_names().Get(pattern.entity_name_id).name_id;
  auto& class_info = context.classes().Get(class_decl->class_id);
  auto field_type_id = GetUnboundElementType(
      context, context.types().GetTypeInstId(class_info.self_type_id),
      context.types().GetTypeInstId(expected_type_id));

  if (name_id == SemIR::NameId::Underscore) {
    CARBON_DIAGNOSTIC(FieldNamedUnderscore, Error,
                      "expected identifier in field declaration");
    context.emitter().Emit(name_loc, FieldNamedUnderscore);
  }

  auto field_id = context.fields().Add({.index = SemIR::ElementIndex::None,
                                        .name_id = name_id,
                                        .initializer_id = SemIR::InstId::None});
  auto field_decl_id =
      AddInst<SemIR::FieldDecl>(context, name_loc,
                                {
                                    .type_id = field_type_id,
                                    .field_id = field_id,
                                    .type_region_id = type_region_id,
                                });
  context.field_decls_stack().AppendToTop(field_decl_id);

  return {.pattern_id = field_decl_id, .bind_id = field_decl_id};
}

// TODO: make this function shorter by factoring pieces out.
static auto HandleAnyBindingPattern(Context& context, Parse::NodeId node_id,
                                    Parse::NodeKind node_kind,
                                    TypeStartOrSelfType type_start_or_self_type)
    -> bool {
  bool is_generic = node_kind == Parse::NodeKind::CompileTimeBindingPattern;
  auto type_expr = HandleAnyBindingPatternType(
      context, node_id, node_kind, type_start_or_self_type, is_generic);

  // The name in a generic binding may be wrapped in `template`.
  bool is_template =
      context.node_stack()
          .PopAndDiscardSoloNodeIdIf<Parse::NodeKind::TemplateBindingName>();
  // A non-generic template binding is diagnosed by the parser.
  is_template &= is_generic;

  // A `template constraint` can only constrain a `template` binding. A checked
  // binding whose facet type mentions one, directly or through a named
  // constraint's `require` block, is diagnosed here and gets an error type, as
  // an invalid binding type does, so no use of the binding cascades.
  if (is_generic && !is_template) {
    if (auto constraint_id = FacetTypeHasStructuralRequirements(
            context, type_expr.type_component_id);
        constraint_id.has_value()) {
      CARBON_DIAGNOSTIC(
          TemplateConstraintOnNonTemplateBinding, Error,
          "template constraint `{0}` can only constrain a `template` binding",
          SemIR::NameId);
      context.emitter().Emit(
          node_id, TemplateConstraintOnNonTemplateBinding,
          context.named_constraints().Get(constraint_id).name_id);
      type_expr.inst_id = SemIR::ErrorInst::InstId;
      type_expr.type_component_id = SemIR::ErrorInst::TypeId;
      type_expr.type_component_inst_id = SemIR::ErrorInst::TypeInstId;
    }
  }

  // A binding of a pattern that can fail is initialized, and its type
  // evaluated, only where the pattern matched.
  if (!context.match_case_stack().empty()) {
    AddAndDiscardPatternExprCleanups(context);
  }
  SemIR::ExprRegionId type_expr_region_id =
      ConsumeExprRegionForPattern(context, type_expr.inst_id);

  // The name in a runtime binding may be wrapped in `runtime`; discard it.
  context.node_stack()
      .PopAndDiscardSoloNodeIdIf<Parse::NodeKind::RuntimeBindingName>();

  // The name in a runtime binding may be wrapped in `ref`.
  bool is_ref =
      context.node_stack()
          .PopAndDiscardSoloNodeIdIf<Parse::NodeKind::RefBindingName>();

  // The name may be an each-name, which declares a pack
  // (docs/design/variadics.md, "Packs and each-names").
  bool is_each =
      context.node_stack()
          .PopAndDiscardSoloNodeIdIf<Parse::NodeKind::EachBindingName>();

  auto [name_node, name_id] = context.node_stack().PopNameWithNodeId();

  // The pack expansion pattern whose operand this binding is, if any.
  Context::PackExpansionScope* pack_scope = nullptr;
  if (!context.pack_expansion_stack().empty() &&
      context.pack_expansion_stack().back().kind ==
          Context::PackExpansionScope::Kind::Pattern) {
    pack_scope = &context.pack_expansion_stack().back();
  }
  if (is_each && !pack_scope) {
    CARBON_DIAGNOSTIC(EachBindingOutsidePackExpansion, Error,
                      "each-name binding `each {0}` is not inside a pack "
                      "expansion pattern",
                      SemIR::NameId);
    context.emitter().Emit(name_node, EachBindingOutsidePackExpansion, name_id);
    is_each = false;
  } else if (!is_each && pack_scope) {
    // "a binding pattern within a pack expansion pattern must declare an
    // each-name" (docs/design/variadics.md, "Pack expansion patterns"). Only
    // an identifier can follow `each`, so `_` and `self` get no suggestion.
    if (!name_id.AsIdentifierId().has_value()) {
      CARBON_DIAGNOSTIC(PackExpansionBindingNotIdentifier, Error,
                        "binding pattern in a pack expansion must declare an "
                        "each-name, `each` followed by an identifier");
      context.emitter().Emit(name_node, PackExpansionBindingNotIdentifier);
      return false;
    }
    CARBON_DIAGNOSTIC(PackExpansionBindingWithoutEach, Error,
                      "binding pattern in a pack expansion must declare an "
                      "each-name, such as `each {0}`",
                      SemIR::NameId);
    context.emitter().Emit(name_node, PackExpansionBindingWithoutEach, name_id);
    return false;
  } else if (is_each) {
    // A pack's elements are values or compile-time bindings, such as
    // `... each T: I` in an implicit parameter list, and the operand declares
    // one each-name.
    if ((node_kind != Parse::NodeKind::LetBindingPattern &&
         node_kind != Parse::NodeKind::CompileTimeBindingPattern) ||
        is_ref || is_template) {
      return context.TODO(name_node,
                          "each-name binding that is ref, var or template");
    }
    // A compile-time pack is declared by "an implicit parameter list element of
    // the form `...` pattern" of a function or an impl. A pack among a class's
    // or an interface's parameters, whose expansions in the members have fixed
    // arity, and an explicit `generic` pack are not implemented.
    if (node_kind == Parse::NodeKind::CompileTimeBindingPattern) {
      auto introducer_kind =
          context.decl_introducer_state_stack().innermost().kind;
      if (context.full_pattern_stack().CurrentKind() !=
              FullPatternStack::Kind::ImplicitParamList ||
          (introducer_kind != Lex::TokenKind::Fn &&
           introducer_kind != Lex::TokenKind::Impl)) {
        return context.TODO(name_node,
                            "each-name binding of a class, interface or "
                            "explicit compile-time parameter");
      }
    }
    if (pack_scope->each_binding_pattern_id.has_value()) {
      return context.TODO(name_node,
                          "pack expansion pattern declaring more than one "
                          "each-name");
    }
  }
  // The type of an each-name binding's pack is `«E; N»` for the declared
  // element type `E` and the pack's deduced arity `N`: "each X: T" becomes
  // "each X: «T; __N»" (docs/design/variadics.md, "Explicit deduced
  // arities"). A value of that type holds the elements' values. The rule
  // applies "if `T` does not contain an each-name"; when `T` is the each-name
  // `each U` of a compile-time pack, the binding's type is the pack `⟬each U⟭`
  // and its arity is `U`'s, so no arity is introduced ("If this does not
  // introduce any usages of `__N`, we remove its declaration").
  if (is_each) {
    bool is_error = type_expr.type_component_id == SemIR::ErrorInst::TypeId;
    SemIR::TypeId pack_type_id = SemIR::TypeId::None;
    if (auto each_pack = is_error
                             ? std::nullopt
                             : GetEachNameTypePack(
                                   context, type_expr.type_component_inst_id)) {
      pack_type_id = GetPackType(context, each_pack->first, each_pack->second);
      // The each-name's pack is a binding of this generic, whose arity binding
      // the pack's expansions use.
      pack_scope->arity_binding_id = each_pack->second;
      if (auto arity =
              context.pack_binding_arities().Lookup(each_pack->first)) {
        pack_scope->arity_binding_id = arity.value();
      }
    } else if (!is_error && pack_scope->arity_id.has_value()) {
      // A binding type computed from an each-name, such as `Optional(each T)`,
      // is a different type in each iteration, which needs the design's "Pack
      // expanding" reduction (docs/design/variadics.md, "Reduction rules").
      return context.TODO(type_expr.node_id,
                          "pack expansion pattern whose binding type is "
                          "computed from an each-name");
    } else if (context.full_pattern_stack().CurrentKind() ==
               FullPatternStack::Kind::NameBindingDecl) {
      // A `let`'s pack expansion pattern has the fixed arity of the pack its
      // binding's type names; a deduced arity, from the scrutinee, is not
      // implemented ("Typechecking patterns").
      if (!is_error) {
        return context.TODO(pack_scope->start_node_id,
                            "pack expansion pattern with deduced arity "
                            "outside a parameter list");
      }
      // The binding's type was diagnosed, and may have named the pack whose
      // arity the pattern would have: the pattern has the error type, with no
      // second diagnostic.
      pack_type_id = SemIR::ErrorInst::TypeId;
    } else {
      // Every pack of a generic, and of the generics that enclose it, shares
      // one deduced arity, so the pack index of a specific has one range; an
      // expansion pattern that would add a second arity ("each pack expansion
      // pattern introduces a deduced arity") is a TODO until packs of
      // independent arities are implemented.
      auto arity_bind_id = SemIR::InstId::None;
      for (auto bind_id :
           context.scope_stack().compile_time_binding_stack().PeekAllValues()) {
        if (auto bind =
                context.insts().TryGetAs<SemIR::SymbolicBinding>(bind_id);
            bind && context.entity_names().Get(bind->entity_name_id).name_id ==
                        SemIR::NameId::PackArity) {
          if (!is_error) {
            return context.TODO(name_node,
                                "more than one pack arity in a generic");
          }
          // The binding's type was diagnosed, and may have named the pack
          // whose arity this is, as `Optional(each T)` does: the pack keeps
          // that arity, with no second diagnostic.
          arity_bind_id = bind_id;
          break;
        }
      }
      if (!arity_bind_id.has_value()) {
        auto arity_type_id =
            GetSingletonType(context, SemIR::IntLiteralType::TypeInstId);
        auto arity_entity_name_id = AddBindingEntityName(
            context, SemIR::NameId::PackArity, SemIR::TypeInstId::None,
            SemIR::InstId::None, /*is_unused=*/false, BindingPhase::Symbolic);
        auto arity = AddBindingPattern(
            context, pack_scope->start_node_id, SemIR::ExprRegionId::None,
            arity_type_id,
            {.kind = SemIR::SymbolicBindingPattern::Kind,
             .type_id = GetPatternType(context, arity_type_id),
             .entity_name_id = arity_entity_name_id,
             .subpattern_id = SemIR::InstId::None});
        pack_scope->arity_pattern_id = arity.pattern_id;
        arity_bind_id = arity.bind_id;
      }
      pack_scope->arity_binding_id = arity_bind_id;
      // An invalid element type was diagnosed; the pack keeps its arity, and
      // the binding its error type.
      pack_type_id = GetPackType(
          context,
          is_error ? SemIR::InstId::None : type_expr.type_component_inst_id,
          arity_bind_id);
    }
    pack_scope->pack_type_id = pack_type_id;
    if (!is_error) {
      type_expr.type_component_id = pack_type_id;
      type_expr.type_component_inst_id =
          context.types().GetTypeInstId(pack_type_id);
    }
  }

  const DeclIntroducerState& introducer =
      context.decl_introducer_state_stack().innermost();

  auto form_id = node_kind == Parse::FormBindingPattern::Kind
                     ? type_expr.inst_id
                     : SemIR::InstId::None;

  // Adds a binding pattern for `node_id`, with the given kind and subpattern,
  // and adds its name to the current context. The subpattern must not be
  // provided unless the kind is `FormBindingPattern`.
  auto make_binding_pattern = [&](SemIR::InstKind kind,
                                  SemIR::InstId subpattern_id =
                                      SemIR::InstId::None) -> SemIR::InstId {
    // TODO: Eventually the name will need to support associations with other
    // scopes, but right now we don't support qualified names here.
    auto phase = BindingPhase::Runtime;
    if (kind == SemIR::SymbolicBindingPattern::Kind) {
      if (introducer.kind == Lex::TokenKind::Let) {
        phase = BindingPhase::CheckedLet;
      } else {
        phase = is_template ? BindingPhase::Template : BindingPhase::Symbolic;
      }
    }
    auto binding = AddParsedBinding(
        context, node_id, type_expr_region_id, type_expr.type_component_id,
        {.kind = kind,
         .type_id = GetPatternType(context, type_expr.type_component_id),
         .entity_name_id = AddBindingEntityName(
             context, name_id, type_expr.type_component_inst_id, form_id,
             /*is_unused=*/false, phase),
         .subpattern_id = subpattern_id});

    // TODO: If `is_generic`, then `binding.bind_id is a SymbolicBinding. Subst
    // the `.Self` of type `type` in the `cast_type_id` type (a `FacetType`)
    // with the `binding.bind_id` itself, and build a new pattern with that.
    // This is kind of cyclical. So we need to reuse the EntityNameId, which
    // will also reuse the CompileTimeBinding for the new SymbolicBinding.

    if (name_id != SemIR::NameId::Underscore) {
      // Add name to lookup immediately, so it can be used in the rest of the
      // enclosing pattern.
      auto name_context =
          context.decl_name_stack().MakeUnqualifiedName(name_node, name_id);
      context.decl_name_stack().AddNameOrDiagnose(
          name_context, binding.bind_id,
          introducer.modifier_set.GetAccessKind());
      context.full_pattern_stack().AddBindName(name_id);
    }

    return binding.pattern_id;
  };

  auto abstract_diagnoser = [&] {
    CARBON_DIAGNOSTIC(AbstractTypeInVarPattern, Error,
                      "binding pattern has abstract type {0} in `var` pattern",
                      SemIR::TypeId);
    return context.emitter().Build(type_expr.node_id, AbstractTypeInVarPattern,
                                   type_expr.type_component_id);
  };

  // A `self` binding must be the first parameter in the explicit parameter
  // list (see proposal #7016). Here we can reject `self` in the implicit
  // parameter list or outside any parameter list; that it must be *first* in
  // the explicit list is checked once the full list is known (see
  // `BuildFunctionDecl`).
  if (name_id == SemIR::NameId::SelfValue) {
    switch (context.full_pattern_stack().CurrentKind()) {
      case FullPatternStack::Kind::ExplicitParamList:
        break;
      case FullPatternStack::Kind::ImplicitParamList: {
        CARBON_DIAGNOSTIC(
            SelfInImplicitParamList, Error,
            "`self` must be declared in the explicit parameter list");
        context.emitter().Emit(node_id, SelfInImplicitParamList);
        break;
      }
      default: {
        CARBON_DIAGNOSTIC(SelfOutsideParamList, Error,
                          "`self` can only be declared in a parameter list");
        context.emitter().Emit(node_id, SelfOutsideParamList);
        break;
      }
    }
  }

  // Allocate an instruction of the appropriate kind, linked to the name for
  // error locations.
  switch (context.full_pattern_stack().CurrentKind()) {
    case FullPatternStack::Kind::ImplicitParamList:
    case FullPatternStack::Kind::ExplicitParamList: {
      bool is_deduced = context.full_pattern_stack().CurrentKind() ==
                        FullPatternStack::Kind::ImplicitParamList;
      bool is_var =
          node_kind == Parse::NodeKind::VarBindingPattern ||
          node_kind == Parse::NodeKind::StructPatternFieldVarBindingPattern;
      if (!IsValidParamForIntroducer(context, node_id, name_id, introducer.kind,
                                     is_generic, is_deduced, is_var)) {
        if (name_id != SemIR::NameId::Underscore) {
          AddNameToLookup(context, name_id, SemIR::ErrorInst::InstId);
        }
        // Replace the parameter with `ErrorInst` so that we don't try
        // constructing a generic based on it.
        context.node_stack().Push(node_id, SemIR::ErrorInst::InstId);
        break;
      }

      // Using `AsConcreteType` here causes `fn F[var self: Self]();`
      // to fail since `Self` is an incomplete type. `x:? form(var T)` is
      // `var x: T` when the form is known here.
      bool is_var_form =
          form_id.has_value() &&
          context.insts().Is<SemIR::InitForm>(
              context.constant_values().GetConstantInstId(form_id));
      if (is_var || is_var_form) {
        auto [unqualified_type_id, qualifiers] =
            context.types().GetUnqualifiedTypeAndQualifiers(
                type_expr.type_component_id);
        if ((qualifiers & SemIR::TypeQualifiers::Partial) !=
                SemIR::TypeQualifiers::Partial &&
            context.types().Is<SemIR::ClassType>(unqualified_type_id)) {
          auto class_type =
              context.types().GetAs<SemIR::ClassType>(unqualified_type_id);
          auto& class_info = context.classes().Get(class_type.class_id);
          if (class_info.inheritance_kind ==
              SemIR::Class::InheritanceKind::Abstract) {
            DiagnoseAbstractClass(context, class_type.class_id,
                                  /*direct_use=*/true, abstract_diagnoser);
            type_expr.type_component_id = SemIR::ErrorInst::TypeId;
          }
        }
      }

      auto result_inst_id = SemIR::InstId::None;
      switch (node_kind) {
        // A binding pattern in a function signature is a `Call` parameter
        // unless it's nested inside a `var` pattern (because then the
        // enclosing `var` pattern is), or it's a compile-time binding pattern
        // (because then it's not passed to the `Call` inst).
        case Parse::NodeKind::LetBindingPattern:
        case Parse::NodeKind::StructPatternFieldLetBindingPattern:
        case Parse::NodeKind::FormBindingPattern: {
          auto param_pattern_id = SemIR::InstId::None;
          auto pattern_type_id =
              GetPatternType(context, type_expr.type_component_id);
          if (is_ref) {
            param_pattern_id = AddInst<SemIR::RefParamPattern>(
                context, node_id,
                {.type_id = pattern_type_id, .pretty_name_id = name_id});
          } else if (is_var_form &&
                     type_expr.type_component_id == SemIR::ErrorInst::TypeId) {
            // What the action builds for `form(var T)`, with the error type
            // that the check above gave the binding.
            param_pattern_id = AddInst<SemIR::VarPattern>(
                context,
                context.parse_tree()
                    .As<Parse::NodeIdForKind<
                        Parse::NodeKind::FormBindingPattern>>(node_id),
                {.type_id = pattern_type_id,
                 .subpattern_id = AddInst<SemIR::RefParamPattern>(
                     context, node_id,
                     {.type_id = pattern_type_id, .pretty_name_id = name_id})});
          } else if (node_kind == Parse::NodeKind::FormBindingPattern) {
            auto pattern_type_inst_id =
                context.types().GetTypeInstId(pattern_type_id);
            param_pattern_id = HandleAction<SemIR::FormParamPatternAction>(
                context,
                context.parse_tree()
                    .As<Parse::NodeIdForKind<
                        Parse::NodeKind::FormBindingPattern>>(node_id),
                pattern_type_inst_id,
                {.type_id = SemIR::InstType::TypeId,
                 .form_id = form_id,
                 .pretty_name_id = name_id});
          } else {
            param_pattern_id = AddInst<SemIR::ValueParamPattern>(
                context, node_id,
                {.type_id = pattern_type_id, .pretty_name_id = name_id});
          }
          if (param_pattern_id == SemIR::ErrorInst::InstId) {
            result_inst_id = SemIR::ErrorInst::InstId;
            break;
          }
          result_inst_id = make_binding_pattern(
              SemIR::WrapperBindingPattern::Kind, param_pattern_id);
          if (is_each) {
            // Record the pack for its pack expansion pattern, and for name
            // lookup of its each-name.
            pack_scope->each_binding_pattern_id = result_inst_id;
            context.pack_binding_arities().Insert(context.bind_name_map()
                                                      .Lookup(result_inst_id)
                                                      .value()
                                                      .bind_name_id,
                                                  pack_scope->arity_binding_id);
          }
          break;
        }
        case Parse::NodeKind::VarBindingPattern:
        case Parse::NodeKind::StructPatternFieldVarBindingPattern:
          result_inst_id = make_binding_pattern(SemIR::RefBindingPattern::Kind);
          break;
        case Parse::NodeKind::CompileTimeBindingPattern:
          result_inst_id =
              make_binding_pattern(SemIR::SymbolicBindingPattern::Kind);
          if (is_each) {
            // A compile-time pack, such as the pack of types `T` of
            // `[... each T: I]`, which the types of later bindings name by its
            // constant value.
            pack_scope->each_binding_pattern_id = result_inst_id;
            auto bind_id = context.bind_name_map()
                               .Lookup(result_inst_id)
                               .value()
                               .bind_name_id;
            context.pack_binding_arities().Insert(bind_id,
                                                  pack_scope->arity_binding_id);
            context.pack_binding_arities().Insert(
                context.constant_values().GetConstantInstId(bind_id),
                pack_scope->arity_binding_id);
          }
          break;
        default:
          CARBON_FATAL("Unexpected node kind {0}", node_kind);
      }

      if (node_kind == Parse::NodeKind::StructPatternFieldLetBindingPattern ||
          node_kind == Parse::NodeKind::StructPatternFieldVarBindingPattern) {
        auto type_inst_id =
            context.types().GetTypeInstId(type_expr.type_component_id);

        context.struct_type_fields_stack().AppendToTop(
            {.name_id = name_id, .type_inst_id = type_inst_id});

        // Put the name node back on the stack for inspection when handling the
        // struct pattern.
        context.node_stack().Push(name_node, name_id);
      }

      context.node_stack().Push(node_id, result_inst_id);
      break;
    }

    case FullPatternStack::Kind::MatchCaseArm:
      // A binding in a `match` `case` pattern checks like a `let` binding:
      // bare `name: type` is irrefutable and binds the scrutinee's value in
      // the arm's scope; a `var`-mode binding becomes a `RefBindingPattern`
      // under the arm's `VarPattern`, whose per-arm storage the bind pass emits
      // on demand; and a `ref` binding binds the scrutinee itself, which must
      // be a durable reference — the conversion machinery diagnoses a value
      // scrutinee (docs/design/pattern_matching.md, "`ref` binding patterns").
      // Form bindings in case arms stay behind their own gate, pinned to the
      // arm's `case` token: upstream has no local form bindings in ANY context
      // (`support local form bindings` below), so this gate is not specific to
      // `match`.
      if (node_kind == Parse::NodeKind::FormBindingPattern) {
        return context.TODO(
            context.match_case_stack().back().introducer_node_id,
            "form binding in match `case` pattern");
      }
      [[fallthrough]];

    case FullPatternStack::Kind::ClassScopeLetDecl:
    case FullPatternStack::Kind::ClassScopeVarDecl:
    case FullPatternStack::Kind::NameBindingDecl: {
      if (node_kind == Parse::NodeKind::FormBindingPattern) {
        return context.TODO(node_id, "support local form bindings");
      }
      auto incomplete_diagnoser = [&] {
        CARBON_DIAGNOSTIC(IncompleteTypeInBindingDecl, Error,
                          "binding pattern has incomplete type {0} in name "
                          "binding declaration",
                          InstIdAsType);
        return context.emitter().Build(
            type_expr.node_id, IncompleteTypeInBindingDecl, type_expr.inst_id);
      };
      if (node_kind == Parse::NodeKind::VarBindingPattern ||
          node_kind == Parse::NodeKind::StructPatternFieldVarBindingPattern) {
        if (!RequireConcreteType(context, type_expr.type_component_id,
                                 type_expr.node_id, incomplete_diagnoser,
                                 abstract_diagnoser)) {
          type_expr.type_component_id = SemIR::ErrorInst::TypeId;
        }
      } else {
        if (!RequireCompleteType(context, type_expr.type_component_id,
                                 type_expr.node_id, incomplete_diagnoser)) {
          type_expr.type_component_id = SemIR::ErrorInst::TypeId;
        }
      }

      if (is_generic && introducer.kind == Lex::TokenKind::Let &&
          (is_template ||
           !context.node_stack().PeekIs(Parse::NodeKind::LetIntroducer) ||
           !IsCheckedLetInteger(context, type_expr.type_component_id))) {
        return context.TODO(
            node_id, "local generic `let` bindings are currently unsupported");
      }

      auto binding_pattern_id = make_binding_pattern(
          GetLeafBindingPatternInstKind(node_kind, is_ref));
      if (type_expr.type_component_inst_id == SemIR::AutoType::TypeInstId) {
        // The declaration gives the binding the type of its initializer.
        context.full_pattern_stack().AddAutoBinding(binding_pattern_id);
      }
      if (is_each) {
        // The pack of a `let`'s pack expansion pattern, whose each-names have
        // its type's pack's arity.
        pack_scope->each_binding_pattern_id = binding_pattern_id;
        context.pack_binding_arities().Insert(context.bind_name_map()
                                                  .Lookup(binding_pattern_id)
                                                  .value()
                                                  .bind_name_id,
                                              pack_scope->arity_binding_id);
      }
      if (node_kind == Parse::NodeKind::VarBindingPattern ||
          node_kind == Parse::NodeKind::StructPatternFieldVarBindingPattern) {
        CARBON_CHECK(!is_generic);

        // A `returned var` whose type is `auto` is a semantics TODO, which the
        // `var` pattern reports.
        if (introducer.modifier_set.HasAnyOf(KeywordModifierSet::Returned) &&
            type_expr.type_component_inst_id != SemIR::AutoType::TypeInstId) {
          // TODO: Should we check this for the `var` as a whole, rather than
          // for the name binding?
          auto bind_id = context.bind_name_map()
                             .Lookup(binding_pattern_id)
                             .value()
                             .bind_name_id;
          RegisterReturnedVar(
              context, introducer.modifier_node_id(ModifierOrder::Decl),
              type_expr.node_id, type_expr.type_component_id, bind_id, name_id);
        }
      }
      if (node_kind == Parse::NodeKind::StructPatternFieldLetBindingPattern ||
          node_kind == Parse::NodeKind::StructPatternFieldVarBindingPattern) {
        auto type_inst_id =
            context.types().GetTypeInstId(type_expr.type_component_id);

        context.struct_type_fields_stack().AppendToTop(
            {.name_id = name_id, .type_inst_id = type_inst_id});

        // Put the name node back on the stack for inspection when handling the
        // struct pattern.
        context.node_stack().Push(name_node, name_id);
      }
      context.node_stack().Push(node_id, binding_pattern_id);
      break;
    }

    case FullPatternStack::Kind::NotInEitherParamList:
      CARBON_FATAL("Unreachable");
  }
  return true;
}

auto HandleParseNode(Context& context, Parse::BindingPatternTypeStartId node_id)
    -> bool {
  context.node_stack().Push(
      node_id, SemIR::ElementIndex(context.binding_type_where_count()));
  return true;
}

auto HandleParseNode(Context& context, Parse::LetBindingPatternId node_id)
    -> bool {
  return HandleAnyBindingPattern(context, node_id,
                                 Parse::NodeKind::LetBindingPattern,
                                 Parse::NodeKind::BindingPatternTypeStart);
}

auto HandleParseNode(Context& context,
                     Parse::StructPatternFieldLetBindingPatternId node_id)
    -> bool {
  return HandleAnyBindingPattern(
      context, node_id, Parse::NodeKind::StructPatternFieldLetBindingPattern,
      Parse::NodeKind::BindingPatternTypeStart);
}

auto HandleParseNode(Context& context,
                     Parse::StructPatternFieldVarBindingPatternId node_id)
    -> bool {
  return HandleAnyBindingPattern(
      context, node_id, Parse::NodeKind::StructPatternFieldVarBindingPattern,
      Parse::NodeKind::BindingPatternTypeStart);
}

// Handles a `self` binding with an omitted type as `node_kind`.
static auto HandleSelfBindingPattern(Context& context, Parse::NodeId node_id,
                                     Parse::NodeKind node_kind) -> bool {
  // A `self` binding with an omitted type behaves like `self: Self`. There is
  // no type expression in the parse tree, so synthesize a reference to `Self`
  // into the current subpattern region and feed it in as the binding's type.
  auto self_type =
      LookupUnqualifiedName(context, node_id, SemIR::NameId::SelfType);
  auto self_type_inst_id = BuildNameRef(
      context, node_id, SemIR::NameId::SelfType,
      self_type.scope_result.target_inst_id(), self_type.specific_id);
  return HandleAnyBindingPattern(context, node_id, node_kind,
                                 self_type_inst_id);
}

auto HandleParseNode(Context& context, Parse::SelfBindingPatternId node_id)
    -> bool {
  return HandleSelfBindingPattern(context, node_id,
                                  Parse::NodeKind::LetBindingPattern);
}

auto HandleParseNode(Context& context, Parse::VarSelfBindingPatternId node_id)
    -> bool {
  return HandleSelfBindingPattern(context, node_id,
                                  Parse::NodeKind::VarBindingPattern);
}

auto HandleParseNode(Context& context, Parse::VarBindingPatternId node_id)
    -> bool {
  return HandleAnyBindingPattern(context, node_id,
                                 Parse::NodeKind::VarBindingPattern,
                                 Parse::NodeKind::BindingPatternTypeStart);
}

auto HandleParseNode(Context& context, Parse::FormBindingPatternId node_id)
    -> bool {
  return HandleAnyBindingPattern(context, node_id,
                                 Parse::NodeKind::FormBindingPattern,
                                 Parse::NodeKind::BindingPatternTypeStart);
}

auto HandleParseNode(Context& context,
                     Parse::CompileTimeBindingPatternTypeStartId node_id)
    -> bool {
  // Make a scope to contain the `.Self` facet value for use in the type of the
  // compile time binding. This is popped when handling the
  // CompileTimeBindingPatternId.
  context.scope_stack().PushForSameRegion();
  MakePeriodSelfFacetValue(context, node_id, SemIR::TypeType::TypeId);
  context.node_stack().Push(
      node_id, SemIR::ElementIndex(context.binding_type_where_count()));
  return true;
}

auto HandleParseNode(Context& context,
                     Parse::CompileTimeBindingPatternId node_id) -> bool {
  // Pop the `.Self` facet value name introduced by the
  // CompileTimeBindingPatternTypeStart.
  context.scope_stack().Pop(/*check_unused=*/true);

  // Gate `match` case-arm bindings before the introducer-dependent logic
  // below, which would otherwise emit the generic-`let` TODO for them; the
  // case arm's implicit introducer is a `let`. A compile-time binding
  // against a runtime match scrutinee is design-open, so the gate is a TODO,
  // not a rejection.
  if (context.full_pattern_stack().CurrentKind() ==
      FullPatternStack::Kind::MatchCaseArm) {
    return context.TODO(context.match_case_stack().back().introducer_node_id,
                        "compile-time binding in match `case` pattern");
  }

  auto node_kind = Parse::NodeKind::CompileTimeBindingPattern;
  const DeclIntroducerState& introducer =
      context.decl_introducer_state_stack().innermost();
  // Associated constants are handled separately. Include lexical blocks
  // within a function, but not an intervening entity's scope.
  if (introducer.kind == Lex::TokenKind::Let &&
      !context.scope_stack().IsInFunctionScope()) {
    context.TODO(node_id,
                 "`let` compile time binding outside function or interface");
    node_kind = Parse::NodeKind::LetBindingPattern;
  }

  return HandleAnyBindingPattern(
      context, node_id, node_kind,
      Parse::NodeKind::CompileTimeBindingPatternTypeStart);
}

auto HandleParseNode(Context& context,
                     Parse::AssociatedConstantNameAndTypeId node_id) -> bool {
  auto [type_node, parsed_type_id] = context.node_stack().PopExprWithNodeId();
  auto [cast_type_inst_id, cast_type_id] =
      ExprAsType(context, type_node, parsed_type_id);

  auto region_id = ConsumeExprRegionForPattern(context, cast_type_inst_id);
  // TODO: Should we be tracking this somewhere?
  (void)region_id;

  auto [name_node, name_id] = context.node_stack().PopNameWithNodeId();

  if (name_id == SemIR::NameId::Underscore) {
    // The action item here may be to document this as not allowed, and
    // add a proper diagnostic.
    context.TODO(node_id, "_ used as associated constant name");
  }

  SemIR::AssociatedConstantDecl assoc_const_decl = {
      .type_id = cast_type_id,
      .assoc_const_id = SemIR::AssociatedConstantId::None,
      .decl_block_id = SemIR::InstBlockId::None};
  auto decl_id =
      AddPlaceholderInstInNoBlock(context, node_id, assoc_const_decl);
  assoc_const_decl.assoc_const_id = context.associated_constants().Add(
      {.name_id = name_id,
       .parent_scope_id = context.scope_stack().PeekNameScopeId(),
       .decl_id = decl_id,
       .default_value_id = SemIR::InstId::None});
  ReplaceInstBeforeConstantUse(context, decl_id, assoc_const_decl);

  context.node_stack().Push(node_id, decl_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::RefBindingNameId node_id)
    -> bool {
  context.node_stack().Push(node_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::RuntimeBindingNameId node_id)
    -> bool {
  context.node_stack().Push(node_id);
  return true;
}

auto HandleParseNode(Context& context, Parse::TemplateBindingNameId node_id)
    -> bool {
  context.node_stack().Push(node_id);
  return true;
}

// Within a pattern with an unused modifier, sets the is_unused on all
// entity names and also returns whether any names were found. The result
// is needed to emit a diagnostic when the unused modifier is
// unnecessary.
static auto MarkPatternUnused(Context& context, SemIR::InstId inst_id) -> bool {
  bool found_name = false;
  llvm::SmallVector<SemIR::InstId> worklist;
  worklist.push_back(inst_id);
  while (!worklist.empty()) {
    auto current_inst_id = worklist.pop_back_val();
    auto inst = context.insts().Get(current_inst_id);
    CARBON_KIND_SWITCH(inst) {
      case CARBON_KIND_ANY(SemIR::AnyBindingPattern, bind): {
        auto& name = context.entity_names().Get(bind.entity_name_id);
        name.is_unused = true;
        // We treat `_` as not marking the pattern as unused for the purpose of
        // deciding whether to issue a warning for `unused` on a pattern that
        // doesn't contain any bindings. `_` is implicitly unused, so marking it
        // `unused` is redundant but harmless.
        if (name.name_id != SemIR::NameId::Underscore) {
          found_name = true;
        }
        break;
      }
      case CARBON_KIND_ANY(SemIR::AnyVarPattern, var): {
        worklist.push_back(var.subpattern_id);
        break;
      }
      case CARBON_KIND(SemIR::TuplePattern tuple): {
        for (auto elem_id : context.inst_blocks().Get(tuple.elements_id)) {
          worklist.push_back(elem_id);
        }
        break;
      }
      case CARBON_KIND(SemIR::StructPattern struct_pattern): {
        for (auto elem_id :
             context.inst_blocks().Get(struct_pattern.elements_id)) {
          worklist.push_back(elem_id);
        }
        break;
      }
      default:
        break;
    }
  }
  return found_name;
}

auto HandleParseNode(Context& context, Parse::UnusedPatternId node_id) -> bool {
  EndExprRegionForPattern(context, context.node_stack());
  auto [child_node, child_inst_id] =
      context.node_stack().PopPatternWithNodeId();
  if (!MarkPatternUnused(context, child_inst_id)) {
    CARBON_DIAGNOSTIC(UnusedPatternNoBindings, Warning,
                      "`unused` modifier on pattern without bindings");
    context.emitter().Emit(node_id, UnusedPatternNoBindings);
  }
  context.node_stack().Push(node_id, child_inst_id);
  // Start a new pending `ExprRegion`, to maintain the invariant that one is
  // pending at the end of handling for a pattern.
  BeginExprRegionForPattern(context);
  return true;
}

}  // namespace Carbon::Check
