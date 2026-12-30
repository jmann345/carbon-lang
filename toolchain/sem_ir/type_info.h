// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_TYPE_INFO_H_
#define CARBON_TOOLCHAIN_SEM_IR_TYPE_INFO_H_

#include "common/ostream.h"
#include "toolchain/sem_ir/function.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::SemIR {

// The value representation to use when passing by value.
struct ValueRepr : public Printable<ValueRepr> {
  // Returns information about the value representation to use for a type.
  static auto ForType(const File& file, TypeId type_id) -> ValueRepr;

  auto Print(llvm::raw_ostream& out) const -> void;

  enum Kind : int8_t {
    // The value representation is not yet known. This is used for incomplete
    // types.
    Unknown,
    // The value representation is dependent because the type is symbolic.
    Dependent,
    // The type has no value representation. This is used for empty types, such
    // as `()`, where there is no value.
    None,
    // The value representation is a copy of the value. On call boundaries, the
    // value itself will be passed. `type` is the value type.
    Copy,
    // The value representation is a pointer to the value. When used as a
    // parameter, the argument is a reference expression. `type` is the pointee
    // type.
    Pointer,
    // The value representation has been customized, and has the same behavior
    // as the value representation of some other type.
    // TODO: This is not implemented or used yet.
    Custom,
  };

  enum AggregateKind : int8_t {
    // This type is not an aggregation of other types.
    NotAggregate,
    // This type is an aggregate that holds the value representations of its
    // elements.
    ValueAggregate,
    // This type is an aggregate that holds the object representations of its
    // elements.
    ObjectAggregate,
    // This type is an aggregate for which the value and object representation
    // of all elements are the same, so it effectively holds both.
    ValueAndObjectAggregate,
  };

  // Returns whether this is an aggregate that holds its elements by value.
  auto elements_are_values() const {
    return aggregate_kind == ValueAggregate ||
           aggregate_kind == ValueAndObjectAggregate;
  }

  // Returns whether this value representation is a copy of the object
  // representation of the type. `orig_type_id` must be the type for which this
  // is the value representation.
  auto IsCopyOfObjectRepr(const File& file, TypeId orig_type_id) const -> bool;

  // The kind of value representation used by this type.
  Kind kind = Unknown;
  // The kind of aggregate representation used by this type.
  AggregateKind aggregate_kind = AggregateKind::NotAggregate;
  // The type used to model the value representation.
  TypeId type_id = TypeId::None;
};

// A size within an object representation. This stores a bit count, but provides
// convenience methods to access the size in bytes instead.
class ObjectSize : public Printable<ObjectSize> {
 public:
  static constexpr auto Zero() -> ObjectSize { return ObjectSize(0); }

  static constexpr auto Bits(int64_t bits) -> ObjectSize {
    return ObjectSize(bits);
  }

  static constexpr auto Bytes(int64_t bytes) -> ObjectSize {
    return ObjectSize(bytes * 8);
  }

  // Returns the size in bits.
  auto bits() const -> int64_t { return bits_; }

  // Returns the minimum number of bytes that would contain this size. This is
  // the size in bytes, rounded up.
  auto bytes() const -> int64_t { return (bits_ + 7) / 8; }

  // Return this size rounded up to a multiple of `align`, which must be a power
  // of 2.
  [[nodiscard]] auto AlignedTo(ObjectSize align) const -> ObjectSize {
    CARBON_CHECK(llvm::isPowerOf2_64(align.bits_),
                 "Non power-of-2 alignment {0}", align.bits_);
    return Bits((bits_ + align.bits_ - 1) & -align.bits_);
  }

  auto Print(llvm::raw_ostream& out) const -> void;

  friend constexpr auto operator<=>(ObjectSize a, ObjectSize b) {
    return a.bits_ <=> b.bits_;
  }

  friend constexpr auto operator==(ObjectSize a, ObjectSize b) -> bool {
    return a.bits_ == b.bits_;
  }

  // Computes the sum of two object sizes. This is the size of the smallest
  // object that could fit both objects consecutively, without any alignment
  // constraints or other padding bits.
  auto operator+=(ObjectSize other) -> ObjectSize& {
    bits_ += other.bits_;
    return *this;
  }
  friend auto operator+(ObjectSize a, ObjectSize b) -> ObjectSize {
    return a += b;
  }

