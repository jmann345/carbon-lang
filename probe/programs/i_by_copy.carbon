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
class Token {
  adapt i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn MakeT(n: i32) -> Token { return (n + 0) as Token; }
fn ReadT(x: Token) -> i32 { return x as i32; }
fn By(... each n: i32) { Sum(... ReadT(MakeT(each n))); Core.Print(50); Sum(ReadT(MakeT(7))); }
fn Run() {
  let m: Maker = {};
  By(1, 2);
  Core.Print(9000);
}
