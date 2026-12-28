// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/check/impl_lookup.h"

#include <algorithm>
#include <functional>
#include <utility>
#include <variant>

#include "common/increment_scope.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/DenseSet.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/check/cpp/impl_lookup.h"
#include "toolchain/check/custom_witness.h"
#include "toolchain/check/deduce.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/check/eval.h"
#include "toolchain/check/generic.h"
#include "toolchain/check/identified_facet_type.h"
#include "toolchain/check/impl.h"
#include "toolchain/check/import_ref.h"
#include "toolchain/check/inst.h"
#include "toolchain/check/period_self.h"
#include "toolchain/check/structural_conformance.h"
#include "toolchain/check/subst.h"
#include "toolchain/check/type.h"
#include "toolchain/check/type_completion.h"
#include "toolchain/check/type_structure.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/sem_ir/declared_facet_type.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/impl.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/specific_interface.h"
#include "toolchain/sem_ir/type_iterator.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Check {

static auto IsFinalWitness(Context& context, SemIR::InstId inst_id) -> bool {
  return !context.insts()
              .IsOneOf<SemIR::LookupImplWitness, SemIR::IdentifiedWitness>(
                  inst_id);
}

// Returns IRs which are allowed to define an `impl` involving the arguments.
// This is limited by the orphan rule, which looks at the same names.
static auto FindAssociatedImportIRs(
    Context& context, SemIR::ConstantId query_self_const_id,
    SemIR::SpecificInterface query_specific_interface)
    -> llvm::SmallVector<SemIR::ImportIRId> {
  llvm::SmallVector<SemIR::ImportIRId> result;

  // Add an entity to our result.
  auto add_entity = [&](const SemIR::EntityWithParamsBase& entity) {
    // We will look for impls in the import IR associated with the first owning
    // declaration.
    auto decl_id = entity.first_owning_decl_id;
    if (!decl_id.has_value()) {
      return;
    }

    auto import_ir_inst = GetCanonicalImportIRInst(context, decl_id);
    const auto* sem_ir = &context.sem_ir();
    if (import_ir_inst.ir_id().has_value()) {
      sem_ir = context.import_irs().Get(import_ir_inst.ir_id()).sem_ir;
    }

    // For an instruction imported from C++, `GetCanonicalImportIRInst` returns
    // the final Carbon import instruction, so go one extra step to check for a
    // C++ import.
    if (auto import_ir_inst_id =
            sem_ir->insts().GetImportSource(import_ir_inst.inst_id());
        import_ir_inst_id.has_value()) {
      result.push_back(
          sem_ir->import_ir_insts().Get(import_ir_inst_id).ir_id());
    } else if (import_ir_inst.ir_id() != SemIR::ImportIRId::Local) {
      result.push_back(import_ir_inst.ir_id());
    }
  };

  VisitNamesInTypeStructure(
      context, context.constant_values().GetInstId(query_self_const_id),
      query_specific_interface, [&](const SemIR::EntityWithParamsBase* entity) {
        if (entity) {
          add_entity(*entity);
        } else {
          result.push_back(SemIR::ImportIRId::Cpp);
        }
      });

  // Deduplicate.
  llvm::sort(result, [](SemIR::ImportIRId a, SemIR::ImportIRId b) {
    return a.index < b.index;
  });
  result.erase(llvm::unique(result), result.end());

  return result;
}

// Push a lookup unless it forms a cycle. Diagnose cycles even when other
// diagnostics are suppressed (such as during deduction).
static auto TryPushImplLookup(Context& context, SemIR::LocId loc_id,
                              SemIR::ConstantId query_self_const_id,
                              SemIR::ConstantId query_facet_type_const_id)
    -> bool {
  auto& stack = context.impl_lookup_stack();
  // Deduction of the interface parameters can do further impl lookups, and we
  // need to ensure we terminate.
  //
  // https://docs.carbon-lang.dev/docs/design/generics/details.html#acyclic-rule
  // - We look for violations of the acyclic rule by seeing if a previous lookup
  //   had all the same type inputs.
  // - The `query_facet_type_const_id` encodes the entire facet type being
  //   looked up, including any specific parameters for a generic interface.
  //
  // The termination rule is applied where an `impl` is considered, by
  // `CheckImplLookupTermination`.
  for (auto [i, entry] : llvm::enumerate(stack)) {
    if (entry.query_self_const_id == query_self_const_id &&
        entry.query_facet_type_const_id == query_facet_type_const_id) {
      if (!stack.back().diagnosed_cycle) {
        auto facet_type_type_id = context.types().GetTypeIdForTypeConstantId(
            query_facet_type_const_id);
        CARBON_DIAGNOSTIC(ImplLookupCycle, Error,
                          "cycle found in search for impl of {0} for type {1}",
                          SemIR::TypeId, SemIR::TypeId);
        auto builder = context.emitter().Build(
            loc_id, ImplLookupCycle, facet_type_type_id,
            context.types().GetTypeIdForTypeConstantId(query_self_const_id));
        for (const auto& active_entry : llvm::drop_begin(stack, i)) {
          if (active_entry.impl_loc.has_value()) {
            CARBON_DIAGNOSTIC_LABEL(
                ImplLookupCycleNote,
                "determining if this impl clause matches", );
            builder.Attach(active_entry.impl_loc, ImplLookupCycleNote);
          }
        }
        builder.Emit();
      }

      stack.back().diagnosed_cycle = true;
      return false;
    }
  }
  stack.push_back({
      .query_self_const_id = query_self_const_id,
      .query_facet_type_const_id = query_facet_type_const_id,
      .diagnosed_cycle = !stack.empty() && stack.back().diagnosed_cycle,
  });
  return true;
}

// The counts of base types and other keys in an impl lookup query, for the
// termination rule (docs/design/generics/details.md, "Termination rule"). A
// key is a kind of type or value and an ID within that kind.
struct TerminationKey {
  enum Kind : int8_t {
    Class,
    Interface,
    NamedConstraint,
    Int,
    IntValue,
    Struct,
    StructField,
    Tuple,
    // The variadic namespace of the design: the total number of components
    // of tuples.
    TupleComponents,
    Array,
    Pointer,
    Const,
    MaybeUnformed,
    Partial,
    ConcreteType,
    SymbolicType,
    TemplateType,
  };
  Kind kind;
  int32_t id;

  friend auto operator==(const TerminationKey& lhs, const TerminationKey& rhs)
      -> bool = default;
};

struct TerminationCount {
  int64_t count = 0;
  // The name of the base type with this key, to name the key in a
  // diagnostic, if it has one.
  SemIR::NameId name_id = SemIR::NameId::None;
};

using TerminationCounts =
    llvm::SmallVector<std::pair<TerminationKey, TerminationCount>>;

static auto AddTerminationCount(TerminationCounts& counts, TerminationKey key,
                                int64_t count, SemIR::NameId name_id) -> void {
  for (auto& [existing_key, existing] : counts) {
    if (existing_key == key) {
      // Saturate, so that huge integer values can't overflow.
      existing.count = std::min(existing.count + count, int64_t{1} << 62);
      return;
    }
  }
  counts.push_back({key, {.count = count, .name_id = name_id}});
}

// Counts the base types in an impl lookup query. A base type is
// the name of a type without its parameters. An integer value counts its
// absolute value under the key of its type, and the components of tuples are
// counted under a key of their own; other non-type values are left out, as the
// design says, so queries that differ only in them are left to the acyclic
// rule.
static auto CountTerminationKeys(Context& context,
                                 SemIR::ConstantId self_const_id,
                                 SemIR::SpecificInterface interface)
    -> TerminationCounts {
  TerminationCounts counts;
  SemIR::TypeIterator iter(&context.sem_ir());
  iter.Add(interface);
  auto self_inst_id = context.constant_values().GetInstId(self_const_id);
  if (context.types().IsFacetTypeOrError(
          context.insts().Get(self_inst_id).type_id())) {
    iter.Add(self_inst_id);
  }
  auto add = [&](TerminationKey::Kind kind, int32_t id,
                 SemIR::NameId name_id = SemIR::NameId::None,
                 int64_t count = 1) {
    AddTerminationCount(counts, {.kind = kind, .id = id}, count, name_id);
  };
  auto add_class = [&](SemIR::TypeId type_id) {
    if (auto class_type = context.types().TryGetAs<SemIR::ClassType>(type_id)) {
      add(TerminationKey::Class, class_type->class_id.index,
          context.classes().Get(class_type->class_id).name_id);
    } else {
      add(TerminationKey::ConcreteType, type_id.index);
    }
  };
  auto add_tuple = [&](SemIR::TypeId type_id) {
    add(TerminationKey::Tuple, 0);
    // A pack segment of unknown arity counts as one component.
    auto tuple_type = context.types().GetAs<SemIR::TupleType>(type_id);
    add(TerminationKey::TupleComponents, 0, SemIR::NameId::None,
        context.inst_blocks().Get(tuple_type.type_elements_id).size());
  };
  while (true) {
    auto step = iter.Next();
    using Step = SemIR::TypeIterator::Step;
    CARBON_KIND_SWITCH(step.any) {
      case CARBON_KIND(Step::Done _): {
        return counts;
      }
      case CARBON_KIND(Step::Error _): {
        return counts;
      }
      case CARBON_KIND(Step::ClassStart start): {
        add_class(start.type_id);
        break;
      }
      case CARBON_KIND(Step::ClassStartOnly start): {
        add_class(start.type_id);
        break;
      }
      case CARBON_KIND(Step::InterfaceStart start): {
        add(TerminationKey::Interface, start.interface_id.index,
            context.interfaces().Get(start.interface_id).name_id);
        break;
      }
      case CARBON_KIND(Step::InterfaceStartOnly start): {
        add(TerminationKey::Interface, start.interface_id.index,
            context.interfaces().Get(start.interface_id).name_id);
        break;
      }
      case CARBON_KIND(Step::NamedConstraintStart start): {
        add(TerminationKey::NamedConstraint, start.named_constraint_id.index,
            context.named_constraints().Get(start.named_constraint_id).name_id);
        break;
      }
      case CARBON_KIND(Step::NamedConstraintStartOnly start): {
        add(TerminationKey::NamedConstraint, start.named_constraint_id.index,
            context.named_constraints().Get(start.named_constraint_id).name_id);
        break;
      }
      case CARBON_KIND(Step::IntStart _): {
        add(TerminationKey::Int, 0);
        break;
      }
      case CARBON_KIND(Step::StructStart _): {
        add(TerminationKey::Struct, 0);
        break;
      }
      case CARBON_KIND(Step::StructStartOnly _): {
        add(TerminationKey::Struct, 0);
        break;
      }
      case CARBON_KIND(Step::StructFieldName field): {
        add(TerminationKey::StructField, field.name_id.index);
        break;
      }
      case CARBON_KIND(Step::TupleStart start): {
        add_tuple(start.type_id);
        break;
      }
      case CARBON_KIND(Step::TupleStartOnly start): {
        add_tuple(start.type_id);
        break;
      }
      case CARBON_KIND(Step::ArrayStart _): {
        add(TerminationKey::Array, 0);
        break;
      }
      case CARBON_KIND(Step::PointerStart _): {
        add(TerminationKey::Pointer, 0);
        break;
      }
      case CARBON_KIND(Step::ConstStart _): {
        add(TerminationKey::Const, 0);
        break;
      }
      case CARBON_KIND(Step::MaybeUnformedStart _): {
        add(TerminationKey::MaybeUnformed, 0);
        break;
      }
      case CARBON_KIND(Step::PartialStart _): {
        add(TerminationKey::Partial, 0);
        break;
      }
      case CARBON_KIND(Step::ConcreteType concrete): {
        add_class(concrete.type_id);
        break;
      }
      case CARBON_KIND(Step::SymbolicType symbolic): {
        add(TerminationKey::SymbolicType,
            context.constant_values().Get(symbolic.facet).index);
        break;
      }
      case CARBON_KIND(Step::TemplateType _): {
        add(TerminationKey::TemplateType, 0);
        break;
      }
      case CARBON_KIND(Step::ConcreteValue value): {
        auto const_inst_id =
            context.constant_values().GetConstantInstId(value.inst_id);
        if (auto int_value = context.insts().TryGetAsIfValid<SemIR::IntValue>(
                const_inst_id)) {
          auto magnitude = context.ints().Get(int_value->int_id).abs();
          add(TerminationKey::IntValue, int_value->type_id.index,
              SemIR::NameId::None,
              magnitude.getActiveBits() > 62
                  ? int64_t{1} << 62
                  : static_cast<int64_t>(magnitude.getZExtValue()));
        }
        break;
      }
      case CARBON_KIND(Step::SymbolicValue _): {
        break;
      }
      case CARBON_KIND(Step::TypeWrapper _): {
        break;
      }
      case CARBON_KIND(Step::End _): {
        break;
      }
    }
  }
}

