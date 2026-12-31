import Core library "io";
abstract class A { var n: i32; virtual fn Id(unused self) -> i32 { return 1; } }
fn Set(p: A*) { *p = {.n = 2}; }
fn Run() {}
