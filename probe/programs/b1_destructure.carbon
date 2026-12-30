import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }

fn Run() {
  var c: Cell = {.n = 3};
  var (a: i32, b: i32) = (c.n, Bump(ref c));
  Core.Print(10 * a + b);
  c.n = 3;
  let (d: i32, e: i32) = (c.n, Bump(ref c));
  Core.Print(10 * d + e);
  c.n = 3;
  let t: (i32, i32) = (c.n, Bump(ref c));
  Core.Print(10 * t.0 + t.1);
  c.n = 3;
  var u: auto = (c.n, Bump(ref c));
  Core.Print(10 * u.0 + u.1);
  c.n = 3;
  let ((f: i32, g: i32), h: i32) = ((c.n, Bump(ref c)), c.n);
  Core.Print(100 * f + 10 * g + h);
}