  // Scales a size by a dimensionless integer. This is the size of `n` objects
  // of the given size, laid out contiguously with no padding between them.
  // Equivalent to adding the size to itself `n` times.
  auto operator*=(int64_t n) -> ObjectSize& {
    CARBON_CHECK(n >= 0, "sizes should not be negative");
    bits_ *= n;
    return *this;
  }
  friend auto operator*(ObjectSize a, int64_t n) -> ObjectSize {
    return a *= n;
  }
  friend auto operator*(int64_t n, ObjectSize a) -> ObjectSize {
    return a *= n;
  }

 private:
  explicit constexpr ObjectSize(int64_t bits) : bits_(bits) {
    CARBON_CHECK(bits >= 0, "sizes should not be negative");
  }

  int64_t bits_;
};

// The layout of an object representation.
struct ObjectLayout {
  // The size of the object representation. This may be zero for empty types.
  // This is a multiple of `alignment`, as `sizeof` is in C++, so it is also the
  // distance between two elements of an array.
  ObjectSize size = ObjectSize::Zero();

  // The alignment of the object representation. This will be a power of 2 for a
  // valid representation, or zero if the representation is unset (such as for
  // the object layout of an incomplete type). This will typically be 1 byte for
  // an empty type.
  ObjectSize alignment = ObjectSize::Zero();

  // The bytes at the end of the object that a copy must leave untouched.
  // A derived class can place a member in the padding of a C++ base or over
  // an empty class. C++ takes any other padding of a Carbon class for data
  // (see `ExportTailPaddingToCpp`).
  ObjectSize tail_padding = ObjectSize::Zero();

  // Whether the object representation holds a C++ object that is not trivially
  // relocatable, so that copying its bytes to other storage does not move the
  // object there.
  bool has_nontrivial_move = false;

  // Only a fieldless Carbon class with at most an empty Carbon base.
  // An ordinary field of that type still takes space in its enclosing class.
  bool is_empty_carbon_class = false;

  // The first element is a base projected into zero bytes. While computing
  // the layout it can share its address until a field occupies those bytes.
  bool has_overlapping_base = false;
  bool can_overlap_base = false;

  // At offset zero, the root types of empty Carbon inheritance chains. Two
  // such chains have a subobject of the same type exactly when they have the
  // same root (Carbon has single inheritance). The type instruction includes
  // the specific, so distinct specializations can share an address.
  InstBlockId empty_roots_id = InstBlockId::Empty;

  // Returns the object layout to use for an empty type.
  [[nodiscard]] static auto Empty() -> ObjectLayout {
    return {.size = ObjectSize::Zero(), .alignment = ObjectSize::Bytes(1)};
  }

  // Returns the object layout to use for an array of `count` elements. The
  // result never has tail padding, so this is *not* the same as adding the
  // element to itself `count` times in general.
  // An empty array keeps the element alignment but has no objects to move.
  static auto ForArray(ObjectLayout element_layout, int64_t count)
      -> ObjectLayout {
    return {
        .size = element_layout.size * count,
        .alignment = element_layout.alignment,
        .has_nontrivial_move = count != 0 && element_layout.has_nontrivial_move,
        .empty_roots_id =
            count == 0 ? InstBlockId::Empty : element_layout.empty_roots_id};
  }

  // The placement of a field in an aggregate.
  struct FieldPlacement {
    ObjectSize offset;

    // End of the aggregate's data, in bytes, for C++ layout. The padding of
    // a base can be padding of the derived class if no field follows it.
    // An ordinary field contributes its entire size, including its padding.
    int64_t data_end_bytes;
  };

  // Append a field with a valid layout and return its placement. Only a
  // base subobject can overlap a later field. Call `AddTailPadding` after
  // the last field.
  auto AppendField(const File& file, ObjectLayout field, bool is_base)
      -> FieldPlacement;

  // During type completion, record the empty subobjects at the start of the
  // aggregate as we place the fields. Any field with an invalid layout makes
  // the layout of the aggregate invalid.
  //
  // An invalid layout for a field with a complete type indicates that its
  // layout is dependent on a generic parameter; this causes the layout of the
  // enclosing aggregate to also be dependent on that parameter.
  auto TryAppendField(File& file, ObjectLayout field, bool is_base) -> void;

