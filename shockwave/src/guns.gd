class_name Guns extends RefCounted
## Armas em primeira pessoa: pecas torneadas, chanfradas, parafusos e mao enluvada.
static var cache := {}
const BR := Color(.74, .53, .27, .5)
const ST := Color(.46, .49, .53, .5)
const BL := Color(.20, .22, .26, .5)   # aco oxidado
const DK := Color(.10, .10, .115, .7)
const CO := Color(.68, .36, .21, .5)
const WD := Color(.36, .19, .10, 1)
const LE := Color(.3, .18, .11, 1)
const GL := Color(.35, .95, 1, 0)
const HO := Color(1, .5, .15, 0)
const FW := Vector3.ZERO
static func mesh(id: String) -> ArrayMesh:
	if not cache.has(id): var k := Kit.new(); k.soft = true; k.dm = 2; _gun(k, id); cache[id] = k.mesh()
	return cache[id]
static func hand() -> ArrayMesh:
	if not cache.has("hand"): var k := Kit.new(); k.soft = true; k.dm = 1; _left(k); cache["hand"] = k.mesh()
	return cache["hand"]

static func _finger(k: Kit, a: Vector3, b: Vector3, c: Vector3, r: float) -> void:
	for q in [[a, b, r], [b, c, r * .88]]:
		var d: Vector3 = q[1] - q[0]; var bs := Basis(Quaternion(Vector3.FORWARD, d.normalized())); var e := bs.get_euler(); k.lathe(q[0], [q[2] * .9, 0, q[2], d.length() * .3, q[2] * .92, d.length()], LE, e, 9); k.ball(q[1], Vector3.ONE * q[2] * .95, LE)
	k.ball(b, Vector3.ONE * r * 1.12, LE); k.ball(a, Vector3.ONE * r * 1.1, LE)
## mao direita fechada no punho em p
static func _grip(k: Kit, p: Vector3, tilt := -.3, wood := true) -> void:
	var o := k.xf; k.xf = o * Transform3D(Basis.from_euler(Vector3(tilt, 0, 0)), p)
	k.bev(Vector3(0, -.005, 0), Vector3(.034, .135, .046), WD if wood else DK, Vector3.ZERO, .011); k.bev(Vector3(0, -.078, 0), Vector3(.04, .014, .054), BR); k.screw(Vector3(-.018, .015, 0), .006, Vector3(0, PI / 2, 0))
	k.bev(Vector3(.004, 0, .034), Vector3(.062, .09, .03), LE, Vector3.ZERO, .011) # palma
	for i in 4: var y := .032 - i * .0225; _finger(k, Vector3(.034, y, .022), Vector3(.032, y - .002, -.03), Vector3(-.014, y - .004, -.036), .0115 - i * .0006)
	_finger(k, Vector3(-.026, .035, .03), Vector3(-.033, .047, 0), Vector3(-.026, .05, -.03), .0125)
	k.lathe(Vector3(.006, -.012, .045), [.034, 0, .037, .05, .043, .06, .043, .085, .05, .1, .066, .6], Color(.17, .21, .24), Vector3(tilt - .30, PI + .28, 0), 16, Vector2(1, .85)) # manga
	k.lathe(Vector3(.006, -.012, .045), [.0445, .058, .046, .062, .046, .078, .0445, .082], BR, Vector3(tilt - .30, PI + .28, 0), 16, Vector2(1, .85))
	k.xf = o
static func _barrel(k: Kit, p: Vector3, r: float, z0: float, z1: float, c: Color, bore := true) -> void:
	k.lathe(p, [r * 1.25, z0, r * 1.25, z0 + .02, r, z0 + .03, r * .94, z1 - .03, r * 1.18, z1 - .028, r * 1.18, z1 - .004, r * 1.05, z1], c); if bore: k.lathe(p, [r * 1.05, z1, r * .62, z1, r * .6, z1 - .03, 0, z1 - .03], DK)
static func _trigger(k: Kit, y: float, z: float) -> void:
	k.ring(Vector3(0, y, z), .024, .005, BR, Vector3(0, 0, PI / 2)); k.bev(Vector3(0, y + .004, z + .004), Vector3(.006, .026, .008), ST, Vector3(.3, 0, 0))
