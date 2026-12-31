import Core library "io";
import Cpp inline '''c++
class P { public: explicit P(int n) : n(n), c(1) {} P(const P&) = delete; P(P&&) = default; ~P() {} int n; char c; };
''';
base class B { extend base: Cpp.P; }
class D { extend base: B; var x: i8; var y: i8; }
fn Set(p: B*) { *p = {.base = Cpp.P.P(2)}; }
fn Run() { var d: D = {.base = {.base = Cpp.P.P(1)}, .x = 5, .y = 6}; Set(&d); Core.Print(d.n); Core.Print(d.x as i32); Core.Print(d.y as i32); }
