import Core library "io";
base class B(T: type) { var n: i32; var p: T*; virtual fn Id(unused self) -> i32 { return 1; } }
class D(T: type) { extend base: B(T); var k: i8; override fn Id(unused self) -> i32 { return 2; } }
fn Set[T: type](p: B(T)*) { *p = {.n = 2, .p = p->p}; }
fn SetRef[T: type](ref b: B(T)) { b = {.n = 3, .p = b.p}; }
fn SetVar[T: type](q: T*) -> i32 { var b: B(T) = {.n = 1, .p = q}; b = {.n = 4, .p = q}; return b.n * 10 + b.Id(); }
fn Id(p: B(i32)*) -> i32 { return p->Id(); }
fn Run() { var i: i32 = 0; var d: D(i32) = {.base = {.n = 1, .p = &i}, .k = 5}; Set(&d.base); Core.Print(d.n); Core.Print(Id(&d)); SetRef(ref d.base); Core.Print(d.n); Core.Print(Id(&d)); Core.Print(d.k as i32); Core.Print(SetVar(&i)); }
