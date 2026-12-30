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
class Num {
  var v: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.v - 700); } }
}
impl i32 as Core.ImplicitAs(Num) { fn Convert(self) -> Num { return {.v = self}; } }
fn Take(... each v: Num) { ... Core.Print((each v).v); }
fn Conv[template T: type](unused m: T, ... each n: i32) {
  Take(... (Read(T.Make(each n)) as i32));
}
fn Run() {
  let m: Maker = {};
  Conv(m, 1, 2);
  Core.Print(9000);
}
