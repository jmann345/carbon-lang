import Core library "io";
class Obj { var id: i32; impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } } }
fn Make(n: i32) -> Obj { Core.Print(n); return {.id = n}; }
fn Read(x: Obj) -> i32 { return x.id; }
class Plain { var id: i32; fn Make(n: i32) -> Self { return {.id = n}; } fn Read(x: Plain) -> i32 { return x.id; } }
fn Name[template T: type](unused x: T, b: bool) -> str { return if b then "yes" else "no"; }
fn Pack[template T: type](x: T, ... each k: i32) -> auto {
  ... if (each k >= 0) { Core.PrintStr(if each k > 0 then Name(x, true) else Name(x, false)); }
  return 7 as i32;
}
fn Run() { Core.Print(Pack(1 as i32, 1, 0, 2)); }
