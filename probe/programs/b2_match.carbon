import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }

fn M(k: i32) {
  var c: Cell = {.n = 3};
  match ((k, c.n, Bump(ref c))) {
    case (1, a: i32, b: i32) => { Core.Print(10 * a + b); }
    case (2, a: i32, b: i32) => { Core.Print(100 + 10 * a + b); }
    default => { Core.Print(-1); }
  }
}
fn Run() { M(1); M(2); M(3); }
