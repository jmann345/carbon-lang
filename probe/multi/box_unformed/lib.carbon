library "lib";
base class Shape { var n: i32; virtual fn Id(unused self) -> i32 { return 3; } impl as Core.UnformedInit {} }
base class Box(T: type) { var n: i32; virtual fn Id(unused self) -> i32 { return 4; } impl as Core.UnformedInit {} }
fn SetShape(p: Shape*) { *p = {.n = 1}; }
fn SetBox[T: type](p: Box(T)*) { *p = {.n = 1}; }
