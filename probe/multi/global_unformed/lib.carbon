library "lib";
base class U { var n: i32; virtual fn Id(unused self) -> i32 { return 5; } impl as Core.UnformedInit {} }
var global: U;
fn Set(p: U*) { *p = {.n = 1}; }
fn Id(p: U*) -> i32 { return p->Id(); }
