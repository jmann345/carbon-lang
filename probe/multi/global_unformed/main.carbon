import Core library "io";
import library "lib";
var here: U;
fn Run() { Set(&global); Core.Print(Id(&global)); Set(&here); Core.Print(Id(&here)); }
