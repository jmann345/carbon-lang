// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_CLANG_DECL_H_
#define CARBON_TOOLCHAIN_SEM_IR_CLANG_DECL_H_

#include <concepts>
#include <initializer_list>

#include "clang/AST/TypeBase.h"
#include "common/hashtable_key_context.h"
#include "common/ostream.h"
#include "common/set.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/base/canonical_value_store.h"
#include "toolchain/sem_ir/ids.h"

namespace clang {
class CallExpr;
class Decl;
class FunctionDecl;
class TagDecl;
}  // namespace clang

namespace Carbon::SemIR {

// Returns whether the name that Clang mangles for a C++ class or enumeration
// can identify it: each `clang::MangleContext` gives it the same name, whatever
// it was asked before, and a class of that name in another file is the same
// class.
//
// This is only true if the class has external linkage, and so has everything
// that its name is made from: the entities that contain it, the parameters of
// functions among them, and its template arguments. It is false for some
// classes that also have such a name, such as a lambda, a class in a function
// template, or a specialization for an array type.
//
// Two classes of one function can have the same name in Clang: a class, and an
// unnamed one whose typedef name is that of the first. So use the name only in
// addition to the name in Carbon, which is empty for the second.
// TODO: That doesn't tell apart two specializations for these classes.
auto HasExternalCppName(const clang::TagDecl* tag_decl) -> bool;

// Information about how to form the Carbon function signature from the Clang
// function signature.
struct ClangDeclSignature : public Printable<ClangDeclSignature> {
  // A passing mode for a parameter in a C++ function signature.
  enum class PassingMode : int8_t {
    // This parameter is passed by Carbon value. This is used for a C++
    // non-reference parameter that would be copied at the call site, and for a
    // C++ const reference parameter (either lvalue or rvalue reference).
    ByValue,
    // This parameter is passed as a Carbon var parameter. This is used for a
    // C++ non-reference parameter that would be moved or constructed in-place
    // at the call site, or for a C++ non-const rvalue reference parameter.
    ByVar,
    // This parameter is passed as a Carbon ref parameter. This is used for a
    // C++ non-const lvalue reference parameter.
    ByRef,
    // The caller initializes the actual C++ parameter in Carbon var storage.
    // The C++ thunk forwards its address without constructing another object.
    ByPrepared,
  };

  enum Kind : int8_t {
    // A normal function signature: each C++ parameter maps into a Carbon
    // parameter.
    Normal,
    // A function signature taking a tuple pattern that contains the C++
    // parameters. This is used when importing a constructor that is used for
    // list initialization from a Carbon tuple.
    TuplePattern,
  };

  // The kind of function signature being imported.
  Kind kind = Normal;

  // The number of parameters to import. This can be less than the number of
  // parameters in the Clang declaration if the Clang declaration has default
  // arguments. Excludes the (implicit or explicit) object parameter, if there
  // is one.
  // TODO: Remove in favor of `passing_modes`.
  int32_t num_params = -1;

  // The passing mode for the (implicit or explicit) object parameter, if there
  // is one. Otherwise PassingMode::ByRef.
  PassingMode self_passing_mode = PassingMode::ByRef;

  // The passing mode for each parameter. Excludes the (implicit or explicit)
  // object parameter, if there is one. This must be the same size as
  // `num_params`.
  // TODO: Generalize this to be parameter info, not just passing mode.
  llvm::SmallVector<PassingMode, 4> passing_modes;

  // The canonical type that C++ converts the result of a conversion function
  // to, or null to use the result as it is. It belongs to the same AST as the
  // function.
  clang::QualType converted_result_type;

  // Convenience function to make a fixed signature.
  static auto Make(
      std::initializer_list<SemIR::ClangDeclSignature::PassingMode> modes,
      Kind kind = Normal, PassingMode self_passing_mode = PassingMode::ByRef)
      -> ClangDeclSignature {
    ClangDeclSignature signature;
    signature.kind = kind;
    signature.num_params = static_cast<int32_t>(modes.size());
    signature.self_passing_mode = self_passing_mode;
    signature.passing_modes.assign(modes.begin(), modes.end());
    return signature;
  }

  // Returns the passing mode for the i-th parameter.
  auto GetPassingMode(int32_t i) const -> PassingMode {
    return i < static_cast<int32_t>(passing_modes.size()) ? passing_modes[i]
                                                          : PassingMode::ByVar;
  }

  auto has_prepared_value() const -> bool {
    return llvm::is_contained(passing_modes, PassingMode::ByPrepared);
  }

  auto Print(llvm::raw_ostream& out) const -> void;

