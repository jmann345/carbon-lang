// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_LOWER_FILE_CONTEXT_H_
#define CARBON_TOOLCHAIN_LOWER_FILE_CONTEXT_H_

#include <utility>

#include "llvm/IR/ValueHandle.h"
#include "toolchain/lower/context.h"
#include "toolchain/lower/specific_coalescer.h"
#include "toolchain/lower/type.h"
#include "toolchain/parse/tree_and_subtrees.h"
#include "toolchain/sem_ir/file.h"
#include "toolchain/sem_ir/ids.h"
#include "toolchain/sem_ir/inst_namer.h"
#include "toolchain/sem_ir/mangler.h"

namespace clang {
class CodeGenerator;
class FunctionDecl;
}  // namespace clang

namespace Carbon::Lower {

// Information about how a given function declaration is lowered.
struct FunctionInfo {
  // The type of the lowered function.
  llvm::FunctionType* type;

  // The debug info type of the lowered function.
  llvm::DISubroutineType* di_type;

  // The indices of the `Call` parameter patterns that correspond to parameters
  // of the LLVM IR function, in the order of the LLVM IR parameter list. Some
  // `Call` parameters may be omitted (e.g. if they are stateless), and the
  // order may differ from the SemIR `Call` parameter list (e.g. the return
  // parameter, if any, always goes first).
  llvm::SmallVector<SemIR::CallParamIndex> lowered_param_indices;

  // The indices of any `Call` param patterns that aren't present in
  // lowered_param_pattern_ids.
  llvm::SmallVector<SemIR::CallParamIndex> unused_param_indices;

  // If the lowered function takes the address of its result as its first
  // parameter, the type of the result, otherwise null. `llvm_function` might
  // not have it as an attribute, if it was declared when a type was incomplete.
  llvm::Type* sret_type = nullptr;

  // The lowered function declaration. This is an `llvm::Function`, except for a
  // C++ function that Clang emits as an alias or an ifunc, such as most
  // destructors that are defined outside of their class.
  llvm::GlobalValue* llvm_function;

  // How the lowered function returns its result.
  ReturnKind return_kind;

  // Whether the function type information is inexact, because some component
  // type was incomplete. If this is set, the function should not be used to
  // emit a definition or a call.
  bool inexact;

  // The `Core.Result(...)` return type of a `Main.Run` entry point, if this is
  // one; see `FunctionTypeInfo::entry_point_result_type_id`.
  SemIR::TypeId entry_point_result_type_id = SemIR::TypeId::None;
};

class FunctionContext;

// Context and shared functionality for lowering within a SemIR file.
class FileContext {
 public:
  using LoweredConstantStore =
      FixedSizeValueStore<SemIR::InstId, llvm::Constant*,
                          Tag<SemIR::CheckIRId>>;

  explicit FileContext(Context& context, const SemIR::File& sem_ir,
                       const SemIR::InstNamer* inst_namer,
                       llvm::raw_ostream* vlog_stream);

  // Prepares to lower code in this IR, by precomputing needed LLVM types,
  // constants, declarations, etc. Should only be called once, before we lower
  // anything in this file.
  auto PrepareToLower() -> void;

  // Lowers all the definitions provided by the SemIR::File to LLVM IR.
  auto LowerDefinitions() -> void;

  // Finish lowering. Returns false if Clang diagnosed an error and
  // discarded the LLVM module.
  auto Finalize() -> bool;

  // Gets a callable's function. Returns nullptr for a builtin or a function we
  // have not lowered.
  auto GetFunction(SemIR::FunctionId function_id,
                   SemIR::SpecificId specific_id = SemIR::SpecificId::None)
      -> llvm::GlobalValue* {
    const auto& function_info = GetFunctionInfo(function_id, specific_id);
    return function_info ? function_info->llvm_function : nullptr;
  }

  // Returns the FunctionInfo for the given function in the given specific, if
  // it has already been computed.
  auto GetFunctionInfo(SemIR::FunctionId function_id,
                       SemIR::SpecificId specific_id)
      -> std::optional<FunctionInfo>& {
    return specific_id.has_value() ? specific_functions_.Get(specific_id)
                                   : functions_.Get(function_id);
  }