static func _sight(k: Kit, y: float, z0: float, z1: float) -> void:
	k.bev(Vector3(0, y, z1), Vector3(.004, .014, .012), BL); k.ball(Vector3(0, y + .007, z1 + .005), Vector3.ONE * .0025, GL)
	for s in [-1, 1]: k.bev(Vector3(.008 * s, y, z0), Vector3(.007, .014, .01), BL)
static func _scope(k: Kit, y: float, z: float, L: float) -> void:
	k.lathe(Vector3(0, y, z), [.02, 0, .021, .012, .015, .03, .015, L * .62, .025, L * .74, .026, L, .023, L], BL); k.lathe(Vector3(0, y, z), [.023, L - .001, 0, L - .008], Color(.25, .55, .75, .3)); k.ball(Vector3(0, y, z), Vector3(.0165, .0165, .003), GL)
	for q in [.2, .55]: k.lathe(Vector3(0, y, z), [.018, L * q, .019, L * q, .019, L * q + .016, .018, L * q + .016], BR); k.bev(Vector3(0, y - .024, z - L * q - .008), Vector3(.012, .02, .016), BL)
	k.lathe(Vector3(0, y + .013, z - L * .42), [.009, 0, .01, .014, .0, .015], BR, Vector3(PI / 2, 0, 0), 10); k.lathe(Vector3(.013, y, z - L * .42), [.009, 0, .01, .014, .0, .015], BR, Vector3(0, -PI / 2, 0), 10)