// Returns whether `newer` is strictly more complicated than `older`: no count
// decreases and at least one increases. Sets `grown` to a key whose count
// increases.
static auto IsStrictlyMoreComplicated(const TerminationCounts& newer,
                                      const TerminationCounts& older,
                                      const TerminationCount** grown) -> bool {
  auto get = [](const TerminationCounts& counts, TerminationKey key) {
    for (const auto& [existing_key, existing] : counts) {
      if (existing_key == key) {
        return existing.count;
      }
    }
    return int64_t{0};
  };
  for (const auto& [key, older_count] : older) {
    if (get(newer, key) < older_count.count) {
      return false;
    }
  }
  *grown = nullptr;
  for (const auto& [key, newer_count] : newer) {
    if (newer_count.count > get(older, key)) {
      *grown = &newer_count;
      return true;
    }
  }
  return false;
}

// Applies the termination rule before `impl_id` is considered, in the lookup
// on the top of the impl lookup stack, for `query_self_const_id` as
// `query_interface`, and records that on the top entry. The query must not be
// strictly more complicated than the query an earlier entry considered the
// same `impl` declaration for (docs/design/generics/details.md, "Termination
// rule"; with the acyclic rule in `TryPushImplLookup`, this ends every lookup).
// Returns false, after a diagnostic, if it is.
static auto CheckImplLookupTermination(Context& context, SemIR::LocId loc_id,
                                       SemIR::ImplId impl_id,
                                       const SemIR::Impl& impl,
                                       SemIR::ConstantId query_self_const_id,
                                       SemIR::SpecificInterface query_interface)
    -> bool {
  auto& stack = context.impl_lookup_stack();
  // The self is canonicalized so that `T` and `T as type` count the same.
  query_self_const_id =
      GetCanonicalQuerySelfForLookupImplWitness(context, query_self_const_id);
  stack.back().impl_loc = impl.definition_id;
  stack.back().impl_id = impl_id;
  stack.back().impl_query_self_const_id = query_self_const_id;
  stack.back().impl_query_interface = query_interface;
  if (stack.size() < 2) {
    return true;
  }
  std::optional<TerminationCounts> top_counts;
  for (const auto& entry : llvm::drop_end(stack)) {
    if (entry.impl_id != impl_id ||
        !entry.impl_query_self_const_id.has_value()) {
      continue;
    }
    if (!top_counts) {
      top_counts =
          CountTerminationKeys(context, query_self_const_id, query_interface);
    }
    auto older_counts = CountTerminationKeys(
        context, entry.impl_query_self_const_id, entry.impl_query_interface);
    const TerminationCount* grown = nullptr;
    if (!IsStrictlyMoreComplicated(*top_counts, older_counts, &grown)) {
      continue;
    }
    if (!stack.back().diagnosed_cycle) {
      CARBON_DIAGNOSTIC(ImplLookupTermination, Error,
                        "looking for {0} as `{1}` considers an `impl` "
                        "again with a strictly more complicated query",
                        InstIdAsConstant, SemIR::SpecificInterface);
      auto builder = context.emitter().Build(
          loc_id, ImplLookupTermination,
          context.constant_values().GetInstId(query_self_const_id),
          query_interface);
      CARBON_DIAGNOSTIC_LABEL(ImplLookupTerminationEarlier,
                              "earlier, this `impl` was considered for {0} "
                              "as `{1}`",
                              InstIdAsConstant, SemIR::SpecificInterface);
      builder.Attach(
          impl.latest_decl_id(), ImplLookupTerminationEarlier,
          context.constant_values().GetInstId(entry.impl_query_self_const_id),
          entry.impl_query_interface);
      if (grown && grown->name_id.has_value()) {
        CARBON_DIAGNOSTIC_LABEL(ImplLookupTerminationGrown,
                                "this query has more uses of `{0}`, and no "
                                "fewer of anything",
                                SemIR::NameId);
        builder.Attach(loc_id, ImplLookupTerminationGrown, grown->name_id);
      }
      builder.Emit();
    }
    stack.back().diagnosed_cycle = true;
    return false;
  }
  return true;
}

// Propagate a cycle to the enclosing lookup, if any.
static auto PopImplLookup(Context& context) -> bool {
  auto& stack = context.impl_lookup_stack();
  auto entry = stack.pop_back_val();
  if (entry.diagnosed_cycle && !stack.empty()) {
    stack.back().diagnosed_cycle = true;
  }
  return entry.diagnosed_cycle;
}

static auto TreatImplAsFinal(Context& context, const SemIR::Impl& impl)
    -> bool {
  // Lookups for the impl inside its own definition treat the impl as final.
  // Nothing can specialize those lookups further, and it resolves any accesses
  // of associated constants to their concrete values.
  return IsImplEffectivelyFinal(context, impl) || impl.is_being_defined();
}

// Given a (possibly generic) `impl`, deduce a specific `impl` from the query
// self and specific for the interface. Return the witness ID of the `impl` of
// the resulting specific `impl`, if its specific interface matches the query.
//
// Note the witness also has the specific for the `impl` applied to it.
static auto TryGetSpecificWitnessIdForImpl(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    const SemIR::SpecificInterface& query_specific_interface,
    SemIR::ImplId impl_id, const SemIR::Impl& impl) -> SemIR::ConstantId {
  // The impl may have generic arguments, in which case we need to deduce them
  // to find what they are given the specific type and interface query. We use
  // that specific to map values in the impl to the deduced values.
  auto specific_id = SemIR::SpecificId::None;
  if (impl.generic_id.has_value()) {
    specific_id =
        DeduceImplArguments(context, loc_id, impl_id, query_self_const_id,
                            query_specific_interface.specific_id);
    if (!specific_id.has_value()) {
      return SemIR::ConstantId::None;
    }
  }

  // The self type of the impl must match the type in the query, or this is an
  // `impl T as ...` for some other type `T` and should not be considered.
  auto noncanonical_deduced_self_const_id = SemIR::GetConstantValueInSpecific(
      context.sem_ir(), specific_id, impl.self_id);

  // In a generic `impl forall` the self type can be a FacetAccessType, which
  // will not be the same constant value as a query facet value. We move through
  // to the facet value here, and if the query was a FacetAccessType we did the
  // same there so they still match.
  auto deduced_self_const_id =
      GetCanonicalFacet(context.sem_ir(), noncanonical_deduced_self_const_id);
  if (query_self_const_id != deduced_self_const_id) {
    return SemIR::ConstantId::None;
  }

  // The specifics in the queried interface must match the deduced specifics in
  // the impl's constraint facet type.
  auto deduced_specific_interface =
      GetImplInterfaceInSpecific(context, impl, specific_id);
  if (deduced_specific_interface.specific_id !=
      query_specific_interface.specific_id) {
    return SemIR::ConstantId::None;
  }

  LoadImportRef(context, impl.witness_id);
  return SemIR::GetConstantValueInSpecific(context.sem_ir(), specific_id,
                                           impl.witness_id);
}

static auto ThawPeriodSelfInRequiredImpl(Context& context, SemIR::LocId loc_id,
                                         SemIR::ConstantId self_facet,
                                         SemIR::SpecificInterface interface)
    -> std::pair<SemIR::ConstantId, SemIR::SpecificInterface> {
  auto self_inst_id = context.constant_values().GetInstId(self_facet);
  // Use `substing_full_facet_type=false` because we're substituting into
  // individual constraints of a facet type.
  self_inst_id = ThawPeriodSelf(context, loc_id, self_inst_id,
                                /*substing_full_facet_type=*/false);
  self_facet = context.constant_values().Get(self_inst_id);

  if (interface.specific_id.has_value()) {
    const auto& specific = context.specifics().Get(interface.specific_id);
    llvm::SmallVector<SemIR::InstId> args(
        context.inst_blocks().Get(specific.args_id));
    for (auto& arg_id : args) {
      arg_id = ThawPeriodSelf(context, loc_id, arg_id,
                              /*substing_full_facet_type=*/false);
    }
    interface.specific_id =
        MakeSpecific(context, loc_id, specific.generic_id, args);
  }

  return {self_facet, interface};
}

// A witness that some `self` facet impls some `interface`. Potentially with a
// final witness instruction.
struct FacetWitnessSource {
  SemIR::ConstantId witnessed_self;
  SemIR::SpecificInterface witnessed_interface;
  SemIR::InstId final_witness_id;
};

// Calls `add` for each self and interface that `self impls interface` requires
// through the `require impls` declarations of the interface, with the
// declaration that requires it.
static auto ForEachDirectRequirement(
    Context& context, SemIR::LocId loc_id, SemIR::ConstantId self,
    SemIR::SpecificInterface interface_id,
    llvm::function_ref<void(SemIR::RequireImplsId, SemIR::ConstantId,
                            SemIR::SpecificInterface)>
        add) -> void {
  const auto& interface = context.interfaces().Get(interface_id.interface_id);
  if (!interface.is_complete() ||
      !interface.require_impls_block_id.has_value()) {
    return;
  }
  auto require_impls_ids =
      context.require_impls_blocks().Get(interface.require_impls_block_id);
  if (require_impls_ids.empty()) {
    return;
  }
  auto interface_with_self_specific_id = MakeSpecificWithInnerSelf(
      context, loc_id, interface.generic_id, interface.generic_with_self_id,
      interface_id.specific_id, self);
  if (context.specifics().HasError(interface_with_self_specific_id)) {
    return;
  }
  for (auto require_impls_id : require_impls_ids) {
    const auto& require = context.require_impls().Get(require_impls_id);
    auto require_specific_id = CopySpecificToGeneric(
        context, SemIR::LocId(require.decl_id), interface_with_self_specific_id,
        require.generic_id);
    auto require_self = GetConstantValueInSpecific(
        context.sem_ir(), require_specific_id, require.self_id);
    auto require_facet_type = GetConstantValueInSpecific(
        context.sem_ir(), require_specific_id, require.facet_type_inst_id);
    if (require_self == SemIR::ErrorInst::ConstantId ||
        require_facet_type == SemIR::ErrorInst::ConstantId) {
      continue;
    }
    auto identified_id = TryToIdentifyFacetType(
        context, loc_id, GetCanonicalFacet(context.sem_ir(), require_self),
        context.types().GetTypeIdForTypeConstantId(require_facet_type),
        /*allow_partially_identified=*/false);
    if (!identified_id.has_value()) {
      continue;
    }
    const auto& identified =
        context.identified_facet_types().Get(identified_id);
    for (auto req : identified.required_impls()) {
      // Avoid impl lookup cycles, as `CollectFacetWitnessSources` does.
      IncrementScope inc(context.impl_lookup_no_symbolic_final_lookups());
      add(require_impls_id,
          req.self_facet.EvaluateIdentifiedWitnesses(context, loc_id),
          req.interface.EvaluateIdentifiedWitnesses(context, loc_id));
    }
  }
}