  auto operator==(const ClangDeclSignature& rhs) const -> bool = default;

  // Hashing for ClangDeclSignature.
  friend auto CarbonHashValue(const ClangDeclSignature& value) -> HashCode {
    Hasher hasher;
    hasher.Hash(value.kind, value.num_params,
                static_cast<int8_t>(value.self_passing_mode),
                llvm::ArrayRef(value.passing_modes),
                value.converted_result_type.getAsOpaquePtr());
    return static_cast<HashCode>(hasher);
  }
};

// A key describing a Clang declaration that can be looked up in the value
// store. This is a `clang::Decl*` pointing to a canonical declaration, plus any
// other information that affects the mapping into Carbon. Currently this
// includes the number of imported parameters for a function with default
// arguments.
//
// A canonical declaration pointer is used so that we can perform direct address
// comparisons and hash this structure based on its contents.
struct ClangDeclKey : public Printable<ClangDeclKey> {
  // For declaration classes that are unrelated to FunctionDecl, no parameter
  // count is expected.
  template <typename DeclT>
    requires(std::derived_from<DeclT, clang::Decl> &&
             !std::derived_from<clang::FunctionDecl, DeclT> &&
             !std::derived_from<DeclT, clang::FunctionDecl>)
  explicit ClangDeclKey(DeclT* decl)
      : ClangDeclKey(decl, ClangDeclSignatureId::None, UncheckedTag()) {}

  // For declaration classes that are derived from FunctionDecl, a parameter
  // count is required.
  static auto ForFunctionDecl(clang::FunctionDecl* decl,
                              ClangDeclSignatureId signature_id)
      -> ClangDeclKey;

  // Factory function for clang declaration that is dynamically known to not be
  // a function declaration.
  static auto ForNonFunctionDecl(clang::Decl* decl) -> ClangDeclKey;

  auto Print(llvm::raw_ostream& out) const -> void;

  auto operator==(const ClangDeclKey& rhs) const -> bool = default;

  // Hashing for ClangDecl. See common/hashing.h.
  friend auto CarbonHashValue(const ClangDeclKey& value) -> HashCode {
    return HashValue(std::tuple{value.decl, value.signature_id});
  }

  // The Clang declaration pointing to the Clang AST.
  // TODO: Ensure we can easily serialize/deserialize this. Consider
  // `clang::LazyDeclPtr`.
  clang::Decl* decl;

  // The parameters to import for a function declaration. Otherwise
  // ClangDeclSignatureId::None.
  ClangDeclSignatureId signature_id;

 private:
  struct UncheckedTag {
    explicit UncheckedTag() = default;
  };
  ClangDeclKey(clang::Decl* decl, ClangDeclSignatureId signature_id,
               UncheckedTag /*_*/);
};

// A ClangDeclSignature mapped to an ID.
using ClangDeclSignatureStore =
    CanonicalValueStore<ClangDeclSignatureId, ClangDeclSignature,
                        Tag<CheckIRId>, ClangDeclSignature>;

// A Clang declaration mapped to a Carbon instruction.
//
// Instances of this type are managed by a `ClangDeclStore`, which ensures that
// a single `ClangDecl` exists for each `ClangDeclKey` used.
struct ClangDecl : public Printable<ClangDecl> {
  auto Print(llvm::raw_ostream& out) const -> void;

  // The key by which this declaration can be looked up.
  ClangDeclKey key;

  // The instruction the Clang declaration is mapped to.
  InstId inst_id;

  // The specific the Clang declaration is mapped to.
  SpecificId specific_id = SpecificId::None;

  // When exporting a `VarStorage`, its `InstId` is needed in some cases, but
  // its pattern is used as the primary `inst_id`. The pattern provides a more
  // stable lookup key than the `VarStorage` `InstId`. For example, a call to
  // `Convert` may cause a new `VarStorage` instruction to be created, but the
  // pattern will remain the same.
  InstId var_storage_inst_id = InstId::None;

  // True if this declaration originated from C++. False if this declaration was
  // created by exporting some Carbon declaration to C++.
  bool is_imported = false;

  // For a thunk with prepared arguments, the native call containing their
  // initialization markers. Like the thunk itself it belongs to the Clang AST.
  clang::CallExpr* prepared_call = nullptr;

  // Returns the declaration to give to Clang. `key.decl` is only the identity
  // of the entity: it is the canonical declaration, which for a class or an
  // enum is the first one and need not be the definition. This is the
  // definition if there is one. Only the definition contains the members, and
  // Clang adds an implicit member to the declaration of the class that it is
  // given.
  auto decl() const -> clang::Decl*;

