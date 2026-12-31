import Core library "io";
import library "lib";
fn InGeneric[T: Core.UnformedInit & Core.Destroy](unused p: T*) { var b: Box(T); SetBox(&b); let q: Box(T)* = &b; Core.Print(q->Id()); }
fn Run() {
  var s: Shape; SetShape(&s); let p: Shape* = &s; Core.Print(p->Id());
  var b: Box(i32); SetBox(&b); let q: Box(i32)* = &b; Core.Print(q->Id());
  var i: i32 = 0; InGeneric(&i);
  class Local { extend base: Shape; override fn Id(unused self) -> i32 { return 5; } impl as Core.UnformedInit {} }
  var l: Local; SetShape(&l); let r: Shape* = &l; Core.Print(r->Id());
}
