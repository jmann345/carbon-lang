# Throwaway: python3 matrix.py <head carbon> <trunk carbon> <work dir> > table
import subprocess,sys,os,concurrent.futures as cf
HEAD,TRUNK,W=sys.argv[1:4]
CPP='''import Core library "io";
import Cpp inline \'\'\'c++
#include <cstdio>
inline int live = 0;
inline int bad = 0;
struct Object {
  int n; const Object* self = this;
  explicit Object(int n) : n(n) { ++live; }
  Object(const Object& o) : n(o.n) { ++live; }
  Object(Object&& o) : n(o.n) { o.n = 0; ++live; }
  ~Object() { if (self != this) ++bad; self = nullptr; --live; }
};
struct Poly { int n; explicit Poly(int n) : n(n) {} Poly(const Poly& o) : n(o.n) {} virtual int Dummy() const { return n; } };
struct Root { int r = 3; };
struct VBase : virtual Root { int n; explicit VBase(int n) : n(n) {} VBase(const VBase& o) : Root(o), n(o.n) {} };
inline void Inc() { ++live; }
inline void Dec() { --live; }
inline void Show(int a, int b, int c) { std::printf("%d %d %d\\\\n", a, b, c); }
inline void End() { std::printf("live%d bad%d\\\\n", live, bad); }
\'\'\';
class Part { var n: i32; impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Dec(); } } }
fn MakePart(n: i32) -> Part { Cpp.Inc(); return {.n = n}; }
choice Pick { None, Some(v: i32) }
'''
V1='virtual fn Id(unused self) -> i32 { return 1; }'
# name: declarations of T (Id 1 if virtual), literal, value read, has Id
def simple(fields,lit,read,pre='',ext='',virt=True): return (pre,ext,fields,lit,read,virt)
K={
'dyn':simple('var n: i32;','{{.n = {n}}}','o->n'),
'dyn_part':simple('var p: Part;','{{.p = MakePart({n})}}','o->p.n'),
'dyn_pad':simple('var n: i32; var a: i8;','{{.n = {n}, .a = 1}}','o->n'),
'dyn_mid':simple('var q: i8;','{{.base = {{.n = {n}}}, .q = 1}}','o->n',pre='abstract class Abs { var n: i32; virtual fn Other(unused self) -> i32 { return 9; } }',ext='extend base: Abs;'),
'dyn_many':simple('var a: array(i32, 3); var t: (i64, i8); var s: {.x: i8, .y: Part};','{{.a = ({n}, 0, 0), .t = (1, 2), .s = {{.x = 1, .y = MakePart(1)}}}}','o->a[0]'),
'dyn_choice':simple('var n: i32; var c: Pick; var o: Core.Optional(i32);','{{.n = {n}, .c = Pick.Some(3), .o = Core.Optional(i32).Some(4)}}','o->n'),
'dyn_self':simple('var n: i32; var next: Core.Optional(T*);','{{.n = {n}, .next = Core.Optional(T*).None()}}','o->n'),
'dyn_cpp':simple('var o: Cpp.Object;','{{.o = Cpp.Object.Object({n})}}','o->o.n'),
'plain':simple('var n: i32; var a: i8;','{{.n = {n}, .a = 1}}','o->n',virt=False),
'plain_part':simple('var p: Part; var a: i8;','{{.p = MakePart({n}), .a = 1}}','o->p.n',virt=False),
'cppbase':simple('','{{.base = Cpp.Object.Object({n})}}','o->n',ext='extend base: Cpp.Object;',virt=False),
'cppbase_dyn':simple('var m: i32;','{{.base = Cpp.Object.Object({n}), .m = 1}}','o->n',ext='extend base: Cpp.Object;'),
'polybase':simple('var m: i32;','{{.base = Cpp.Poly.Poly({n}), .m = 1}}','o->n',ext='extend base: Cpp.Poly;'),
'vbase':simple('var m: i32;','{{.base = Cpp.VBase.VBase({n}), .m = 1}}','o->n',ext='extend base: Cpp.VBase;',virt=False),
}
D={ # setup, call; whether the object is the base of a D
'var':('var x: T = {l1};','x = {l2};','&x',0),
'field':('var h: H = {{.m = {l1}}};','h.m = {l2};','&h.m',0),
'elem':('var h: (i32, T) = (0, {l1});','h.1 = {l2};','&h.1',0),
'ptr':('var x: T = {l1};','Set(&x);','&x',0),
'ref':('var x: T = {l1};','SetRef(ref x);','&x',0),
'ptr_base':('var d: D = {{.base = {l1}, .k = 5}};','Set(&d);','&d',1),
'ref_base':('var d: D = {{.base = {l1}, .k = 5}};','SetRef(ref d.base);','&d',1),
'dot_base':('var d: D = {{.base = {l1}, .k = 5}};','d.base = {l2};','&d',1),
'u_var':('var x: T;','x = {l2};','&x',0),
'u_ptr':('var x: T;','Set(&x);','&x',0),
'u_ref':('var x: T;','SetRef(ref x);','&x',0),
'u_self':('var x: T;','x.SetSelf();','&x',0),
'u_field':('var h: H;','Set(&h.m);','&h.m',0),
'u_elem':('var h: array(T, 2);','Set(&h[1]);','&h[1]',0),
'u_base':('var d: D; d.k = 5;','Set(&d);','&d',1),
'self_base':('var d: D = {{.base = {l1}, .k = 5}};','d.SetSelf();','&d',1),
}
def program(k,d,ctx):
    pre,ext,fields,lit,read,virt=K[k]
    l1,l2=lit.format(n=1),lit.format(n=2)
    setup,call,addr,der=(x if isinstance(x,int) else x.format(l1=l1,l2=l2) for x in D[d])
    s=CPP+pre+'\nbase class T { %s %s %s fn SetSelf(ref self) { self = %s; } impl as Core.UnformedInit {} }\n'%(ext,fields,V1 if virt else '',l2)
    s+='class D { extend base: T; var k: i8; impl as Core.UnformedInit {} %s }\n'%('override fn Id(unused self) -> i32 { return 2; }' if virt else '')
    s+='class H { var m: T; impl as Core.UnformedInit {} }\n'
    tp='template U: type' 
    if ctx=='template':
        s+='fn Set[%s](p: U*) { *p = %s; }\nfn SetRef[%s](ref p: U) { p = %s; }\n'%(tp,l2,tp,l2)
        call=call.replace('Set(&d)','Set(&d.base)')
    else: s+='fn Set(p: T*) { *p = %s; }\nfn SetRef(ref p: T) { p = %s; }\n'%(l2,l2)
    s+='fn Id(o: T*) -> i32 { return %s; }\nfn N(o: T*) -> i32 { return %s; }\n'%('o->Id()' if virt else '0',read)
    s+='fn Go() { %s %s Cpp.Show(N(%s), Id(%s), %s); }\nfn Run() { Go(); Cpp.End(); }\n'%(setup,call,addr,addr,'d.k as i32' if der else '0')
    want='2 %d %d\nlive0 bad0\n'%((2 if der else 1) if virt else 0,5 if der else 0)
    return s,want
