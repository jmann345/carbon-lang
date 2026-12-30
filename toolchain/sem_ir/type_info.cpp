// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/sem_ir/type_info.h"

#include <algorithm>
#include <string>

#include "clang/AST/ASTContext.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "toolchain/sem_ir/file.h"

namespace Carbon::SemIR {

auto ValueRepr::Print(llvm::raw_ostream& out) const -> void {
  out << "{kind: ";
  switch (kind) {
    case Unknown:
      out << "unknown";
      break;
    case Dependent:
      out << "dependent";
      break;
    case None:
      out << "none";
      break;
    case Copy:
      out << "copy";
      break;
    case Pointer:
      out << "pointer";
      break;
    case Custom:
      out << "custom";
      break;
  }
  out << ", type: " << type_id << "}";
}

auto CompleteTypeInfo::Print(llvm::raw_ostream& out) const -> void {
  out << "{value_rep: " << value_repr
      << ", layout: {size: " << object_layout.size
      << ", align: " << object_layout.alignment;
  if (object_layout.has_nontrivial_move) {
    out << ", has_nontrivial_move: true";
  }
  if (object_layout.tail_padding != ObjectSize::Zero()) {
    out << ", tail_padding: " << object_layout.tail_padding;
  }
  out << "}}";
}

auto ObjectSize::Print(llvm::raw_ostream& out) const -> void {
  int64_t bytes = bits_ / 8;
  int64_t bits = bits_ % 8;
  out << bytes;
  if (bits != 0) {
    out << ":" << bits;
  }
}

auto ObjectLayout::AppendField(const File& file, ObjectLayout field,
                               bool is_base) -> FieldPlacement {
  CARBON_CHECK(field.has_value());
  alignment = std::max(alignment, field.alignment);
  has_nontrivial_move |= field.has_nontrivial_move;

  if (is_base && field.is_empty_carbon_class && size == ObjectSize::Zero()) {
    // Reserve room for a complete object even if no other fields follow.
    has_overlapping_base = true;
    can_overlap_base = true;
    empty_roots_id = field.empty_roots_id;
    size = field.size;
    tail_padding = size;
    return {.offset = ObjectSize::Zero(), .data_end_bytes = 0};
  }

  auto offset = size.AlignedTo(field.alignment);
  if (can_overlap_base) {
    auto root = file.inst_blocks().Get(empty_roots_id).front();
    auto roots = file.inst_blocks().Get(field.empty_roots_id);
    if (!llvm::is_contained(roots, root)) {
      offset = ObjectSize::Zero();
    }
    can_overlap_base = field.size == ObjectSize::Zero();
  }

  size = std::max(size, offset + field.size);
  // The complete size of an ordinary empty field belongs to its enclosing
  // object. In particular a class with just that field is not itself empty.
  tail_padding =
      field.is_empty_carbon_class ? ObjectSize::Zero() : field.tail_padding;
  auto data_end_bytes = size.bytes();
  if (is_base) {
    data_end_bytes -= field.tail_padding.bytes();
  }
  return {.offset = offset, .data_end_bytes = data_end_bytes};
}

auto ObjectLayout::TryAppendField(File& file, ObjectLayout field,
                                  bool is_base) -> void {
  if (!has_value()) {
    return;
  }
  if (!field.has_value()) {
    *this = ObjectLayout();
    return;
  }
  if (AppendField(file, field, is_base).offset == ObjectSize::Zero()) {
    IncludeEmptyRoots(file, field);
  }
}

auto ObjectLayout::IncludeEmptyRoots(File& file, ObjectLayout field) -> void {
  if (field.empty_roots_id == InstBlockId::Empty ||
      field.empty_roots_id == empty_roots_id) {
    return;
  }
  if (empty_roots_id == InstBlockId::Empty) {
    empty_roots_id = field.empty_roots_id;
    return;
  }

  // A member overlapping an empty base, or alternatives of a union, can
  // bring more than one empty type to the same address.
  auto& blocks = file.inst_blocks();
  llvm::SmallVector<InstId> roots(blocks.Get(empty_roots_id));
  for (auto root : blocks.Get(field.empty_roots_id)) {
    if (!llvm::is_contained(roots, root)) {
      roots.push_back(root);
    }
  }
  empty_roots_id = blocks.AddCanonical(roots);
}

auto ValueRepr::ForType(const File& file, TypeId type_id) -> ValueRepr {
  return file.types().GetValueRepr(type_id);
}

auto ValueRepr::IsCopyOfObjectRepr(const File& file, TypeId orig_type_id) const
    -> bool {
  // If aggregate_kind is ValueAggregate, then the representations are known to
  // be different in some way even, if they're represented by the same type.
  return (kind == ValueRepr::Copy || kind == ValueRepr::None) &&
         aggregate_kind != ValueRepr::ValueAggregate &&
         type_id == file.types().GetObjectRepr(orig_type_id);
}

auto GetPassedElementType(const File& file, TypeId type_id) -> TypeId {
  while (true) {
    auto value_repr = ValueRepr::ForType(file, type_id);
    if (value_repr.kind != ValueRepr::Copy ||
        value_repr.aggregate_kind != ValueRepr::ValueAggregate) {
      return type_id;
    }
    auto [aggregate_type_id, _] =
        file.types().GetTransitiveUnqualifiedAdaptedType(type_id);
    if (auto tuple_type = file.types().TryGetAs<TupleType>(aggregate_type_id)) {
      auto elements = file.inst_blocks().Get(tuple_type->type_elements_id);
      CARBON_CHECK(elements.size() == 1, "Tuple of {0} elements passed by copy",
                   elements.size());
      type_id = file.types().GetTypeIdForTypeInstId(elements.front());
    } else {
      auto struct_type = file.types().GetAs<StructType>(aggregate_type_id);
      auto fields = file.struct_type_fields().Get(struct_type.fields_id);
      CARBON_CHECK(fields.size() == 1, "Struct of {0} fields passed by copy",
                   fields.size());
      type_id =
          file.types().GetTypeIdForTypeInstId(fields.front().type_inst_id);
    }
  }
}

auto InitRepr::ForType(const File& file, TypeId type_id) -> InitRepr {
  type_id = GetPassedElementType(file, type_id);
  auto type_info = file.types().GetCompleteTypeInfo(type_id);
  if (type_info.abstract_class_id.has_value()) {
    CARBON_CHECK(type_info.value_repr.kind == ValueRepr::Pointer, "{0}",
                 type_info.value_repr.kind);
    return {.kind = InitRepr::Abstract};
  }
  switch (type_info.value_repr.kind) {
    case ValueRepr::None:
      return {.kind = InitRepr::None};

    case ValueRepr::Dependent:
      return {.kind = InitRepr::Dependent};

    case ValueRepr::Copy:
      // TODO: Use in-place initialization for types that have non-trivial
      // destructive move.
      return {.kind = InitRepr::ByCopy};

    case ValueRepr::Pointer:
    case ValueRepr::Custom:
      return {.kind = InitRepr::InPlace};

    case ValueRepr::Unknown:
      return {.kind = InitRepr::Incomplete};
  }
}

auto IsAssignedThroughTemporary(const File& file, TypeId type_id) -> bool {
  return InitRepr::ForType(file, type_id).kind == InitRepr::InPlace &&
         !file.types()
              .GetCompleteTypeInfo(type_id)
              .object_layout.has_nontrivial_move;
}

auto NumericTypeLiteralInfo::ForType(const File& file, ClassType class_type)
    -> NumericTypeLiteralInfo {
  // Quickly rule out any class that's not a specific.
  if (!class_type.specific_id.has_value()) {
    return NumericTypeLiteralInfo::Invalid;
  }

  // The class must be declared in the `Core` package.
  const auto& class_info = file.classes().Get(class_type.class_id);
  if (!file.name_scopes().IsInCorePackageRoot(class_info.scope_id)) {
    return NumericTypeLiteralInfo::Invalid;
  }

  // The class's name must be the name corresponding to a type literal.
  auto name_ident = file.names().GetAsStringIfIdentifier(class_info.name_id);
  if (!name_ident) {
    return NumericTypeLiteralInfo::Invalid;
  }
  Kind kind = llvm::StringSwitch<Kind>(*name_ident)
                  .Case("Int", Int)
                  .Case("UInt", UInt)
                  .Case("Float", Float)
                  .Default(None);
  if (kind == None) {
    return NumericTypeLiteralInfo::Invalid;
  }

  // There must be exactly one argument.
  const auto& specific = file.specifics().Get(class_type.specific_id);
  auto args = file.inst_blocks().Get(specific.args_id);
  if (args.size() != 1) {
    return NumericTypeLiteralInfo::Invalid;
  }

  // And the argument must be an integer value.
  auto width_arg = file.insts().TryGetAs<IntValue>(args[0]);
  if (!width_arg) {
    return NumericTypeLiteralInfo::Invalid;
  }
  return {.kind = kind, .bit_width_id = width_arg->int_id};
}

auto NumericTypeLiteralInfo::PrintLiteral(const File& file,
                                          llvm::raw_ostream& out) const
    -> void {
  CARBON_CHECK(is_valid());
  out << static_cast<char>(kind);
  file.ints().Get(bit_width_id).print(out, /*isSigned=*/false);
}

// Returns whether this kind of recognized type should have a generic argument
// list.
static auto ExpectsArgs(RecognizedTypeInfo::Kind kind) -> bool {
  return kind == RecognizedTypeInfo::Optional ||
         kind == RecognizedTypeInfo::Array ||
         kind == RecognizedTypeInfo::Result ||
         kind == RecognizedTypeInfo::Slice;
}

auto RecognizedTypeInfo::ForType(const File& file, ClassType class_type)
    -> RecognizedTypeInfo {
  auto args_id = SemIR::InstBlockId::None;

  if (class_type.specific_id.has_value()) {
    auto numeric = NumericTypeLiteralInfo::ForType(file, class_type);
    if (numeric.is_valid()) {
      return {.kind = Numeric, .numeric = numeric};
    }
    args_id = file.specifics().Get(class_type.specific_id).args_id;
  }

  // The class must be declared in the `Core` package. We check for up to one
  // level of enclosing namespace.
  const auto& class_info = file.classes().Get(class_type.class_id);
  auto parent_scope_name_id = SemIR::NameId::None;
  if (!file.name_scopes().IsInCorePackageRoot(class_info.scope_id)) {
    if (!file.name_scopes().IsInCorePackageRoot(class_info.parent_scope_id)) {
      return {.kind = None};
    }
    parent_scope_name_id =
        file.name_scopes().Get(class_info.parent_scope_id).name_id();
    if (!parent_scope_name_id.has_value()) {
      return {.kind = None};
    }
  }

  // The class's name must be the name corresponding to a type literal.
  auto name_ident = file.names().GetAsStringIfIdentifier(class_info.name_id);
  if (!name_ident) {
    return {.kind = None};
  }

  if (!parent_scope_name_id.has_value()) {
    Kind kind = llvm::StringSwitch<Kind>(*name_ident)
                    .Case("Array", Array)
                    .Case("Char", Char)
                    .Case("Optional", Optional)
                    .Case("Result", Result)
                    .Case("Slice", Slice)
                    .Case("String", Str)
                    .Default(None);
    if (ExpectsArgs(kind) == args_id.has_value()) {
      return {.kind = kind, .args_id = args_id};
    }
  }

  auto parent_name_ident =
      file.names().GetAsStringIfIdentifier(parent_scope_name_id);
  if (parent_name_ident == "CppCompat") {
    Kind kind = llvm::StringSwitch<Kind>(*name_ident)
                    .Case("Long32", CppLong32)
                    .Case("Long64", CppLong64)
                    .Case("ULong32", CppULong32)
                    .Case("ULong64", CppULong64)
                    .Case("LongLong64", CppLongLong64)
                    .Case("ULongLong64", CppULongLong64)
                    .Case("NullptrT", CppNullptrT)
                    .Case("VoidBase", CppVoidBase)
                    .Case("Exception", CppException)
                    .Default(None);
    if (ExpectsArgs(kind) == args_id.has_value()) {
      return {.kind = kind, .args_id = args_id};
    }
  }

  return {.kind = None};
}

// Prints a `Core.CppCompat` integer type name. Typically, when the C++ integer
// type width matches the Carbon type width, prints
// `Cpp.builtin_type` and returns true. Otherwise returns false.
static auto PrintCppCompatLiteral(
    const File& file, clang::CanQualType clang::ASTContext::* qual_type_member,
    unsigned int carbon_bit_width, llvm::StringRef cpp_builtin_name,
    llvm::raw_ostream& out) -> bool {
  if (const auto* cpp_file = file.cpp_file()) {
    const clang::ASTContext& ast_context = cpp_file->ast_context();
    if (ast_context.getIntWidth(ast_context.*qual_type_member) ==
        carbon_bit_width) {
      out << "Cpp." << cpp_builtin_name;
      return true;
    }
  }
  return false;
}

auto RecognizedTypeInfo::PrintLiteral(const File& file,
                                      llvm::raw_ostream& out) const -> bool {
  switch (kind) {
    case None:
      CARBON_FATAL("Printing invalid type literal");
    case Numeric:
      numeric.PrintLiteral(file, out);
      return true;
    case Char:
      out << "char";
      return true;
    case CppLong32:
      return PrintCppCompatLiteral(file, &clang::ASTContext::LongTy, 32, "long",
                                   out);
    case CppLong64:
      return PrintCppCompatLiteral(file, &clang::ASTContext::LongTy, 64, "long",
                                   out);
    case CppULong32:
      return PrintCppCompatLiteral(file, &clang::ASTContext::UnsignedLongTy, 32,
                                   "unsigned_long", out);
    case CppULong64:
      return PrintCppCompatLiteral(file, &clang::ASTContext::UnsignedLongTy, 64,
                                   "unsigned_long", out);
    case CppLongLong64:
      return PrintCppCompatLiteral(file, &clang::ASTContext::LongLongTy, 64,
                                   "long_long", out);
    case CppULongLong64:
      return PrintCppCompatLiteral(file, &clang::ASTContext::UnsignedLongLongTy,
                                   64, "unsigned_long_long", out);
    case CppNullptrT:
      if (file.cpp_file()) {
        out << "Cpp.nullptr_t";
        return true;
      }
      break;
    case CppVoidBase:
      if (file.cpp_file()) {
        out << "Cpp.void";
        return true;
      }
      break;
    case CppException:
      if (file.cpp_file()) {
        out << "Cpp.Exception";
        return true;
      }
      break;
    case Optional:
    case Array:
      // Printing these requires stringifying the arguments, which is handled
      // by the caller.
      break;
    case Result:
    case Slice:
      // No literal spelling; printed through the ordinary class path.
      break;
    case Str:
      out << "str";
      return true;
  }

  return false;
}

}  // namespace Carbon::SemIR
