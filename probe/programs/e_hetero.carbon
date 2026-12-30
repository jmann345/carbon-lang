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
class Other {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id - 500); } }
  fn Get(self) -> i32 { return self.id; }
}
class P { fn Make(self) -> Other { return {.id = 1}; } }
class Q { fn Make(self) -> i32 { return 2; } }
interface Any {}
impl P as Any {}
impl Q as Any {}
fn Num[template U: type](x: U) -> i32 { return 7; }
fn Het[template M: type, ... each T: type](unused m: M, ... each x: each T) {
  Sum(... (Read(M.From(each x)) as i32));
}
class FromMaker { fn From[T: type](unused x: T) -> Item { return {.id = 3}; } }
fn Run() {
  let m: Maker = {};
  let f: FromMaker = {}; let p: P = {}; let q: Q = {}; Het(f, p, q);
  Core.Print(9000);
}