def run(c,src,out,level):
    try:
        r=subprocess.run([c,'compile','--verify-llvm-ir','--optimize='+level,'--output='+out+'.o',src],capture_output=True,text=True,timeout=120)
        if r.returncode:
            e=[l for l in (r.stdout+r.stderr).splitlines() if 'error' in l or 'CHECK' in l]
            return 'COMPILE %d %s'%(r.returncode,e[0].strip()[-150:] if e else '')
        r=subprocess.run([c,'link','--output='+out+'.bin',out+'.o'],capture_output=True,text=True,timeout=120)
        if r.returncode: return 'LINK'
        r=subprocess.run([out+'.bin'],capture_output=True,text=True,timeout=20)
        return r.stdout+('' if r.returncode==0 else 'EXIT %d'%r.returncode)
    except subprocess.TimeoutExpired: return 'TIMEOUT'
def job(a):
    k,d,ctx,level=a; s,want=program(k,d,ctx); n=os.path.join(W,'%s-%s-%s'%(k,d,ctx)); src=n+'.carbon'
    if not os.path.exists(src): open(src,'w').write(s)
    h=run(HEAD,src,n+'-h-'+level,level); t=run(TRUNK,src,n+'-t-'+level,level)
    return a,want,h,t
if __name__=='__main__':
    os.makedirs(W,exist_ok=True)
    NOU=('dyn_part','dyn_many','dyn_cpp','plain_part','cppbase','cppbase_dyn')
    jobs=[(k,d,c,l) for k in K for d in D if not (d[:2]=='u_' and k in NOU) for c in ('plain','template') for l in ('debug','speed') if not(c=='template' and d in('var','field','elem','dot_base','self_base','u_var','u_self'))]
    for k,d,c,l in jobs:
        s,_=program(k,d,c); open(os.path.join(W,'%s-%s-%s.carbon'%(k,d,c)),'w').write(s)
    tot={}
    with cf.ThreadPoolExecutor(4) as ex:
        for a,want,h,t in ex.map(job,jobs):
            v='%s/%s'%('right' if h==want else 'WRONG','right' if t==want else 'wrong')
            tot[v]=tot.get(v,0)+1
            flag=' REGRESSION' if t==want and h!=want else ''
            print(' '.join(a),v+flag,'' if h==want and t==want else ' head=%r trunk=%r want=%r'%(h,t,want))
    print('TOTAL head/trunk',tot)