// A type that implements an interface also implements what the interface
// requires with `require impls` (docs/design/generics/details.md, "Interface
// requiring other interfaces"). This searches, depth first, from what the
// witness sources witness through the `require impls` declarations, for
// `target_self impls target_interface`.
//
// Each `require impls` declaration is treated as an `impl` declaration is by
// the termination rule: a step through a declaration that is already on the
// path is not taken if its query is strictly more complicated than the query
// of the earlier step through it. A query that is already explored, without a
// step cut by that rule, is not explored again. With finitely many
// declarations this ends, as impl lookup does (p002687, "Proof of
// termination"). A step to an interface that cannot reach the target's
// interface through `require impls` declarations, ignoring their arguments,
// cannot lead to the target, so it is not taken; this changes nothing that is
// found.
class RequirementSearch {
 public:
  RequirementSearch(Context& context, SemIR::LocId loc_id,
                    SemIR::ConstantId target_self,
                    SemIR::SpecificInterface target_interface)
      : context_(&context),
        loc_id_(loc_id),
        target_self_(target_self),
        target_interface_(target_interface) {}

  // Returns whether the target is required, transitively, by
  // `self impls interface`.
  auto Search(SemIR::ConstantId self, SemIR::SpecificInterface interface)
      -> bool {
    bool cut = false;
    return Explore(self, interface, cut);
  }

 private:
  struct PathStep {
    SemIR::RequireImplsId require_id;
    SemIR::ConstantId self;
    SemIR::SpecificInterface interface;
  };

  using QueryKey = std::tuple<int32_t, int32_t, int32_t>;

  static auto MakeKey(SemIR::ConstantId self,
                      SemIR::SpecificInterface interface) -> QueryKey {
    return {self.index, interface.interface_id.index,
            interface.specific_id.index};
  }

  // Explores the requirements of `self impls interface`. Sets `cut` if the
  // termination rule cut a step below it, in which case the query may be
  // explored again on another path.
  auto Explore(SemIR::ConstantId self, SemIR::SpecificInterface interface,
               bool& cut) -> bool {
    auto key = MakeKey(self, interface);
    if (explored_.contains(key) || on_path_.contains(key)) {
      return false;
    }
    on_path_.insert(key);
    bool found = false;
    bool cut_below = false;
    ForEachDirectRequirement(
        *context_, loc_id_, self, interface,
        [&](SemIR::RequireImplsId require_id, SemIR::ConstantId req_self,
            SemIR::SpecificInterface req_interface) {
          if (found) {
            return;
          }
          if (req_self == target_self_ && req_interface == target_interface_) {
            found = true;
            return;
          }
          if (!CanReachTarget(req_interface.interface_id)) {
            return;
          }
          if (IsCutByTerminationRule(require_id, req_self, req_interface)) {
            cut_below = true;
            return;
          }
          path_.push_back({require_id, req_self, req_interface});
          found = Explore(req_self, req_interface, cut_below);
          path_.pop_back();
        });
    on_path_.erase(key);
    if (cut_below) {
      cut = true;
    } else if (!found) {
      explored_.insert(key);
    }
    return found;
  }

  auto IsCutByTerminationRule(SemIR::RequireImplsId require_id,
                              SemIR::ConstantId self,
                              SemIR::SpecificInterface interface) -> bool {
    std::optional<TerminationCounts> counts;
    for (const auto& step : path_) {
      if (step.require_id != require_id) {
        continue;
      }
      if (!counts) {
        counts = CountTerminationKeys(*context_, self, interface);
      }
      const TerminationCount* grown = nullptr;
      if (IsStrictlyMoreComplicated(
              *counts,
              CountTerminationKeys(*context_, step.self, step.interface),
              &grown)) {
        return true;
      }
    }
    return false;
  }

  // Calls `add` with each interface that a `require impls` declaration of
  // `interface_id` names, ignoring arguments. Returns false if a declaration
  // names something this can't follow, such as a named constraint.
  auto ForEachRequiredInterface(
      SemIR::InterfaceId interface_id,
      llvm::function_ref<void(SemIR::InterfaceId)> add) -> bool {
    const auto& interface = context_->interfaces().Get(interface_id);
    if (!interface.is_complete() ||
        !interface.require_impls_block_id.has_value()) {
      return true;
    }
    for (auto require_impls_id : context_->require_impls_blocks().Get(
             interface.require_impls_block_id)) {
      const auto& require = context_->require_impls().Get(require_impls_id);
      auto facet_type =
          context_->constant_values().TryGetInstAs<SemIR::FacetType>(
              context_->constant_values().Get(require.facet_type_inst_id));
      if (!facet_type) {
        return false;
      }
      const auto& declared = context_->sem_ir().declared_facet_types().Get(
          facet_type->declared_facet_type_id);
      if (!declared.extend_named_constraints.empty() ||
          !declared.self_impls_named_constraints.empty() ||
          !declared.type_impls_named_constraints.empty() ||
          declared.other_requirements) {
        return false;
      }
      for (auto required : declared.extend_constraints) {
        add(required.interface_id);
      }
      for (auto required : declared.self_impls_constraints) {
        add(required.interface_id);
      }
      for (const auto& required : declared.type_impls_interfaces) {
        add(required.specific_interface.interface_id);
      }
    }
    return true;
  }

  // Returns whether `interface_id` is the target's interface or requires it,
  // transitively, through `require impls` declarations, ignoring arguments. A
  // requirement this can't follow counts as reaching every interface.
  auto CanReachTarget(SemIR::InterfaceId interface_id) -> bool {
    if (auto it = reaches_target_.find(interface_id.index);
        it != reaches_target_.end()) {
      return it->second;
    }
    llvm::SmallVector<SemIR::InterfaceId> stack = {interface_id};
    llvm::DenseSet<int32_t> visited = {interface_id.index};
    bool reaches = false;
    while (!stack.empty() && !reaches) {
      auto current = stack.pop_back_val();
      if (current == target_interface_.interface_id) {
        reaches = true;
        break;
      }
      if (auto it = reaches_target_.find(current.index);
          it != reaches_target_.end()) {
        if (it->second) {
          reaches = true;
        }
        continue;
      }
      if (!ForEachRequiredInterface(current, [&](SemIR::InterfaceId next) {
            if (visited.insert(next.index).second) {
              stack.push_back(next);
            }
          })) {
        reaches = true;
      }
    }
    if (reaches) {
      reaches_target_[interface_id.index] = true;
    } else {
      // Nothing reachable from here reaches the target.
      for (auto index : visited) {
        reaches_target_[index] = false;
      }
    }
    return reaches;
  }

  Context* context_;
  SemIR::LocId loc_id_;
  SemIR::ConstantId target_self_;
  SemIR::SpecificInterface target_interface_;
  llvm::SmallVector<PathStep> path_;
  llvm::DenseSet<QueryKey> on_path_;
  llvm::DenseSet<QueryKey> explored_;
  // Keyed by `InterfaceId` index.
  llvm::DenseMap<int32_t, bool> reaches_target_;
};

