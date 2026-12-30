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

fn Pick(b: bool) {
  var c: Cell = {.n = 3};
  var t: (i32, i32) = if b then (c.n, Bump(ref c)) else (Bump(ref c), c.n);
  Core.Print(10 * t.0 + t.1);
}
fn Pick2(b: bool) {
  var c: Cell = {.n = 3};
  var t: (i32, (i32, i32)) = (c.n, if b then (c.n, Bump(ref c)) else (Bump(ref c), c.n));
  Core.Print(100 * t.0 + 10 * t.1.0 + t.1.1);
}
fn Run() { Pick(true); Pick(false); Pick2(true); Pick2(false); }