  // Returns the FunctionInfo for the given function in the given specific. If
  // it's not already available, this function will compute it, including
  // creating the `llvm::Function` for it. Returns nullopt for a builtin.
  //
  // The fallback information is used if the specific function has incomplete
  // types.
  auto GetOrCreateFunctionInfo(
      SemIR::FunctionId function_id, SemIR::SpecificId specific_id,
      FileContext* fallback_file = nullptr,
      SemIR::FunctionId fallback_function_id = SemIR::FunctionId::None,
      SemIR::SpecificId fallback_specific_id = SemIR::SpecificId::None)
      -> std::optional<FunctionInfo>&;

  // Points every function info of this file that refers to `old_function` at
  // `new_function` instead. Only `llvm_function` changes: an info that was
  // inexact keeps `inexact` and its `void()` type, which is safe because an
  // inexact info is never used for a call or a definition.
  auto ReplaceFunction(llvm::Function* old_function,
                       llvm::Function* new_function) -> void {
    for (auto& info : functions_.values()) {
      if (info && info->llvm_function == old_function) {
        info->llvm_function = new_function;
      }
    }
    for (auto& info : specific_functions_.values()) {
      if (info && info->llvm_function == old_function) {
        info->llvm_function = new_function;
      }
    }
  }

  // Returns a lowered type for the given type_id.
  auto GetType(SemIR::TypeId type_id) -> llvm::Type* {
    return GetTypeAndDIType(type_id).llvm_ir_type;
  }

  // Returns the alignment of the given type_id. This adds the alignment to the
  // fingerprint.
  auto GetAlignment(SemIR::TypeId type_id) -> llvm::Align {
    return llvm::Align(sem_ir()
                           .types()
                           .GetCompleteTypeInfo(type_id)
                           .object_layout.alignment.bytes());
  }

  // A custom layout can lower to bytes. The LLVM type then gives the right
  // size but loses the alignment required by the object stored in the global.
  auto EnsureGlobalAlignment(llvm::GlobalVariable* global,
                             SemIR::TypeId type_id) -> void;

  // Returns both the lowered llvm IR type and the lowered llvm IR debug info
  // type for the given type_id.
  auto GetTypeAndDIType(SemIR::TypeId type_id) const -> LoweredTypes {
    CARBON_CHECK(type_id.has_value(), "Should not be called with `None`");
    CARBON_CHECK(type_id.is_concrete(), "Lowering symbolic type {0}: {1}",
                 type_id, sem_ir().types().GetAsInst(type_id));
    auto result = types_.Get(type_id);
    if (!result.llvm_ir_type) {
      result.llvm_ir_type = context_->GetOpaqueType();
    }
    return result;
  }

  // Returns location information for use with DebugInfo.
  auto GetLocForDI(SemIR::InstId inst_id) -> Context::LocForDI;

  // Returns a lowered value to use for a value of type `type`.
  auto GetTypeAsValue() -> llvm::Constant* {
    return context().GetTypeAsValue();
  }

  // Returns a lowered value to use for a value of literal type.
  auto GetLiteralAsValue() -> llvm::Constant* {
    return context().GetLiteralAsValue();
  }

  // Returns the C++ pointer to a Carbon function that `inst` makes.
  auto GetCppAddrOfFunction(SemIR::CppAddrOfFunction inst) -> llvm::Constant*;

  // Returns a value for the given constant. If specified, `use_inst_id` is the
  // instruction that is using this constant.
  auto GetConstant(SemIR::ConstantId const_id, SemIR::InstId use_inst_id)
      -> llvm::Value*;

  // Returns the vtable of a class, or of a specific of a generic class. If each
  // file that uses the vtable defines it, the first call adds the definition.
  auto GetVtable(SemIR::VtableId vtable_id, SemIR::SpecificId specific_id)
      -> llvm::Constant*;

  // Returns the empty LLVM struct type used to represent the type `type`.
  auto GetTypeType() -> llvm::StructType* { return context().GetTypeType(); }
  auto GetFormType() -> llvm::StructType* { return context().GetFormType(); }