  auto GetAsKey() const -> ClangDeclKey { return key; }
};

// Canonical storage for `ClangDecl`s. Provides bidirectional mapping
// between `ClangDeclId`s and `InstId`s.
class ClangDeclStore {
 public:
  explicit ClangDeclStore(CheckIRId check_ir_id);

  // Adds a `ClangDecl`, returning an ID to reference it.
  auto Add(ClangDecl value) -> ClangDeclId;

  // Looks up a `ClangDecl` by `ClangDeclId`.
  auto Get(ClangDeclId id) const -> const ClangDecl& { return values_.Get(id); }

  // Looks up a `ClangDeclId` by `ClangDeclKey`.
  auto LookupId(ClangDeclKey key) const -> ClangDeclId;

  // Looks up a `ClangDeclId` by `InstId` and optional `SpecificId`.
  auto LookupId(InstId inst_id, SpecificId specific_id = SpecificId::None) const
      -> ClangDeclId;

  // Looks up a `ClangDecl` by `InstId` and optional `SpecificId`. Returns
  // nullptr if not found.
  auto Lookup(InstId inst_id, SpecificId specific_id = SpecificId::None) const
      -> const ClangDecl* {
    if (auto clang_decl_id = LookupId(inst_id, specific_id);
        clang_decl_id.has_value()) {
      return &Get(clang_decl_id);
    }
    return nullptr;
  }

  auto values() const -> auto { return values_.values(); }

  auto OutputYaml() const -> Yaml::OutputMapping;

  auto CollectMemUsage(MemUsage& mem_usage, llvm::StringRef label) const
      -> void;

 private:
  class KeyContext;

  // Canonical storage for `ClangDecl`s. Allows mapping from a
  // `ClangDeclId` to an `InstId`.
  CanonicalValueStore<ClangDeclId, ClangDeclKey, Tag<CheckIRId>, ClangDecl>
      values_;

  // Provides lookup by `InstId` and `SpecificId`.
  Set<ClangDeclId, 0, KeyContext> reverse_lookup_;
};

// Information about a Clang function pointer type. We can't use `ClangDecl`
// to represent function pointer callees, because function pointer types
// don't have declarations in C++, so this type is used in its place.
struct ClangFunctionPointerTypeInfo {
  auto GetAsKey() const -> const clang::Type* { return clang_type; }

  // Returns whether this is a pointer to a member function that also holds an
  // adjustment of `this`, so that it is larger than a pointer to a function.
  // TODO: Do this for the Microsoft C++ ABI, too. There, the size depends on
  // the bases of the class, and Clang only knows it after it completed the
  // class.
  auto HasThisAdjustment(const clang::ASTContext& ast_context) const -> bool;

  // The function pointer type. This should be a canonical type.
  //
  // TODO: figure out how to get a canonical type that preserves nullability
  // attributes, which canonicalization discards. Note that this applies to both
  // the function pointer type and its parameter/return types.
  const clang::Type* clang_type;

  // The ID of the `FunctionDecl` for the Carbon thunk that invokes
  // function pointers of this type, or `None` if the thunk has not yet
  // been imported.
  SemIR::InstId decl_id;

  // The corresponding function ID, or `None` if it has not yet been
  // imported. This should always be the same as `decl_id`'s `function_id`
  // field, but we cache it here for convenience and efficiency.
  SemIR::FunctionId function_id;
};

// Canonical storage for `ClangFunctionPointerTypeInfo`.
using ClangFunctionPointerTypeStore =
    CanonicalValueStore<SemIR::ClangFunctionPointerTypeId, const clang::Type*,
                        Tag<SemIR::CheckIRId>, ClangFunctionPointerTypeInfo>;

}  // namespace Carbon::SemIR

namespace Carbon {
extern template class CanonicalValueStore<
    SemIR::ClangDeclId, SemIR::ClangDeclKey, Tag<SemIR::CheckIRId>,
    SemIR::ClangDecl>;
extern template class ValueStore<SemIR::ClangDeclId, SemIR::ClangDecl,
                                 Tag<SemIR::CheckIRId>>;
extern template class CanonicalValueStore<
    SemIR::ClangDeclSignatureId, SemIR::ClangDeclSignature,
    Tag<SemIR::CheckIRId>, SemIR::ClangDeclSignature>;
extern template class ValueStore<SemIR::ClangDeclSignatureId,
                                 SemIR::ClangDeclSignature,
                                 Tag<SemIR::CheckIRId>>;
}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_SEM_IR_CLANG_DECL_H_
