import Core library "io";
abstract class A(T: type) { var n: i32; virtual fn Id(unused self) -> i32 { return 1; } }
fn Set[T: type](p: A(T)*) { *p = {.n = 2}; }
fn Run() {}
