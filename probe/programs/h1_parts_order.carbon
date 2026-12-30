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

class Pair { var a: Noisy; var b: Noisy; var k: i32; }
fn Use(p: Pair) { Core.Print(500 + p.a.id * 10 + p.b.id); }
fn Run() {
  Use({.b = Make(1), .k = Read(MakeSrc(3)), .a = Make(2)});
  Core.Print(900);
  var p: Pair = {.b = Make(1), .k = MakeSrc(3), .a = Make(2)};
  Use(p);
  var q: (Noisy, (i32, Noisy), Noisy) = (Make(4), (MakeSrc(5), Make(6)), Make(7));
  Core.Print(1000 + q.2.id);
}
