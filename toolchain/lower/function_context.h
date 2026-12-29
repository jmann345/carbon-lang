// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_LOWER_FUNCTION_CONTEXT_H_
#define CARBON_TOOLCHAIN_LOWER_FUNCTION_CONTEXT_H_

#include <type_traits>

#include "common/map.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/STLFunctionalExtras.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/LLVMContext.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/Value.h"
#include "llvm/Support/Alignment.h"
#include "toolchain/lower/file_context.h"
#include "toolchain/lower/specific_coalescer.h"
#include "toolchain/lower/type.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Lower {

// Context and shared functionality for lowering handlers that produce an
// `llvm::Function` definition.
class FunctionContext {
 public:
  // `function` must not be null. `function_fingerprint` and `di_subprogram` may
  // be null (see members).
  explicit FunctionContext(
      FileContext& file_context, llvm::Function* function,
      FileContext& specific_file_context,
      SemIR::FunctionId specific_sem_ir_function_id,
      SemIR::SpecificId specific_id, SemIR::GenericId generic_id,
      SpecificCoalescer::SpecificFunctionFingerprint* function_fingerprint,
      llvm::DISubprogram* di_subprogram, llvm::raw_ostream* vlog_stream);

  // Describes a function's body fingerprint while creating the function body.
  // The final fingerprint is stored in the `FileContext` as a
  // `SpecificFunctionFingerprint`.
  //
  // Create two function fingerprints, where both fingerprints include data
  // that's evaluated (and hence lowered) differently based on the
  // `SpecificId`. `common_fingerprint` includes global values, types
  // and `FunctionId` for functions called inside the function body.
  // `specific_fingerprint` includes `SpecificId`s for functions called.
  //
  // For two specifics of the same generic:
  // - If `common_fingerprint` is different, the specifics cannot be coalesced.
  // - If `common_fingerprint` and `specific_fingerprint` are the
  //   same, the specifics can be coalesced without additional checks.
  // - If `common_fingerprint` is the same but `specific_fingerprint` is
  //   different, additional checks are needed, i.e. inspecting the non-hashed
  //   `SpecificId`s.
  //
  // TODO: Consider optimizations for repeated entries in both fingerprints.
  struct LoweringFunctionFingerprint {
    llvm::BLAKE3 common_fingerprint;
    llvm::BLAKE3 specific_fingerprint;
  };

  // A type in a particular file. This is used when lowering a specific and we
  // find a type that might be from the specific rather than the generic. By
  // convention, this represents a type that has not yet been added to the
  // specific fingerprint.
  struct TypeInFile {
    const SemIR::File* file;
    SemIR::TypeId type_id;

    auto GetPointeeType() -> TypeInFile {
      return {.file = file, .type_id = file->GetPointeeType(type_id)};
    }
  };

  // A value representation in a particular file. By convention, this represents
  // a value representation whose kind has been added to the fingerprint but
  // whose type has not.
  struct ValueReprInFile {
    const SemIR::File* file;
    SemIR::ValueRepr repr;

    auto type() -> TypeInFile {
      return {.file = file, .type_id = repr.type_id};
    }
  };

  // An inst in a particular file.
  struct InstInFile {
    const SemIR::File* file;
    SemIR::InstId inst_id;
  };

  // Returns a basic block corresponding to the start of the given semantics
  // block, and enqueues it for emission.
  auto GetBlock(SemIR::InstBlockId block_id) -> llvm::BasicBlock*;

  // If we have not yet allocated a `BasicBlock` for this `block_id`, set it to
  // `block`, and enqueue `block_id` for emission. Returns whether we set the
  // block.
  auto TryToReuseBlock(SemIR::InstBlockId block_id, llvm::BasicBlock* block)
      -> bool;

  // Builds LLVM IR for the sequence of instructions in `block_id`.
  auto LowerBlockContents(SemIR::InstBlockId block_id) -> void;

  // Builds LLVM IR for the specified instruction.
  auto LowerInst(SemIR::InstId inst_id) -> void;

  // Builds LLVM IR for the body of a pack expansion of `arity` elements, once
  // per element, with the iteration's `PackIndex` lowered to the element's
  // index (docs/design/variadics.md, "Execution Semantics": the body is
  // executed N times, with `$I` ranging from 0 to N - 1). `finish_iteration`,
  // if given, is called with the index after each iteration's body, while the
  // values that the iteration computed are still available; they are
  // discarded before the next iteration.
  auto LowerPackExpansionBody(
      uint64_t arity, SemIR::InstBlockId body_block_id,
      llvm::function_ref<auto(uint64_t index)->void> finish_iteration = {})
      -> void;