  auto context() -> Context& { return *context_; }
  auto llvm_context() -> llvm::LLVMContext& { return context().llvm_context(); }
  auto llvm_module() -> llvm::Module& { return context().llvm_module(); }
  auto sem_ir() const -> const SemIR::File& { return *sem_ir_; }
  auto cpp_file() -> const SemIR::CppFile* { return sem_ir().cpp_file(); }

  // Returns whether the code generator of the context is the one of this file.
  // It can only declare what is in the C++ AST of its own file.
  auto OwnsCppCodeGenerator() -> bool {
    auto* code_generator = context().cpp_code_generator();
    return code_generator && cpp_file() &&
           cpp_file()->code_generator() == code_generator;
  }

  // Returns whether only Clang can declare `vtable`, and it is in the C++ AST
  // of another file.
  auto IsCppVtableOfOtherFile(const SemIR::Vtable& vtable) -> bool {
    return !vtable.carbon_native_vtable && !OwnsCppCodeGenerator();
  }

  auto inst_namer() -> const SemIR::InstNamer* { return inst_namer_; }
  auto mangler() -> SemIR::Mangler& { return mangler_; }
  auto global_variables() -> const Map<SemIR::InstId, llvm::GlobalVariable*>& {
    return global_variables_;
  }
  auto printf_int_format_string() -> llvm::Value* {
    return context().printf_int_format_string();
  }
  auto SetPrintfIntFormatString(llvm::Value* printf_int_format_string) {
    context().SetPrintfIntFormatString(printf_int_format_string);
  }
  auto entry_point_result_failure_message() -> llvm::Value* {
    return context().entry_point_result_failure_message();
  }
  auto SetEntryPointResultFailureMessage(llvm::Value* message) {
    context().SetEntryPointResultFailureMessage(message);
  }

  // Builds the global for the given instruction, which should then be cached by
  // the caller. Returns nullptr for a C++ variable if there is no code
  // generator for C++.
  auto BuildGlobalVariableDecl(SemIR::VarStorage var_storage)
      -> llvm::Constant*;

  // Builds the global for the given instruction which is known to not be
  // imported from C++. Reuses an existing `llvm::GlobalVariable` with the same
  // mangled name if one was already created, so repeated calls for one
  // variable all yield the same object.
  auto BuildNonCppGlobalVariableDecl(SemIR::VarStorage var_storage)
      -> llvm::GlobalVariable*;

  // Returns or creates the global variable for a non-constant global or static
  // `let` binding (`WrapperBinding`), or `nullptr` if its value representation
  // is empty. The variable holds what a local binding is lowered to: the
  // address of the object for a reference binding, and otherwise the value
  // representation, which for some types is also an address.
  auto GetOrCreateGlobalBinding(SemIR::InstId binding_inst_id)
      -> llvm::GlobalVariable*;

  // Builds the definition for the given function. If the function is only a
  // declaration with no definition, does nothing. If this is a generic it'll
  // only be lowered if the specific_id is specified. During this lowering of
  // a generic, more generic functions may be added for lowering.
  auto BuildFunctionDefinition(
      SemIR::FunctionId function_id,
      SemIR::SpecificId specific_id = SemIR::SpecificId::None) -> void;

 private:
  // Lower global variables defined in `inst_block_id`.
  auto LowerGlobalVariables(SemIR::InstBlockId inst_block_id) -> void;

  // Gives the variables of `InstBlockId::ExtraGlobalVariables` their values.
  // These are the default values of the functions that C++ sees.
  auto InitializeDefaultValueVariables() -> void;

  // Makes the functions that C++ pointers to Carbon methods point to visible to
  // the other files that lower the constants of this one. Clang doesn't need
  // their names any more when this is called.
  auto ExportAddressedCppMethods() -> void;

  // Notes that a C++ function has been referenced for the first time, so we
  // should ask Clang to generate a definition for it if possible.
  auto HandleReferencedCppFunction(clang::FunctionDecl* cpp_decl)
      -> llvm::GlobalValue*;

