"""Expande blocos de uma linha ("if a: b; c") para GDScript indentado normal."""
import sys,re
def varre(s,ini=0):
    d=0;q=None;i=ini
    while i<len(s):
        c=s[i]
        if q:
            if c=='\\': i+=1
            elif c==q: q=None
        elif c in '"\'': q=c
        elif c=='#': return
        elif c in '([{': d+=1
        elif c in ')]}': d-=1
        yield i,c,d,q
        i+=1
def corta(s):
    o=[];a=0
    for i,c,d,q in varre(s):
        if c==';' and d==0 and not q: o.append(s[a:i].strip());a=i+1
    o.append(s[a:].strip()); return [x for x in o if x]
KW=re.compile(r'^(if|elif|else|for|while|func|static func)\b')
def bloco(s):
    ini=0
    if s.startswith('for '): ini=s.index(' in ')
    if not KW.match(s) and not re.match(r'^("|_:|\d+:)',s): return None
    for i,c,d,q in varre(s,ini):
        if c==':' and d==0 and not q and s[i+1:i+2]!='=': return s[:i+1],s[i+1:].strip()
        if c=='=' and d==0 and not q and s[0]=='"': return None
def emite(s,n,o):
    b=bloco(s)
    if b and b[1] and not b[1].startswith('#'):
        o.append('\t'*n+b[0]); resto=b[1]; m=n+1
        while resto:
            # se o proximo comando abre bloco, ele engole o resto da linha
            p=corta(resto); 
            if bloco(p[0]) and bloco(p[0])[1]: emite(resto,m,o); break
            o.append('\t'*m+p[0]); 
            k=None
            for i,c,d,q in varre(resto):
                if c==';' and d==0 and not q: k=i;break
            resto=resto[k+1:].strip() if k is not None else ''
    else:
        if b: o.append('\t'*n+s); return
        p=corta(s) if '#' not in s else [s]
        for z,x in enumerate(p):
            if bloco(x) and bloco(x)[1]: emite('; '.join(p[z:]),n,o); break
            o.append('\t'*n+x)
for f in sys.argv[1:]:
    o=[];d0=0
    for l in open(f).read().split('\n'):
        n=len(l)-len(l.lstrip('\t'));s=l.strip()
        if d0==0 and s and not s.startswith('#'): emite(s,n,o)
        else: o.append(l)
        dd=0
        for i,c,d,q in varre(s): dd=d
        d0=max(0,d0+dd)
    open(f,'w').write('\n'.join(o))
