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

class P { var a: i32; var b: i32; }
class Big { var x: i32; var y: i32; var z: i32; }
fn Run() {
  var t: (i32, i32) = (1, 2);
  t = (t.1, t.0);
  Core.Print(10 * t.0 + t.1);
  var p: P = {.a = 1, .b = 2};
  p = {.b = p.a, .a = p.b};
  Core.Print(10 * p.a + p.b);
  var q: (Big, Big) = ({.x = 1, .y = 2, .z = 3}, {.x = 4, .y = 5, .z = 6});
  q = (q.1, q.0);
  Core.Print(10 * q.0.x + q.1.x);
  var r: array(i32, 3) = (1, 2, 3);
  r = (r[2], r[0], r[1]);
  Core.Print(100 * r[0] + 10 * r[1] + r[2]);
  var c: Cell = {.n = 3};
  t = (c.n, Bump(ref c));
  Core.Print(10 * t.0 + t.1);
}