  // Gets the LLVM function that Clang uses for a Carbon thunk exported to C++,
  // given the thunk's C++ declaration. The thunk's definition is lowered into
  // this function.
  auto GetCppThunkLLVMFunction(const FunctionTypeInfo& function_type_info,
                               clang::FunctionDecl* cpp_decl)
      -> llvm::Function*;

  // Notes that a specific function has been referenced for the first time.
  // Updates the fingerprint to include the function's type, and adds the
  // function to the list of specific functions whose definitions should be
  // lowered.
  auto HandleReferencedSpecificFunction(SemIR::FunctionId function_id,
                                        SemIR::SpecificId specific_id,
                                        llvm::Type* llvm_type,
                                        llvm::Type* sret_type) -> void;

  // Builds an LLVM function declaration for the given function, or returns an
  // existing one if we've already lowered another declaration of the same
  // function.
  auto GetOrCreateLLVMFunction(const FunctionTypeInfo& function_type_info,
                               SemIR::FunctionId function_id,
                               SemIR::SpecificId specific_id)
      -> llvm::GlobalValue*;

  // Builds the declaration for the given function, which should then be cached
  // by the caller.
  auto BuildFunctionDecl(
      SemIR::FunctionId function_id,
      SemIR::SpecificId specific_id = SemIR::SpecificId::None,
      FileContext* fallback_file = nullptr,
      SemIR::FunctionId fallback_function_id = SemIR::FunctionId::None,
      SemIR::SpecificId fallback_specific_id = SemIR::SpecificId::None)
      -> std::optional<FunctionInfo>;

  // Builds a function's body. Common functionality for all functions.
  //
  // The `function_id` and `specific_id` identify the function within this
  // context's file. If the function was defined in a different file,
  // `definition_context` is a `FileContext` for that other file.
  // `definition_function` is the `Function` object within the file that owns
  // the definition.
  auto BuildFunctionBody(SemIR::FunctionId function_id,
                         SemIR::SpecificId specific_id,
                         const SemIR::Function& declaration_function,
                         FileContext& definition_context,
                         const SemIR::Function& definition_function) -> void;

  // Build the DISubprogram metadata for the given function.
  auto BuildDISubprogram(const SemIR::Function& function,
                         const FunctionInfo& function_info)
      -> llvm::DISubprogram*;

  // Asks Clang to define the functions that vtables have as the entries for
  // calls from C++, for the classes that this file shows to C++.
  auto DeclareCppVtableEntries() -> void;

  // Returns the entry with the given name for calls from C++. If this file
  // doesn't show the class to C++, another one can define the entry. If none
  // does, nothing calls it.
  auto GetCppVtableEntry(const std::string& name) -> llvm::Constant*;

  // Returns the linkage of the definition of a vtable with Carbon's layout. If
  // it is external, the file that defines the class owns the vtable: it defines
  // the vtable, and other files only declare it. Otherwise each file that uses
  // the vtable defines it.
  auto GetVtableLinkage(const SemIR::Vtable& vtable) const
      -> llvm::GlobalValue::LinkageTypes;

  // Builds the declaration of a vtable, which should then be cached by the
  // caller, or returns an existing one if we've already lowered another
  // declaration of the same vtable.
  auto BuildVtableDecl(const SemIR::Vtable& vtable,
                       SemIR::SpecificId specific_id) -> llvm::Constant*;

  // Returns the function that the vtable slot of an abstract function points
  // to. It traps: nothing calls it, because no object of an abstract class can
  // be formed, and an object of a derived class has the derived vtable.
  auto GetAbstractFunctionStub() -> llvm::Function*;

  // Creates an `llvm::Function` with the given signature and name, and sets up
  // the names of its parameters and its return slot.
  auto CreateLLVMFunction(const FunctionTypeInfo& function_type_info,
                          llvm::StringRef name) -> llvm::Function*;

  // Builds the definition of a vtable with Carbon's layout, given the
  // declaration that `BuildVtableDecl` returned for it.
  auto BuildVtableDefinition(const SemIR::Vtable& vtable,
                             SemIR::SpecificId specific_id,
                             llvm::GlobalVariable* llvm_vtable) -> void;