// Collect witnesses from facets in the query. The facets' types in the query
// self are allowed to be partially identified to support the use of `Self`
// inside a named constraint, which can appear anywhere in the query self, e.g.
// as `Self` or as `C(Self)`.
static auto CollectFacetWitnessSources(
    Context& context, SemIR::LocId loc_id,
    SemIR::ConstantId query_self_const_id,
    SemIR::ConstantId query_facet_type_const_id)
    -> llvm::SmallVector<FacetWitnessSource> {
  auto query_self_inst_id = context.constant_values().GetInstId(
      GetCanonicalFacet(context.sem_ir(), query_self_const_id));
  auto query_facet_type_inst_id =
      context.constant_values().GetInstId(query_facet_type_const_id);

  llvm::SmallVector<FacetWitnessSource> witnesses;

  auto push_facet = [&](SemIR::InstId facet, bool allow_partially_identified) {
    auto facet_const_id = context.constant_values().Get(facet);
    auto identified_id = TryToIdentifyFacetType(
        context, loc_id, facet_const_id, context.insts().Get(facet).type_id(),
        allow_partially_identified);
    if (!identified_id.has_value()) {
      return;
    }

    const auto& identified =
        context.identified_facet_types().Get(identified_id);
    for (auto [index, req] : llvm::enumerate(identified.required_impls())) {
      // Evaluating the identified witnesses causes us to create
      // `LookupImplWitness` insts where the `.Self` is replaced with
      // `facet_const_id`.  Evaluating those insts then searches for a `final
      // impl`. The toolchain needs to deduce the result's parameters when a
      // generic `final impl` is found. Deduction may convert the
      // `facet_const_id`, which can cause an impl lookup for the same query
      // we are currently executing. That results in an infinite loop. We
      // break that cycle here by preventing `final impl` lookups while
      // evaluating the identified witnesses with `.Self` replaced.
      //
      // TODO: This prevents some legitimate code from working, as we can't find
      // some witnesses that involve concrete associated constants from a
      // symbolic facet, and this can cause us to form incorrect specifics. See
      // for example the test:
      // fail_todo_specific_resolves_final_impl_while_collecting_witnesses.carbon.
      //
      // We could consider another approach: When we identify and replace
      // `.Self` with `facet_const_id` in each constraint in its facet type,
      // remove that constraint from the type of `facet_const_id`. Then each
      // cycle back through to `facet_const_id` will have a smaller type until
      // it runs out of constraints.
      IncrementScope inc(context.impl_lookup_no_symbolic_final_lookups());
      auto req_self_facet =
          req.self_facet.EvaluateIdentifiedWitnesses(context, loc_id);
      auto req_interface =
          req.interface.EvaluateIdentifiedWitnesses(context, loc_id);

      auto final_witness_id = SemIR::InstId::None;
      if (auto facet_value =
              context.constant_values().TryGetInstAs<SemIR::FacetValue>(
                  facet_const_id)) {
        auto witness_id =
            context.inst_blocks().Get(facet_value->witnesses_block_id)[index];
        // Using a non-final witness here would preclude finding a final witness
        // from other places.
        if (IsFinalWitness(context, witness_id)) {
          final_witness_id = witness_id;
        }
      }

      witnesses.push_back({.witnessed_self = req_self_facet,
                           .witnessed_interface = req_interface,
                           .final_witness_id = final_witness_id});
    }
  };

  auto collect_facets = [&](SemIR::TypeIterator& iter,
                            bool allow_partially_identified) {
    for (auto done = false; !done;) {
      auto next = iter.Next();
      CARBON_KIND_SWITCH(next.any) {
        using Step = SemIR::TypeIterator::Step;
        case CARBON_KIND(Step::Done _): {
          done = true;
          break;
        }
        case CARBON_KIND(Step::TypeWrapper wrapper): {
          switch (wrapper.kind) {
            case Step::TypeWrapper::FacetValue:
              // We want to store FacetValues since they come with final
              // witnesses, regardless of whether they internally hold a
              // concrete type or a symbolic one (with non-final witnesses of
              // its own).
              push_facet(wrapper.inst_id, allow_partially_identified);
              break;
            case Step::TypeWrapper::ImplWitnessAccess:
              // We want to store ImplWitnessAccess because the associated
              // constant may be a facet with witnesses.
              push_facet(wrapper.inst_id, allow_partially_identified);
              break;
          }
          break;
        }
        case CARBON_KIND(Step::SymbolicType symbolic): {
          // We want to store SymbolicTypes. They may occur inside or outside of
          // a FacetValue. If inside a FacetValue, they may provide a non-final
          // witness for more things than the FacetValue would, since the
          // FacetValue represents a conversion which can lose part of the facet
          // type.
          push_facet(symbolic.facet, allow_partially_identified);
          break;
        }
        default:
          break;
      }
    }
  };

  {
    SemIR::TypeIterator iter(&context.sem_ir());
    iter.Add(query_self_inst_id);
    collect_facets(iter, /*allow_partially_identified=*/true);
  }

  {
    SemIR::TypeIterator iter(&context.sem_ir());
    iter.Add(context.insts().GetAs<SemIR::FacetType>(query_facet_type_inst_id));
    collect_facets(iter, /*allow_partially_identified=*/true);
  }

  if (!context.where_stack().empty()) {
    // Grab witnesses from any `impls` constraints in the current `where`
    // expression.
    //
    // The `where` expression may be nested inside another `where`, but the
    // inner `where` expression is checked before the outer, so it needs to be
    // self-consistent and provide any `impls` constraints required by other
    // constraints.
    const auto& impls = context.where_stack().Peek().impls;
    for (auto [self_const_id, facet_type_const_id] : impls) {
      self_const_id = GetCanonicalFacet(context.sem_ir(), self_const_id);
      // TypeType (and ErrorInst) is never stored in the impls stack, so we
      // always have a FacetType in `facet_type_const_id`.
      auto identified_id = TryToIdentifyFacetType(
          context, loc_id, self_const_id,
          context.types().GetTypeIdForTypeConstantId(facet_type_const_id),
          /*allow_partially_identified=*/true);
      if (!identified_id.has_value()) {
        continue;
      }
      const auto& identified =
          context.identified_facet_types().Get(identified_id);
      for (auto req : identified.required_impls()) {
        // Avoid impl lookup cycles while collecting witnesses. See comment
        // above where we also increment impl_lookup_no_symbolic_final_lookups.
        IncrementScope inc(context.impl_lookup_no_symbolic_final_lookups());

        auto req_self_facet =
            req.self_facet.EvaluateIdentifiedWitnesses(context, loc_id);
        auto req_interface =
            req.interface.EvaluateIdentifiedWitnesses(context, loc_id);
        witnesses.push_back({.witnessed_self = req_self_facet,
                             .witnessed_interface = req_interface,
                             .final_witness_id = SemIR::InstId::None});

        // The `.Self` in an early impls will be frozen. In a sense, this is
        // good because a `.Self` in the facet type does not refer to the self
        // of the `impls` statement, it refers to the abstract `.Self` for the
        // facet type as a whole. And lookups from inside the facet type also
        // have frozen `.Self` in the query, like in `.X1 = .Z1.(Y.Y1)` which
        // has a frozen `.Self` in the lookup `.Z1 as Y`.
        //
        // However, if we're doing a lookup query against something outside of
        // the facet type, such as when forming a specific, the query
        // requirements will not be frozen. We need a copy of this early impls
        // witness with thawed `.Self` values in order to compare against those
        // query requirements.
        auto [thawed_req_self_facet, thawed_req_interface] =
            ThawPeriodSelfInRequiredImpl(context, loc_id, req_self_facet,
                                         req_interface);
        witnesses.push_back({.witnessed_self = thawed_req_self_facet,
                             .witnessed_interface = thawed_req_interface,
                             .final_witness_id = SemIR::InstId::None});
      }
    }
  }

  return witnesses;
}

class SubstMatchingWitnessesFromImplLookup
    : public SubstIdentifiedWitnessesCallbacks {
 public:
  explicit SubstMatchingWitnessesFromImplLookup(
      Context* context,
      llvm::ArrayRef<IdentifiedFacetType::RequiredImpl> req_impls,
      llvm::ArrayRef<SemIR::InstId> found_witness_inst_ids)
      : SubstIdentifiedWitnessesCallbacks(context),
        req_impls_(req_impls),
        found_witness_inst_ids_(found_witness_inst_ids) {}

  auto ReplaceIdentified(SemIR::IdentifiedWitness witness)
      -> SemIR::InstId override {
    for (auto [req_impl, found_witness_inst_id] :
         llvm::zip_equal(req_impls_, found_witness_inst_ids_)) {
      auto [req_const_self, req_interface] = req_impl;
      if (req_const_self ==
              context().constant_values().Get(witness.query_self_inst_id) &&
          req_interface == context().specific_interfaces().Get(
                               witness.query_specific_interface_id)) {
        return found_witness_inst_id;
      }
    }
    return SemIR::InstId::None;
  }

  auto ReplaceImplSelfWitness(SemIR::ImplSelfWitness /*witness*/)
      -> SemIR::InstId override {
    // ImplSelfWitnesses should only appear in impl decls and are all replaced.
    CARBON_FATAL();
  }

 private:
  llvm::ArrayRef<IdentifiedFacetType::RequiredImpl> req_impls_;
  llvm::ArrayRef<SemIR::InstId> found_witness_inst_ids_;
};

// Returns whether the query is concrete, it is false if the self type or
// interface specifics have a symbolic dependency.
static auto QueryIsConcrete(Context& context, SemIR::ConstantId self_const_id,
                            const SemIR::SpecificInterface& specific_interface)
    -> bool {
  if (!self_const_id.is_concrete()) {
    return false;
  }
  if (!specific_interface.specific_id.has_value()) {
    return true;
  }
  auto args_id =
      context.specifics().Get(specific_interface.specific_id).args_id;
  for (auto inst_id : context.inst_blocks().Get(args_id)) {
    if (!context.constant_values().Get(inst_id).is_concrete()) {
      return false;
    }
  }
  return true;
}

// Returns whether the constant instruction `inst_id` names a template binding,
// directly or through its operands. Template dependence alone does not say so:
// a C++ template instantiated with symbolic arguments and the result of an
// `eval fn` are template dependent in a checked generic, too.
static auto NamesTemplateBinding(Context& context, SemIR::InstId inst_id)
    -> bool {
  llvm::SmallVector<SemIR::InstId> worklist = {inst_id};
  llvm::SmallVector<SemIR::InstId> visited;
  auto push = [&](SemIR::InstId id) {
    if (!id.has_value() || llvm::is_contained(visited, id)) {
      return;
    }
    auto const_id = context.constant_values().Get(id);
    if (!const_id.is_symbolic()) {
      return;
    }
    visited.push_back(id);
    worklist.push_back(id);
    // An instruction of a generic's body, such as a name reference to an
    // alias, `B` for `alias B = Cpp.Box(T);`, reaches what it names through
    // its constant value, not through its operands.
    auto const_inst_id = context.constant_values().GetInstId(const_id);
    if (!llvm::is_contained(visited, const_inst_id)) {
      visited.push_back(const_inst_id);
      worklist.push_back(const_inst_id);
    }
  };
  auto push_specific = [&](SemIR::SpecificId specific_id) {
    if (specific_id.has_value()) {
      for (auto arg_id : context.inst_blocks().Get(
               context.specifics().Get(specific_id).args_id)) {
        push(arg_id);
      }
    }
  };
  while (!worklist.empty()) {
    auto inst = context.insts().Get(worklist.pop_back_val());
    if (auto binding = inst.TryAs<SemIR::SymbolicBinding>()) {
      if (context.entity_names().Get(binding->entity_name_id).is_template) {
        return true;
      }
    }
    // A symbolic argument of a C++ template name, which
    // `PerformCallToNonFunction` (call.cpp) wraps so that it is evaluated as a
    // template: the specialization it names is formed only on instantiation.
    if (inst.Is<SemIR::TemplateInst>()) {
      return true;
    }
    // A call to a C++ template name or an imported C++ function, which waits
    // for concrete arguments (`ActionIsPerformable`): a class template's
    // specific formed for a checked generic's `U`, `C(U).B` for `alias B =
    // Cpp.Box(T);`, holds `U` itself, not wrapped in a `TemplateInst`.
    if (auto call = inst.TryAs<SemIR::CallAction>()) {
      auto inst_ids = context.inst_blocks().Get(call->inst_block_id);
      if (!inst_ids.empty() &&
          (context.types().Is<SemIR::CppTemplateNameType>(
               context.insts().Get(inst_ids.front()).type_id()) ||
           std::holds_alternative<SemIR::CalleeCppOverloadSet>(
               SemIR::GetCallee(context.sem_ir(), inst_ids.front())))) {
        return true;
      }
    }
    for (auto arg : {inst.arg0_and_kind(), inst.arg1_and_kind()}) {
      if (auto id = arg.TryAs<SemIR::InstId>()) {
        push(*id);
      } else if (auto id = arg.TryAs<SemIR::MetaInstId>()) {
        // An action's operand: a type that an action forms, such as a C++
        // template's specialization or a member of a template parameter.
        push(*id);
      } else if (auto id = arg.TryAs<SemIR::TypeInstId>()) {
        push(*id);
      } else if (auto id = arg.TryAs<SemIR::InstBlockId>()) {
        if (id->has_value()) {
          for (auto elem_id : context.inst_blocks().Get(*id)) {
            push(elem_id);
          }
        }
      } else if (auto id = arg.TryAs<SemIR::MetaInstBlockId>()) {
        if (id->has_value()) {
          for (auto elem_id : context.inst_blocks().Get(*id)) {
            push(elem_id);
          }
        }
      } else if (auto id = arg.TryAs<SemIR::SpecificId>()) {
        push_specific(*id);
      } else if (auto id = arg.TryAs<SemIR::SpecificInterfaceId>()) {
        push_specific(context.specific_interfaces().Get(*id).specific_id);
      } else if (auto id = arg.TryAs<SemIR::StructTypeFieldsId>()) {
        for (auto field : context.struct_type_fields().Get(*id)) {
          push(field.type_inst_id);
        }
      }
    }
  }
  return false;
}

