import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }

class Noisy {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Noisy { Core.Print(id); return {.id = id}; }
class Src {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn MakeSrc(id: i32) -> Src { Core.Print(id); return {.id = id}; }
impl Src as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { Core.Print(100 + self.id); return self.id; }
}
fn Read(s: Src) -> i32 { return s.id; }

base class B { var x: i32; var y: i32; }
class D { extend base: B; var z: i32; var w: i32 = 9; }
fn Run() {
  var c: Cell = {.n = 1};
  var d: D = {.z = c.n, .base = {.y = Bump(ref c), .x = c.n}};
  Core.Print(1000 * d.z + 100 * d.y + 10 * d.x + d.w);
  c.n = 1;
  var e: (D, i32) = ({.base = {.y = c.n, .x = Bump(ref c)}, .z = c.n, .w = 2}, Bump(ref c));
  Core.Print(10000 * e.0.y + 1000 * e.0.x + 100 * e.0.z + 10 * e.0.w + e.1);
}
