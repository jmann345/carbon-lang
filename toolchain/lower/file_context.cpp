// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/file_context.h"

#include <algorithm>
#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <utility>

#include "clang/AST/ASTContext.h"
#include "clang/AST/BaseSubobject.h"
#include "clang/AST/CanonicalType.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/Expr.h"
#include "clang/AST/Mangle.h"
#include "clang/CodeGen/CGFunctionInfo.h"
#include "clang/CodeGen/CodeGenABITypes.h"
#include "clang/CodeGen/ModuleBuilder.h"
#include "common/check.h"
#include "common/pretty_stack_trace_function.h"
#include "common/raw_string_ostream.h"
#include "common/set.h"
#include "common/vlog.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"
#include "llvm/IR/Attributes.h"
#include "llvm/IR/DataLayout.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Intrinsics.h"
#include "llvm/Linker/Linker.h"
#include "llvm/TargetParser/Triple.h"
#include "llvm/Transforms/Utils/BasicBlockUtils.h"
#include "toolchain/base/kind_switch.h"
#include "toolchain/diagnostics/renderer.h"
#include "toolchain/lower/clang_global_decl.h"
#include "toolchain/lower/constant.h"
#include "toolchain/lower/function_context.h"
#include "toolchain/lower/options.h"
#include "toolchain/lower/specific_coalescer.h"
#include "toolchain/sem_ir/absolute_node_ref.h"
#include "toolchain/sem_ir/clang_decl.h"
#include "toolchain/sem_ir/class.h"
#include "toolchain/sem_ir/cpp_file.h"
#include "toolchain/sem_ir/diagnostic_loc_converter.h"
#include "toolchain/sem_ir/entry_point.h"
#include "toolchain/sem_ir/expr_info.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/generic.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst.h"
#include "toolchain/sem_ir/inst_categories.h"
#include "toolchain/sem_ir/inst_kind.h"
#include "toolchain/sem_ir/mangler.h"
#include "toolchain/sem_ir/pattern.h"
#include "toolchain/sem_ir/stringify.h"
#include "toolchain/sem_ir/thunk.h"
#include "toolchain/sem_ir/type_info.h"
#include "toolchain/sem_ir/typed_insts.h"