// Returns whether impl lookup for the query is delayed until the template it
// is in is instantiated (proposal 2200: "until all templated types,
// interfaces, and parameters are known"): its self or its interface names a
// template binding.
static auto QueryNamesTemplateBinding(
    Context& context, SemIR::ConstantId self_const_id,
    const SemIR::SpecificInterface& specific_interface) -> bool {
  if (context.constant_values().GetDependence(self_const_id) ==
          SemIR::ConstantDependence::Template &&
      NamesTemplateBinding(
          context, context.constant_values().GetInstId(self_const_id))) {
    return true;
  }
  if (!specific_interface.specific_id.has_value()) {
    return false;
  }
  for (auto arg_id : context.inst_blocks().Get(
           context.specifics().Get(specific_interface.specific_id).args_id)) {
    if (context.constant_values().GetDependence(context.constant_values().Get(
            arg_id)) == SemIR::ConstantDependence::Template &&
        NamesTemplateBinding(context, arg_id)) {
      return true;
    }
  }
  return false;
}

namespace {
// A class to filter imported impls based on whether they could possibly match a
// query, prior to importing them. For now we only consider impls that are for
// an interface that's being queried.
//
// TODO: There's a lot more we could do to filter out impls that can't possibly
// match.
class ImportImplFilter {
 public:
  explicit ImportImplFilter(Context& context, SemIR::ImportIRId import_ir_id,
                            SemIR::SpecificInterface interface)
      : context_(&context),
        interface_id_(interface.interface_id),
        import_ir_id_(import_ir_id),
        import_ir_(context_->import_irs().Get(import_ir_id).sem_ir),
        cached_import_interface_id_(SemIR::InterfaceId::None) {}

  // Returns whether the given impl is potentially relevant for the current
  // query.
  auto IsRelevantImpl(SemIR::ImplId import_impl_id) -> bool {
    auto impl_interface_id =
        import_ir_->impls().Get(import_impl_id).interface.interface_id;
    if (!impl_interface_id.has_value()) {
      // This indicates that an error occurred when type-checking the impl.
      // TODO: Use an explicit error value for this rather than None.
      return false;
    }
    return IsRelevantInterface(impl_interface_id);
  }

 private:
  // Returns whether an impl for the given interface might be relevant to the
  // current query.
  auto IsRelevantInterface(SemIR::InterfaceId import_interface_id) -> bool {
    if (!cached_import_interface_id_.has_value()) {
      if (IsSameInterface(import_interface_id, interface_id_)) {
        cached_import_interface_id_ = import_interface_id;
        return true;
      }
    } else if (cached_import_interface_id_ == import_interface_id) {
      return true;
    }
    return false;
  }

  // Returns whether the given interfaces from two different IRs are the same.
  auto IsSameInterface(SemIR::InterfaceId import_interface_id,
                       SemIR::InterfaceId local_interface_id) -> bool {
    // The names must be the same.
    if (import_ir_->names().GetAsStringIfIdentifier(
            import_ir_->interfaces().Get(import_interface_id).name_id) !=
        context_->names().GetAsStringIfIdentifier(
            context_->interfaces().Get(local_interface_id).name_id)) {
      return false;
    }
    // Compare the interfaces themselves.
    // TODO: Should we check the scope of the interface before doing this?
    auto local_version_of_import_interface_id =
        ImportId(*context_, import_ir_id_, import_interface_id);
    return local_version_of_import_interface_id == local_interface_id;
  }

  Context* context_;
  // The interface being looked up.
  SemIR::InterfaceId interface_id_;
  // The IR that we are currently importing impls from.
  SemIR::ImportIRId import_ir_id_;
  const SemIR::File* import_ir_;
  // The interface ID of `interface_id_` in `import_ir_`, if known.
  SemIR::InterfaceId cached_import_interface_id_;
};
}  // namespace

struct CandidateImpl {
  SemIR::ImplId impl_id;
  const SemIR::Impl* impl;

  // Used for sorting the candidates to find the most-specialized match.
  TypeStructure type_structure;
  // The impl's ranking against the query, which sorts the candidates
  // (`TypeStructure::IsBetterRanking`).
  llvm::SmallVector<int, 0> ranking;
  SemIR::InstId match_first_block;
  int match_first_position;
};

struct CandidateImpls {
  llvm::SmallVector<CandidateImpl> impls;
  bool consider_cpp_candidates = false;
};

// Returns the list of candidates impls for lookup to select from.
static auto CollectCandidateImplsForQuery(
    Context& context, bool final_only, SemIR::ConstantId query_self_const_id,
    const TypeStructure& query_type_structure,
    SemIR::SpecificInterface& query_specific_interface) -> CandidateImpls {
  CandidateImpls candidates;

  auto import_irs = FindAssociatedImportIRs(context, query_self_const_id,
                                            query_specific_interface);

  for (auto import_ir_id : import_irs) {
    // If `Cpp` is an associated package, then we'll instead look for C++
    // operator overloads for certain well-known interfaces.
    if (import_ir_id == SemIR::ImportIRId::Cpp) {
      candidates.consider_cpp_candidates = true;
      continue;
    }

    // Instead of importing all impls, only import ones that are in some way
    // connected to this query.
    ImportImplFilter filter(context, import_ir_id, query_specific_interface);
    for (auto [import_impl_id, _] :
         context.import_irs().Get(import_ir_id).sem_ir->impls().enumerate()) {
      if (filter.IsRelevantImpl(import_impl_id)) {
        // TODO: Track the relevant impls and only consider those ones and any
        // local impls, rather than looping over all impls below.
        ImportId(context, import_ir_id, import_impl_id);
      }
    }
  }

  // For each `match_first` block, track the position of the first impl that is
  // more specific than the query, and could thus match the query once it is
  // made more specific. Any impls with a later position in the same
  // `match_first` block cannot be treated as final.
  Map<SemIR::InstId, int, 16> first_more_specific_impl_in_match_first;

  for (auto [id, impl] : context.impls().enumerate()) {
    CARBON_CHECK(impl.witness_id.has_value());

    // If the impl's interface_id differs from the query, then this impl can
    // not possibly provide the queried interface.
    if (impl.interface.interface_id != query_specific_interface.interface_id) {
      continue;
    }

    if (final_only && !TreatImplAsFinal(context, impl) &&
        !impl.match_first_is_final) {
      continue;
    }

    // When the impl's interface_id matches, but the interface is generic, the
    // impl may or may not match based on restrictions in the generic
    // parameters of the impl.
    //
    // As a shortcut, if the impl's constraint is not symbolic (does not
    // depend on any generic parameters), then we can determine whether we match
    // by looking if the specific ids match exactly.
    auto impl_interface_const_id =
        context.constant_values().Get(impl.constraint_id);
    if (!impl_interface_const_id.is_symbolic() &&
        impl.interface.specific_id != query_specific_interface.specific_id) {
      continue;
    }

    // Build the type structure used for choosing the best the candidate.
    auto type_structure =
        BuildTypeStructure(context, impl.self_id, impl.interface);
    if (!type_structure) {
      continue;
    }

    // TODO: We can skip the comparison here if the `impl_interface_const_id` is
    // not symbolic, since when the interface and specific ids match, and they
    // aren't symbolic, the structure will be identical.
    llvm::SmallVector<int, 0> ranking;
    if (!query_type_structure.CompareStructure(
            TypeStructure::CompareTest::IsEqualToOrMoreSpecificThan,
            *type_structure, &ranking)) {
      // If the query does not match this impl, but the impl is part of a final
      // `match_first` block, then we also check to see if the impl is _more
      // specific_ than the query. Meaning that the query, once specialized,
      // could match the impl. In that case, impls that come after can not be
      // treated as final.
      if (final_only && impl.match_first_is_final) {
        if (type_structure->CompareStructure(
                TypeStructure::CompareTest::IsEqualToOrMoreSpecificThan,
                query_type_structure)) {
          auto result = first_more_specific_impl_in_match_first.Insert(
              impl.match_first_id, impl.match_first_position);
          if (!result.is_inserted()) {
            result.value() =
                std::min(result.value(), impl.match_first_position);
          }
        }
      }
      continue;
    }

    candidates.impls.push_back({id, &impl, std::move(*type_structure),
                                std::move(ranking), impl.match_first_id,
                                impl.match_first_position});
  }

  if (final_only) {
    // When searching for `final_only`: Remove candidates if they are in a final
    // `match_first` block, and there is a more specific impl in an earlier
    // position in that block. That prevents the later impl from being
    // considered final.
    llvm::erase_if(candidates.impls, [&](auto& candidate) {
      if (!candidate.match_first_block.has_value()) {
        return false;
      }
      auto result = first_more_specific_impl_in_match_first.Lookup(
          candidate.match_first_block);
      if (!result) {
        return false;
      }
      int first_more_specific_position = result.value();
      return candidate.match_first_position > first_more_specific_position;
    });
  }

  auto compare = [](auto& lhs, auto& rhs) -> bool {
    // If they are in the same block, then order wins. Final impls will always
    // be in the same block if they overlap, as will impls that have the same
    // type structure.
    if (lhs.match_first_block.has_value() &&
        lhs.match_first_block == rhs.match_first_block) {
      return lhs.match_first_position < rhs.match_first_position;
    }
    // Otherwise, specificity wins.
    return TypeStructure::IsBetterRanking(lhs.ranking, rhs.ranking);
  };
  // Stable sort is used so that impls that are seen first are preferred when
  // they have an equal priority ordering.
  llvm::stable_sort(candidates.impls, compare);

  return candidates;
}

static auto FindFinalWitnessFromFacetValue(
    llvm::ArrayRef<FacetWitnessSource> witness_sources,
    SemIR::ConstantId req_self_const_id,
    SemIR::SpecificInterface req_specific_interface) -> SemIR::InstId {
  for (auto [witnessed_self, witnessed_interface, final_witness_id] :
       witness_sources) {
    if (witnessed_self != req_self_const_id) {
      continue;
    }
    if (witnessed_interface != req_specific_interface) {
      continue;
    }
    if (!final_witness_id.has_value()) {
      continue;
    }
    return final_witness_id;
  }
  return SemIR::InstId::None;
}

