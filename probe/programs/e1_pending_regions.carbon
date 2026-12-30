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

fn InLoop(k: i32) -> auto {
  var c: Cell = {.n = 3};
  for (i: i32 in Core.Range(3)) {
    var unused g: Noisy = Make(10 + i);
    if (i == k) { return (c.n, MakeSrc(i), Bump(ref c)); }
    c.n += 1;
  }
  returned var p: (i32, i32, i32) = (0, 0, 0);
  return var;
}
fn InMatch(k: i32) -> auto {
  var c: Cell = {.n = 3};
  match (k) {
    case 0 => { return (c.n, Bump(ref c)); }
    case 1 => { var unused g: Noisy = Make(5); return (Bump(ref c), c.n); }
    default => { while (true) { return (c.n, if k == 2 then Bump(ref c) else c.n); } }
  }
  return (0, 0);
}
fn S(p: (i32, i32, i32)) { Core.Print(100 * p.0 + 10 * p.1 + p.2); }
fn S2(p: (i32, i32)) { Core.Print(10 * p.0 + p.1); }
fn Run() {
  S(InLoop(0)); S(InLoop(2)); S(InLoop(9));
  S2(InMatch(0)); S2(InMatch(1)); S2(InMatch(2)); S2(InMatch(3));
}
