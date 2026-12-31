import Core library "io";
import library "lib";
fn Run() { var b: Box(i32) = {.n = 0}; Set(&b); Core.Print(Id(&b)); }
