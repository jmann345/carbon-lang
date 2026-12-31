import Core library "io";
base class B { var n: i32; virtual fn Id(unused self) -> i32 { return 7; } }
fn Id(p: B*) -> i32 { return p->Id(); }
fn Run() { var s: Core.MaybeUnformed(B); s unsafe as B = {.n = 1}; Core.Print(Id(&(s unsafe as B))); var u: Core.MaybeUnformed(B); let p: B* = &u unsafe as B*; *p = {.n = 2}; Core.Print(p->n); Core.Print(Id(p)); }