static func _gun(k: Kit, id: String) -> void:
	match id:
		"gancho":
			k.lathe(Vector3(0, -.22, -.05), [0, 0, .018, .002, .02, .02, .0165, .04, .0175, .12, .0155, .2, .017, .21], LE, Vector3(PI / 2, 0, 0)); k.lathe(Vector3(0, -.01, -.05), [.012, 0, .0115, .31, .015, .315, .015, .33], ST, Vector3(PI / 2, 0, 0))
			for i in 7: k.ring(Vector3(0, -.19 + i * .026, -.05), .0185, .003, Color(.2, .12, .07))
			for y in [0.0, .13, .25]: k.lathe(Vector3(0, y - .01, -.05), [.013, 0, .017, .004, .017, .016, .013, .02], BR, Vector3(PI / 2, 0, 0))
			k.bev(Vector3(0, .325, -.075), Vector3(.034, .05, .1), BL, Vector3.ZERO, .008); k.bev(Vector3(0, .325, -.075), Vector3(.04, .018, .07), BR); k.bev(Vector3(0, .332, -.15), Vector3(.022, .03, .08), ST, Vector3(-.1, 0, 0), .006); k.lathe(Vector3(0, .325, -.182), [.013, 0, .011, .05, .0, .125], ST, Vector3(-PI / 2 + .35, 0, 0), 10); k.bev(Vector3(0, .325, .0), Vector3(.028, .036, .06), ST, Vector3.ZERO, .007); k.lathe(Vector3(0, .325, .03), [.016, 0, .02, .006, .02, .022, .016, .025, 0, .025], ST, Vector3(0, PI, 0))
			for s in [-1, 1]: k.screw(Vector3(.018 * s, .325, -.05), .006, Vector3(0, -PI / 2 * s, 0)); k.screw(Vector3(.018 * s, .325, -.1), .006, Vector3(0, -PI / 2 * s, 0))
			k.lathe(Vector3(.0, .29, -.03), [.007, 0, .007, .06, 0, .065], GL, Vector3(PI / 2, 0, 0), 8); var o := k.xf; k.xf = Transform3D(Basis(), Vector3(0, -.12, -.05)); _grip(k, Vector3.ZERO, 0); k.xf = o
		"faisca":
			_grip(k, Vector3(0, -.075, .055)); _barrel(k, Vector3(0, .028, -.08), .0125, 0, .235, BL); k.bev(Vector3(0, .047, -.19), Vector3(.009, .012, .21), BL); k.lathe(Vector3(0, .005, -.085), [.008, 0, .008, .16, .0095, .165, .0095, .185, 0, .187], BR) # vareta
			k.bev(Vector3(0, .052, -.04), Vector3(.022, .012, .11), BL); k.bev(Vector3(0, -.022, -.03), Vector3(.026, .018, .1), BL); k.bev(Vector3(0, .012, .028), Vector3(.03, .075, .036), BL, Vector3(-.12, 0, 0), .009) # armacao
			k.lathe(Vector3(0, .012, .008), [.012, 0, .03, 0, .033, .006, .033, .052, .029, .06, .01, .06], ST, FW, 24)
			for i in 8: var a := TAU * i / 8; var q := Vector3(cos(a), sin(a), 0); k.lathe(Vector3(0, .012, .009) + q * .0215, [0, -.001, .0065, -.001, .0065, .002], BR, FW, 8); k.lathe(Vector3(0, .012, -.018) + q.rotated(Vector3.BACK, TAU / 16) * .0335, [.0, -.018, .0055, -.012, .0055, .024, 0, .03], DK, FW, 7) # caneluras
			k.bev(Vector3(0, .06, .05), Vector3(.009, .034, .012), ST, Vector3(-.5, 0, 0)); k.bev(Vector3(0, .073, .062), Vector3(.012, .007, .018), ST, Vector3(-.3, 0, 0)); _trigger(k, -.045, -.0); _sight(k, .066, .01, -.29)
			k.lathe(Vector3(.02, .0, -.1), [.006, 0, .007, .004, .007, .06, .005, .065], GL, FW, 8); k.bev(Vector3(.018, 0, -.13), Vector3(.012, .012, .02), BR); for s in [-1, 1]: k.screw(Vector3(.0155 * s, .03, .03), .0045, Vector3(0, -PI / 2 * s, 0)); k.screw(Vector3(.0155 * s, -.005, .025), .0045, Vector3(0, -PI / 2 * s, 0))
		"costureira":
			_grip(k, Vector3(0, -.09, .05)); k.bev(Vector3(0, .012, -.07), Vector3(.044, .062, .26), BL, FW, .008); k.bev(Vector3(0, .046, -.07), Vector3(.03, .012, .24), DK); _barrel(k, Vector3(0, .018, -.2), .0135, 0, .27, BL)
			k.lathe(Vector3(0, .018, -.2), [.021, 0, .024, .004, .024, .2, .021, .204], ST); for i in 6: for j in 6: var a := TAU * j / 6 + i * .5; k.ball(Vector3(cos(a) * .0225, .018 + sin(a) * .0225, -.22 - i * .03), Vector3(.006, .006, .009), DK) # camisa perfurada
			k.lathe(Vector3(-.026, -.07, -.12), [0, 0, .052, 0, .06, .004, .06, .048, .052, .052, 0, .052], ST, Vector3(0, -PI / 2, 0), 28); k.lathe(Vector3(-.03, -.07, -.12), [0, 0, .03, 0, .034, .003, .034, .006], BR, Vector3(0, PI / 2, 0), 20)
			for i in 8: var a := TAU * i / 8; k.bev(Vector3(-.029, -.07 + sin(a) * .045, -.12 + cos(a) * .045), Vector3(.004, .006, .018), BR, Vector3(a, 0, 0))
			k.lathe(Vector3(0, -.03, -.3), [.013, 0, .016, .012, .013, .035, .0165, .06, .013, .09, .016, .1, 0, .105], WD, Vector3(-PI / 2 + .1, 0, 0), 14); k.bev(Vector3(0, .01, .1), Vector3(.03, .05, .08), WD, Vector3(.15, 0, 0), .01); k.gear(Vector3(.026, .02, -.03), .022, .008, BR, Vector3(0, 0, PI / 2), 9); k.lathe(Vector3(.026, .035, -.11), [.004, 0, .004, .02, .008, .022, .008, .032, 0, .034], ST, Vector3(0, -PI / 2, 0), 10); _trigger(k, -.035, .0); _sight(k, .06, .03, -.45)
			for z in [-.0, -.14]: k.screw(Vector3(-.022, .02, z), .005, Vector3(0, PI / 2, 0))
		"trovao":
			_grip(k, Vector3(0, -.08, .06), -.5); for s in [-1, 1]: _barrel(k, Vector3(.018 * s, .032, -.08), .0165, 0, .5, BL); k.lathe(Vector3(.02 * s, .05, .02), [.006, 0, .007, .02, .004, .03], ST, Vector3(1.0, PI, 0), 8)
			k.bev(Vector3(0, .044, -.32), Vector3(.009, .008, .46), BL); k.bev(Vector3(0, .016, -.03), Vector3(.074, .062, .12), ST, FW, .011); k.bev(Vector3(0, .016, -.03), Vector3(.078, .034, .085), BR, FW, .009); k.bev(Vector3(0, .004, -.24), Vector3(.062, .042, .22), WD, FW, .015); for i in 8: k.bev(Vector3(0, -.012, -.17 - i * .02), Vector3(.05, .013, .005), Color(.22, .11, .06))
			for z in [-.12, -.36, -.545]: k.bev(Vector3(0, .03, z), Vector3(.078, .044, .012), BR, FW, .005)
			k.bev(Vector3(0, .062, .005), Vector3(.012, .01, .05), ST, Vector3(.1, .2, 0)); _trigger(k, -.03, .012); k.lathe(Vector3(.042, .015, -.03), [.012, 0, .013, .003, .006, .009, 0, .01], GL, Vector3(0, -PI / 2, 0), 12); for s in [-1, 1]: for z in [-.07, .01]: k.screw(Vector3(.037 * s, .036, z), .005, Vector3(0, -PI / 2 * s, 0))
			k.ball(Vector3(0, .055, -.57), Vector3.ONE * .005, BR)
		"agulha":
			_grip(k, Vector3(0, -.08, .07), -.45); k.bev(Vector3(0, -.005, -.12), Vector3(.042, .05, .36), WD, FW, .014); k.bev(Vector3(0, -.002, -.33), Vector3(.034, .034, .14), WD, FW, .012); k.bev(Vector3(0, .026, -.07), Vector3(.032, .034, .24), BL, FW, .009); _barrel(k, Vector3(0, .03, -.18), .0115, 0, .62, BL)
			k.lathe(Vector3(0, .03, -.8), [.012, 0, .02, .006, .02, .06, .013, .066, .008, .066], ST); for i in 3: k.bev(Vector3(0, .03, -.82 - i * .016), Vector3(.044, .012, .006), DK)
			_scope(k, .09, .06, .3); k.lathe(Vector3(.018, .028, .02), [.005, 0, .005, .035, .01, .042, .011, .052, 0, .06], ST, Vector3(.4, -PI / 2, 0), 12); k.bev(Vector3(0, -.045, -.08), Vector3(.026, .05, .07), BL, Vector3(.08, 0, 0)); for z in [-.2, -.38]: k.bev(Vector3(0, .008, z), Vector3(.046, .056, .014), BR, FW, .006)
			_trigger(k, -.04, .015); k.bev(Vector3(.0225, 0, -.1), Vector3(.003, .02, .09), BR); for z in [-.065, -.135]: k.screw(Vector3(.0235, 0, z), .004, Vector3(0, -PI / 2, 0))
			for s in [-1, 1]: k.lathe(Vector3(.014 * s, -.02, -.38), [.005, 0, .004, .14, .007, .145, 0, .15], ST, Vector3(-.5, .22 * -s, 0), 8)
		"pomar":
			_grip(k, Vector3(0, -.09, .07)); k.lathe(Vector3(0, .02, -.13), [.034, 0, .04, .005, .036, .02, .036, .23, .046, .245, .046, .275, .041, .28, .034, .28, .032, .22, 0, .22], CO, FW, 24); for i in 3: k.lathe(Vector3(0, .02, -.17 - i * .06), [.037, 0, .04, .003, .04, .012, .037, .015], BR, FW, 24)
			k.lathe(Vector3(0, -.004, .02), [.02, 0, .066, 0, .072, .008, .072, .11, .066, .118, .02, .118], ST, FW, 30); for i in 6: var a := TAU * i / 6 + .52; var q := Vector3(cos(a), sin(a), 0) * .047 + Vector3(0, -.004, 0); k.lathe(q + Vector3(0, 0, .021), [0, -.004, .016, -.002, .0175, .002], BR, FW, 14); k.lathe(q + Vector3(0, 0, .026), [0, 0, .006, .001, .006, .003], Color(.7, .12, .08, .7), FW, 8); k.bev(Vector3(cos(a + .52), sin(a + .52), 0) * .071 + Vector3(0, -.004, -.04), Vector3(.012, .012, .08), DK, Vector3(0, 0, a + .52))
			k.bev(Vector3(0, .076, -.05), Vector3(.03, .014, .2), BL); k.bev(Vector3(0, .05, .045), Vector3(.04, .07, .03), BL, FW, .009); k.bev(Vector3(0, -.05, .035), Vector3(.034, .04, .03), BL); k.lathe(Vector3(0, -.03, -.24), [.014, 0, .018, .015, .015, .06, .019, .1, 0, .105], WD, Vector3(-PI / 2, 0, 0), 14); _trigger(k, -.065, .0)
			k.bev(Vector3(0, .1, -.11), Vector3(.03, .035, .004), BR); k.bev(Vector3(0, .1, -.113), Vector3(.018, .022, .004), Color(.35, .95, 1, .1))
		"fole":
			_grip(k, Vector3(0, -.085, .05)); k.lathe(Vector3(0, .015, -.02), [.026, 0, .03, .006, .03, .11, .02, .13, .017, .14, .017, .4, .03, .42, .034, .43, .034, .5, .026, .52, .02, .52, .018, .47, 0, .47], BL, FW, 22)
			for i in 9: k.lathe(Vector3(0, .015, -.19 - i * .022), [.017, 0, .027, .002, .027, .006, .017, .008], CO, FW, 18) # aletas
			k.lathe(Vector3(-.075, -.02, .05), [0, 0, .025, .002, .042, .02, .042, .2, .025, .222, .012, .226, .012, .245, 0, .246], CO, FW, 22); for z in [.04, .17]: k.lathe(Vector3(-.075, -.02, .05), [.043, z, .046, z + .003, .046, z + .016, .043, z + .019], BR, FW, 22)
			k.lathe(Vector3(-.075, .022, -.05), [.02, 0, .022, .004, .022, .012, .019, .015, .0, .015], BR, Vector3(PI / 2, 0, 0), 18); k.lathe(Vector3(-.075, .0375, -.05), [.018, 0, 0, .001], Color(.9, .85, .7, .25), Vector3(PI / 2, 0, 0), 14); k.bev(Vector3(-.073, .039, -.054), Vector3(.002, .002, .013), Color(.8, .1, .05), Vector3(0, .6, 0))
			for i in 7: var t := i / 6.0; k.ball(Vector3(-.075 + t * .07, -.02 + sin(t * PI) * .05, -.2 - t * .04), Vector3.ONE * .009, DK)
			k.bev(Vector3(0, .015, .0), Vector3(.05, .06, .09), ST, FW, .012); k.lathe(Vector3(0, -.016, -.44), [.005, 0, .005, .09, .008, .092, .004, .11], BR, Vector3(.12, 0, 0), 8); k.ball(Vector3(0, .0, -.545), Vector3(.008, .012, .008), HO); k.ball(Vector3(0, .015, -.5), Vector3(.016, .016, .02), HO); _trigger(k, -.04, .0); k.gear(Vector3(.034, .015, 0), .026, .01, Color(.6, .12, .08, .7), Vector3(0, 0, PI / 2), 8)
		"tesla":
			_grip(k, Vector3(0, -.085, .05), -.3, false); k.bev(Vector3(0, .008, -.05), Vector3(.058, .07, .2), WD, FW, .014); k.bev(Vector3(0, .046, -.05), Vector3(.05, .012, .19), BR, FW, .005); k.lathe(Vector3(0, .012, -.15), [.03, 0, .034, .006, .03, .02, .012, .03, .012, .36, .02, .365, .02, .38, 0, .385], DK, FW, 20)
			for i in 22: k.lathe(Vector3(0, .012, -.185 - i * .0095), [.0225 - i * .0004, 0, .0265 - i * .0004, .004, .0225 - i * .0004, .008], CO, FW, 18) # enrolamento
			k.ball(Vector3(0, .012, -.55), Vector3.ONE * .034, ST); k.ring(Vector3(0, .012, -.44), .05, .008, CO, Vector3(PI / 2, 0, 0)); k.ball(Vector3(0, .012, -.587), Vector3.ONE * .008, GL)
			for s in [-1, 1]: k.lathe(Vector3(.025 * s, .062, .02), [.014, 0, .015, .003, .015, .008, .011, .011, .011, .062, .014, .066, 0, .076], Color(.45, .95, 1, .12), FW, 14); k.lathe(Vector3(.025 * s, .062, .02), [.0155, .002, .0165, .004, .0165, .012, .0155, .014], BR, FW, 14); k.lathe(Vector3(.025 * s, .062, .02), [.0125, .055, .0145, .058, .0145, .07, 0, .08], BR, FW, 14); k.lathe(Vector3(.033 * s, .012, -.12), [.004, 0, .004, .3], BR, Vector3(0, .07 * s, 0), 7)
			_trigger(k, -.04, -.0); k.lathe(Vector3(-.03, .01, -.04), [.018, 0, .02, .003, .02, .008, .016, .01, 0, .01], BR, Vector3(0, PI / 2, 0), 18); k.bev(Vector3(-.041, .013, -.04), Vector3(.002, .014, .002), Color(.8, .1, .05), Vector3(.5, 0, 0))
		"arpao":
			_grip(k, Vector3(0, -.075, .06), -.35); k.bev(Vector3(0, -.004, -.13), Vector3(.036, .042, .42), WD, FW, .013); k.bev(Vector3(0, .021, -.15), Vector3(.02, .01, .4), BL); k.lathe(Vector3(0, .036, .02), [.004, 0, .0055, .002, .0055, .52], ST, FW, 10); k.lathe(Vector3(0, .036, -.5), [.006, 0, .011, .01, .011, .03, .0, .1], ST, FW, 4)
			for i in 3: k.bev(Vector3(0, .036, .0) + Vector3(cos(TAU * i / 3 + 1.57), sin(TAU * i / 3 + 1.57), 0) * .011, Vector3(.002, .018, .05), Color(.6, .14, .1), Vector3(0, 0, TAU * i / 3))
			for s in [-1, 1]:
				for i in 5: k.bev(Vector3(s * (.03 + i * .036), .008, -.33 + i * i * .0052), Vector3(.042, .02 - i * .002, .014), BL if i % 2 else ST, Vector3(0, s * -(.06 + i * .13), 0), .003)
				k.lathe(Vector3(s * .19, .008, -.235), [.016, -.006, .016, .006, 0, .006], BR, Vector3(PI / 2, 0, 0), 14); k.lathe(Vector3(s * .184, .014, -.235), [.0022, 0, .0022, .25], Color(.75, .72, .62), Vector3(0, PI - s * .82, 0), 6); k.ball(Vector3(s * .19, .008, -.235), Vector3.ONE * .007, GL)
			k.gear(Vector3(.026, -.002, -.02), .026, .01, BR, Vector3(0, 0, PI / 2), 10); k.lathe(Vector3(.03, -.002, -.02), [.004, 0, .004, .02, .009, .022, .009, .045, 0, .046], WD, Vector3(0, -PI / 2, 0), 10); _trigger(k, -.035, .005); k.bev(Vector3(0, .0, -.34), Vector3(.05, .05, .03), BR, FW, .008); _scope(k, .078, .03, .13)
		"meridiano":
			_grip(k, Vector3(0, -.1, .07), -.3, false); k.bev(Vector3(0, 0, .0), Vector3(.082, .1, .2), BL, FW, .018); k.bev(Vector3(0, .056, -.02), Vector3(.05, .022, .2), BR, FW, .007); k.bev(Vector3(.043, .0, -.0), Vector3(.008, .06, .12), BR, FW, .004); k.bev(Vector3(-.043, .0, -.0), Vector3(.008, .06, .12), BR, FW, .004)
			for s in [-1, 1]: k.bev(Vector3(.026 * s, .01, -.38), Vector3(.016, .044, .6), ST, FW, .005); k.bev(Vector3(.0355 * s, .01, -.38), Vector3(.005, .014, .58), CO); k.lathe(Vector3(.03 * s, -.03, -.08), [.009, 0, .01, .004, .01, .2, .006, .21], CO, FW, 12)
			k.bev(Vector3(0, .01, -.37), Vector3(.012, .012, .56), GL)
			for i in 5: var z := -.14 - i * .115; k.bev(Vector3(0, .01, z), Vector3(.088, .066, .026), BL, FW, .01); k.bev(Vector3(0, .01, z), Vector3(.092, .03, .014), BR, FW, .005); k.bev(Vector3(0, .046, z), Vector3(.02, .008, .012), GL); for s in [-1, 1]: k.screw(Vector3(.044 * s, .033, z), .004, Vector3(0, -PI / 2 * s, 0))
			k.bev(Vector3(0, .01, -.685), Vector3(.075, .058, .02), ST, FW, .009); k.bev(Vector3(0, .01, -.696), Vector3(.03, .03, .006), GL); k.lathe(Vector3(.048, .0, .03), [.02, 0, .023, .003, .023, .009, .019, .012, 0, .012], BR, Vector3(0, -PI / 2, 0), 20); k.lathe(Vector3(.061, .0, .03), [.018, 0, 0, .001], Color(.4, .95, 1, .1), Vector3(0, -PI / 2, 0), 16)
			_scope(k, .105, .06, .2); _trigger(k, -.062, .01); for i in 6: k.bev(Vector3(0, -.052, -.12 - i * .025), Vector3(.05, .014, .012), DK, FW, .004)

