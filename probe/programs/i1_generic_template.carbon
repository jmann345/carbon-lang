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

fn G[T: Core.ImplicitAs(i32)](x: T, ref c: Cell) -> (i32, i32) { return (x, Bump(ref c)); }
fn T2[template T: type](x: T, ref c: Cell) {
  var t: (i32, i32) = (c.n, Bump(ref c));
  Core.Print(100 * t.0 + 10 * t.1 + x.id);
  var a: array(array(i32, 2), 2) = ((c.n, Bump(ref c)), (x.id, c.n));
  Core.Print(1000 * a[0][0] + 100 * a[0][1] + 10 * a[1][0] + a[1][1]);
}
fn Run() {
  var c: Cell = {.n = 0};
  let s: Src = {.id = 2};
  let r: (i32, i32) = G(s, ref c); Core.Print(10 * r.0 + r.1);
  let m: Noisy = {.id = 4};
  c.n = 0; T2(s, ref c);
  c.n = 0; T2(m, ref c);
}
