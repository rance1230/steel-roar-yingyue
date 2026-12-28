extends RefCounted
# Low restitution for powered, grounded vehicles. No frictionless billiard rebounds.
static func resolve(a,b,n):
 var inv_a=1./a.mass
 var inv_b=1./b.mass
 var closing=(a.velocity+a.impulse-b.velocity-b.impulse).dot(n)
 if closing<=0.:return 0.
 var j=1.16*closing/(inv_a+inv_b)
 a.impulse-=n*j*inv_a
 b.impulse+=n*j*inv_b
 return j