  // Returns the pack index of the current iteration of the pack expansion being
  // lowered, if any.
  auto current_pack_index() const -> std::optional<uint64_t> {
    return pack_index_;
  }

  // Returns the pack index of the current iteration of the pack expansion
  // being lowered.
  auto pack_index() const -> uint64_t {
    CARBON_CHECK(pack_index_, "Pack index used outside a pack expansion");
    return *pack_index_;
  }

  // Returns the block that the current iteration of the pack expansion being
  // lowered continues in when its body ends with `PackExpansionNext`: the next
  // iteration's first block, or after the last iteration the block in which the
  // code after the expansion is lowered.
  auto pack_expansion_next_block() const -> llvm::BasicBlock* {
    CARBON_CHECK(
        pack_expansion_next_block_,
        "PackExpansionNext outside a pack expansion with control flow");
    return pack_expansion_next_block_;
  }

  // The storage that the elements of the destination `dest_id` of a
  // `PackSegmentInit` are initialized in while its body is lowered, when its
  // tuple is initialized by copy and so has no storage of its own, or null.
  auto pack_segment_storage(SemIR::InstId dest_id) const -> llvm::Value* {
    return dest_id == pack_segment_dest_id_ ? pack_segment_storage_ : nullptr;
  }
  auto set_pack_segment_storage(SemIR::InstId dest_id, llvm::Value* storage)
      -> void {
    pack_segment_dest_id_ = dest_id;
    pack_segment_storage_ = storage;
  }

  // Returns a phi node corresponding to the block argument of the given basic
  // block.
  auto GetBlockArg(SemIR::InstBlockId block_id, TypeInFile type)
      -> llvm::PHINode*;

  // Returns whether the instruction is a symbolic constant of a generic other
  // than the one of the function being lowered.
  auto IsConstantOfOtherGeneric(SemIR::InstId inst_id) -> bool;

  // Returns whether the given instruction is treated as a constant in this
  // function: no instructions are emitted for it, and `GetValue` returns the
  // lowered constant. For template-dependent instructions this requires looking
  // in the specific, as we do not discover whether they are actually constant
  // until instantiation. An instruction that refers to a temporary object is
  // not treated as a constant, even if it has a constant value, unless this
  // function doesn't make the object: a compile-time parameter, a call to a
  // `musteval` function, and an instruction of a kind that isn't lowered.
  auto IsConstant(SemIR::InstId) -> bool;

  // Returns a value for the given instruction.
  //
  // If `require_value` is true, the instruction is required to have emitted a
  // value or have a concrete constant in the current specific, and will CHECK
  // if these conditions are not met. If `require_value` is false, `nullptr`
  // will be returned instead if there is no value for the instruction.
  auto GetValue(SemIR::InstId inst_id, bool require_value = true)
      -> llvm::Value*;

  // Returns whether `GetValue(inst_id)` serves a constant's VALUE
  // representation rather than an address. A reference-category instruction
  // can constant-fold to a value-category constant (for example a
  // `ClassElementAccess` into a constant-bound aggregate `let`); `LowerInst`
  // then skips it and `GetValue` serves `FileContext::GetConstant`'s result,
  // which for a value-category constant of non-pointer value representation
  // is the constant's value itself, not the referenced object's address.
  // Consumers that load from a reference operand (`AcquireValue`'s copy arm)
  // must check this before emitting the load.
  auto GetValueServesConstantValueRep(SemIR::InstId inst_id) -> bool;

  // Sets the value for the given instruction.
  auto SetLocal(SemIR::InstId inst_id, llvm::Value* value) -> void {
    bool added = locals_.Insert(inst_id, value).is_inserted();
    CARBON_CHECK(added, "Duplicate local insert: {0} {1}", inst_id,
                 sem_ir().insts().Get(inst_id));
    if (pack_index_) {
      pack_iteration_locals_.push_back(inst_id);
    }
  }

  // Returns whether a lowered value has been set for the given instruction.
  auto HasLocal(SemIR::InstId inst_id) -> bool {
    return static_cast<bool>(locals_.Lookup(inst_id));
  }