static auto FindNonFinalWitness(
    Context& context, SemIR::LocId loc_id,
    llvm::ArrayRef<FacetWitnessSource> witness_sources,
    SemIR::ConstantId req_self_const_id,
    SemIR::SpecificInterface req_specific_interface) -> bool {
  for (auto [witnessed_self, witnessed_interface, _] : witness_sources) {
    if (witnessed_self == req_self_const_id &&
        witnessed_interface == req_specific_interface) {
      return true;
    }
  }

  // Consider a custom witness for core interfaces.
  // TODO: This needs to expand to more interfaces, and we might want to have
  // that dispatch in custom_witness.cpp instead of here.
  auto core_interface =
      GetCoreInterface(context, req_specific_interface.interface_id);
  if (auto witness_id = LookupCustomWitness(context, loc_id, core_interface,
                                            req_self_const_id,
                                            req_specific_interface, false)) {
    // If there's a final witness, we would have already found it via evaluating
    // the LookupImplWitness instruction.
    CARBON_CHECK(!witness_id->has_value());
    return true;
  }

  auto query_type_structure = BuildTypeStructure(
      context, context.constant_values().GetInstId(req_self_const_id),
      req_specific_interface);
  // We looked for errors in the query self and facet type already, and we're
  // not dealing with monomorphizations here.
  CARBON_CHECK(query_type_structure, "error in impl lookup query");

  auto candidates = CollectCandidateImplsForQuery(
      context, /*final_only=*/false, req_self_const_id, *query_type_structure,
      req_specific_interface);

  for (const auto& candidate : candidates.impls) {
    auto impl_id = candidate.impl_id;
    const auto& impl = *candidate.impl;
    if (!CheckImplLookupTermination(context, loc_id, impl_id, impl,
                                    req_self_const_id,
                                    req_specific_interface)) {
      continue;
    }

    auto witness_id =
        TryGetSpecificWitnessIdForImpl(context, loc_id, req_self_const_id,
                                       req_specific_interface, impl_id, impl);
    if (witness_id.has_value()) {
      // We looked for errors in the query self and facet type already, and
      // we're not dealing with monomorphizations here.
      CARBON_CHECK(witness_id != SemIR::ErrorInst::ConstantId,
                   "error in impl lookup query");
      return true;
    }
  }

  // C++ interop only provides final witnesses, so we don't look for a witness
  // from C++ here. Those are found in eval of the `LookupImplWitness`
  // instruction.

  // Last, look through what the witness sources' interfaces require, which can
  // be more work than the searches above.
  RequirementSearch search(context, loc_id, req_self_const_id,
                           req_specific_interface);
  for (const auto& source : witness_sources) {
    if (search.Search(source.witnessed_self, source.witnessed_interface)) {
      return true;
    }
  }
  return false;
}

// Follow one extending adaptation. An intermediate class may have its own
// Copy impl, or a plain adaptation that ends the search.
static auto GetExtendingCopyType(Context& context, SemIR::LocId loc_id,
                                 SemIR::ConstantId self) -> SemIR::TypeId {
  auto class_type = context.constant_values().TryGetInstAs<SemIR::ClassType>(
      GetCanonicalQuerySelfForLookupImplWitness(context, self));
  if (!class_type) {
    return SemIR::TypeId::None;
  }
  const auto& info = context.classes().Get(class_type->class_id);
  auto adapt = context.insts().TryGetAsIfValid<SemIR::AdaptDecl>(info.adapt_id);
  if (!info.is_complete() || !adapt || !adapt->is_extending.ToBool()) {
    return SemIR::TypeId::None;
  }
  auto& stack = context.impl_lookup_stack();
  if (!stack.empty() && stack.back().diagnosed_cycle) {
    return SemIR::ErrorInst::TypeId;
  }
  auto specific_id = class_type->specific_id;
  if (specific_id.has_value()) {
    if (context.specifics().Get(specific_id).IsUnresolved() ||
        ResolveSpecificDefinition(context, loc_id, specific_id) ==
            DefinitionResolution::NotDefinedYet) {
      return SemIR::TypeId::None;
    }
    if (context.specifics().HasError(specific_id) ||
        (!stack.empty() && stack.back().diagnosed_cycle)) {
      return SemIR::ErrorInst::TypeId;
    }
  }
  // During resolution the value block may not yet contain the adapted type.
  auto adapted = info.GetAdaptedType(context.sem_ir(), specific_id);
  if (!adapted.has_value() || !adapted.AsConstantId().is_constant() ||
      (self.is_concrete() && !adapted.is_concrete())) {
    return SemIR::TypeId::None;
  }
  return adapted;
}

// A checked generic can need a further lookup through each extending adapter.
// Each lookup participates in the cycle check below.
// NOLINTNEXTLINE(misc-no-recursion)
auto LookupImplWitness(Context& context, SemIR::LocId loc_id,
                       SemIR::ConstantId query_self_const_id,
                       SemIR::ConstantId query_facet_type_const_id,
                       bool diagnose) -> SemIR::InstBlockIdOrError {
  if (query_self_const_id == SemIR::ErrorInst::ConstantId ||
      query_facet_type_const_id == SemIR::ErrorInst::ConstantId) {
    return SemIR::InstBlockIdOrError::MakeError();
  }

  // The lookup makes witnesses and generated functions that are reused, so an
  // error in one of them is diagnosed only here.
  Diagnostics::UntrapScope untrap(&context.emitter());

  {
    // The query self value is a type value or a facet value.
    auto query_self_type_id =
        context.insts()
            .Get(context.constant_values().GetInstId(query_self_const_id))
            .type_id();
    CARBON_CHECK(context.types().Is<SemIR::FacetType>(query_self_type_id));
    // The query facet type value is indeed a facet type.
    CARBON_CHECK(context.constant_values().InstIs<SemIR::FacetType>(
        query_facet_type_const_id));
  }

  auto query_facet_type_id =
      context.types().GetTypeIdForTypeConstantId(query_facet_type_const_id);
  auto diagnoser = [&] {
    CARBON_DIAGNOSTIC(ImplLookupInUnidentifiedFacetType, Error,
                      "facet type {0} can not be identified", SemIR::TypeId);
    return context.emitter().Build(loc_id, ImplLookupInUnidentifiedFacetType,
                                   query_facet_type_id);
  };
  // This IdentifiedFacetType holds all the requirements that the impl lookup is
  // trying to satisfy. On success, each `X impls Y` requirement in here will
  // result in a witness being returned that provides the `impls` relationship.
  // Each equivalent requirement must be verified to be true in order to
  // succeed. Since we're doing impl lookup and not defining an `impl` witness,
  // we treat all rewrite requirements as equivalent requirements.
  auto required_identified_id = RequireIdentifiedFacetType(
      context, loc_id, query_self_const_id, query_facet_type_id,
      diagnose ? Diagnoser(diagnoser) : nullptr);
  if (!required_identified_id.has_value()) {
    return SemIR::InstBlockIdOrError::MakeError();
  }

  // The structural requirements of `template constraint`s are checked here,
  // before the interface witnesses, so that a facet type with no interfaces is
  // still satisfied only by a type with the required members. An unsatisfied
  // requirement is plain lookup failure (`None`), explained by the conversion's
  // diagnostic; a template-phase self is deferred. After an error the
  // interfaces are still looked up, so that one the type does not implement is
  // reported.
  bool structural_error = false;
  if (!context.identified_facet_types()
           .Get(required_identified_id)
           .structural_requirements()
           .empty()) {
    switch (CheckStructuralRequirements(context, loc_id, required_identified_id,
                                        diagnose)) {
      case StructuralCheckResult::Satisfied:
        break;
      case StructuralCheckResult::Unsatisfied:
        return SemIR::InstBlockId::None;
      case StructuralCheckResult::Error:
        structural_error = true;
        break;
    }
  }

  const auto& required_identified =
      context.identified_facet_types().Get(required_identified_id);
  if (required_identified.required_impls().empty()) {
    CARBON_CHECK(required_identified.equivalents().empty());
    CARBON_CHECK(required_identified.rewrites().empty());
    if (structural_error) {
      return SemIR::InstBlockIdOrError::MakeError();
    }
    // Nothing to do, return an empty success result.
    return SemIR::InstBlockId::Empty;
  }
  // These RequiredImpls have IdentifiedWitnesses in them initially. We will
  // replace those with real witnesses as we process them.
  llvm::SmallVector<IdentifiedFacetType::RequiredImpl> req_impls(
      required_identified.required_impls());

  // Find all the facets in the query and their witnesses.
  auto witness_sources = CollectFacetWitnessSources(
      context, loc_id, query_self_const_id, query_facet_type_const_id);

  if (!TryPushImplLookup(context, loc_id, query_self_const_id,
                         query_facet_type_const_id)) {
    return SemIR::InstBlockIdOrError::MakeError();
  }

  // We need to find a witness for each self+interface pair in `req_impls`.
  //
  // Every consumer of a facet type needs to agree on the order of interfaces
  // used for its witnesses, which is done by following the order in the
  // IdentifiedFacetType of the query facet type, and this is represented in the
  // order of the interfaces in `req_impls`.
  llvm::SmallVector<SemIR::InstId> result_witness_ids;
  bool proof_error = false;
  for (auto& req_impl : req_impls) {
    // TODO: Subst in witnesses from `result_witness_ids` when they match
    // instead of evaluating and doing another impl lookup.
    auto req_self_facet =
        req_impl.self_facet.EvaluateIdentifiedWitnesses(context, loc_id);
    auto req_interface =
        req_impl.interface.EvaluateIdentifiedWitnesses(context, loc_id);

    // If the self facet contains a final witness for the required interface, we
    // use that and avoid any further work. This is strictly an optimization,
    // since that same final witness should be found by evaluating a
    // LookupImplWitness instruction for the required self+interface pair.
    auto result_witness_id = FindFinalWitnessFromFacetValue(
        witness_sources, req_self_facet, req_interface);
    if (result_witness_id.has_value()) {
      // Found a final witness, use it.
      result_witness_ids.push_back(result_witness_id);
      continue;
    }

    auto witness_const_id = EvalOrAddInst<SemIR::LookupImplWitness>(
        context, context.insts().GetLocIdForDesugaring(loc_id),
        {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
         .query_self_inst_id =
             context.constant_values().GetInstId(req_self_facet),
         .query_specific_interface_id =
             context.specific_interfaces().Add(req_interface)});
    result_witness_id = context.constant_values().GetInstId(witness_const_id);
    CARBON_CHECK(
        !context.insts().Is<SemIR::IdentifiedWitness>(result_witness_id));
    if (IsFinalWitness(context, result_witness_id)) {
      // Found a final witness, use it.
      result_witness_ids.push_back(result_witness_id);
      continue;
    }

    if (QueryIsConcrete(context, req_self_facet, req_interface)) {
      // Failed to find a final witness for a concrete query. There won't be a
      // non-final witness, as any witness would have been treated as final.
      break;
    }

    // Proposal 2200 ("Use of dependent value is dependent"): impl lookup for a
    // template-dependent query is performed when the template is
    // instantiated, so the deferred `LookupImplWitness` is the witness even
    // when no candidate impl can be shown to apply in the definition.
    if (QueryNamesTemplateBinding(context, req_self_facet, req_interface)) {
      result_witness_ids.push_back(result_witness_id);
      continue;
    }

    // Did not find a final witness. If we find a non-final witness, then we use
    // the `LookupImplWitness` as our witness so that monomorphization can
    // produce a final witness later.
    if (!FindNonFinalWitness(context, loc_id, witness_sources, req_self_facet,
                             req_interface)) {
      // Only prove that Copy is available. Keep the outer LookupImplWitness
      // so a specific can select an impl of its own, even for an adapter of
      // a fixed concrete type.
      if (GetCoreInterface(context, req_interface.interface_id) !=
          SemIR::CoreInterface::Copy) {
        break;
      }
      auto adapted = GetExtendingCopyType(context, loc_id, req_self_facet);
      if (!adapted.has_value()) {
        break;
      }
      auto facet = GetInterfaceType(context, req_interface.interface_id,
                                    req_interface.specific_id);
      auto proof = LookupImplWitness(context, loc_id, adapted.AsConstantId(),
                                     facet.AsConstantId(), /*diagnose=*/false);
      if (proof.has_error_value() ||
          context.impl_lookup_stack().back().diagnosed_cycle) {
        proof_error = true;
        break;
      }
      if (!proof.has_value()) {
        break;
      }
      auto witnesses = context.inst_blocks().Get(proof.inst_block_id());
      CARBON_CHECK(witnesses.size() == 1);
      if (witnesses.front() == SemIR::ErrorInst::InstId) {
        proof_error = true;
        break;
      }
    }

    // Save the non-final witness, which will eventually resolve to a final
    // witness as specifics are applied to make the query more concrete.
    result_witness_ids.push_back(result_witness_id);
  }
  PopImplLookup(context);
  if (proof_error) {
    return SemIR::InstBlockIdOrError::MakeError();
  }

  // All interfaces in the query facet type must have been found to be available
  // through some impl, or directly on the value's facet type if
  // `query_self_const_id` is a facet value.
  if (result_witness_ids.size() != req_impls.size()) {
    return SemIR::InstBlockId::None;
  }

  // Verify all equivalent requirements in the query constraint are satisfied.
  // We apply the witnesses that we've found to those requirements in order to
  // compare them without causing redundant and cyclic impl lookups.
  //
  // Note that the `req_impls` have all had their IdentifiedWitnesses replaced
  // by real witnesses by this point.
  SubstMatchingWitnessesFromImplLookup subst_witnesses_callbacks(
      &context, req_impls, result_witness_ids);
  // A requirement with a side that is an error, such as one that reads an
  // erroneous witness, was already diagnosed, so it cannot be checked and is
  // not reported. The other requirements are still checked.
  bool requirement_error = false;
  for (auto equiv : required_identified.equivalents()) {
    auto lhs = equiv.lhs.SubstIdentifiedWitnesses(context, loc_id,
                                                  subst_witnesses_callbacks);
    auto rhs = equiv.rhs.SubstIdentifiedWitnesses(context, loc_id,
                                                  subst_witnesses_callbacks);
    if (lhs == SemIR::ErrorInst::ConstantId ||
        rhs == SemIR::ErrorInst::ConstantId) {
      requirement_error = true;
      continue;
    }
    if (lhs != rhs) {
      // TODO: Provide a diagnostic note and location for which rewrite
      // constraint was not satisfied, if a diagnostic is going to be
      // displayed for the LookupImplWitness() failure. This may require
      // plumbing through a callback that lets us add a Note to another
      // diagnostic.
      return SemIR::InstBlockId::None;
    }
  }
  for (auto rewrite : required_identified.rewrites()) {
    // Rewrites are treated as equivalent requirements in impl lookup.
    auto lhs = rewrite.lhs.SubstIdentifiedWitnesses(context, loc_id,
                                                    subst_witnesses_callbacks);
    auto rhs = rewrite.rhs.SubstIdentifiedWitnesses(context, loc_id,
                                                    subst_witnesses_callbacks);
    if (lhs == SemIR::ErrorInst::ConstantId ||
        rhs == SemIR::ErrorInst::ConstantId) {
      requirement_error = true;
      continue;
    }
    if (lhs != rhs) {
      // TODO: Provide a diagnostic note and location for which rewrite
      // constraint was not satisfied, if a diagnostic is going to be
      // displayed for the LookupImplWitness() failure. This may require
      // plumbing through a callback that lets us add a Note to another
      // diagnostic.
      return SemIR::InstBlockId::None;
    }
  }
  // TODO: Collect equality constraints into the IdentifiedFacetType. Then this
  // goes away.
  if (context.declared_facet_types()
          .Get(context.constant_values()
                   .GetInstAs<SemIR::FacetType>(query_facet_type_const_id)
                   .declared_facet_type_id)
          .other_requirements) {
    return SemIR::InstBlockId::None;
  }

  if (structural_error || requirement_error) {
    return SemIR::InstBlockIdOrError::MakeError();
  }
  return context.inst_blocks().AddCanonical(result_witness_ids);
}

