// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/lower/context.h"

#include <algorithm>

#include "clang/AST/ASTContext.h"
#include "clang/AST/Expr.h"
#include "clang/Basic/Diagnostic.h"
#include "clang/Basic/SourceManager.h"
#include "clang/CodeGen/ModuleBuilder.h"
#include "common/check.h"
#include "common/growing_range.h"
#include "common/raw_string_ostream.h"
#include "common/vlog.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SetVector.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/IR/Attributes.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InlineAsm.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Metadata.h"
#include "llvm/Support/FormatVariadic.h"
#include "llvm/Support/xxhash.h"
#include "llvm/Transforms/Utils/ModuleUtils.h"
#include "toolchain/diagnostics/emitter.h"
#include "toolchain/lower/file_context.h"
#include "toolchain/sem_ir/diagnostic_loc_converter.h"
#include "toolchain/sem_ir/inst_namer.h"

namespace Carbon::Lower {

static auto CheckOrAddModuleFlag(llvm::Module& llvm_module,
                                 llvm::Module::ModFlagBehavior behavior,
                                 llvm::StringRef key, uint32_t value) -> void {
  if (auto* flag = llvm_module.getModuleFlag(key)) {
    CARBON_CHECK(llvm::cast<llvm::ConstantInt>(
                     llvm::cast<llvm::ConstantAsMetadata>(flag)->getValue())
                         ->getZExtValue() == value,
                 "Module flag mismatch for {0}", key);
  } else {
    llvm_module.addModuleFlag(behavior, key, value);
  }
}

Context::Context(
    llvm::LLVMContext* llvm_context,
    llvm::IntrusiveRefCntPtr<llvm::vfs::FileSystem> fs, bool want_debug_info,
    const Parse::GetTreeAndSubtreesStore* tree_and_subtrees_getters,
    clang::CodeGenerator* cpp_code_generator, llvm::StringRef module_name,
    const llvm::Triple& target_triple, const llvm::DataLayout& data_layout,
    int total_ir_count, Lower::OptimizationLevel opt_level,
    bool mangle_string_fingerprint, llvm::raw_ostream* vlog_stream)
    : llvm_context_(llvm_context),
      cpp_code_generator_(cpp_code_generator),
      llvm_module_owner_(cpp_code_generator_ ? nullptr
                                             : std::make_unique<llvm::Module>(
                                                   module_name, *llvm_context)),
      llvm_module_(llvm_module_owner_ ? llvm_module_owner_.get()
                                      : cpp_code_generator_->GetModule()),
      file_system_(std::move(fs)),
      opt_level_(opt_level),
      di_builder_(*llvm_module_),
      di_compile_unit_(want_debug_info
                           ? BuildDICompileUnit(llvm_module_->getName(),
                                                *llvm_module_, di_builder_)
                           : nullptr),
      tree_and_subtrees_getters_(tree_and_subtrees_getters),
      vlog_stream_(vlog_stream),
      total_ir_count_(total_ir_count),
      mangle_string_fingerprint_(mangle_string_fingerprint),
      file_contexts_(
          FileContextStore::MakeForOverwriteWithExplicitSize(total_ir_count_)) {
  if (llvm_module_owner_) {
    llvm_module_->setTargetTriple(target_triple);
    llvm_module_->setDataLayout(data_layout);
  }
}

auto Context::GetFileContext(const SemIR::File* file,
                             const SemIR::InstNamer* inst_namer)
    -> FileContext& {
  auto& file_context = file_contexts_.Get(file->check_ir_id());
  if (!file_context) {
    file_context =
        std::make_unique<FileContext>(*this, *file, inst_namer, vlog_stream_);
    file_context->PrepareToLower();
  }
  return *file_context;
}

namespace {
// Emits errors at locations in the files of a module.
class FileEmitter
    : public Diagnostics::Emitter<std::pair<const SemIR::File*, SemIR::LocId>> {
 public:
  explicit FileEmitter(Diagnostics::Consumer* consumer,
                       const Parse::GetTreeAndSubtreesStore* getters)
      : Emitter(consumer), getters_(getters) {}

 protected:
  auto ConvertLoc(std::pair<const SemIR::File*, SemIR::LocId> loc,
                  ContextFnT /*context_fn*/) const
      -> Diagnostics::ConvertedLoc override {
    return SemIR::DiagnosticLocConverter(getters_, loc.first)
        .Convert(loc.second, Parse::LocExtent::DeclaredName);
  }

 private:
  const Parse::GetTreeAndSubtreesStore* getters_;
};
}  // namespace

auto Context::RecordDefinition(const llvm::GlobalValue* global,
                               const SemIR::File* file, SemIR::LocId loc_id)
    -> bool {
  auto [it, inserted] = definitions_.insert({global, {file, loc_id}});
  if (inserted || it->second.first == file) {
    return true;
  }
  CARBON_CHECK(consumer_, "Several files need a diagnostic consumer");
  FileEmitter emitter(consumer_, tree_and_subtrees_getters_);
  CARBON_DIAGNOSTIC(
      CompileDuplicateSymbol, Error,
      "definition of the symbol `{0}`, which another file defines "
      "too",
      std::string);
  CARBON_DIAGNOSTIC_LABEL(CompileDuplicateSymbolOther, "other definition");
  emitter.Build({file, loc_id}, CompileDuplicateSymbol, global->getName().str())
      .Attach(it->second, CompileDuplicateSymbolOther)
      .Emit();
  return false;
}

auto Context::LowerPendingDefinitions() -> void {
  // Lower function definitions for generics.
  for (auto [file_context, function_id, specific_id] :
       GrowingRange(specific_function_definitions_)) {
    file_context->BuildFunctionDefinition(function_id, specific_id);
  }
}

// Adds `init`, which initializes the global variables of a Carbon file, to the
// functions that run at the start of the program. It can use the C++ globals of
// the file, so it runs after their constructors, for which Clang has already
// made the list.
static auto AddGlobalInit(llvm::Module& llvm_module, llvm::Function& init)
    -> void {
  if (auto* ctors = llvm_module.getNamedGlobal("llvm.global_ctors")) {
    // Functions of the same priority run in the order of the list, with an
    // exception on ELF: an entry with a key (its third part), such as that of
    // an `inline` variable, has a section of its own. The other entries share
    // one, which is where the first of them is. Move the entries with a key to
    // the front, so that `init` runs after them too. C++ does not order the
    // variables that this moves apart.
    auto* list = cast<llvm::ConstantArray>(ctors->getInitializer());
    llvm::SmallVector<llvm::Constant*> entries;
    for (auto* entry : list->operand_values()) {
      entries.push_back(cast<llvm::Constant>(entry));
    }
    std::stable_partition(entries.begin(), entries.end(),
                          [](llvm::Constant* entry) {
                            return !cast<llvm::ConstantStruct>(entry)
                                        ->getOperand(2)
                                        ->isNullValue();
                          });
    ctors->setInitializer(llvm::ConstantArray::get(list->getType(), entries));

    // LLVM runs initializers at compile time if it can, also before an earlier
    // one that it can't run. It must not do that with `init`.
    auto* type =
        llvm::FunctionType::get(llvm::Type::getVoidTy(llvm_module.getContext()),
                                /*isVarArg=*/false);
    auto* barrier = llvm::InlineAsm::get(type, "", "~{memory}",
                                         /*hasSideEffects=*/true);
    llvm::CallInst::Create(type, barrier, "",
                           init.getEntryBlock().getFirstNonPHIOrAlloca());
  }

  // This is the priority of the constructors of C++ globals.
  llvm::appendToGlobalCtors(llvm_module, &init, /*Priority=*/65535);
}

using ImplFiles =
    llvm::DenseMap<const SemIR::File*, llvm::SmallVector<const SemIR::File*>>;

// Appends `file` to `order`: after the files that it imports, and before the
// implementation files of its library. So a file that imports a library comes
// after its implementation files too, except if one of them imports that file.
static auto AddInImportOrder(const SemIR::File* file,
                             const ImplFiles& impl_files,
                             llvm::SetVector<const SemIR::File*>& order,
                             llvm::SmallPtrSetImpl<const SemIR::File*>& visited)
    -> void {
  if (!visited.insert(file).second) {
    return;
  }
  for (const auto& import_ir : file->import_irs().values()) {
    if (import_ir.sem_ir && import_ir.sem_ir != file) {
      AddInImportOrder(import_ir.sem_ir, impl_files, order, visited);
    }
  }
  order.insert(file);
  for (const auto* impl_file : impl_files.lookup(file)) {
    AddInImportOrder(impl_file, impl_files, order, visited);
  }
}

// Makes one function that initializes the global variables of all files. A file
// comes after those that it imports, and its C++ variables before its Carbon
// variables.
static auto AddProgramInit(
    llvm::Module& llvm_module, llvm::ArrayRef<const SemIR::File*> files,
    llvm::ArrayRef<std::pair<const SemIR::File*, llvm::Function*>> inits)
    -> void {
  constexpr llvm::StringRef Prefix = "_C__file_end.";
  auto& llvm_context = llvm_module.getContext();
  llvm::StringMap<llvm::SmallVector<llvm::Function*>> groups;
  llvm::SmallVector<llvm::Function*> pending;
  // Returns the name of the marker that `function` calls.
  auto get_marker = [&](llvm::Function& function) -> llvm::StringRef {
    for (auto& inst : llvm::instructions(function)) {
      if (auto* call = dyn_cast<llvm::CallBase>(&inst)) {
        if (auto* callee = call->getCalledFunction();
            callee && callee->getName().starts_with(Prefix)) {
          return callee->getName();
        }
      }
    }
    return "";
  };
  auto add = [&](llvm::Function* function) {
    if (auto marker = get_marker(*function); !marker.empty()) {
      llvm::append_range(groups[marker], pending);
      pending.clear();
    } else {
      pending.push_back(function);
    }
  };

  llvm::SmallVector<llvm::Constant*> other_entries;
  llvm::SmallVector<llvm::Function*> in_file_order;
  llvm::SmallVector<llvm::Function*> unordered;
  if (auto* ctors = llvm_module.getNamedGlobal("llvm.global_ctors")) {
    for (auto* operand :
         cast<llvm::ConstantArray>(ctors->getInitializer())->operand_values()) {
      auto* entry = cast<llvm::ConstantStruct>(operand);
      auto* function = cast<llvm::Function>(entry->getOperand(1));
      if (cast<llvm::ConstantInt>(entry->getOperand(0))->getZExtValue() !=
          65535) {
        other_entries.push_back(entry);
      } else if (function->getName().starts_with("_GLOBAL__sub_I_")) {
        for (auto& inst : llvm::instructions(*function)) {
          if (auto* call = dyn_cast<llvm::CallBase>(&inst)) {
            in_file_order.push_back(call->getCalledFunction());
          }
        }
      } else {
        // The linker can drop the group of an `inline` variable.
        function->setComdat(nullptr);
        add(function);
      }
    }
    unordered = std::exchange(pending, {});
    ctors->eraseFromParent();
  }
  for (auto* function : in_file_order) {
    add(function);
  }

  auto* type = llvm::FunctionType::get(llvm::Type::getVoidTy(llvm_context),
                                       /*isVarArg=*/false);
  auto* start = llvm::Function::Create(type, llvm::Function::InternalLinkage,
                                       "_C__program_init", llvm_module);
  llvm::IRBuilder<> builder(
      llvm::BasicBlock::Create(llvm_context, "entry", start));
  auto call_all = [&](llvm::ArrayRef<llvm::Function*> functions) {
    for (auto* function : functions) {
      builder.CreateCall(function);
    }
  };
  call_all(unordered);
  llvm::SetVector<const SemIR::File*> order;
  llvm::SmallPtrSet<const SemIR::File*, 16> visited;
  ImplFiles impl_files;
  for (const auto* file : files) {
    if (const auto* api =
            file->import_irs().Get(SemIR::ImportIRId::ApiForImpl).sem_ir) {
      impl_files[api].push_back(file);
    }
  }
  for (const auto* file : files) {
    AddInImportOrder(file, impl_files, order, visited);
  }
  for (const auto* file : order) {
    call_all(groups[llvm::formatv("{0}{1:x-}", Prefix,
                                  llvm::xxh3_64bits(file->filename()))
                        .str()]);
    for (auto [init_file, init] : inits) {
      if (init_file == file) {
        builder.CreateCall(init);
      }
    }
  }
  call_all(pending);
  bool is_empty = start->getEntryBlock().empty();
  builder.CreateRetVoid();

  for (auto& function : llvm::make_early_inc_range(llvm_module)) {
    if (function.getName().starts_with("_GLOBAL__sub_I_")) {
      function.eraseFromParent();
    } else if (function.getName().starts_with(Prefix)) {
      for (auto* user : llvm::make_early_inc_range(function.users())) {
        auto* call = cast<llvm::CallBase>(user);
        call->replaceAllUsesWith(llvm::Constant::getNullValue(call->getType()));
        call->eraseFromParent();
      }
      function.eraseFromParent();
    }
  }
  if (is_empty) {
    start->eraseFromParent();
  } else {
    llvm::appendToGlobalCtors(llvm_module, start, /*Priority=*/65535);
  }
  for (auto* entry : other_entries) {
    llvm::appendToGlobalCtors(
        llvm_module, cast<llvm::Function>(entry->getOperand(1)),
        cast<llvm::ConstantInt>(entry->getOperand(0))->getZExtValue(),
        cast<llvm::Constant>(entry->getOperand(2)));
  }
}

auto Context::ReplaceInexactFunction(llvm::Function* old_function,
                                     llvm::Function* new_function) -> void {
  old_function->replaceAllUsesWith(new_function);
  new_function->takeName(old_function);
  for (auto& file_context : file_contexts_.values()) {
    if (file_context) {
      file_context->ReplaceFunction(old_function, new_function);
    }
  }
  old_function->eraseFromParent();
}

// Clang emits T marker(T*) as a write into a fresh sret slot. The only
// consumer of that slot must be one indirect operand of the selected call.
// Follow that use, so no other argument or result needs an ABI slot count.
auto Context::PreparedCall::Resolve() const -> bool {
  auto fail = [&](llvm::StringRef reason) {
    auto& diags = expr->getDirectCallee()->getASTContext().getDiagnostics();
    diags.Report(expr->getExprLoc(),
                 diags.getCustomDiagID(
                     clang::DiagnosticsEngine::Error,
                     "cannot pass initialized C++ parameter directly (%0)"))
        << reason;
    return false;
  };
  auto* wrapper =
      llvm::dyn_cast_or_null<llvm::Function>(static_cast<llvm::Value*>(thunk));
  if (!wrapper || wrapper->isDeclaration() || !target || arguments.empty()) {
    return fail("parameter ABI");
  }

  struct Replacement {
    llvm::CallInst* init;
    llvm::AllocaInst* storage;
    unsigned index;
  };
  llvm::SmallVector<Replacement, 2> replacements;
  llvm::SmallVector<llvm::Instruction*, 4> lifetimes;
  llvm::DominatorTree dominators(*wrapper);
  llvm::CallBase* call = nullptr;
  for (const auto& arg : arguments) {
    auto* marker = llvm::dyn_cast_or_null<llvm::Function>(
        static_cast<llvm::Value*>(arg.marker));
    if (!marker || !marker->isDeclaration() || !marker->hasOneUse()) {
      return fail("initialization marker");
    }
    auto* init = llvm::dyn_cast<llvm::CallInst>(*marker->user_begin());
    if (!init || init->getFunction() != wrapper ||
        init->getCalledFunction() != marker || !init->doesNotThrow() ||
        !init->getType()->isVoidTy() || init->arg_size() != 2) {
      return fail("initializer call");
    }
    // With a shared C++ AST another file can supply the wrapper body.
    // The same Carbon class can have distinct LLVM types in the two files.
    // Check its size and alignment against the caller, and require an exact
    // type match between the marker and its storage in the emitted body.
    auto* result_type = init->getAttributes().getParamStructRetType(0);
    if (!result_type || !result_type->isSized() ||
        init->getDataLayout().getTypeAllocSize(result_type) != arg.size ||
        init->getParamAlign(0).valueOrOne().value() > arg.alignment) {
      return fail("initializer result");
    }
    auto* storage = llvm::dyn_cast<llvm::AllocaInst>(init->getArgOperand(0));
    if (!storage || !storage->isStaticAlloca() ||
        storage->isArrayAllocation() ||
        storage->getAllocatedType() != result_type ||
        storage->getAddressSpace() ||
        init->getArgOperand(1)->getType() != storage->getType()) {
      return fail("initializer storage");
    }

    llvm::Use* operand = nullptr;
    for (auto& use : storage->uses()) {
      if (&use == &init->getArgOperandUse(0)) {
        continue;
      }
      if (auto* inst = llvm::dyn_cast<llvm::Instruction>(use.getUser());
          inst && inst->isLifetimeStartOrEnd()) {
        lifetimes.push_back(inst);
        continue;
      }
      auto* user = llvm::dyn_cast<llvm::CallBase>(use.getUser());
      if (operand || !user || !user->isArgOperand(&use) ||
          user->getFunction() != wrapper ||
          user->getCalledOperand() != target ||
          user->getCallingConv() != llvm::CallingConv::C ||
          (call && call != user) || !dominators.dominates(init, user)) {
        return fail("initializer has an unexpected use");
      }
      call = user;
      operand = &use;
    }
    if (!operand) {
      return fail("missing parameter operand");
    }
    unsigned i = call->getArgOperandNo(operand);
    auto attrs = call->getAttributes();
    if (attrs.hasParamAttr(i, llvm::Attribute::StructRet) ||
        attrs.hasParamAttr(i, llvm::Attribute::ByVal) ||
        attrs.hasParamAttr(i, llvm::Attribute::ByRef) ||
        attrs.hasParamAttr(i, llvm::Attribute::InAlloca) ||
        attrs.hasParamAttr(i, llvm::Attribute::Preallocated) ||
        attrs.hasParamAttr(i, llvm::Attribute::InReg) ||
        attrs.hasParamAttr(i, llvm::Attribute::NoAlias) ||
        call->getParamAlign(i).valueOrOne().value() > arg.alignment ||
        call->getParamDereferenceableBytes(i) > arg.size ||
        call->getParamDereferenceableOrNullBytes(i) > arg.size ||
        llvm::any_of(replacements, [i](auto r) { return r.index == i; })) {
      return fail("incompatible parameter operand");
    }
    replacements.push_back({init, storage, i});
  }

  // The caller's destructor can observe writes even across an unwind. An
  // earlier declaration of the same symbol can carry stale guarantees.
  auto* callee = llvm::dyn_cast<llvm::Function>(
      call->getCalledOperand()->stripPointerCastsAndAliases());
  for (auto* lifetime : lifetimes) {
    lifetime->eraseFromParent();
  }
  for (auto [init, storage, i] : replacements) {
    call->setArgOperand(i, init->getArgOperand(1));
    for (auto attr :
         {llvm::Attribute::DeadOnReturn, llvm::Attribute::DeadOnUnwind}) {
      call->removeParamAttr(i, attr);
      if (callee && callee->getFunctionType() == call->getFunctionType() &&
          callee->getCallingConv() == call->getCallingConv()) {
        callee->removeParamAttr(i, attr);
      }
    }
    auto* marker = init->getCalledFunction();
    init->eraseFromParent();
    storage->eraseFromParent();
    marker->eraseFromParent();
  }
  return true;
}

auto Context::Finalize() && -> std::unique_ptr<llvm::Module> {
  LowerPendingDefinitions();

  for (auto& file_context : file_contexts_.values()) {
    if (file_context && !file_context->Finalize()) {
      return nullptr;
    }
  }

  for (const auto& prepared : prepared_calls_) {
    if (!prepared.Resolve()) {
      return nullptr;
    }
  }

  // Clang expects that there is no list of constructors before it finishes the
  // translation unit, so this has to wait until then.
  if (files_.size() > 1) {
    AddProgramInit(*llvm_module_, files_, global_inits_);
  } else {
    for (auto [_, global_init] : global_inits_) {
      AddGlobalInit(*llvm_module_, *global_init);
    }
  }

  if (di_compile_unit_) {
    CheckOrAddModuleFlag(*llvm_module_, llvm::Module::Max, "Dwarf Version", 5);
    CheckOrAddModuleFlag(*llvm_module_, llvm::Module::Warning,
                         "Debug Info Version", llvm::DEBUG_METADATA_VERSION);
  }

  return cpp_code_generator_ ? std::unique_ptr<llvm::Module>(
                                   cpp_code_generator_->ReleaseModule())
                             : std::move(llvm_module_owner_);
}

auto Context::BuildDICompileUnit(llvm::StringRef module_name,
                                 llvm::Module& /*llvm_module*/,
                                 llvm::DIBuilder& di_builder)
    -> llvm::DICompileUnit* {
  // TODO: Include directory path in the compile_unit_file.
  llvm::DIFile* compile_unit_file = di_builder.createFile(module_name, "");
  // TODO: Introduce a new language code for Carbon. C++ works well for now
  // since it's something debuggers will already know/have support for at least.
  return di_builder.createCompileUnit(llvm::dwarf::DW_LANG_C_plus_plus,
                                      compile_unit_file, "carbon",
                                      /*isOptimized=*/false, /*Flags=*/"",
                                      /*RV=*/0);
}

auto Context::GetLocForDI(SemIR::AbsoluteNodeRef abs_node_id) -> LocForDI {
  if (abs_node_id.is_cpp()) {
    const SemIR::File* file = abs_node_id.file();
    // TODO: Consider asking our cpp_code_generator to map the location to a
    // debug location, in order to use Clang's rules for (eg) macro handling.
    auto loc = file->clang_source_locs()
                   .Get(abs_node_id.clang_source_loc_id())
                   .getBegin();
    auto presumed_loc = file->cpp_file()->source_manager().getPresumedLoc(loc);
    return {
        .filename = presumed_loc.getFilename(),
        .line_number = static_cast<int32_t>(presumed_loc.getLine()),
        .column_number = static_cast<int32_t>(presumed_loc.getColumn()),
    };
  }

  const auto& tree_and_subtrees =
      tree_and_subtrees_getters().Get(abs_node_id.check_ir_id())();
  const auto& tokens = tree_and_subtrees.tree().tokens();

  if (abs_node_id.node_id().has_value()) {
    auto token =
        tree_and_subtrees.GetSubtreeTokenRange(abs_node_id.node_id()).begin;
    return {.filename = tokens.source().filename(),
            .line_number = tokens.GetLineNumber(token),
            .column_number = tokens.GetColumnNumber(token)};
  } else {
    return {.filename = tokens.source().filename(),
            .line_number = 0,
            .column_number = 0};
  }
}

}  // namespace Carbon::Lower