namespace Carbon::Lower {

FileContext::FileContext(Context& context, const SemIR::File& sem_ir,
                         const SemIR::InstNamer* inst_namer,
                         llvm::raw_ostream* vlog_stream)
    : context_(&context),
      sem_ir_(&sem_ir),
      inst_namer_(inst_namer),
      vlog_stream_(vlog_stream),
      functions_(LoweredFunctionStore::MakeForOverwrite(sem_ir.functions())),
      specific_functions_(sem_ir.specifics(), std::nullopt),
      types_(LoweredTypeStore::MakeWithExplicitSize(
          sem_ir.constant_values().ConcreteStoreSize(),
          sem_ir.constant_values().GetTypeIdTag(), {nullptr, nullptr})),
      constants_(LoweredConstantStore::MakeWithExplicitSize(
          sem_ir.insts().size(), sem_ir.insts().GetIdTag(), nullptr)),
      lowered_specifics_(sem_ir.generics(),
                         llvm::SmallVector<SemIR::SpecificId>()),
      coalescer_(vlog_stream_, sem_ir.specifics()),
      vtables_(sem_ir.vtables(), nullptr),
      specific_vtables_(sem_ir.specifics(), nullptr),
      mangler_(sem_ir, context.total_ir_count(),
               context.mangle_string_fingerprint()) {
  CARBON_CHECK(!sem_ir.has_errors(),
               "Generating LLVM IR from invalid SemIR::File is unsupported.");
}

// Returns the declaration that Clang has for `function` if it is a C++ function
// or a thunk for one, which Clang declares, or nullptr otherwise.
static auto GetCppFunctionDecl(const SemIR::File& sem_ir,
                               const SemIR::Function& function)
    -> const SemIR::ClangDecl* {
  // The global constructor has no declaration.
  if (!function.first_decl_id().has_value()) {
    return nullptr;
  }
  const auto* clang_decl =
      sem_ir.clang_decls().Lookup(function.first_decl_id());
  bool is_cpp =
      clang_decl && (clang_decl->is_imported ||
                     function.special_function_kind ==
                         SemIR::Function::SpecialFunctionKind::CppThunk);
  return is_cpp ? clang_decl : nullptr;
}

// TODO: Move this to lower.cpp.
auto FileContext::PrepareToLower() -> void {
  // The C++ entries have to exist before a vtable refers to them.
  if (OwnsCppCodeGenerator()) {
    DeclareCppVtableEntries();
  }

  // Lower all types that were required to be complete.
  for (auto type_id : sem_ir_->types().complete_types()) {
    if (type_id.index >= 0) {
      types_.Set(type_id,
                 BuildType(*this, sem_ir_->types().GetTypeInstId(type_id)));
    }
  }

  // Lower function declarations.
  for (auto [id, function] : sem_ir_->functions().enumerate()) {
    if (id == sem_ir().global_ctor_id()) {
      // The global constructor is only lowered when we generate its definition.
      // LLVM doesn't allow an internal linkage function to be undefined.
      continue;
    }
    if (function.evaluation_mode == SemIR::Function::EvaluationMode::MustEval) {
      // musteval functions are never lowered.
      continue;
    }
    if (!OwnsCppCodeGenerator() && GetCppFunctionDecl(sem_ir(), function)) {
      // This is declared when it is called.
      continue;
    }
    functions_.Set(id, BuildFunctionDecl(id));
  }

  // Lower vtable declarations. The vtables that aren't owned by the file that
  // defines the class are built when they are used, and so are those that only
  // Clang can declare, from the C++ AST of another file.
  for (const auto& [id, vtable] : sem_ir_->vtables().enumerate()) {
    if (!IsCppVtableOfOtherFile(vtable) &&
        GetVtableLinkage(vtable) == llvm::GlobalValue::ExternalLinkage) {
      vtables_.Set(id, BuildVtableDecl(vtable, SemIR::SpecificId::None));
    }
  }

  // Lower constants.
  LowerConstants(*this, constants_);
}

// TODO: Move this to lower.cpp.
auto FileContext::LowerDefinitions() -> void {
  // Lower the vtable definitions that this file owns: those of the classes that
  // it defines.
  for (const auto& [id, vtable] : sem_ir_->vtables().enumerate()) {
    const auto& class_info = sem_ir().classes().Get(vtable.class_id);
    if (vtable.carbon_native_vtable &&
        GetVtableLinkage(vtable) == llvm::GlobalValue::ExternalLinkage &&
        !sem_ir()
             .insts()
             .GetImportSource(class_info.definition_id)
             .has_value()) {
      BuildVtableDefinition(vtable, SemIR::SpecificId::None,
                            cast<llvm::GlobalVariable>(vtables_.Get(id)));
    }
  }

  // Lower global variable definitions.
  // TODO: Storing both a `constants_` array and a separate `global_variables_`
  // map is redundant.
  LowerGlobalVariables(sem_ir().top_inst_block_id());

  // Lower static class variable definitions.
  for (const auto& class_info : sem_ir().classes().values()) {
    auto inst_block_id = class_info.body_block_id;
    if (inst_block_id.has_value()) {
      LowerGlobalVariables(inst_block_id);
    }
  }

  // Lower any additional global variables defined outside of the top block.
  LowerGlobalVariables(SemIR::InstBlockId::ExtraGlobalVariables);
  InitializeDefaultValueVariables();

  // Lower function definitions.
  for (auto [id, fn_info] : sem_ir_->functions().enumerate()) {
    // If we created a declaration and the function definition is needed but not
    // imported, build a definition.
    if (functions_.Get(id) && fn_info.definition_id.has_value() &&
        fn_info.special_function_kind !=
            SemIR::Function::SpecialFunctionKind::CppFunctionPointerThunk &&
        !sem_ir().insts().GetImportSource(fn_info.definition_id).has_value()) {
      BuildFunctionDefinition(id);
    }
  }

  // Build `__global_init`, which initializes global variables.
  if (auto global_ctor_id = sem_ir().global_ctor_id();
      global_ctor_id.has_value()) {
    // This is basically an inlined and specialized version of
    // `BuildFunctionDecl` because global_ctor is a bit special (it has no
    // declarations, for one thing).
    // TODO: Consider making the global ctor not a function at all, but a
    // special block.
    auto function_type_info = BuildFunctionTypeInfo(
        {{this, global_ctor_id, SemIR::SpecificId::None}});
    std::string mangled_name = "_C__global_init.";
    auto package_id = sem_ir().package_id();
    if (auto ident_id = package_id.AsIdentifierId(); ident_id.has_value()) {
      mangled_name += sem_ir().identifiers().Get(ident_id);
    } else {
      mangled_name += package_id.AsSpecialName();
    }

    auto* llvm_function = llvm_module().getFunction(mangled_name);

    if (!llvm_function) {
      llvm_function = llvm::Function::Create(function_type_info.type,
                                             llvm::Function::InternalLinkage,
                                             mangled_name, llvm_module());
      CARBON_CHECK(llvm_function->getName() == mangled_name,
                   "Mangled name collision: {0}", mangled_name);
    }
    FunctionInfo function_info = {
        .type = function_type_info.type,
        .di_type = function_type_info.di_type,
        .lowered_param_indices =
            std::move(function_type_info.lowered_param_indices),
        .unused_param_indices =
            std::move(function_type_info.unused_param_indices),
        .llvm_function = llvm_function,
        .return_kind = function_type_info.return_kind,
        .inexact = function_type_info.inexact};
    functions_.Set(global_ctor_id, function_info);

    const auto& global_ctor = sem_ir().functions().Get(global_ctor_id);
    BuildFunctionBody(global_ctor_id, SemIR::SpecificId::None, global_ctor,
                      *this, global_ctor);
    context().SetGlobalInit(llvm_function);
  }
}

auto FileContext::Finalize() -> bool {
  // TODO: This is an ugly way to check if we're supposed to finalize this code
  // generator. Context::Finalize should finalize its own code generator, but
  // doesn't have a reference to its `ASTContext`.
  if (OwnsCppCodeGenerator()) {
    // Clang code generation should not actually modify the AST, but isn't
    // const-correct.
    auto* generator = cpp_file()->code_generator();
    generator->HandleTranslationUnit(
        const_cast<clang::ASTContext&>(cpp_file()->ast_context()));
    // A code generation error deletes the module and invalidates all
    // pointers into it, including those used by the coalescer below.
    if (!generator->GetModule()) {
      return false;
    }
    ExportAddressedCppMethods();
  }

  // Find equivalent specifics (from the same generic), replace all uses and
  // remove duplicately lowered function definitions.
  coalescer_.CoalesceEquivalentSpecifics(lowered_specifics_,
                                         specific_functions_);
  return true;
}

// The suffix of the symbol for the function that a C++ pointer to a Carbon
// method points to.
static constexpr llvm::StringLiteral CppMethodSuffix = ".carbon_method";

auto FileContext::GetCppAddrOfFunction(SemIR::CppAddrOfFunction inst)
    -> llvm::Constant* {
  auto* pointer_type = dyn_cast<llvm::StructType>(GetType(inst.type_id));
  if (!pointer_type) {
    return GetFunction(inst.function_id);
  }

  // C++ calls a method with its own calling convention, and takes a pointer
  // that holds an odd address for one to a virtual function. So the pointer
  // holds the address of the function that Clang makes for the method.
  const auto* clang_decl = sem_ir().clang_decls().Lookup(
      sem_ir().functions().Get(inst.function_id).first_decl_id());
  CARBON_CHECK(clang_decl, "Missing C++ declaration for {0}", inst);
  auto* clang_method = clang_decl->decl()->getAsFunction();
  llvm::Constant* method = nullptr;
  if (OwnsCppCodeGenerator()) {
    method = HandleReferencedCppFunction(clang_method);
    addressed_cpp_methods_.push_back(method);
  } else {
    // This lowers a constant of another file, which defines the function.
    RawStringOstream name;
    cpp_file()->mangle_context().mangleName(CreateGlobalDecl(clang_method),
                                            name);
    name << CppMethodSuffix;
    auto* type = llvm::FunctionType::get(llvm::Type::getVoidTy(llvm_context()),
                                         /*isVarArg=*/false);
    method = cast<llvm::Constant>(
        llvm_module().getOrInsertFunction(name.TakeStr(), type).getCallee());
  }

  // The class of the pointer is the class of the method, so the rest of the
  // pointer, which adjusts `this`, is zero.
  llvm::SmallVector<llvm::Constant*> parts;
  for (auto* type : pointer_type->elements()) {
    parts.push_back(parts.empty()
                        ? llvm::ConstantExpr::getPtrToInt(method, type)
                        : llvm::Constant::getNullValue(type));
  }
  return llvm::ConstantStruct::get(pointer_type, parts);
}

auto FileContext::ExportAddressedCppMethods() -> void {
  for (llvm::Value* value : addressed_cpp_methods_) {
    auto* method = llvm::dyn_cast_or_null<llvm::Function>(value);
    if (!method || !method->hasInternalLinkage()) {
      // The method is in the list twice.
      continue;
    }
    std::string name = (method->getName() + CppMethodSuffix).str();
    if (auto* declaration = llvm_module().getFunction(name)) {
      declaration->replaceAllUsesWith(method);
      declaration->eraseFromParent();
    }
    method->setName(name);
    method->setLinkage(llvm::GlobalValue::WeakODRLinkage);
    method->setDSOLocal(false);
  }
}

auto FileContext::GetConstant(SemIR::ConstantId const_id,
                              SemIR::InstId use_inst_id) -> llvm::Value* {
  auto const_inst_id = sem_ir().constant_values().GetInstId(const_id);
  auto* const_value = constants_.Get(const_inst_id);
  if (!const_value) {
    if (auto vtable_ptr =
            sem_ir().insts().TryGetAs<SemIR::VtablePtr>(const_inst_id)) {
      // `LowerConstants` leaves out the C++ vtables of other files.
      return GetVtable(vtable_ptr->vtable_id, vtable_ptr->specific_id);
    }
    // If only the file of the constant has C++, the address of a C++ variable
    // has no value here, and neither has a tuple or struct that holds it.
    CARBON_CHECK(!cpp_file() || context().cpp_code_generator() ||
                     !(SemIR::IsRefCategory(
                           SemIR::GetExprCategory(sem_ir(), const_inst_id)) ||
                       sem_ir()
                           .insts()
                           .IsOneOf<SemIR::AddrOf, SemIR::StructValue,
                                    SemIR::TupleValue>(const_inst_id)),
                 "Using constant {0} that has no value in this file",
                 sem_ir().insts().Get(const_inst_id));
  }

  // For value expressions and initializing expressions, the value produced by
  // a constant instruction is a value representation of the constant. For
  // initializing expressions, `FinishInit` will perform a copy if needed.
  switch (auto cat = SemIR::GetExprCategory(sem_ir(), const_inst_id)) {
    case SemIR::ExprCategory::Value:
    case SemIR::ExprCategory::ReprInitializing:
    case SemIR::ExprCategory::InPlaceInitializing:
      break;

    case SemIR::ExprCategory::DurableRef:
    case SemIR::ExprCategory::EphemeralRef:
      // Constant reference expressions lower to an address.
      return const_value;

    case SemIR::ExprCategory::NotExpr:
    case SemIR::ExprCategory::Error:
    case SemIR::ExprCategory::Pattern:
    case SemIR::ExprCategory::Mixed:
    case SemIR::ExprCategory::RefTagged:
    case SemIR::ExprCategory::Dependent:
      CARBON_FATAL("Unexpected category {0} for lowered constant {1}", cat,
                   sem_ir().insts().Get(const_inst_id));
  };

  auto value_rep = SemIR::ValueRepr::ForType(
      sem_ir(), sem_ir().insts().Get(const_inst_id).type_id());
  if (value_rep.kind == SemIR::ValueRepr::Pointer) {
    // The value representation is a pointer. Find and reuse an existing
    // variable holding the value, or generate one below.
    if (auto result = global_variables().Lookup(const_inst_id)) {
      return result.value();
    }
  }
  if (value_rep.aggregate_kind == SemIR::ValueRepr::ValueAggregate &&
      const_value) {
    // The value representation is elementwise and is not the object
    // representation that `const_value` holds.
    if (auto* elementwise =
            GetElementwiseConstantValueRepr(const_inst_id, use_inst_id)) {
      return elementwise;
    }
  }
  if (value_rep.kind != SemIR::ValueRepr::Pointer) {
    return const_value;
  }
  return GetOrCreateConstantGlobal(const_inst_id, value_rep, const_value,
                                   use_inst_id);
}

// The global variable that `GetConstant` makes for a constant whose value
// representation is a pointer, split out so that
// `GetElementwiseConstantValueRepr` makes the same globals for the elements.
auto FileContext::GetOrCreateConstantGlobal(SemIR::InstId const_inst_id,
                                            SemIR::ValueRepr value_rep,
                                            llvm::Constant* value,
                                            SemIR::InstId use_inst_id)
    -> llvm::GlobalVariable* {
  if (auto result = global_variables().Lookup(const_inst_id)) {
    return result.value();
  }

  CARBON_CHECK(value, "Using constant {0} that has no value in this file",
               sem_ir().insts().Get(const_inst_id));

  // Include both the name of the constant, if any, and the point of use in
  // the name of the variable.
  llvm::StringRef const_name;
  llvm::StringRef use_name;
  if (inst_namer_) {
    const_name = inst_namer_->GetUnscopedNameFor(const_inst_id);
    if (use_inst_id.has_value()) {
      use_name = inst_namer_->GetUnscopedNameFor(use_inst_id);
    }
  }

  // We always need to give the global a name even if the instruction namer
  // doesn't have one to use.
  if (const_name.empty()) {
    const_name = "const";
  }
  if (use_name.empty()) {
    use_name = "anon";
  }
  llvm::StringRef sep = (use_name[0] == '.') ? "" : ".";

  auto storage_type_id = sem_ir().GetPointeeType(value_rep.type_id);
  auto* global_variable = new llvm::GlobalVariable(
      llvm_module(), GetType(storage_type_id), /*isConstant=*/true,
      llvm::GlobalVariable::InternalLinkage, value,
      const_name + sep + use_name);
  EnsureGlobalAlignment(global_variable, storage_type_id);

  global_variables_.Insert(const_inst_id, global_variable);
  return global_variable;
}

// Builds the value representation of the constant tuple, struct or pack value
// `const_inst_id` whose value representation holds its elements' value
// representations (`ValueRepr::ValueAggregate`), such as `((1, 2), 3)`, whose
// value holds the address of the value of `(1, 2)` where its object holds
// `(1, 2)` itself, from the elements' constants: the value itself, or the
// address of a global that holds it if the value representation is a pointer.
// An element of the same kind is built first, by a worklist rather than by
// recursion. Returns nullptr if the constant is not such a value.
auto FileContext::GetElementwiseConstantValueRepr(SemIR::InstId const_inst_id,
                                                  SemIR::InstId use_inst_id)
    -> llvm::Value* {
  struct Aggregate {
    llvm::ArrayRef<SemIR::InstId> elements;
    SemIR::ValueRepr value_rep;
    // A struct type, or, for a pack of one type, an array type.
    llvm::Type* llvm_type;
  };
  // Returns the elements of `inst_id` if it is a lowered constant tuple,
  // struct or pack value whose value representation is elementwise.
  auto get_aggregate = [&](SemIR::InstId inst_id) -> std::optional<Aggregate> {
    auto inst = sem_ir().insts().Get(inst_id);
    auto value_rep = SemIR::ValueRepr::ForType(sem_ir(), inst.type_id());
    if (value_rep.aggregate_kind != SemIR::ValueRepr::ValueAggregate ||
        !constants_.Get(inst_id)) {
      return std::nullopt;
    }
    SemIR::InstBlockId elements_id = SemIR::InstBlockId::None;
    if (auto tuple = inst.TryAs<SemIR::TupleValue>()) {
      elements_id = tuple->elements_id;
    } else if (auto struct_value = inst.TryAs<SemIR::StructValue>()) {
      elements_id = struct_value->elements_id;
    } else if (auto pack = inst.TryAs<SemIR::PackValue>()) {
      // A constant pack of values, which `EmitAsConstant` lays out as its pack
      // type, a pack of the elements' objects, while its value is a pack of
      // their value representations.
      elements_id = pack->elements_id;
    } else {
      return std::nullopt;
    }
    auto repr_type_id = value_rep.kind == SemIR::ValueRepr::Pointer
                            ? sem_ir().GetPointeeType(value_rep.type_id)
                            : value_rep.type_id;
    auto* llvm_type = GetType(repr_type_id);
    if (!isa<llvm::StructType, llvm::ArrayType>(llvm_type)) {
      return std::nullopt;
    }
    return Aggregate{.elements = sem_ir().inst_blocks().Get(elements_id),
                     .value_rep = value_rep,
                     .llvm_type = llvm_type};
  };
  auto get_element_inst_id = [&](SemIR::InstId element_id) {
    return sem_ir().constant_values().GetInstId(
        sem_ir().constant_values().Get(element_id));
  };

  if (!get_aggregate(const_inst_id)) {
    return nullptr;
  }
  // Each aggregate is popped once to push its elements of the same kind that
  // are not built yet, and again, after them, to be built.
  struct Pending {
    SemIR::InstId inst_id;
    bool elements_pushed;
  };
  llvm::SmallVector<Pending> worklist = {
      {.inst_id = const_inst_id, .elements_pushed = false}};
  // The value representations of the elements built so far.
  Map<SemIR::InstId, llvm::Value*> built;
  while (true) {
    auto [inst_id, elements_pushed] = worklist.back();
    auto aggregate = *get_aggregate(inst_id);
    if (!elements_pushed) {
      worklist.back().elements_pushed = true;
      for (auto element_id : aggregate.elements) {
        auto element_inst_id = get_element_inst_id(element_id);
        if (get_aggregate(element_inst_id) &&
            !built.Contains(element_inst_id) &&
            !global_variables().Lookup(element_inst_id)) {
          worklist.push_back(
              {.inst_id = element_inst_id, .elements_pushed = false});
        }
      }
      continue;
    }
    worklist.pop_back();

    llvm::SmallVector<llvm::Constant*> elements;
    for (auto [index, element_id] : llvm::enumerate(aggregate.elements)) {
      auto element_inst_id = get_element_inst_id(element_id);
      llvm::Value* element_value = nullptr;
      if (auto nested = built.Lookup(element_inst_id)) {
        element_value = nested.value();
      } else {
        // As `GetConstant` lowers an element of any other kind.
        auto element_value_rep = SemIR::ValueRepr::ForType(
            sem_ir(), sem_ir().insts().Get(element_inst_id).type_id());
        auto* element_constant = constants_.Get(element_inst_id);
        element_value =
            element_value_rep.kind == SemIR::ValueRepr::Pointer
                ? GetOrCreateConstantGlobal(element_inst_id, element_value_rep,
                                            element_constant, use_inst_id)
                : element_constant;
      }
      auto* element = cast<llvm::Constant>(element_value);
      auto* element_type =
          isa<llvm::StructType>(aggregate.llvm_type)
              ? cast<llvm::StructType>(aggregate.llvm_type)
                    ->getElementType(index)
              : cast<llvm::ArrayType>(aggregate.llvm_type)->getElementType();
      if (element->getType() != element_type) {
        // A tail-padded element, `<{T, [N x i8]}>`.
        auto* padded = cast<llvm::StructType>(element_type);
        element = llvm::ConstantStruct::get(
            padded, element,
            llvm::Constant::getNullValue(padded->getElementType(1)));
      }
      elements.push_back(element);
    }
    llvm::Constant* value;
    if (auto* struct_type = dyn_cast<llvm::StructType>(aggregate.llvm_type)) {
      AddTailPaddingConstant(struct_type, elements);
      value = llvm::ConstantStruct::get(struct_type, elements);
    } else {
      value = llvm::ConstantArray::get(
          cast<llvm::ArrayType>(aggregate.llvm_type), elements);
    }
    llvm::Value* result =
        aggregate.value_rep.kind == SemIR::ValueRepr::Pointer
            ? GetOrCreateConstantGlobal(inst_id, aggregate.value_rep, value,
                                        use_inst_id)
            : value;
    if (worklist.empty()) {
      return result;
    }
    built.Insert(inst_id, result);
  }
}

auto FileContext::GetOrCreateFunctionInfo(
    SemIR::FunctionId function_id, SemIR::SpecificId specific_id,
    FileContext* fallback_file, SemIR::FunctionId fallback_function_id,
    SemIR::SpecificId fallback_specific_id) -> std::optional<FunctionInfo>& {
  // If we have already lowered a declaration of this function, just return it.
  auto& result = GetFunctionInfo(function_id, specific_id);
  if (!result) {
    result = BuildFunctionDecl(function_id, specific_id, fallback_file,
                               fallback_function_id, fallback_specific_id);
  } else if (result->inexact && fallback_file) {
    // An earlier declaration had incomplete types, such as one made for a
    // vtable entry or a function value. Try again with the fallback;
    // `GetOrCreateLLVMFunction` replaces the inexact `llvm::Function` when the
    // fallback gives the exact signature.
    auto rebuilt =
        BuildFunctionDecl(function_id, specific_id, fallback_file,
                          fallback_function_id, fallback_specific_id);
    if (rebuilt && !rebuilt->inexact) {
      result = std::move(rebuilt);
    }
  }
  return result;
}

auto FileContext::InitializeDefaultValueVariables() -> void {
  const auto& data_layout = llvm_module().getDataLayout();
  llvm::GlobalVariable* llvm_var = nullptr;
  for (auto inst_id :
       sem_ir().inst_blocks().Get(SemIR::InstBlockId::ExtraGlobalVariables)) {
    if (!llvm_var) {
      if (auto result = global_variables_.Lookup(inst_id)) {
        llvm_var = result.value();
      }
      continue;
    }

    // The value of the variable follows it.
    auto* value = constants_.Get(inst_id);
    CARBON_CHECK(value, "Default value {0} is not a constant",
                 sem_ir().insts().Get(inst_id));
    // The type of the variable is Clang's, which can be another one with the
    // same layout. An object without fields has a size in C++, but not in
    // Carbon.
    uint64_t var_size = data_layout.getTypeAllocSize(llvm_var->getValueType());
    uint64_t value_size = data_layout.getTypeAllocSize(value->getType());
    CARBON_CHECK(value_size <= var_size, "Default value {0} is too large",
                 sem_ir().insts().Get(inst_id));
    if (value_size < var_size) {
      value = llvm::ConstantStruct::getAnon(
          {value,
           llvm::Constant::getNullValue(llvm::ArrayType::get(
               llvm::Type::getInt8Ty(llvm_context()), var_size - value_size))},
          /*Packed=*/true);
    }
    llvm_var->setAlignment(llvm_var->getAlign().value_or(
        data_layout.getABITypeAlign(llvm_var->getValueType())));
    llvm_var->replaceInitializer(value);
    // Each file in which C++ sees the function defines the variable, with the
    // same value. It isn't `linkonce_odr`: with one C++ syntax tree for several
    // files, code in another file can use this definition, so it has to stay if
    // nothing in this file uses it.
    llvm_var->setLinkage(llvm::GlobalVariable::WeakODRLinkage);
    llvm_var = nullptr;
  }
}

auto FileContext::EnsureGlobalAlignment(llvm::GlobalVariable* global,
                                        SemIR::TypeId type_id) -> void {
  auto layout = sem_ir().types().GetCompleteTypeInfo(type_id).object_layout;
  // LowerConstants also visits unused imported references to incomplete types.
  if (global->isConstant() && !layout.has_value()) {
    return;
  }
  auto alignment = llvm::Align(layout.alignment.bytes());
  auto current = global->getAlign().value_or(
      llvm_module().getDataLayout().getABITypeAlign(global->getValueType()));
  if (alignment > current) {
    global->setAlignment(alignment);
  }
}

auto FileContext::LowerGlobalVariables(SemIR::InstBlockId inst_block_id)
    -> void {
  for (auto inst_id : sem_ir().inst_blocks().Get(inst_block_id)) {
    // `VarStorage` indicates a global variable declaration.
    if (auto var = sem_ir().insts().TryGetAs<SemIR::VarStorage>(inst_id)) {
      // Get the global variable declaration. We created this when lowering the
      // constant unless the variable is unnamed, in which case we need to
      // create it now.
      llvm::GlobalVariable* llvm_var = nullptr;
      if (auto const_id = sem_ir().constant_values().Get(inst_id);
          const_id.is_constant()) {
        llvm_var = cast<llvm::GlobalVariable>(GetConstant(const_id, inst_id));
      } else {
        // We should never be emitting a definition for a C++ global variable.
        llvm_var = BuildNonCppGlobalVariableDecl(*var);
      }

      // Convert the declaration of this variable into a definition by adding an
      // initializer.
      global_variables_.Insert(inst_id, llvm_var);
      llvm_var->setInitializer(
          llvm::Constant::getNullValue(llvm_var->getValueType()));
      EnsureGlobalAlignment(llvm_var, var->type_id);
      continue;
    }

    // A non-constant global `let` binding is placed outside `__global_init`
    // only if its initializer is constant. In that case, statically initialize
    // its global storage rather than initializing it in `__global_init`.
    if (auto binding =
            sem_ir().insts().TryGetAs<SemIR::WrapperBinding>(inst_id)) {
      const auto& entity_name =
          sem_ir().entity_names().Get(binding->entity_name_id);
      if (entity_name.name_id == SemIR::NameId::Underscore ||
          sem_ir().constant_values().Get(inst_id).is_constant()) {
        continue;
      }
      auto value_const_id = sem_ir().constant_values().Get(binding->value_id);
      if (!value_const_id.is_concrete()) {
        // TODO: Support non-constant `let` bindings in generic classes.
        continue;
      }
      auto* llvm_var = GetOrCreateGlobalBinding(inst_id);
      if (!llvm_var) {
        // The absence of a variable indicates that no storage is required for
        // this value -- that is, it has an empty value representation.
        continue;
      }
      auto* init = cast<llvm::Constant>(GetConstant(value_const_id, inst_id));
      CARBON_CHECK(init->getType() == llvm_var->getValueType(),
                   "Constant initializer type mismatch for {0}", *binding);
      llvm_var->setInitializer(init);
      // A value binding is immutable.
      llvm_var->setConstant(true);
    }
  }
}

auto FileContext::HandleReferencedCppFunction(clang::FunctionDecl* cpp_decl)
    -> llvm::GlobalValue* {
  // Create the LLVM function (`CodeGenModule::GetOrCreateLLVMFunction()`)
  // so that code generation (`CodeGenModule::EmitGlobal()`) would see this
  // function name (`CodeGenModule::getMangledName()`), and will generate
  // its definition.
  // TODO: This code generator can be for the wrong AST if we're not using
  // --share-cpp-ast.
  // The result can be an alias. Use the alias itself, as C++ does: a weak one
  // can be replaced, and it can have another type than what it stands for.
  auto* function_address = dyn_cast<llvm::GlobalValue>(
      context().cpp_code_generator()->GetAddrOfGlobal(
          CreateGlobalDecl(cpp_decl),
          /*isForDefinition=*/false));
  CARBON_CHECK(function_address);

  return function_address;
}

auto FileContext::GetCppThunkLLVMFunction(
    const FunctionTypeInfo& function_type_info, clang::FunctionDecl* cpp_decl)
    -> llvm::Function* {
  // Ask Clang for its function for the thunk, creating its declaration if it
  // doesn't exist yet. Clang names it based on the thunk's asm label, which
  // may differ from Carbon's name for it in the IR (for example, `\01`-prefixed
  // on targets with a global symbol prefix). Using Clang's function means that
  // C++ calls to the thunk refer to its definition in the IR.
  // TODO: This code generator can be for the wrong AST if we're not using
  // --share-cpp-ast.
  auto* llvm_function =
      dyn_cast<llvm::Function>(context().cpp_code_generator()->GetAddrOfGlobal(
          CreateGlobalDecl(cpp_decl), /*isForDefinition=*/false));
  CARBON_CHECK(llvm_function);

  // The thunk takes its parameters by reference or by simple value, so Clang
  // should lower them the same way we do. Some C++ ABIs return `this` from
  // constructors; `BuildFunctionBody` handles that.
  auto* cpp_type = llvm_function->getFunctionType();
  auto* carbon_type = function_type_info.type;
  CARBON_CHECK(llvm::equal(cpp_type->params(), carbon_type->params()),
               "C++ thunk parameter types don't match: {0} vs {1}", *cpp_type,
               *carbon_type);
  CARBON_CHECK(
      cpp_type->getReturnType() == carbon_type->getReturnType() ||
          (carbon_type->getReturnType()->isVoidTy() &&
           llvm_function->hasParamAttribute(0, llvm::Attribute::Returned)),
      "C++ thunk return types don't match: {0} vs {1}", *cpp_type,
      *carbon_type);
  CARBON_CHECK(function_type_info.sret_type == nullptr,
               "C++ thunks return through an explicit output parameter");

  for (auto [name_id, arg] : llvm::zip_equal(function_type_info.param_name_ids,
                                             llvm_function->args())) {
    arg.setName(sem_ir().names().GetIRBaseName(name_id));
  }
  return llvm_function;
}

auto FileContext::HandleReferencedSpecificFunction(
    SemIR::FunctionId function_id, SemIR::SpecificId specific_id,
    llvm::Type* llvm_type, llvm::Type* sret_type) -> void {
  CARBON_CHECK(specific_id.has_value());

  // Add this specific function to a list of specific functions whose
  // definitions we need to emit.
  // TODO: Don't do this if we know this function is emitted as a
  // non-discardable symbol in the IR for some other file.
  context().AddPendingSpecificFunctionDefinition({.context = this,
                                                  .function_id = function_id,
                                                  .specific_id = specific_id});

  // Create a unique fingerprint for the function type.
  // For now, we compute the function type fingerprint only for specifics,
  // though we might need it for all functions in order to create a canonical
  // fingerprint across translation units.
  coalescer_.CreateTypeFingerprint(specific_id, llvm_type, sret_type);
}

// Ask Clang how the selected declaration passes the prepared parameters.
// The ordinary arguments and result keep their native types throughout.
auto Context::RegisterPreparedCall(FileContext& file, SemIR::ThunkId id,
                                   llvm::GlobalValue* thunk,
                                   clang::CallExpr* call) -> void {
  const auto& ir = file.sem_ir();
  CARBON_CHECK(id.has_value() && cpp_code_generator_ && file.cpp_file() &&
               file.cpp_file()->code_generator() == cpp_code_generator_);
  const auto& ast = file.cpp_file()->ast_context();
  const auto& triple = llvm_module_->getTargetTriple();
  CARBON_CHECK(triple.getArch() == llvm::Triple::x86_64 && triple.isOSLinux() &&
               triple.isOSBinFormatELF() && !triple.isX32() &&
               llvm_module_->getDataLayout().getPointerSize() == 8);
  const auto* decl = ir.clang_decls().Lookup(ir.thunks().Get(id).callee_id);
  CARBON_CHECK(decl && decl->is_imported && decl->key.signature_id.has_value());
  const auto& sig = ir.clang_decl_signatures().Get(decl->key.signature_id);
  auto* target = call->getDirectCallee();
  CARBON_CHECK(sig.has_prepared_value() && target &&
               &target->getASTContext() == &ast);
  for (const auto& prior : prepared_calls_) {
    if (prior.expr == call && prior.thunk == thunk) {
      return;
    }
  }

  // Leave the target unset on failure. Finalize diagnoses before any
  // optimizer or code generator can see unresolved markers.
  auto& prepared = prepared_calls_.emplace_back();
  prepared.expr = call;
  prepared.thunk = thunk;
  auto& gen = *cpp_code_generator_;
  auto proto = clang::ASTContext::getCanonicalType(target->getType());
  const auto& fi = clang::CodeGen::arrangeFreeFunctionType(
      gen.CGM(), proto.castAs<clang::FunctionProtoType>());
  if (fi.arg_size() != sig.passing_modes.size() ||
      fi.arg_size() != call->getNumArgs() ||
      fi.getEffectiveCallingConvention() != llvm::CallingConv::C) {
    return;
  }
  for (unsigned i : llvm::seq(call->getNumArgs())) {
    if (sig.GetPassingMode(i) !=
        SemIR::ClangDeclSignature::PassingMode::ByPrepared) {
      continue;
    }
    auto* marker = cast<clang::CallExpr>(call->getArg(i))->getDirectCallee();
    auto* fn = llvm::dyn_cast_or_null<llvm::Function>(
        gen.GetAddrOfGlobal(CreateGlobalDecl(marker), false));
    if (!fn || fn->getParent() != llvm_module_) {
      return;
    }
    if (const auto* owner = gen.GetDeclForMangledName(fn->getName());
        owner && owner->getCanonicalDecl() != marker->getCanonicalDecl()) {
      return;
    }
    auto type = target->getParamDecl(i)->getType();
    auto* tag = type->getAsCXXRecordDecl();
    auto* record = tag ? tag->getDefinition() : nullptr;
    const auto& abi = fi.arguments()[i].info;
    if (!record || !type.isDestructedType() ||
        record->isParamDestroyedInCallee() || !abi.isIndirect() ||
        abi.getIndirectByVal() || abi.getIndirectRealign() ||
        abi.getIndirectAddrSpace() || abi.getPaddingType() || abi.getInReg()) {
      return;
    }
    auto owned = SemIR::GetAsCarbonOwnedClass(ir, record);
    CARBON_CHECK(owned && !owned->second.specific_id.has_value());
    auto info = ast.getTypeInfoInChars(type);
    auto size = static_cast<uint64_t>(info.Width.getQuantity());
    auto align = file.GetAlignment(owned->first).value();
    const auto& layout = llvm_module_->getDataLayout();
    if (layout.getTypeAllocSize(file.GetType(owned->first)) != size ||
        info.Align.getQuantity() != static_cast<int64_t>(align) ||
        abi.getIndirectAlign() > info.Align) {
      return;
    }
    prepared.arguments.push_back(
        {.marker = fn, .size = size, .alignment = align});
  }
  // A different declaration with this asm label can own the global.
  prepared.target = gen.GetAddrOfGlobal(CreateGlobalDecl(target), false);
}

auto FileContext::GetOrCreateLLVMFunction(
    const FunctionTypeInfo& function_type_info, SemIR::FunctionId function_id,
    SemIR::SpecificId specific_id) -> llvm::GlobalValue* {
  const auto& function = sem_ir().functions().Get(function_id);

  // If this is a C++ function, tell Clang that we referenced it.
  if (const auto* clang_decl = GetCppFunctionDecl(sem_ir(), function)) {
    CARBON_CHECK(!specific_id.has_value(),
                 "Specific functions cannot be C++ functions or C++ thunks");
    auto* cpp_function = clang_decl->decl()->getAsFunction();
    if (!clang_decl->is_imported) {
      return GetCppThunkLLVMFunction(function_type_info, cpp_function);
    }
    auto* address = HandleReferencedCppFunction(cpp_function);
    if (auto* call = clang_decl->prepared_call) {
      context().RegisterPreparedCall(*this, function.cpp_thunk_id(), address,
                                     call);
    }
    return address;
  }

  std::string mangled_name = mangler_.Mangle(function_id, specific_id);
  if (auto* existing = llvm_module().getFunction(mangled_name)) {
    // We might have already lowered this function while lowering a different
    // file. That's OK, but a specific must still get a type fingerprint in
    // this file's coalescer: its id can be recorded as a callee of bodies
    // lowered in this file, and the coalescer must never compare it through
    // an absent (default) fingerprint. The definition is not re-registered —
    // the file that created the function owns lowering its body, and this
    // specific's body fingerprint stays absent here, which the coalescer
    // treats as not-coalescable.
    if (specific_id.has_value()) {
      coalescer_.CreateTypeFingerprint(specific_id, function_type_info.type,
                                       function_type_info.sret_type);
    }
    // TODO: CHECK-fail or maybe diagnose if the two LLVM functions are not
    // produced by declarations of the same Carbon function. Name collisions
    // between non-private members of the same library should have been
    // diagnosed by check if detected, but it's not clear that check will
    // always be able to see this problem. In theory, name collisions could
    // also occur due to fingerprint collision.
    if (!function_type_info.inexact && existing->isDeclaration() &&
        existing->getFunctionType() != function_type_info.type &&
        existing->getFunctionType() ==
            llvm::FunctionType::get(llvm::Type::getVoidTy(llvm_context()),
                                    /*isVarArg=*/false)) {
      // The prior declaration was inexact and this one is not: lower this one
      // and replace the existing function with it. An inexact declaration is
      // always `void()`, and the declaring `FunctionInfo` may belong to
      // another file, so its type is what is checked here. An exact `fn F()`
      // has the same type as the new signature and is not replaced; a
      // different `void()` function with this name would be a name collision,
      // which the TODO above covers.
      auto* exact_function = CreateLLVMFunction(function_type_info, "");
      context().ReplaceInexactFunction(existing, exact_function);
      return exact_function;
    }
    return existing;
  }

  // If this is a specific function, we may need to do additional work to
  // emit its definition.
  if (specific_id.has_value()) {
    HandleReferencedSpecificFunction(function_id, specific_id,
                                     function_type_info.type,
                                     function_type_info.sret_type);
  }

  auto* llvm_function = CreateLLVMFunction(function_type_info, mangled_name);
  CARBON_CHECK(llvm_function->getName() == mangled_name,
               "Mangled name collision: {0}", mangled_name);
  return llvm_function;
}

auto FileContext::CreateLLVMFunction(const FunctionTypeInfo& function_type_info,
                                     llvm::StringRef name) -> llvm::Function* {
  auto* llvm_function = llvm::Function::Create(function_type_info.type,
                                               llvm::Function::ExternalLinkage,
                                               name, llvm_module());

  // Set up parameters and the return slot.
  for (auto [name_id, arg] : llvm::zip_equal(function_type_info.param_name_ids,
                                             llvm_function->args())) {
    arg.setName(sem_ir().names().GetIRBaseName(name_id));
  }
  if (function_type_info.sret_type != nullptr) {
    CARBON_CHECK(!llvm_function->arg_empty(),
                 "Return slot for {0} without parameters", name);
    auto& return_arg = *llvm_function->args().begin();
    return_arg.addAttr(llvm::Attribute::getWithStructRetType(
        llvm_context(), function_type_info.sret_type));
  }
  return llvm_function;
}

auto FileContext::BuildFunctionDecl(SemIR::FunctionId function_id,
                                    SemIR::SpecificId specific_id,
                                    FileContext* fallback_file,
                                    SemIR::FunctionId fallback_function_id,
                                    SemIR::SpecificId fallback_specific_id)
    -> std::optional<FunctionInfo> {
  const auto& function = sem_ir().functions().Get(function_id);

  // Don't lower generic functions. Note that associated functions in interfaces
  // have `Self` in scope, so are implicitly generic functions.
  if (function.generic_id.has_value() && !specific_id.has_value()) {
    return std::nullopt;
  }

  // Don't lower builtins.
  if (function.GetBuiltinFunctionKind(sem_ir()) !=
      SemIR::BuiltinFunctionKind::None) {
    return std::nullopt;
  }

  // Don't lower C++ functions that use a thunk. We will never reference them
  // directly, and their signatures would not be expected to match the
  // corresponding C++ function anyway.
  if (function.special_function_kind ==
      SemIR::Function::SpecialFunctionKind::HasCppThunk) {
    return std::nullopt;
  }

  // TODO: Consider tracking whether the function has been used, and only
  // lowering it if it's needed.

  FunctionInContext func_infos[] = {
      {this, function_id, specific_id},
      {fallback_file, fallback_function_id, fallback_specific_id}};
  auto function_type_info =
      BuildFunctionTypeInfo(llvm::ArrayRef(func_infos, fallback_file ? 2 : 1));
  llvm::GlobalValue* llvm_function = nullptr;
  // If we're calling a function pointer, we don't need an LLVM function.
  if (function.special_function_kind !=
      SemIR::Function::SpecialFunctionKind::CppFunctionPointerThunk) {
    llvm_function =
        GetOrCreateLLVMFunction(function_type_info, function_id, specific_id);
  }

  return {{.type = function_type_info.type,
           .di_type = function_type_info.di_type,
           .lowered_param_indices =
               std::move(function_type_info.lowered_param_indices),
           .unused_param_indices =
               std::move(function_type_info.unused_param_indices),
           .sret_type = function_type_info.sret_type,
           .llvm_function = llvm_function,
           .return_kind = function_type_info.return_kind,
           .inexact = function_type_info.inexact,
           .entry_point_result_type_id =
               function_type_info.entry_point_result_type_id}};
}

// Find the file and function ID describing the definition of a function.
static auto GetFunctionDefinition(const SemIR::File* decl_ir,
                                  SemIR::FunctionId function_id)
    -> std::pair<const SemIR::File*, SemIR::FunctionId> {
  // Find the file containing the definition.
  auto decl_id = decl_ir->functions().Get(function_id).definition_id;
  if (!decl_id.has_value()) {
    // Function is not defined.
    return {nullptr, SemIR::FunctionId::None};
  }

  // Find the function declaration this function was originally imported from.
  while (true) {
    auto import_inst_id = decl_ir->insts().GetImportSource(decl_id);
    if (!import_inst_id.has_value()) {
      break;
    }
    auto import_inst = decl_ir->import_ir_insts().Get(import_inst_id);
    decl_ir = decl_ir->import_irs().Get(import_inst.ir_id()).sem_ir;
    decl_id = import_inst.inst_id();
  }

  auto decl_ir_function_id =
      decl_ir->insts().GetAs<SemIR::FunctionDecl>(decl_id).function_id;
  return {decl_ir, decl_ir_function_id};
}

auto FileContext::BuildFunctionDefinition(SemIR::FunctionId function_id,
                                          SemIR::SpecificId specific_id)
    -> void {
  auto [definition_ir, definition_ir_function_id] =
      GetFunctionDefinition(&sem_ir(), function_id);
  if (!definition_ir) {
    // Function is probably defined in another file; not an error.
    return;
  }

  const auto& definition_function =
      definition_ir->functions().Get(definition_ir_function_id);
  BuildFunctionBody(
      function_id, specific_id, sem_ir().functions().Get(function_id),
      context().GetFileContext(definition_ir), definition_function);
}

auto FileContext::BuildFunctionBody(SemIR::FunctionId function_id,
                                    SemIR::SpecificId specific_id,
                                    const SemIR::Function& declaration_function,
                                    FileContext& definition_context,
                                    const SemIR::Function& definition_function)
    -> void {
  // On crash, report the function we were lowering.
  PrettyStackTraceFunction stack_trace_entry([&](llvm::raw_ostream& output) {
    SemIR::DiagnosticLocConverter converter(
        &context().tree_and_subtrees_getters(), &sem_ir());
    auto converted =
        converter.Convert(SemIR::LocId(declaration_function.definition_id),
                          Parse::LocExtent::Subtree);
    output << Diagnostics::FormatLocation(converted.loc) << ": ";
    output << "Lowering function ";
    if (specific_id.has_value()) {
      output << SemIR::StringifySpecific(sem_ir(), specific_id);
    } else {
      output << SemIR::StringifyConstantInst(
          sem_ir(), declaration_function.definition_id);
    }
    output << "\n";
    // Crash output has a tab indent; try to indent slightly past that.
    Diagnostics::PrintSnippet(output, converted.loc, /*indent=*/10);
  });

  // Note that `definition_function` is potentially from a different SemIR::File
  // than the one that this file context represents. Any lowering done for
  // values derived from `definition_function` should use `definition_context`
  // instead of our context.
  const auto& definition_ir = definition_context.sem_ir();

  auto function_info = GetFunctionInfo(function_id, specific_id);
  CARBON_CHECK(function_info && function_info->llvm_function,
               "Attempting to define function that was not declared");
  CARBON_CHECK(!function_info->inexact,
               "Attempting to emit definition of inexact function: {0}",
               *function_info->llvm_function);
  auto* llvm_function = cast<llvm::Function>(function_info->llvm_function);

  const auto& body_block_ids = definition_function.body_block_ids;
  CARBON_DCHECK(!body_block_ids.empty(),
                "No function body blocks found during lowering.");

  // Store which specifics were already lowered (with definitions) for each
  // generic.
  if (declaration_function.generic_id.has_value() && specific_id.has_value()) {
    // TODO: We should track this in the definition context instead so that we
    // can deduplicate specifics from different files.
    AddLoweredSpecificForGeneric(declaration_function.generic_id, specific_id);
  }

  // Set the linkage for the definition.
  auto linkage = llvm::Function::ExternalLinkage;
  if (function_id == sem_ir().global_ctor_id()) {
    // The global constructor name would collide with global constructors for
    // other files in the same package, so use an internal linkage symbol.
    linkage = llvm::Function::InternalLinkage;
  } else if (specific_id.has_value()) {
    // Specific functions are emitted in each file they are referenced in.
    linkage = llvm::Function::LinkOnceODRLinkage;
  } else if (declaration_function.special_function_kind ==
             SemIR::Function::SpecialFunctionKind::CppThunk) {
    // A C++ thunk that we define wraps a Carbon function for use from C++. It
    // is emitted in each file that exposes the function to C++.
    linkage = llvm::Function::LinkOnceODRLinkage;
  } else if (declaration_function.special_function_kind ==
                 SemIR::Function::SpecialFunctionKind::Generated ||
             declaration_function.special_function_kind ==
                 SemIR::Function::SpecialFunctionKind::Thunk) {
    // TODO: Emit custom witness functions and thunks in files where they're
    // called instead of in files where they're defined. That should allow
    // LinkOnceODRLinkage.
    linkage = llvm::Function::WeakODRLinkage;
  }
  llvm_function->setLinkage(linkage);

  // Set attributes on the function definition.
  {
    llvm::AttrBuilder attr_builder(llvm_context());
    attr_builder.addAttribute(llvm::Attribute::NoUnwind);

    // TODO: We should take the opt level from the SemIR file; it might not be
    // the same for all files in a compilation.
    if (context().opt_level() == Lower::OptimizationLevel::None) {
      // --optimize=none disables all optimizations for this function.
      attr_builder.addAttribute(llvm::Attribute::OptimizeNone);
      attr_builder.addAttribute(llvm::Attribute::NoInline);
    } else {
      // Otherwise, always inline thunks.
      if (definition_function.special_function_kind ==
          SemIR::Function::SpecialFunctionKind::Thunk) {
        // TODO: emit the thunk as an alias instead of a separate function,
        // when that would be correct.
        attr_builder.addAttribute(llvm::Attribute::AlwaysInline);
      }

      // Convert --optimize=size into optsize and minsize.
      if (context().opt_level() == Lower::OptimizationLevel::Size) {
        attr_builder.addAttribute(llvm::Attribute::OptimizeForSize);
        attr_builder.addAttribute(llvm::Attribute::MinSize);
      }

      // TODO: Should we generate an InlineHint for some functions? Perhaps for
      // those defined in the API file?
    }
    llvm_function->addFnAttrs(attr_builder);
  }

  auto* subprogram = BuildDISubprogram(declaration_function, *function_info);
  // A definition's private specific only supplies values for the body. Keep
  // using the call specific for the symbol, signature and fingerprint.
  CARBON_CHECK(!definition_function.body_specific_id.has_value() ||
               &definition_context == this);
  FunctionContext function_lowering(
      definition_context, llvm_function, *this, function_id,
      definition_function.GetBodySpecificId(specific_id),
      definition_function.GetBodyGenericId(definition_ir),
      coalescer_.InitializeFingerprintForSpecific(specific_id), subprogram,
      vlog_stream_);

  auto call_param_ids = definition_ir.inst_blocks().GetOrEmpty(
      definition_function.call_params_id);

  // Add local variables for the parameters.
  for (auto [llvm_index, index] :
       llvm::enumerate(function_info->lowered_param_indices)) {
    function_lowering.SetLocal(call_param_ids[index.index],
                               llvm_function->getArg(llvm_index));
  }

  // A `Result`-returning entry point (D10) has no LLVM return parameter — its
  // LLVM type is `i32 main()` (type.cpp) — so its SemIR return parameter is
  // bound to a local alloca below instead of a poison value.
  auto result_return_param_id = SemIR::InstId::None;
  if (function_info->entry_point_result_type_id.has_value()) {
    CARBON_CHECK(definition_function.call_param_ranges.return_size() == 1);
    result_return_param_id =
        call_param_ids[definition_function.call_param_ranges.return_begin()
                           .index];
  }

  // Add local variables for the SemIR parameters that aren't LLVM parameters.
  // These shouldn't actually be used, so they're set to poison values. The
  // exception is the return slot of a specific that returns by copy: a generic
  // can use it, for example for a `returned var`, so it gets storage on demand.
  for (auto [llvm_index, index] :
       llvm::enumerate(function_info->unused_param_indices)) {
    auto param_id = call_param_ids[index.index];
    if (param_id == result_return_param_id) {
      continue;
    }
    if (specific_id.has_value() &&
        index.index >=
            definition_function.call_param_ranges.return_begin().index) {
      function_lowering.AddMissingReturnSlot(param_id);
      continue;
    }
    function_lowering.SetLocal(
        param_id,
        llvm::PoisonValue::get(function_lowering.GetTypeOfInst(param_id)));
  }

  auto decl_block_id = SemIR::InstBlockId::None;
  if (function_id == sem_ir().global_ctor_id()) {
    decl_block_id = SemIR::InstBlockId::Empty;
  } else {
    decl_block_id =
        definition_ir.insts()
            .GetAs<SemIR::FunctionDecl>(definition_function.latest_decl_id())
            .decl_block_id;
  }

  // Lowers the contents of decl_block_id into the corresponding LLVM block,
  // creating it if it doesn't already exist.
  auto lower_block = [&](SemIR::InstBlockId block_id) {
    CARBON_VLOG("Lowering {0}\n", block_id);
    auto* llvm_block = function_lowering.GetBlock(block_id);
    // Keep the LLVM blocks in lexical order.
    llvm_block->moveBefore(llvm_function->end());
    function_lowering.builder().SetInsertPoint(llvm_block);
    function_lowering.LowerBlockContents(block_id);
  };

  CARBON_CHECK(function_lowering.llvm_function().isDeclaration());
  if (result_return_param_id.has_value()) {
    // The alloca needs the entry block to exist: create the decl block as the
    // entry block here (`lower_block` below positions into this same block)
    // and give the return slot real storage, which the in-place initializer
    // targets and the `ReturnExpr` epilogue reads the alternative back from.
    auto* entry_block = function_lowering.GetBlock(decl_block_id);
    entry_block->moveBefore(llvm_function->end());
    function_lowering.builder().SetInsertPoint(entry_block);
    function_lowering.SetLocal(
        result_return_param_id,
        function_lowering.CreateStorage(
            {.file = &sem_ir(),
             .type_id = function_info->entry_point_result_type_id},
            "return"));
  }
  lower_block(decl_block_id);

  // If the decl block is empty, reuse it as the first body block. We don't do
  // this when the decl block is non-empty so that any branches back to the
  // first body block don't also re-execute the decl.
  llvm::BasicBlock* block = function_lowering.builder().GetInsertBlock();
  if (block->empty() &&
      function_lowering.TryToReuseBlock(body_block_ids.front(), block)) {
    // Reuse this block as the first block of the function body.
  } else {
    function_lowering.builder().CreateBr(
        function_lowering.GetBlock(body_block_ids.front()));
  }

  // Lower all blocks.
  for (auto block_id : body_block_ids) {
    lower_block(block_id);
  }

  // Some C++ ABIs return `this` from constructors. If Clang's declaration of a
  // C++ thunk does that, return the parameter it marks as `returned` instead
  // of returning nothing.
  if (declaration_function.special_function_kind ==
          SemIR::Function::SpecialFunctionKind::CppThunk &&
      !llvm_function->getReturnType()->isVoidTy() &&
      function_info->type->getReturnType()->isVoidTy()) {
    auto* this_arg = llvm_function->getArg(0);
    for (auto& llvm_block : *llvm_function) {
      auto* ret = dyn_cast<llvm::ReturnInst>(llvm_block.getTerminator());
      if (ret && !ret->getReturnValue()) {
        llvm::ReturnInst::Create(llvm_context(), this_arg, ret->getIterator());
        ret->eraseFromParent();
      }
    }
  }

  // LLVM requires that the entry block has no predecessors.
  auto* entry_block = &llvm_function->getEntryBlock();
  if (entry_block->hasNPredecessorsOrMore(1)) {
    auto* new_entry_block = llvm::BasicBlock::Create(
        llvm_context(), "entry", llvm_function, entry_block);
    auto* branch = llvm::UncondBrInst::Create(entry_block, new_entry_block);
    // The old entry block is the start of a loop. An `alloca` that stays there
    // would take new stack space in each iteration.
    for (auto& inst : llvm::make_early_inc_range(*entry_block)) {
      if (isa<llvm::AllocaInst>(inst)) {
        inst.moveBefore(branch->getIterator());
      }
    }
  }

  // Emit fingerprint accumulated inside the function context.
  function_lowering.EmitFinalFingerprint();
  context().di_builder().finalizeSubprogram(subprogram);
}

auto FileContext::BuildDISubprogram(const SemIR::Function& function,
                                    const FunctionInfo& function_info)
    -> llvm::DISubprogram* {
  if (!context().di_compile_unit()) {
    return nullptr;
  }
  llvm::StringRef name = "";
  if (function.name_id.has_value()) {
    auto maybe_name =
        sem_ir().names().GetAsStringIfIdentifier(function.name_id);
    CARBON_CHECK(maybe_name, "Unexpected special name for function: {0}",
                 function.name_id);
    name = *maybe_name;
  }
  auto loc = GetLocForDI(function.definition_id);
  llvm::DISubroutineType* subroutine_type = function_info.di_type;
  // A function named by Clang from an asm label has a `\01` marker followed
  // by the target's global prefix, if any. Use the unprefixed name, matching
  // other functions.
  llvm::StringRef linkage_name = function_info.llvm_function->getName();
  if (linkage_name.consume_front("\1")) {
    if (char global_prefix = llvm_module().getDataLayout().getGlobalPrefix()) {
      linkage_name.consume_front(llvm::StringRef(&global_prefix, 1));
    }
  }
  auto* subprogram = context().di_builder().createFunction(
      context().di_compile_unit(), name, linkage_name,
      /*File=*/context().di_builder().createFile(loc.filename, ""),
      /*LineNo=*/loc.line_number, subroutine_type,
      /*ScopeLine=*/0, llvm::DINode::FlagZero,
      llvm::DISubprogram::SPFlagDefinition);
  // Add a variable for each parameter, as that is where DWARF debug information
  // comes from.
  // TODO: this doesn't declare a variable for the output parameter. Is that
  // what we want?
  for (auto [argument_number, type] :
       llvm::enumerate(llvm::drop_begin(subroutine_type->getTypeArray()))) {
    context().di_builder().createParameterVariable(
        subprogram, "", argument_number + 1, nullptr, 0, type,
        /*AlwaysPreserve=*/true);
  }
  return subprogram;
}

auto FileContext::BuildGlobalVariableDecl(SemIR::VarStorage var_storage)
    -> llvm::Constant* {
  // Check if an llvm::GlobalVariable already exists and use it if so.
  //
  // This happens for C++ variables imported into Carbon. It also
  // happens when a Carbon variable is exported and used from C++; code
  // generation for the C++ code may have already created an
  // llvm::GlobalVariable.
  if (const auto* clang_decl =
          sem_ir().clang_decls().Lookup(var_storage.pattern_id)) {
    if (auto* code_generator = context().cpp_code_generator()) {
      // TODO: This code generator can be for the wrong AST if we're not using
      // --share-cpp-ast.
      if (auto* constant = code_generator->GetAddrOfGlobal(
              CreateGlobalDecl(cast<clang::NamedDecl>(clang_decl->decl())),
              /*isForDefinition=*/false)) {
        return constant;
      }
    } else if (clang_decl->is_imported) {
      // This is a C++ variable of another file, and this file has no C++.
      return nullptr;
    }
  }

  return BuildNonCppGlobalVariableDecl(var_storage);
}

auto FileContext::BuildNonCppGlobalVariableDecl(SemIR::VarStorage var_storage)
    -> llvm::GlobalVariable* {
  auto mangled_name = mangler_.MangleGlobalVariable(var_storage.pattern_id);
  auto linkage = llvm::GlobalVariable::ExternalLinkage;

  // If the variable doesn't have an externally-visible name, demote it to
  // internal linkage and invent a plausible name that shouldn't collide with
  // any of our real manglings.
  if (mangled_name.empty()) {
    linkage = llvm::GlobalVariable::InternalLinkage;
    if (inst_namer_) {
      mangled_name =
          ("var.anon" + inst_namer_->GetUnscopedNameFor(var_storage.pattern_id))
              .str();
    }
  } else if (auto* existing = llvm_module().getNamedGlobal(mangled_name)) {
    // We might have already declared this variable while lowering a different
    // file, such as when lowering a specific of a generic function from the
    // file that defines the variable. Reuse that declaration rather than
    // creating a new one, which LLVM would rename to avoid the collision.
    //
    // TODO: CHECK-fail or maybe diagnose if the two LLVM variables are not
    // produced by declarations of the same Carbon variable. Name collisions
    // between non-private members of the same library should have been
    // diagnosed by check if detected, but it's not clear that check will
    // always be able to see this problem. In theory, name collisions could
    // also occur due to fingerprint collision.
    return existing;
  }

  // If we already created a global with this mangled name, reuse it — the
  // mirror of `GetOrCreateLLVMFunction`'s name-keyed early-return for
  // functions. This function is not cached by its callers: it can run more
  // than once for one variable (constant lowering and the definition walk in
  // `LowerGlobalVariables` both reach it, and lowering another file's view of
  // the variable reaches it again). Each extra `new llvm::GlobalVariable`
  // with a taken name is silently renamed by LLVM with a `.N` suffix, so the
  // initializer added by `LowerGlobalVariables` and the references emitted at
  // use sites can end up on different objects — measured as
  // `undefined symbol: _Ctotal.Main.2` when linking a file-scope variable
  // whose type is an imported C++ template specialization.
  if (!mangled_name.empty()) {
    if (auto* existing = llvm_module().getGlobalVariable(
            mangled_name, /*AllowInternal=*/true)) {
      return existing;
    }
  }

  auto* type = GetType(var_storage.type_id);
  return new llvm::GlobalVariable(llvm_module(), type,
                                  /*isConstant=*/false, linkage,
                                  /*Initializer=*/nullptr, mangled_name);
}

auto FileContext::GetOrCreateGlobalBinding(SemIR::InstId binding_inst_id)
    -> llvm::GlobalVariable* {
  if (auto result = global_bindings_.Lookup(binding_inst_id)) {
    return result.value();
  }

  auto binding = sem_ir().insts().GetAs<SemIR::WrapperBinding>(binding_inst_id);
  auto storage_type_id = SemIR::TypeId::None;
  llvm::Type* type = nullptr;
  if (SemIR::IsRefCategory(SemIR::GetExprCategory(sem_ir(), binding_inst_id))) {
    type = llvm::PointerType::get(llvm_context(), /*AddressSpace=*/0);
  } else {
    auto value_rep = SemIR::ValueRepr::ForType(sem_ir(), binding.type_id);
    switch (value_rep.kind) {
      case SemIR::ValueRepr::Unknown:
      case SemIR::ValueRepr::Dependent:
        CARBON_FATAL("Unexpected incomplete or dependent global binding: {0}",
                     binding);
      case SemIR::ValueRepr::None:
        global_bindings_.Insert(binding_inst_id, nullptr);
        return nullptr;
      case SemIR::ValueRepr::Copy:
      case SemIR::ValueRepr::Pointer:
        storage_type_id = value_rep.type_id;
        type = GetType(storage_type_id);
        break;
      case SemIR::ValueRepr::Custom:
        CARBON_FATAL("TODO: Support global binding with custom value repr");
    }
  }

  auto mangled_name =
      mangler_.MangleGlobalBinding(binding.entity_name_id, binding_inst_id);
  auto linkage = llvm::GlobalVariable::ExternalLinkage;
  if (mangled_name.empty()) {
    // If the variable doesn't have an externally-visible name, demote it to
    // internal linkage and invent a plausible name that shouldn't collide with
    // any of our real manglings.
    linkage = llvm::GlobalVariable::InternalLinkage;
    if (inst_namer_) {
      mangled_name =
          ("let.anon" + inst_namer_->GetUnscopedNameFor(binding_inst_id)).str();
    }
  }

  auto* global_var = new llvm::GlobalVariable(
      llvm_module(), type, /*isConstant=*/false, linkage,
      /*Initializer=*/nullptr, mangled_name);
  // StoreObject and LoadObject use the value representation's alignment.
  // A reference binding stores only a pointer with its usual ABI alignment.
  if (storage_type_id.has_value()) {
    EnsureGlobalAlignment(global_var, storage_type_id);
  }
  global_bindings_.Insert(binding_inst_id, global_var);
  return global_var;
}

auto FileContext::GetLocForDI(SemIR::InstId inst_id) -> Context::LocForDI {
  auto abs_node_ref = GetAbsoluteNodeRef(sem_ir_, SemIR::LocId(inst_id)).back();
  return context().GetLocForDI(abs_node_ref);
}

// The number of entries before the address of a vtable that an object has: the
// offset of the object in the complete one, and the type information.
static constexpr int VtableHeaderSize = 2;

// The end of the name of the variable that has the address of a C++ entry if
// the target has no weak references. See `GetCppVtableEntry`.
static constexpr llvm::StringLiteral CppVtableEntryAddressSuffix = ":address";

auto FileContext::GetVtableLinkage(const SemIR::Vtable& vtable) const
    -> llvm::GlobalValue::LinkageTypes {
  const auto& class_info = sem_ir().classes().Get(vtable.class_id);
  if (SemIR::DefiningFileOwnsVtable(sem_ir(), class_info)) {
    return llvm::GlobalValue::ExternalLinkage;
  }
  if (SemIR::IsInFunction(sem_ir(), class_info.parent_scope_id)) {
    // Each file that uses the vtable has its own, so nothing depends on whether
    // the name of the class is unique.
    return llvm::GlobalValue::InternalLinkage;
  }
  // Like the functions of a specific, its vtable is emitted in each file that
  // uses it.
  return llvm::GlobalValue::LinkOnceODRLinkage;
}

auto FileContext::GetVtable(SemIR::VtableId vtable_id,
                            SemIR::SpecificId specific_id) -> llvm::Constant* {
  const auto& vtable = sem_ir().vtables().Get(vtable_id);
  auto*& llvm_vtable = specific_id.has_value()
                           ? specific_vtables_.Get(specific_id)
                           : vtables_.Get(vtable_id);
  if (!llvm_vtable) {
    llvm_vtable = BuildVtableDecl(vtable, specific_id);
    // Each file that uses this vtable defines it. We might have already done so
    // while lowering a different file.
    if (vtable.carbon_native_vtable) {
      auto* variable = cast<llvm::GlobalVariable>(llvm_vtable);
      if (variable->isDeclaration()) {
        BuildVtableDefinition(vtable, specific_id, variable);
      }
    }
  }
  if (!vtable.carbon_native_vtable) {
    return llvm_vtable;
  }
  uint64_t pointer_size = llvm_module().getDataLayout().getPointerSize();
  return llvm::ConstantExpr::getInBoundsPtrAdd(
      llvm_vtable,
      llvm::ConstantInt::get(llvm::Type::getInt64Ty(llvm_context()),
                             VtableHeaderSize * pointer_size));
}

auto FileContext::BuildVtableDecl(const SemIR::Vtable& vtable,
                                  SemIR::SpecificId specific_id)
    -> llvm::Constant* {
  const auto& class_info = sem_ir().classes().Get(vtable.class_id);
  if (!vtable.carbon_native_vtable) {
    // Find the clang decl corresponding to this vtable and specific. For
    // generic classes this will be a `ClassTemplateSpecializationDecl`,
    // otherwise it will be a regular `CXXRecordDecl`.
    const auto* clang_decl =
        sem_ir().clang_decls().Lookup(class_info.first_decl_id(), specific_id);
    CARBON_CHECK(clang_decl, "Missing Clang declaration for class {0}",
                 class_info.name_id);
    auto* cxx_record_decl = cast<clang::CXXRecordDecl>(clang_decl->decl());
    // TODO: This code generator can be for the wrong AST if we're not using
    // --share-cpp-ast.
    return context().cpp_code_generator()->GetAddrOfVTable(
        clang::BaseSubobject(cxx_record_decl,
                             clang::CharUnits::fromQuantity(0)),
        cxx_record_decl);
  }

  std::string mangled_name = mangler_.MangleVTable(class_info, specific_id);

  // We might have already declared this vtable while lowering a different file,
  // or for the same class imported from a different file.
  if (GetVtableLinkage(vtable) != llvm::GlobalValue::InternalLinkage) {
    if (auto* existing = llvm_module().getNamedGlobal(mangled_name)) {
      return existing;
    }
  }

  auto* table_type = llvm::ArrayType::get(
      llvm::PointerType::get(llvm_context(), /*AddressSpace=*/0),
      VtableHeaderSize +
          sem_ir().inst_blocks().Get(vtable.virtual_functions_id).size());
  auto* llvm_vtable =
      new llvm::GlobalVariable(llvm_module(), table_type, /*isConstant=*/true,
                               llvm::GlobalValue::ExternalLinkage,
                               /*Initializer=*/nullptr, mangled_name);
  llvm_vtable->setUnnamedAddr(llvm::GlobalValue::UnnamedAddr::Global);
  return llvm_vtable;
}

auto FileContext::GetAbstractFunctionStub() -> llvm::Function* {
  constexpr llvm::StringLiteral Name = "_C$abstract_function";
  if (auto* existing = llvm_module().getFunction(Name)) {
    return existing;
  }
  auto* stub = llvm::Function::Create(
      llvm::FunctionType::get(llvm::Type::getVoidTy(llvm_context()),
                              /*isVarArg=*/false),
      llvm::GlobalValue::InternalLinkage, Name, llvm_module());
  stub->addFnAttr(llvm::Attribute::NoReturn);
  stub->addFnAttr(llvm::Attribute::NoUnwind);
  llvm::IRBuilder<> builder(
      llvm::BasicBlock::Create(llvm_context(), "entry", stub));
  builder.CreateIntrinsic(llvm::Intrinsic::trap, {});
  builder.CreateUnreachable();
  return stub;
}

auto FileContext::DeclareCppVtableEntries() -> void {
  for (const auto& clang_decl : sem_ir().clang_decls().values()) {
    const auto* record = dyn_cast<clang::CXXRecordDecl>(clang_decl.decl());
    if (!record || !record->isCompleteDefinition() ||
        !record->isDynamicClass() ||
        !SemIR::GetAsCarbonOwnedClass(sem_ir(), record)) {
      continue;
    }
    for (auto* decl : record->noload_decls()) {
      auto* method = dyn_cast<clang::CXXMethodDecl>(decl);
      if (!method || !method->getIdentifier() ||
          !method->getName().ends_with(SemIR::CppVtableEntrySuffix)) {
        continue;
      }
      auto* entry = HandleReferencedCppFunction(method);
      if (llvm_module().getTargetTriple().isOSBinFormatMachO()) {
        new llvm::GlobalVariable(
            llvm_module(), entry->getType(), /*isConstant=*/false,
            llvm::GlobalValue::WeakODRLinkage, entry,
            method->getName() + CppVtableEntryAddressSuffix);
      }
    }
  }
}

auto FileContext::GetCppVtableEntry(const std::string& name)
    -> llvm::Constant* {
  auto* void_type = llvm::Type::getVoidTy(llvm_context());
  if (!llvm_module().getTargetTriple().isOSBinFormatMachO()) {
    if (auto* entry = llvm_module().getFunction(name)) {
      return entry;
    }
    return llvm::Function::Create(
        llvm::FunctionType::get(void_type, /*isVarArg=*/false),
        llvm::GlobalValue::ExternalWeakLinkage, name, llvm_module());
  }

  // The linker rejects a reference to a function that nothing defines, also if
  // it is weak. But a definition of a variable replaces a common one. So jump
  // to the function that such a variable points to, with all arguments.
  std::string jump_name = name + ":jump";
  if (auto* jump = llvm_module().getFunction(jump_name)) {
    return jump;
  }
  auto* ptr_type = llvm::PointerType::get(llvm_context(), /*AddressSpace=*/0);
  std::string address_name = name + CppVtableEntryAddressSuffix.str();
  auto* address = llvm_module().getNamedGlobal(address_name);
  if (!address) {
    address = new llvm::GlobalVariable(
        llvm_module(), ptr_type, /*isConstant=*/false,
        llvm::GlobalValue::CommonLinkage,
        llvm::ConstantPointerNull::get(ptr_type), address_name);
  }
  auto* jump_type =
      llvm::FunctionType::get(void_type, {ptr_type}, /*isVarArg=*/true);
  auto* jump = llvm::Function::Create(
      jump_type, llvm::GlobalValue::InternalLinkage, jump_name, llvm_module());
  jump->addFnAttr("thunk");
  llvm::IRBuilder<> builder(
      llvm::BasicBlock::Create(llvm_context(), "entry", jump));
  auto* call = builder.CreateCall(
      jump_type, builder.CreateLoad(ptr_type, address), {jump->getArg(0)});
  call->setTailCallKind(llvm::CallInst::TCK_MustTail);
  builder.CreateRetVoid();
  return jump;
}

auto FileContext::BuildVtableDefinition(const SemIR::Vtable& vtable,
                                        SemIR::SpecificId specific_id,
                                        llvm::GlobalVariable* llvm_vtable)
    -> void {
  llvm_vtable->setLinkage(GetVtableLinkage(vtable));

  // An imported vtable only has references to its functions. Read them in the
  // file that defines the class.
  auto [class_ir, class_decl_id] = SemIR::GetCanonicalFileAndInstId(
      &sem_ir(), sem_ir().classes().Get(vtable.class_id).definition_id);
  const auto& class_info = class_ir->classes().Get(
      class_ir->insts().GetAs<SemIR::ClassDecl>(class_decl_id).class_id);
  const auto& class_vtable = class_ir->vtables().Get(
      class_ir->insts()
          .GetAs<SemIR::VtableDecl>(class_info.vtable_decl_id)
          .vtable_id);
  auto vtable_inst_block =
      class_ir->inst_blocks().Get(class_vtable.virtual_functions_id);
  auto* type = cast<llvm::ArrayType>(llvm_vtable->getValueType());
  // TODO: Define the type information that C++ expects in the header.
  llvm::SmallVector<llvm::Constant*> entries(
      VtableHeaderSize, llvm::Constant::getNullValue(type->getElementType()));
  entries.reserve(type->getNumElements());

  for (auto [i, entry_id] : llvm::enumerate(vtable_inst_block)) {
    // The entry for calls from C++ comes before the one for calls from Carbon.
    bool is_cpp_entry = !entry_id.has_value();
    // A function that depends on a parameter of the class is in this file, as
    // the specific is. Any other is in the file that defines the class.
    auto [fn_ir, fn_const_id] = SemIR::GetConstantValueInSpecific(
        sem_ir(), specific_id, *class_ir,
        is_cpp_entry ? class_vtable.GetIntroducerId(*class_ir, i + 1)
                     : entry_id);
    auto [_1, _2, fn_id, fn_specific_id] = DecomposeVirtualFunction(
        *fn_ir, fn_ir->constant_values().GetInstId(fn_const_id),
        SemIR::SpecificId::None);
    if (is_cpp_entry) {
      entries.push_back(
          GetCppVtableEntry(context().GetFileContext(fn_ir).mangler().Mangle(
                                fn_id, fn_specific_id) +
                            SemIR::CppVtableEntrySuffix.str()));
      continue;
    }

    // The definition of a specific function is lowered here too, but types in
    // its signature might only be complete in the file that defines the generic
    // function.
    FileContext* definition_context = nullptr;
    auto definition_fn_id = SemIR::FunctionId::None;
    if (fn_specific_id.has_value()) {
      auto [definition_ir, definition_ir_fn_id] =
          GetFunctionDefinition(fn_ir, fn_id);
      if (definition_ir && definition_ir != fn_ir) {
        definition_context = &context().GetFileContext(definition_ir);
        definition_fn_id = definition_ir_fn_id;
      }
    }
    // An abstract function has no definition to point to.
    llvm::GlobalValue* llvm_function =
        fn_ir->functions().Get(fn_id).virtual_modifier ==
                SemIR::Function::VirtualModifier::Abstract
            ? GetAbstractFunctionStub()
            : context()
                  .GetFileContext(fn_ir)
                  .GetOrCreateFunctionInfo(fn_id, fn_specific_id,
                                           definition_context, definition_fn_id)
                  ->llvm_function;

    entries.push_back(llvm_function);
  }

  llvm_vtable->setInitializer(llvm::ConstantArray::get(type, entries));
}

}  // namespace Carbon::Lower
