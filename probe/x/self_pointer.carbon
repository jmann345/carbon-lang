import Core library "io";
base class Node { var n: i32; var next: Node*; virtual fn Id(unused self) -> i32 { return 1; } }
class Leaf { extend base: Node; override fn Id(unused self) -> i32 { return 2; } }
fn Set(p: Node*) { *p = {.n = 2, .next = p}; }
fn Id(p: Node*) -> i32 { return p->Id(); }
fn Run() { var a: Node = {.n = 0, .next = &a}; var l: Leaf = {.base = {.n = 1, .next = &a}}; Set(&l); Core.Print(l.n); Core.Print(Id(&l)); }
