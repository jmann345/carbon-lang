import Core library "io";
class Obj { var id: i32; impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } } }
fn Make(n: i32) -> Obj { Core.Print(n); return {.id = n}; }
fn Read(x: Obj) -> i32 { return x.id; }
class Plain { var id: i32; fn Make(n: i32) -> Self { return {.id = n}; } fn Read(x: Plain) -> i32 { return x.id; } }
fn Pack[template T: type](unused t: T, ... each k: i32) -> auto {
  ... if (each k >= 0) { Core.Print(T.Read(if each k > 0 then T.Make(each k) else T.Make(50))); }
  return 7 as i32;
}
fn Run() { let p: Plain = {.id = 9}; Core.Print(Pack(p, 1, 0, 2)); }
