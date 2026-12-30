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

fn One(p: (i32, i32)) -> i32 { return 10 * p.0 + p.1; }
fn Run() {
  var c: Cell = {.n = 3};
  Core.Print(One((c.n, Bump(ref c)) as (i32, i32))); c.n = 3;
  Core.Print((c.n, Bump(ref c)).0); c.n = 3;
  var o: Core.Optional((i32, i32)) = Core.Optional((i32, i32)).Some((c.n, Bump(ref c)));
  Core.Print(One(o.Get())); c.n = 3;
  Core.Print(One(((c.n, Bump(ref c))))); c.n = 3;
  Core.Print(One((c.n, One((c.n, Bump(ref c)))))); c.n = 3;
  (Make(1), Make(2));
  Core.Print(70);
  let r: {.a: i32, .b: (i32,)} = {.b = (c.n,), .a = Bump(ref c)};
  Core.Print(10 * r.a + r.b.0);
}