  // Record the empty subobjects at the start of a field at offset zero.
  auto IncludeEmptyRoots(File& file, ObjectLayout field) -> void;

  // Completes this aggregate layout after its last field, if it is valid. The
  // size becomes a multiple of the alignment, and nothing can be placed in the
  // padding, also not in that of the last field, unless the object is empty.
  auto AddTailPadding() -> void {
    if (has_value()) {
      can_overlap_base = false;
      if (tail_padding != size) {
        tail_padding = ObjectSize::Zero();
      }
      size = size.AlignedTo(alignment);
    }
  }

  // Returns true if the layout has been set. For a complete type, this will be
  // true if the layout is non-dependent.
  auto has_value() const -> bool { return alignment != ObjectSize::Zero(); }
};

// Information stored about a TypeId corresponding to a complete type.
struct CompleteTypeInfo : public Printable<CompleteTypeInfo> {
  auto Print(llvm::raw_ostream& out) const -> void;

  // The value representation for this type. Will be `Unknown` if the type is
  // not complete.
  ValueRepr value_repr = ValueRepr();

  // The layout of the object representation of this type. This will be valid
  // unless the type is incomplete or dependent.
  ObjectLayout object_layout = ObjectLayout();

  // If this type is abstract, this is id of an abstract class it uses.
  ClassId abstract_class_id = ClassId::None;

  // Returns whether the type is abstract.
  //
  // The type must be completed before we can determine if it's abstract.
  auto IsAbstract() const -> bool {
    CARBON_CHECK(value_repr.kind != ValueRepr::Unknown);
    return abstract_class_id.has_value();
  }
};

// Returns the type whose representation decides how a value of the given type
// is passed and how an object of it is initialized. For a tuple or struct with
// one element whose value representation is not its object representation, that
// is the type of the element, or in turn of its only element. For any other
// type, it is the type itself.
auto GetPassedElementType(const File& file, TypeId type_id) -> TypeId;

// The representation to use for an initializing expression of some type.
struct InitRepr : Printable<InitRepr> {
  // Returns information about the initializing representation to use for a
  // type.
  static auto ForType(const File& file, TypeId type_id) -> InitRepr;

  enum Kind : int8_t {
    // The type has no initializing representation. This is used for empty
    // types, where no initialization is necessary.
    None,
    // The initializing representation is dependent because the type is
    // symbolic.
    Dependent,
    // An initializing expression produces an object representation by value,
    // which is copied into the initialized object.
    ByCopy,
    // An initializing expression takes a location as input, which is
    // initialized as a side effect of evaluating the expression.
    InPlace,
    // No initializing expressions should exist because the type is abstract.
    Abstract,
    // No initializing expressions should exist yet, because the type is not
    // complete.
    Incomplete,
    // TODO: Consider adding a kind where the expression takes an advisory
    // location and returns a value plus an indicator of whether the location
    // was actually initialized.
  };
  // The kind of initializing representation used by this type.
  Kind kind;

  // Returns whether the type can be used as the type of an initializing
  // expression in the current context.
  auto is_valid() const -> bool {
    return kind != Incomplete && kind != Abstract;
  }

  // Returns whether the initializing representation is a copy of the object
  // representation of the type. Provided for symmetry with `ValueRepr`.
  auto IsCopyOfObjectRepr() const -> bool { return kind == ByCopy; }

  // Returns whether the initializing representation might be by-copy, and
  // therefore might require a final destination store.
  auto MightBeByCopy() const -> bool {
    return kind == ByCopy || kind == Dependent;
  }

  // Returns whether the initializing representation might be in-place, and
  // therefore might require a destination address to be provided as input.
  auto MightBeInPlace() const -> bool {
    return kind == InPlace || kind == Dependent;
  }

  auto Print(llvm::raw_ostream& out) const -> void {
    out << "{kind: ";
    switch (kind) {
      case None:
        out << "None";
        break;
      case Dependent:
        out << "Dependent";
        break;
      case ByCopy:
        out << "ByCopy";
        break;
      case InPlace:
        out << "InPlace";
        break;
      case Abstract:
        out << "Abstract";
        break;
      case Incomplete:
        out << "Incomplete";
        break;
    }
    out << "}";
  }
};

