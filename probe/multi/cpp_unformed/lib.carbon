library "lib";
import Cpp inline '''c++
inline int Seven() { return 7; }
''';
base class Box(T: type) {
  var n: i32;
  virtual fn Id(unused self) -> i32 { return Cpp.Seven(); }
  impl as Core.UnformedInit {}
}
fn Set(b: Box(i32)*) { *b = {.n = 1}; }
fn Id(b: Box(i32)*) -> i32 { return b->Id(); }