  // Returns the global variable holding `value`, the constant `const_inst_id`
  // in the pointee type of its pointer value representation `value_rep`, made
  // on first use. Used by `GetConstant`.
  auto GetOrCreateConstantGlobal(SemIR::InstId const_inst_id,
                                 SemIR::ValueRepr value_rep,
                                 llvm::Constant* value,
                                 SemIR::InstId use_inst_id)
      -> llvm::GlobalVariable*;

  // Returns the value representation of a constant tuple, struct or pack value
  // whose value representation holds its elements' value representations, or
  // nullptr for any other constant. Used by `GetConstant`.
  auto GetElementwiseConstantValueRepr(SemIR::InstId const_inst_id,
                                       SemIR::InstId use_inst_id)
      -> llvm::Value*;

  // Records a specific that was lowered for a generic. These are added one
  // by one while lowering their definitions.
  auto AddLoweredSpecificForGeneric(SemIR::GenericId generic_id,
                                    SemIR::SpecificId specific_id) {
    lowered_specifics_.Get(generic_id).push_back(specific_id);
  }

  // The overall lowering context.
  Context* context_;

  // The input SemIR.
  const SemIR::File* const sem_ir_;

  // The instruction namer, if given.
  const SemIR::InstNamer* const inst_namer_;

  // The optional vlog stream.
  llvm::raw_ostream* vlog_stream_;

  // Maps callables to lowered functions. SemIR treats callables as the
  // canonical form of a function, so lowering needs to do the same.
  using LoweredFunctionStore =
      FixedSizeValueStore<SemIR::FunctionId, std::optional<FunctionInfo>,
                          Tag<SemIR::CheckIRId>>;
  LoweredFunctionStore functions_;

  // Maps specific callables to lowered functions.
  FixedSizeValueStore<SemIR::SpecificId, std::optional<FunctionInfo>,
                      Tag<SemIR::CheckIRId>>
      specific_functions_;

  // Provides lowered versions of types. Entries are non-symbolic types.
  //
  // TypeIds internally are concrete ConstantIds.
  using LoweredTypeStore =
      FixedSizeValueStore<SemIR::TypeId, LoweredTypes, Tag<SemIR::CheckIRId>>;
  LoweredTypeStore types_;

  // Maps constants to their lowered values. Indexes are the `InstId` for
  // constant instructions.
  LoweredConstantStore constants_;

  // Maps global variables to their lowered variant.
  Map<SemIR::InstId, llvm::GlobalVariable*> global_variables_;

  // Maps non-constant global/static `let` bindings (`WrapperBinding`) to their
  // global variables. See `GetOrCreateGlobalBinding`.
  Map<SemIR::InstId, llvm::GlobalVariable*> global_bindings_;

  // For a generic function, keep track of the specifics for which LLVM
  // function declarations were created. Those can be retrieved then from
  // `specific_functions_`.
  FixedSizeValueStore<SemIR::GenericId, llvm::SmallVector<SemIR::SpecificId>,
                      Tag<SemIR::CheckIRId>>
      lowered_specifics_;

  SpecificCoalescer coalescer_;

  // Maps the vtables of classes that aren't generic to their lowered variant.
  // This is nullptr until `GetVtable` or `PrepareToLower` builds it.
  FixedSizeValueStore<SemIR::VtableId, llvm::Constant*, Tag<SemIR::CheckIRId>>
      vtables_;

  // Maps the specifics of generic classes to their lowered vtable. This is
  // nullptr until `GetVtable` builds it.
  FixedSizeValueStore<SemIR::SpecificId, llvm::Constant*, Tag<SemIR::CheckIRId>>
      specific_vtables_;

  SemIR::Mangler mangler_;

  // The functions that C++ pointers to Carbon methods point to.
  llvm::SmallVector<llvm::WeakTrackingVH> addressed_cpp_methods_;
};

}  // namespace Carbon::Lower

#endif  // CARBON_TOOLCHAIN_LOWER_FILE_CONTEXT_H_
