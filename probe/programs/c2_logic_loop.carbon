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

fn T(ref c: Cell) -> bool { c.n += 1; return true; }
fn Run() {
  var i: i32 = 0;
  while (i < 3) {
    i += 1;
    var c: Cell = {.n = i};
    var t: (i32, bool, i32, i32) = (MakeSrc(c.n), i < 3 and T(ref c), c.n, Read(MakeSrc(7)));
    if (i == 2) { continue; }
    Core.Print(1000 * t.0 + 10 * t.2 + t.3);
  }
}