  // Marks an instruction as the return slot of the generic, in a specific that
  // returns by copy and so is given none. The generic can still use the slot,
  // for example for a `returned var`: `GetValue` then creates local storage for
  // it.
  auto AddMissingReturnSlot(SemIR::InstId inst_id) -> void {
    missing_return_slot_ids_.push_back(inst_id);
  }

  // Sets the value of an instruction to that of another one, if it has one; see
  // `GetValue` for `require_value`. This is no use of a missing return slot.
  auto ForwardValue(SemIR::InstId inst_id, SemIR::InstId from_id,
                    bool require_value = true) -> void {
    if (llvm::is_contained(missing_return_slot_ids_, from_id)) {
      AddMissingReturnSlot(inst_id);
    } else if (auto* value = GetValue(from_id, require_value)) {
      SetLocal(inst_id, value);
    }
  }

  // Returns a lowered type for the given type_id in the given file. This adds
  // the specified type to the fingerprint.
  auto GetType(TypeInFile type) -> llvm::Type* {
    auto* llvm_type = GetFileContext(type.file).GetType(type.type_id);
    AddTypeToCurrentFingerprint(llvm_type);
    return llvm_type;
  }

  // Returns the type of an element in an array of the given type, whose size is
  // the distance between two elements. See `BuildArrayElementType`. This adds
  // the type to the fingerprint.
  auto GetArrayElementType(TypeInFile type) -> llvm::Type* {
    auto* llvm_type =
        BuildArrayElementType(GetFileContext(type.file), type.type_id);
    AddTypeToCurrentFingerprint(llvm_type);
    return llvm_type;
  }

  // Returns the alignment of the given type_id. This adds the alignment to the
  // fingerprint.
  auto GetAlignment(TypeInFile type) -> llvm::Align {
    auto align = GetFileContext(type.file).GetAlignment(type.type_id);
    AddIntToCurrentFingerprint(align.value());
    return align;
  }

  // Returns the type of the given instruction in the current specific.
  auto GetTypeOfInst(SemIR::InstId inst_id) -> llvm::Type* {
    return GetType(GetTypeIdOfInst(inst_id));
  }

  // Returns the type of the given instruction in the current specific.
  auto GetTypeIdOfInst(SemIR::InstId inst_id) -> TypeInFile;

  // Returns the value representation of the given type. This adds the kind of
  // value representation, but not the underlying type, to the fingerprint.
  auto GetValueRepr(TypeInFile type) -> ValueReprInFile;

  // Returns the initializing representation of the given type. This adds the
  // kind of initializing representation to the fingerprint.
  auto GetInitRepr(TypeInFile type) -> SemIR::InitRepr;

  // Returns whether an `AssignStorage` of the given type is temporary storage,
  // rather than the left operand of the assignment. This adds the result to the
  // fingerprint.
  auto IsAssignedThroughTemporary(TypeInFile type) -> bool;

  // Returns whether the storage argument of the initializer `init_id` is within
  // the object that `object_id` refers to. This adds the result to the
  // fingerprint.
  auto IsInitPartOf(SemIR::InstId init_id, SemIR::InstId object_id) -> bool;

  // Returns a lowered value to use for a value of type `type`.
  auto GetTypeAsValue() -> llvm::Value* {
    return file_context_->GetTypeAsValue();
  }

  // Returns a lowered value to use for a value of literal type.
  auto GetLiteralAsValue() -> llvm::Constant* {
    return file_context_->GetLiteralAsValue();
  }

  // Create a synthetic block that corresponds to no SemIR::InstBlockId. Such
  // a block should only ever have a single predecessor, and is used when we
  // need multiple `llvm::BasicBlock`s to model the linear control flow in a
  // single SemIR::File block.
  auto MakeSyntheticBlock() -> llvm::BasicBlock*;

  // Determine whether block is the most recently created synthetic block.
  auto IsCurrentSyntheticBlock(llvm::BasicBlock* block) -> bool {
    return synthetic_block_ == block;
  }

  // Creates storage for an object of the given type, which lives as long as the
  // scope of the instruction being lowered. In a function, this is an alloca
  // instruction in the entry block, and the lifetime of the storage starts
  // here. In `__global_init`, this is a global variable.
  auto CreateStorage(TypeInFile type, const llvm::Twine& name = llvm::Twine())
      -> llvm::Value*;

  // Returns the debug location to associate with the specified instruction.
  auto GetDebugLoc(SemIR::InstId inst_id) -> llvm::DebugLoc;

