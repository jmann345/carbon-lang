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

fn A(ref c: Cell) -> auto {
  return (c.n, Bump(ref c));
  return (Bump(ref c), c.n);
}
fn B[T: type](x: T, ref c: Cell) -> auto {
  if (c.n == 3) { return (c.n, Bump(ref c)); }
  return (Bump(ref c), c.n);
}
fn C[template T: type](x: T, ref c: Cell) -> auto {
  if (c.n == 3) { return (x.n, c.n, Bump(ref c)); }
  return (x.n, Bump(ref c), c.n);
}
class Z { var n: i32; var m: i32; }
fn Run() {
  var c: Cell = {.n = 3};
  let a: (i32, i32) = A(ref c); Core.Print(10 * a.0 + a.1);
  c.n = 3;
  let b: (i32, i32) = B(1 as i32, ref c); Core.Print(10 * b.0 + b.1);
  let d: (i32, i32) = B(true, ref c); Core.Print(10 * d.0 + d.1);
  c.n = 3;
  let z: Z = {.n = 7, .m = 1};
  let k: Cell = {.n = 6};
  let e: (i32, i32, i32) = C(z, ref c); Core.Print(100 * e.0 + 10 * e.1 + e.2);
  let f: (i32, i32, i32) = C(k, ref c); Core.Print(100 * f.0 + 10 * f.1 + f.2);
}
