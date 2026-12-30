import os,subprocess
O=os.environ['OUT']+'/err'; os.makedirs(O)
P='''import Core library "io";
class Cell { var n: i32; }
class X { var q: i32; }
fn Bump(ref c: Cell) -> i32 { c.n += 5; return c.n; }
fn Mk() -> X { return {.q = 1}; }
'''
T={
'bad_second':'fn F(ref c: Cell) { var t: (i32, i32) = (c.n, Mk()); }',
'bad_first':'fn F(ref c: Cell) { var t: (i32, i32) = (Mk(), Bump(ref c)); }',
'bad_name':'fn F(ref c: Cell) { var t: (i32, i32, i32) = (c.n, Nope, Bump(ref c)); }',
'bad_nested':'fn F(ref c: Cell) { var t: ((i32, X), i32) = ((c.n, Bump(ref c)), Mk()); }',
'bad_return':'fn F(ref c: Cell, b: bool) -> auto { if (b) { return (c.n, Bump(ref c)); } returned var p: (i32, X) = (1, Mk()); return var; }',
'bad_return_struct':'fn F(ref c: Cell, b: bool) -> auto { if (b) { return {.a = c.n, .c = Bump(ref c)}; } returned var p: {.a: i32, .b: i32} = {.a = 1, .b = 2}; return var; }',
'bad_two_returns':'fn F(ref c: Cell, b: bool) -> auto { if (b) { return (c.n, Bump(ref c)); } return (true, Bump(ref c)); }',
'bad_unreach':'fn F(ref c: Cell) -> auto { return (c.n, Bump(ref c)); return (Mk(), Bump(ref c)); }',
'bad_dup':'fn F(ref c: Cell) { var t: {.a: i32, .b: i32} = {.a = c.n, .a = Bump(ref c)}; }',
'bad_arity':'fn F(ref c: Cell) { var t: array(i32, 3) = (c.n, Bump(ref c)); }',
'file_scope':'var g: Cell = {.n = 3}; var t: (i32, i32) = (g.n, Bump(ref g));',
'bad_call':'fn H(a: (i32, i32), b: X) {} fn F(ref c: Cell) { H((c.n, Bump(ref c)), 5); H((Mk(), Bump(ref c)), Mk()); }',
}
for n,s in T.items():
    f=f'{O}/{n}.carbon'; open(f,'w').write(P+s+'\n')
    for w in('HEAD_C','TRUNK_C'):
        r=subprocess.run([os.environ[w],'compile','--output='+O+'/x.o',f],capture_output=True,text=True,timeout=120)
        print('===',n,w,'rc',r.returncode); print((r.stdout+r.stderr)[:900],flush=True)