  // Returns the element types of `type` if it is a tuple or struct type, or a
  // qualified type or an adapter of one, whose value representation holds its
  // elements' value representations (`ValueRepr::ValueAggregate`).
  auto GetValueAggregateElementTypes(TypeInFile type)
      -> std::optional<llvm::SmallVector<TypeInFile>>;

  // Forms the value representation of the object of type `type` at `addr`.
  // `element_types` is what `GetValueAggregateElementTypes` returns for `type`.
  // This is the opposite of `CopyValueReprToObject`.
  auto AcquireValueAggregate(TypeInFile type,
                             llvm::SmallVector<TypeInFile> element_types,
                             llvm::Value* addr) -> llvm::Value*;

  // Emits a load of an object representation of type `type`.
  auto LoadObject(TypeInFile type, llvm::Value* addr, llvm::Twine name = "")
      -> llvm::Value*;

  // Emits a store of an object representation of type `type`.
  auto StoreObject(TypeInFile type, llvm::Value* value, llvm::Value* addr)
      -> void;

  // A pointer to a packed subobject can have less alignment than the type.
  // Use the guarantee on this address, which defaults to one byte.
  auto GetAccessAlignment(llvm::Value* addr) -> llvm::Align {
    auto align = addr->getPointerAlignment(llvm_module().getDataLayout());
    AddIntToCurrentFingerprint(align.value());
    return align;
  }

  // Emits an object representation copy for type `type` from `source` to
  // `dest`, which must be pointers to `type` objects.
  auto CopyObject(TypeInFile type, llvm::Value* source, llvm::Value* dest,
                  bool is_volatile = false) -> void;

  // Emits a value copy for type `type` from `source_id` to `dest_id`.
  // `source_id` must produce a value representation for `type`, and
  // `dest_id` must be a pointer to a `type` object.
  auto CopyValue(TypeInFile type, SemIR::InstId source_id,
                 SemIR::InstId dest_id) -> void;

  // Emits the instructions necessary to initialize the storage at `dest_id`
  // from the initializing expression `source_id`. This assumes the instructions
  // for `source_id` have already been emitted, so it's a no-op if the
  // initialization was performed in-place, and otherwise performs a store or a
  // copy. No instructions are emitted for a constant `source_id`, so its value
  // is always stored or copied.
  auto InitializeStorage(TypeInFile type, SemIR::InstId dest_id,
                         SemIR::InstId source_id) -> void;

  // Returns whether `source_id` is a value parameter, so that initializing
  // storage in place from it has to copy it.
  auto IsValueParamSource(SemIR::InstId source_id) -> bool;

  // Emits the instructions necessary to perform the initialization described by
  // `init_id` in-place in its storage.
  auto InitializeStorage(SemIR::InstId init_id) -> void;

  // When fingerprinting for a specific, adds the call, found in the function
  // body, to <function_id, specific_id>. `function_id` and `specific_id` are
  // IDs within the file identified by `function_file_id`.
  auto AddCallToCurrentFingerprint(SemIR::CheckIRId file_id,
                                   SemIR::FunctionId function_id,
                                   SemIR::SpecificId specific_id) -> void;

  // When fingerprinting for a specific, adds an integer.
  auto AddIntToCurrentFingerprint(uint64_t value) -> void;

  // When fingerprinting for a specific, adds an enumerator value.
  template <typename T>
    requires(std::is_enum_v<T>)
  auto AddEnumToCurrentFingerprint(T value) -> void {
    AddIntToCurrentFingerprint(static_cast<uint64_t>(value));
  }

  // When fingerprinting for a specific, adds the type.
  auto AddTypeToCurrentFingerprint(llvm::Type* type) -> void;

  // When fingerprinting for a specific of a template, adds the given
  // instruction.
  auto AddInstToCurrentFingerprint(SemIR::InstId inst_id) -> void;

  // When fingerprinting for a specific, adds the global.
  auto AddGlobalToCurrentFingerprint(llvm::Value* global) -> void;

  // Emits the final function fingerprints. Only called when function lowering
  // is complete.
  auto EmitFinalFingerprint() -> void;

  // Returns the FileContext to use for lowering in the given file.
  auto GetFileContext(const SemIR::File* file) -> FileContext& {
    // Avoid hash table lookup for the expected files.
    if (file == &sem_ir()) {
      return *file_context_;
    }
    if (file == &specific_sem_ir()) {
      return *specific_file_context_;
    }
    return file_context_->context().GetFileContext(file);
  }

