import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }

fn Two(p: (i32, i32)) { Core.Print(10 * p.0 + p.1); }
fn Add(ref c: Cell, k: i32) -> i32 { c.n += k; return c.n; }
fn Each(... each k: i32) {
  var c: Cell = {.n = 1};
  ... Two((c.n, Add(ref c, each k)));
}
fn Mix(... each k: i32) {
  var c: Cell = {.n = 1};
  var t: (i32, i32, i32) = (c.n, ... Add(ref c, each k));
  Core.Print(100 * t.0 + 10 * t.1 + t.2);
}
fn Run() { Each(1, 2, 3); Mix(2, 4); }
