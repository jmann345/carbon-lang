import Core library "io";
base class B { var n: i32; virtual fn Id(unused self) -> i32 { return 1; } fn Make(n: i32) -> partial Self { return {.n = n}; } }
class D { extend base: B; override fn Id(unused self) -> i32 { return 2; } }
fn Id(p: B*) -> i32 { return p->Id(); }
fn Run() { var d: D = {.base = B.Make(3)}; Core.Print(Id(&d)); d = {.base = B.Make(4)}; Core.Print(d.n); Core.Print(Id(&d)); }