  auto llvm_context() -> llvm::LLVMContext& {
    return file_context_->llvm_context();
  }
  auto llvm_module() -> llvm::Module& { return file_context_->llvm_module(); }
  auto llvm_function() -> llvm::Function& { return *function_; }
  auto builder() -> llvm::IRBuilderBase& { return builder_; }
  auto sem_ir() -> const SemIR::File& { return file_context_->sem_ir(); }

  // The file context for the file that `specific_id()` is within.
  auto specific_file_context() -> FileContext& {
    return *specific_file_context_;
  }
  // The file that `specific_id()` is within.
  auto specific_sem_ir() -> const SemIR::File& {
    return specific_file_context_->sem_ir();
  }

  auto specific_sem_ir_function_id() -> SemIR::FunctionId {
    return specific_sem_ir_function_id_;
  }

  // The specific ID for the function that is being lowered. Note that this is
  // an ID from `specific_sem_ir()`, not from `sem_ir()`.
  auto specific_id() -> SemIR::SpecificId { return specific_id_; }

  // TODO: could template on BuiltinFunctionKind if more format
  // globals are eventually needed.
  auto printf_int_format_string() -> llvm::Value* {
    auto* format_string = file_context_->printf_int_format_string();
    if (!format_string) {
      format_string = builder().CreateGlobalString("%d\n", "printf.int.format");
      file_context_->SetPrintfIntFormatString(format_string);
    }
    return format_string;
  }

  // The stderr diagnostic of a `Result`-returning `Main.Run` that returns
  // `.Failure` (the handle.cpp `ReturnExpr` epilogue): a private global created
  // on first use like `printf_int_format_string`, shared by every `return` in
  // `Run`. `message` is the same string at every call site.
  auto entry_point_result_failure_message(llvm::StringRef message)
      -> llvm::Value* {
    auto* global = file_context_->entry_point_result_failure_message();
    if (!global) {
      global =
          builder().CreateGlobalString(message, "main.result.failure.message");
      file_context_->SetEntryPointResultFailureMessage(global);
    }
    return global;
  }

  auto GetVtable(SemIR::VtableId vtable_id, SemIR::SpecificId specific_id) const
      -> llvm::Constant* {
    return file_context_->GetVtable(vtable_id, specific_id);
  }

 private:
  // Custom instruction inserter for our IR builder. Automatically names
  // instructions.
  class Inserter : public llvm::IRBuilderDefaultInserter {
   public:
    explicit Inserter(const SemIR::InstNamer* inst_namer)
        : inst_namer_(inst_namer) {}

    // Sets the instruction we are currently emitting.
    auto SetCurrentInstId(SemIR::InstId inst_id) -> void { inst_id_ = inst_id; }

    // Returns the name of the instruction we are currently emitting, or an
    // empty string if instructions aren't named.
    auto GetCurrentInstName() const -> llvm::StringRef;

    auto InsertHelper(llvm::Instruction* inst, const llvm::Twine& name,
                      llvm::BasicBlock::iterator insert_pt) const -> void;

   private:
    // The instruction namer.
    const SemIR::InstNamer* inst_namer_;

    // The current instruction ID.
    SemIR::InstId inst_id_ = SemIR::InstId::None;
  };

  // Emits an object representation copy for type `type` from `source_id` to
  // `dest_id`. `source_id` and `dest_id` must produce pointers to `type`
  // objects.
  auto CopyObject(TypeInFile type, SemIR::InstId source_id,
                  SemIR::InstId dest_id) -> void;

  // Emits a copy of `value`, a value representation of `type`, into the object
  // at `dest_addr`: element by element for a tuple or struct type whose value
  // representation holds its elements' value representations
  // (`ValueRepr::ValueAggregate`), and otherwise as a store or an object copy.
  auto CopyValueReprToObject(TypeInFile type, llvm::Value* value,
                             llvm::Value* dest_addr) -> void;

  // Context for lowering in the file that contains this function's
  // instructions.
  FileContext* file_context_;

  // The IR function we're generating.
  llvm::Function* function_;

  // Context for lowering in the file that contains our `specific_id_`. Note
  // that this is a different file than the one referred to by `file_context_`
  // if we are lowering a specific that was generated for a generic function
  // defined in a different file.
  FileContext* specific_file_context_;

  // The function id of the function we're lowering.
  SemIR::FunctionId specific_sem_ir_function_id_;

  // The specific id, if the function is a specific.
  SemIR::SpecificId specific_id_;

