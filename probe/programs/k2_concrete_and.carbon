import Core library "io";
class Obj { var id: i32; impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } } }
fn Make(n: i32) -> Obj { Core.Print(n); return {.id = n}; }
fn Read(x: Obj) -> i32 { return x.id; }
class Plain { var id: i32; fn Make(n: i32) -> Self { return {.id = n}; } fn Read(x: Plain) -> i32 { return x.id; } }
fn Pack(b: bool, ... each k: i32) { ... if (b and Read(Make(each k + 10)) > 11) { Core.Print(100 + each k); } }
fn Run() { Pack(true, 1, 2); Core.Print(90); Pack(false, 1, 2); }