## mao esquerda aberta, com condutor gravado na palma
static func _left(k: Kit) -> void:
	k.bev(Vector3(0, 0, .0), Vector3(.088, .034, .094), LE, Vector3(.25, 0, 0), .014)
	var X := [-.034, -.0115, .0115, .034]; var L := [.052, .062, .064, .056]
	for i in 4: var a := Vector3(X[i], .014, -.045); _finger(k, a, a + Vector3((i - 1.5) * .004, .018, -L[i] * .8), a + Vector3((i - 1.5) * .006, .05, -L[i] * 1.2), .0115); k.lathe(a + Vector3(0, .003, -.012), [.0125, 0, .0135, .002, .0135, .008, .0125, .01], BR, Vector3(.35, 0, 0), 10)
	_finger(k, Vector3(.045, -.004, .012), Vector3(.074, .008, -.018), Vector3(.082, .026, -.045), .0135)
	k.lathe(Vector3(0, .022, .006), [.021, 0, .023, .003, .019, .007, .017, .007], BR, Vector3(PI / 2 + .25, 0, 0), 18); k.lathe(Vector3(0, .026, .006), [.017, 0, 0, .003], GL, Vector3(PI / 2 + .25, 0, 0), 14)
	for i in 4: k.bev(Vector3((i - 1.5) * .02, .026, -.026), Vector3(.0035, .003, .034), GL, Vector3(.25, (i - 1.5) * -.25, 0)) # trilhas ate os dedos
	k.lathe(Vector3(0, -.012, .045), [.033, 0, .036, .03, .044, .04, .044, .075, .052, .085, .066, .34], Color(.17, .21, .24), Vector3(.42, PI, 0), 18, Vector2(1, .85)); for z in [.04, .066]: k.lathe(Vector3(0, -.012, .045), [.0445, z, .0465, z + .002, .0465, z + .009, .0445, z + .011], BR, Vector3(.42, PI, 0), 18, Vector2(1, .85))
	for s in [-1, 1]: k.lathe(Vector3(.035 * s, .0, .05), [.0045, 0, .0045, .2], CO, Vector3(.42, PI + .1 * s, 0), 7)