  // The generic of the function being lowered, in `sem_ir()`, if any.
  SemIR::GenericId generic_id_;

  // Builder for creating code in this function. The insertion point is held at
  // the location of the current SemIR instruction.
  llvm::IRBuilder<llvm::ConstantFolder, Inserter> builder_;

  // The instruction after all allocas. This is used as the insert point for new
  // allocas.
  llvm::Instruction* after_allocas_ = nullptr;

  llvm::DISubprogram* di_subprogram_;

  // The optional vlog stream.
  llvm::raw_ostream* vlog_stream_;

  // This is initialized and populated while lowering a specific function.
  // When complete, this is used to complete the function_fingerprint_.
  LoweringFunctionFingerprint current_fingerprint_;

  // The accumulated fingerprint is owned by the FileContext and passed into
  // the FunctionContext. The function fingerprint is currently only built for
  // specific functions, otherwise, this will be nullptr.
  SpecificCoalescer::SpecificFunctionFingerprint* function_fingerprint_;

  // Maps a function's SemIR::File blocks to lowered blocks.
  Map<SemIR::InstBlockId, llvm::BasicBlock*> blocks_;

  // The synthetic block we most recently created. May be null if there is no
  // such block.
  llvm::BasicBlock* synthetic_block_ = nullptr;

  // Maps a function's SemIR::File instructions to lowered values.
  Map<SemIR::InstId, llvm::Value*> locals_;

  // See `AddMissingReturnSlot`.
  llvm::SmallVector<SemIR::InstId, 2> missing_return_slot_ids_;
  llvm::Value* missing_return_slot_ = nullptr;

  // While lowering the body of a pack expansion, the index of the current
  // element, and the instructions given a value in `locals_` during the
  // current iteration.
  std::optional<uint64_t> pack_index_;
  llvm::SmallVector<SemIR::InstId> pack_iteration_locals_;

  // See `pack_segment_storage`.
  SemIR::InstId pack_segment_dest_id_ = SemIR::InstId::None;
  llvm::Value* pack_segment_storage_ = nullptr;

  // While lowering the body of a pack expansion with control flow, the blocks
  // of its region after the first, each mapped to the block lowered for it in
  // the current iteration, or to null before the iteration reaches it. Each
  // iteration lowers every block of the region afresh, so the map is reset
  // after each iteration.
  Map<SemIR::InstBlockId, llvm::BasicBlock*> pack_iteration_blocks_;

  // See `pack_expansion_next_block`.
  llvm::BasicBlock* pack_expansion_next_block_ = nullptr;
};

namespace Internal {
// Determines whether InstT should have a `HandleInst` function.
template <typename InstT>
constexpr bool HasHandleInst =
    // is_lowered() == false indicates lowering should never see this inst kind.
    InstT::Kind.is_lowered() &&
    // Constant instructions never need to be explicitly lowered.
    InstT::Kind.constant_kind() != SemIR::InstConstantKind::Always &&
    InstT::Kind.constant_kind() != SemIR::InstConstantKind::AlwaysUnique &&
    // Instructions that always produce types don't need a `HandleInst` even if
    // they're not constant, because `type` has an empty runtime representation
    // and we assume that `InstIsType::Always` implies a lack of side effects.
    InstT::Kind.is_type() != SemIR::InstIsType::Always;

// Computes the function type to use for HandleInst for InstT.
template <typename InstT>
using FunctionTypeForHandleInst = std::conditional_t<
    HasHandleInst<InstT>,
    auto(FunctionContext& context, SemIR::InstId inst_id, InstT inst)->void,
    auto()->void>;
}  // namespace Internal

// Explicitly delete the overload generated for non-lowered instructions.
// These all produce the same signature, so we only need to delete it once.
auto HandleInst() -> void = delete;

// Provides handlers for instructions that occur in a FunctionContext. This
// should be defined for instructions for which `Internal::HasHandleInst<InstT>`
// is true. See `FunctionContext::LowerInst` for how this is used.
//
// The signature of an overload is:
//
//   auto HandleInst(FunctionContext& context, SemIR::InstId inst_id,
//                   InstT inst) -> void;
#define CARBON_SEM_IR_INST_KIND(Name) \
  Internal::FunctionTypeForHandleInst<SemIR::Name> HandleInst;
#include "toolchain/sem_ir/inst_kind.def"

}  // namespace Carbon::Lower

#endif  // CARBON_TOOLCHAIN_LOWER_FUNCTION_CONTEXT_H_
