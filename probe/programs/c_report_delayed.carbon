import Core library "io";
class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
class Maker {
  fn Make(id: i32) -> Item { return {.id = id}; }
}
fn Make(id: i32) -> Item { return {.id = id}; }
fn Wrap(x: Item) -> Item { return {.id = x.id + 100}; }
fn Read(x: Item) -> i32 { return x.id; }
fn Sum(... each v: i32) -> i32 {
  var r: i32 = 0;
  ... r += each v;
  Core.Print(1000 + r);
  return r;
}
fn Pair(a: i32, b: i32) { Core.Print(2000 + a + b); }
fn Report[template T: type](unused m: T, ... each n: i32) {
  Pair(Sum(... (Read(Wrap(T.Make(each n))) as i32)), Sum(... (Read(Wrap(T.Make(each n + 10))) as i32)));
}
fn Run() {
  let m: Maker = {};
  Report(m, 1, 2);
  Core.Print(9000);
}
