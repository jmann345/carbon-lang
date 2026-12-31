import Core library "io";
import library "lib";
fn Run() { global = {.n = 1}; Core.Print(global.n); Core.Print(Id(&global)); }