auto GetCanonicalQuerySelfForLookupImplWitness(Context& context,
                                               SemIR::ConstantId self,
                                               SemIR::InstId* out_facet_value)
    -> SemIR::ConstantId {
  auto self_inst_id = context.constant_values().GetInstId(self);

  // If the monomorphized query self is a FacetValue, we may get a witness from
  // it under limited circumstances. If no final witness is found though, we
  // don't need to preserve it for future evaluations, so we strip it from the
  // LookupImplWitness instruction to reduce the number of distinct constant
  // values.
  if (auto facet_value =
          context.insts().TryGetAs<SemIR::FacetValue>(self_inst_id)) {
    if (out_facet_value) {
      *out_facet_value = self_inst_id;
    }
    self_inst_id = facet_value->type_inst_id;
  }

  // The self value is canonicalized in order to produce a canonical
  // LookupImplWitness instruction, avoiding multiple constant values for
  // `<facet value>` and `<facet value> as type`, which always have the same
  // lookup result.
  return GetCanonicalFacet(context.sem_ir(),
                           context.constant_values().Get(self_inst_id));
}

// Record the query which found a final impl witness. It's illegal to
// write a final impl afterward that would match the same query.
static auto PoisonImplLookupQuery(Context& context, SemIR::LocId loc_id,
                                  EvalImplLookupMode mode,
                                  SemIR::LookupImplWitness eval_query,
                                  SemIR::ConstantId witness_id,
                                  const SemIR::Impl& impl) -> void {
  if (mode == EvalImplLookupMode::RecheckPoisonedLookup) {
    return;
  }
  // If the impl was effectively final, then we don't need to poison here. A
  // change of query result will already be diagnosed at the point where the
  // new impl decl was written that changes the result.
  if (TreatImplAsFinal(context, impl)) {
    return;
  }
  context.poisoned_concrete_impl_lookup_queries().push_back(
      {.loc_id = loc_id, .query = eval_query, .witness_id = witness_id});
}

// Return whether the `FacetType` in `type_id` extends a single interface, and
// that it matches `specific_interface`.
static auto FacetTypeIsSingleInterface(
    Context& context, SemIR::TypeId type_id,
    SemIR::SpecificInterface specific_interface) -> bool {
  auto facet_type = context.types().GetAs<SemIR::FacetType>(type_id);
  const auto& declared_facet_type =
      context.declared_facet_types().Get(facet_type.declared_facet_type_id);
  if (auto single = declared_facet_type.TryAsSingleExtend()) {
    if (auto* si = std::get_if<SemIR::SpecificInterface>(&*single)) {
      return *si == specific_interface;
    }
  }
  return false;
}

// Repeat final lookup on the immediate adapted type. Monomorphization can
// start with an empty stack and cannot identify facets as checked lookup does.
// NOLINTNEXTLINE(misc-no-recursion)
static auto LookupFinalAdaptedCopy(Context& context, SemIR::LocId loc_id,
                                   SemIR::LookupImplWitness query,
                                   SemIR::SpecificInterface copy,
                                   SemIR::TypeId adapted) -> SemIR::InstId {
  if (adapted == SemIR::ErrorInst::TypeId) {
    return SemIR::ErrorInst::InstId;
  }
  auto facet_value = SemIR::InstId::None;
  auto self = GetCanonicalQuerySelfForLookupImplWitness(
      context, adapted.AsConstantId(), &facet_value);
  auto facet = GetInterfaceType(context, copy.interface_id, copy.specific_id);
  if (!TryPushImplLookup(context, loc_id, self, facet.AsConstantId())) {
    return SemIR::ErrorInst::InstId;
  }
  query.query_self_inst_id = context.constant_values().GetInstId(self);
  auto result = EvalLookupSingleFinalWitness(
      context, loc_id, query, facet_value, EvalImplLookupMode::Normal);
  if (PopImplLookup(context) || result == SemIR::ErrorInst::ConstantId) {
    return SemIR::ErrorInst::InstId;
  }
  if (!result.has_value()) {
    return SemIR::InstId::None;
  }
  // An ImplSelfWitness during an impl declaration has no method to bind yet.
  auto id = context.constant_values().GetInstId(result);
  if (!context.insts().IsOneOf<SemIR::ImplWitness, SemIR::CustomWitness>(id)) {
    return SemIR::InstId::None;
  }
  return id;
}

