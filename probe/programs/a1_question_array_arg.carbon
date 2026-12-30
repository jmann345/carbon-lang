import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }

fn Maybe(n: i32) -> Core.Optional(i32) {
  if (n > 0) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}

fn Show(a: array(array(i32, 2), 3)) { Core.Print(100000*a[0][0]+10000*a[0][1]+1000*a[1][0]+100*a[1][1]+10*a[2][0]+a[2][1]); }
fn Go(k: i32) -> Core.Optional(i32) {
  var c: Cell = {.n = 3};
  Show(((1, 2), (2, Maybe(k)?), (c.n, Bump(ref c))));
  return Core.Optional(i32).None();
}
fn Run() { Go(4).HasValue(); Go(0).HasValue(); }