// Returns whether a simple assignment of an object of the given complete,
// concrete type evaluates its right operand into temporary storage and then
// copies the bytes of the object to the left operand. Otherwise the right
// operand initializes the left operand directly, after or while it is
// evaluated. This is so when the initializing representation is in place and a
// copy of the bytes moves the object.
auto IsAssignedThroughTemporary(const File& file, TypeId type_id) -> bool;

// Information about the numeric type literal that corresponds to a type.
struct NumericTypeLiteralInfo {
  // The kind of a numeric type literal, as determined by the letter that
  // prefixes the bit width.
  enum Kind : char {
    None = 0,
    Int = 'i',
    UInt = 'u',
    Float = 'f',
  };

  static const NumericTypeLiteralInfo Invalid;

  // Returns the numeric type literal that would evaluate to this class type, if
  // any.
  static auto ForType(const File& file, ClassType class_type)
      -> NumericTypeLiteralInfo;

  // Prints the numeric type literal that corresponds to this type.
  auto PrintLiteral(const File& file, llvm::raw_ostream& out) const -> void;

  // Returns whether this is a valid numeric type literal.
  auto is_valid() const -> bool { return kind != None; }

  // The kind of this type literal.
  Kind kind;
  // The bit width of this type literal.
  IntId bit_width_id;
};

// Information about a recognized type, which is either a literal type, or a C++
// builtin.
struct RecognizedTypeInfo {
  enum Kind : char {
    None,
    // A numeric type literal such as `i8`; see `numeric` field for details.
    Numeric,
    // `char` / `Core.Char`.
    Char,
    // `Core.CppCompat.Long32` which is `Cpp.long` when `long` is 32 bits.
    CppLong32,
    // `Core.CppCompat.Long64` which is `Cpp.long` when `long` is 64 bits but
    // `int64_t` is `long long`.
    CppLong64,
    // `Core.CppCompat.ULong32` which is `Cpp.unsigned_long` when `unsigned
    // long` is 32 bits.
    CppULong32,
    // `Core.CppCompat.ULong64` which is `Cpp.unsigned_long` when `unsigned
    // long` is 64 bits but `uint64_t` is `unsigned long long`.
    CppULong64,
    // `Core.CppCompat.LongLong64` which is `Cpp.long_long` when `long` is
    // `int64_t`.
    CppLongLong64,
    // `Core.CppCompat.ULongLong64` which is `Cpp.unsigned_long_long` when
    // `unsigned long` is `uint64_t`.
    CppULongLong64,
    // `Cpp.nullptr_t` / `Core.CppCompat.NullptrT`.
    CppNullptrT,
    // `Cpp.void` / `Core.CppCompat.VoidBase`.
    CppVoidBase,
    // `Cpp.Exception` / `Core.CppCompat.Exception`.
    CppException,
    // `Core.Optional(...)`.
    Optional,
    // `Core.Result(...)`.
    Result,
    // `Core.Slice(...)`.
    Slice,
    // `str` / `Core.String`.
    // TODO: Rename `Core.String` to `Core.Str`.
    Str,
    // `array(T, N)` / `Core.Array(T, N)`.
    Array,
  };

  // Returns the type literal that would evaluate to this class type, if any.
  static auto ForType(const File& file, ClassType class_type)
      -> RecognizedTypeInfo;

  // Prints the type literal or special type name that corresponds to this type,
  // if there is one. Returns true if the type was printed, or false if this
  // type doesn't have special syntax and should be printed directly.
  auto PrintLiteral(const File& file, llvm::raw_ostream& out) const -> bool;

  // Returns whether this is a valid type literal.
  auto is_valid() const -> bool { return kind != None; }

  // The kind of the literal.
  Kind kind;
  // If this is a numeric literal, additional information about the literal.
  NumericTypeLiteralInfo numeric = NumericTypeLiteralInfo::Invalid;
  // If this is a generic type, the arguments.
  InstBlockId args_id = InstBlockId::None;
};

inline constexpr NumericTypeLiteralInfo NumericTypeLiteralInfo::Invalid = {
    .kind = None, .bit_width_id = IntId::None};

}  // namespace Carbon::SemIR

#endif  // CARBON_TOOLCHAIN_SEM_IR_TYPE_INFO_H_
