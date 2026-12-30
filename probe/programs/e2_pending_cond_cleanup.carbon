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

fn Go(b: bool, early: bool) -> auto {
  var unused g: Noisy = Make(50);
  if (early) {
    return (MakeSrc(1), b and Read(MakeSrc(2)) == 2, MakeSrc(3), Read(MakeSrc(4)));
  }
  returned var p: (i32, bool, i32, i32) = (MakeSrc(1), b and Read(MakeSrc(2)) == 2, MakeSrc(3), Read(MakeSrc(4)));
  return var;
}
fn Run() {
  let a: (i32, bool, i32, i32) = Go(true, true);
  Core.Print(100 * a.0 + 10 * a.2 + a.3);
  let b: (i32, bool, i32, i32) = Go(false, true);
  Core.Print(100 * b.0 + 10 * b.2 + b.3);
  let c: (i32, bool, i32, i32) = Go(true, false);
  Core.Print(100 * c.0 + 10 * c.2 + c.3);
}