// Recursion through extending adapters is guarded by TryPushImplLookup.
// NOLINTNEXTLINE(misc-no-recursion)
auto EvalLookupSingleFinalWitness(Context& context, SemIR::LocId loc_id,
                                  SemIR::LookupImplWitness eval_query,
                                  SemIR::InstId self_facet_value_inst_id,
                                  EvalImplLookupMode mode)
    -> SemIR::ConstantId {
  // As in `LookupImplWitness`.
  Diagnostics::UntrapScope untrap(&context.emitter());

  auto query_specific_interface =
      context.specific_interfaces().Get(eval_query.query_specific_interface_id);

  // Ensure specifics don't substitute in weird things for the query self.
  CARBON_CHECK(context.types().Is<SemIR::FacetType>(
      context.insts().Get(eval_query.query_self_inst_id).type_id()));
  SemIR::ConstantId query_self_const_id =
      context.constant_values().Get(eval_query.query_self_inst_id);

  // If the lookup is due to `.Self` substitution while identifying a facet
  // type, the witness is preserved as an IdentifiedWitness for the caller to
  // decide what to do with.
  if (context.eval_impl_lookup_to_identified_witness()) {
    return EvalOrAddInst<SemIR::IdentifiedWitness>(
        context, loc_id,
        {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
         .query_self_inst_id = eval_query.query_self_inst_id,
         .query_specific_interface_id =
             eval_query.query_specific_interface_id});
  }
  // If the lookup comes from inside an impl decl and is for that impl, get a
  // witness for that impl even though it does not yet exist.
  if (!context.declaring_impl_decls().empty()) {
    const auto& declaring = context.declaring_impl_decls().Peek();
    if (query_self_const_id == declaring.self_id ||
        IsPeriodSelf(context.sem_ir(), eval_query.query_self_inst_id)) {
      if (query_specific_interface == declaring.specific_interface) {
        return EvalOrAddInst<SemIR::ImplSelfWitness>(
            context, loc_id,
            {.type_id =
                 GetSingletonType(context, SemIR::WitnessType::TypeInstId),
             .period_self = eval_query.query_self_inst_id,
             .specific_interface_id = eval_query.query_specific_interface_id});
      }
    }
  }

  // If the query self is monomorphized as a FacetValue, we can't use its
  // witnesses in general, since we are not allowed to identify facet types in
  // monomorphization. And we need to identify it to know which witness is for
  // which interface.
  //
  // However, if the facet type has only a single interface and it matches the
  // query, then we can use the witness, since there is only one.
  //
  // This looks like an optimization, but it's done to prefer the FacetValue's
  // witness over the cached value for monomorphizations of `Self` inside an
  // `impl` definition. If a final witness was previously found for the same
  // type as the monomorphized `Self`, the cache would reuse it. But associated
  // constants may differ in that witness from the current `impl`'s witness
  // which leads to inconsistency within the impl definition.
  //
  // By preferring the impl's FacetValue, the `impl` remains self-consistent
  // even if it's ultimately not valid due to a conflict. When a conflict with
  // another `impl` does exist, a poisoning error will occur showing the two
  // `impl`s are in disagreement for a concrete value, as the poisoning lookup
  // does not preserve the FacetValue.
  if (auto facet_value = context.insts().TryGetAsIfValid<SemIR::FacetValue>(
          self_facet_value_inst_id)) {
    if (FacetTypeIsSingleInterface(context, facet_value->type_id,
                                   query_specific_interface)) {
      auto witnesses =
          context.inst_blocks().Get(facet_value->witnesses_block_id);
      CARBON_CHECK(witnesses.size() == 1);
      auto witness_inst_id = witnesses.front();
      // Only use the witness in monomoprhization if it's a final witness.
      if (IsFinalWitness(context, witness_inst_id)) {
        return context.constant_values().Get(witness_inst_id);
      }
    }
  }

  // Check to see if this result is in the cache. But skip the cache if we're
  // re-checking a poisoned result and need to redo the lookup.
  auto impl_lookup_cache_key = Context::ImplLookupCacheKey{
      query_self_const_id, eval_query.query_specific_interface_id};
  if (mode != EvalImplLookupMode::RecheckPoisonedLookup) {
    if (auto result =
            context.impl_lookup_cache().Lookup(impl_lookup_cache_key)) {
      return result.value();
    }
  }

  bool query_is_concrete =
      QueryIsConcrete(context, query_self_const_id, query_specific_interface);
  if (!query_is_concrete && context.impl_lookup_no_symbolic_final_lookups()) {
    return SemIR::ConstantId::None;
  }
  // Proposal 2200: impl lookup for a template-dependent query is performed
  // when the template is instantiated; no impl is selected in the definition,
  // not even a final one whose requirements could be proven only then.
  if (QueryNamesTemplateBinding(context, query_self_const_id,
                                query_specific_interface)) {
    return SemIR::ConstantId::None;
  }

  auto query_type_structure = BuildTypeStructure(
      context, context.constant_values().GetInstId(query_self_const_id),
      query_specific_interface);
  if (!query_type_structure) {
    // TODO: We should return an error here; an error was found in the type
    // structure.
    return SemIR::ConstantId::None;
  }

  // We only want to return final witneses in monomorphization. If the query is
  // concrete, we can find all impls, otherwise we want only (effectively) final
  // impls.
  auto candidates = CollectCandidateImplsForQuery(
      context, /*final_only=*/!query_is_concrete, query_self_const_id,
      *query_type_structure, query_specific_interface);

  struct LookupResult {
    SemIR::ConstantId witness_id = SemIR::ConstantId::None;
    // Holds a pointer into `candidates`.
    const TypeStructure* impl_type_structure = nullptr;
    SemIR::LocId impl_loc_id = SemIR::LocId::None;
  };

  LookupResult lookup_result;

  auto core_interface =
      GetCoreInterface(context, query_specific_interface.interface_id);

  // Consider a custom witness for core interfaces.
  // TODO: This needs to expand to more interfaces, and we might want to have
  // that dispatch in custom_witness.cpp instead of here.
  //
  // A fallback custom witness (`IsFallbackCustomWitness`) is the least specific
  // candidate, and is considered only after the candidate `impl`s.
  bool is_fallback_custom_witness =
      IsFallbackCustomWitness(context, core_interface, query_self_const_id);
  auto try_custom_witness = [&]() -> bool {
    auto witness_inst_id =
        LookupCustomWitness(context, loc_id, core_interface,
                            query_self_const_id, query_specific_interface,
                            /*build_witness=*/true);
    if (!witness_inst_id || !witness_inst_id->has_value()) {
      return false;
    }
    lookup_result = {.witness_id =
                         context.constant_values().Get(*witness_inst_id)};
    return true;
  };
  bool used_custom_witness =
      !is_fallback_custom_witness && try_custom_witness();

  // A C++ candidate is preferred over any `impl` found in Carbon, so look for
  // it before the Carbon candidates. Deducing a Carbon candidate that would
  // lose can instantiate C++ code, and so fail where the C++ candidate is
  // fine.
  //
  // TODO: Infer a C++ type structure and prefer a Carbon `impl` with a
  // stricter one, as `LookupCppImpl` notes.
  bool used_cpp_candidate = false;
  if (query_is_concrete && candidates.consider_cpp_candidates &&
      core_interface != SemIR::CoreInterface::Unknown) {
    auto cpp_witness_id =
        LookupCppImpl(context, loc_id, core_interface, query_self_const_id,
                      query_specific_interface,
                      /*best_impl_type_structure=*/nullptr,
                      /*best_impl_loc_id=*/SemIR::LocId::None);
    if (cpp_witness_id.has_value()) {
      lookup_result = {.witness_id =
                           context.constant_values().Get(cpp_witness_id)};
      used_cpp_candidate = true;
    }
  }

  // Only consider candidates when a custom witness didn't apply.
  if (!used_custom_witness && !used_cpp_candidate) {
    for (const auto& candidate : candidates.impls) {
      auto impl_id = candidate.impl_id;
      const auto& impl = *candidate.impl;

      // In monomorphization, while resolving a specific, there may be no stack
      // yet as this may be the first lookup. If further lookups are started as
      // a result in deduce, they will build the stack.
      if (!context.impl_lookup_stack().empty()) {
        if (!CheckImplLookupTermination(context, loc_id, impl_id, impl,
                                        query_self_const_id,
                                        query_specific_interface)) {
          continue;
        }
      }

      auto witness_id = TryGetSpecificWitnessIdForImpl(
          context, loc_id, query_self_const_id, query_specific_interface,
          impl_id, impl);
      if (witness_id.has_value()) {
        PoisonImplLookupQuery(context, loc_id, mode, eval_query, witness_id,
                              impl);
        lookup_result = {.witness_id = witness_id,
                         .impl_type_structure = &candidate.type_structure,
                         .impl_loc_id = SemIR::LocId(impl.definition_id)};
        break;
      }
    }
    // An `impl` declared later that matches the query would be more specific
    // than the fallback witness, and would change this result, so the query
    // is poisoned.
    bool used_fallback_custom_witness = is_fallback_custom_witness &&
                                        !lookup_result.witness_id.has_value() &&
                                        try_custom_witness();
    if (used_fallback_custom_witness && query_is_concrete &&
        mode != EvalImplLookupMode::RecheckPoisonedLookup) {
      context.poisoned_concrete_impl_lookup_queries().push_back(
          {.loc_id = loc_id,
           .query = eval_query,
           .witness_id = lookup_result.witness_id});
    }
  }

  // Look through an extending adapter only after ordinary lookup has failed.
  // Rechecking the direct miss below must consider only direct candidates.
  if (core_interface == SemIR::CoreInterface::Copy && query_is_concrete &&
      mode == EvalImplLookupMode::Normal &&
      !lookup_result.witness_id.has_value()) {
    auto adapted = GetExtendingCopyType(context, loc_id, query_self_const_id);
    if (!adapted.has_value()) {
      return SemIR::ConstantId::None;
    }
    auto inner = LookupFinalAdaptedCopy(context, loc_id, eval_query,
                                        query_specific_interface, adapted);
    if (inner == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::ConstantId;
    }
    if (!inner.has_value()) {
      return SemIR::ConstantId::None;
    }
    auto self_type_id =
        GetFacetAccessType(context, eval_query.query_self_inst_id);
    if (!TryToCompleteType(context, self_type_id, loc_id)) {
      return SemIR::ConstantId::None;
    }
    // Resolving a specific or completing the class can repeat this query.
    if (auto result =
            context.impl_lookup_cache().Lookup(impl_lookup_cache_key)) {
      return result.value();
    }
    auto witness_id =
        BuildExtendingCopyWitness(context, loc_id, query_self_const_id,
                                  query_specific_interface, adapted, inner);
    if (!witness_id.has_value() || witness_id == SemIR::ErrorInst::InstId) {
      return SemIR::ErrorInst::ConstantId;
    }
    lookup_result.witness_id = context.constant_values().Get(witness_id);
    context.poisoned_concrete_impl_lookup_queries().push_back(
        {.loc_id = loc_id,
         .query = eval_query,
         .witness_id = SemIR::ConstantId::None});
  }

  if (mode != EvalImplLookupMode::RecheckPoisonedLookup &&
      lookup_result.witness_id.has_value()) {
    context.impl_lookup_cache().Insert(impl_lookup_cache_key,
                                       lookup_result.witness_id);
  }
  return lookup_result.witness_id;
}

auto MakeWitnessesForPeriodSelfTypeWithoutLookup(Context& context,
                                                 SemIR::LocId loc_id,
                                                 SemIR::ConstantId facet_value,
                                                 SemIR::ConstantId period_self)
    -> SemIR::InstBlockIdOrError {
  auto period_self_type_id =
      context.constant_values().GetInst(period_self).type_id();

  // The facet type of `.Self` may refer to generic interfaces that use `.Self`
  // in their arguments, and replacing `.Self` with `facet_value` can fail with
  // a monomorphization error, which is diagnosed where it happens. The
  // diagnoser is for a named constraint in the facet type that isn't complete.
  auto identified_period_self_type_id = RequireIdentifiedFacetType(
      context, loc_id, facet_value, period_self_type_id, [&] {
        CARBON_DIAGNOSTIC(PeriodSelfUnidentifiedFacetType, Error,
                          "facet type {0} of `.Self` cannot be identified",
                          SemIR::TypeId);
        return context.emitter().Build(loc_id, PeriodSelfUnidentifiedFacetType,
                                       period_self_type_id);
      });
  if (!identified_period_self_type_id.has_value()) {
    return SemIR::InstBlockIdOrError::MakeError();
  }
  const auto& identified_period_self_type =
      context.identified_facet_types().Get(identified_period_self_type_id);
  auto required_impls = identified_period_self_type.required_impls();
  llvm::SmallVector<SemIR::InstId> witness_ids;
  witness_ids.reserve(required_impls.size());
  for (auto req_impl : required_impls) {
    auto req_self_facet =
        req_impl.self_facet.EvaluateIdentifiedWitnesses(context, loc_id);
    auto req_interface =
        req_impl.interface.EvaluateIdentifiedWitnesses(context, loc_id);
    auto witness_const_id = EvalOrAddInst<SemIR::LookupImplWitness>(
        context, loc_id,
        {.type_id = GetSingletonType(context, SemIR::WitnessType::TypeInstId),
         .query_self_inst_id =
             context.constant_values().GetInstId(req_self_facet),
         .query_specific_interface_id =
             context.specific_interfaces().Add(req_interface)});
    witness_ids.push_back(
        context.constant_values().GetInstId(witness_const_id));
  }
  return context.inst_blocks().AddCanonical(witness_ids);
}

auto LookupMatchesImpl(Context& context, SemIR::LocId loc_id,
                       SemIR::ConstantId query_self_const_id,
                       SemIR::SpecificInterface query_specific_interface,
                       SemIR::ImplId target_impl_id) -> bool {
  if (query_self_const_id == SemIR::ErrorInst::ConstantId) {
    return false;
  }
  auto witness_id = TryGetSpecificWitnessIdForImpl(
      context, loc_id, query_self_const_id, query_specific_interface,
      target_impl_id, context.impls().Get(target_impl_id));
  // TODO: If this fails, it would be because there is an error in the specific
  // interface. Should we check for that and return false?
  CARBON_CHECK(witness_id != SemIR::ErrorInst::ConstantId,
               "error in lookup specific interface");
  return witness_id.has_value();
}

}  // namespace Carbon::Check
