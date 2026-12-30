"""The Glass Flats' iron weapons. python art/iron_weapons.py <scratch.json>
godot --headless -s art/bake_arms.gd -- --iron <scratch.json>
Metres. +Y runs toward the business end, and hands sit where they sit on the Cindercap weapons.
The Bolt Thrower is built lying down: +Y is forward and +Z is up. bolt_thrower.gd stands it up.
"""
import sys
import numpy as np
from gear_tools import *

# Forge-black iron, its ground bevels, oiled Cinderwood and hide cured in salt
BLACK, GROUND, BRIGHT, OILED = '4a4745', '86817b', 'dedad2', 'a4643a'
HIDE = ('8a5230', '9a6039', '7f4b2d', '744429')
PALE, CLAY = 'd8c39c', 'a8432a'
BLADE = (BLACK, '3f3d3c', '77726d', 'a9a49d', BRIGHT)


def rounded(w, h, r, n=5):
    # A rectangle with round corners, anticlockwise, w and h from its middle to its sides
    r = min(r, w*.98, h*.98)
    a = np.linspace(0, np.pi/2, n)
    return np.array([[sx*(w-r)+r*np.cos(a0+t), sy*(h-r)+r*np.sin(a0+t)]
                     for sx, sy, a0 in [(1, 1, 0), (-1, 1, np.pi/2), (-1, -1, np.pi), (1, -1, 1.5*np.pi)] for t in a])


def beam(rows, kind, tone, r=.012):
    # Lying along Y: how far along, half its width, its top and its bottom
    grid = []
    for y, w, top, low in rows:
        q = rounded(w, (top-low)/2, r)
        grid.append(np.stack([q[:, 0], np.full(len(q), y), q[:, 1]+(top+low)/2], 1))
    first, last = grid[0].mean(0), grid[-1].mean(0)
    grid = [np.repeat(first[None], len(grid[0]), 0), *grid, np.repeat(last[None], len(grid[0]), 0)]
    skin(grid, kind, tone)


def rivet(at, out, r=.006, tone=GROUND):
    at, out = np.array(at, float), np.array(out, float)
    rod(at-out*.004, at+out*.0035, r, tone)


# ---- Iron Spear: a long forged leaf on a socket, with the wings of a boar spear under it ----
begin('iron_spear')
tube([Y*y for y in np.linspace(-.67, .86, 60)], .022, WOOD, OILED, sides=20)
tube([Y*y for y in [-.775, -.77, -.70, -.655, -.60, -.598]], [.0005, .003, .0185, .0255, .0265, .001], STEEL, BLACK, sides=12)
collar(-.612, .0285, .022, rivets=False)
wrap(-.36, -.04, .026, 13, tones=HIDE, seam=PALE)
wrap(.375, .625, .025, 11, tones=HIDE, seam=PALE)
for y in [-.37, -.03, .365, .635]:
    collar(y, .028, .018, rivets=False)
# The socket opens over the shaft, and two straps run back down it
tube([Y*y for y in [.768, .77, .80, .88, .965, 1.0]], [.022, .0315, .031, .027, .021, .017], STEEL, BLACK, sides=20)
for y in [.782, .935]:
    collar(y, .0325 if y < .8 else .026, .014, rivets=False)
for s in [-1, 1]:
    tube([[s*.0225, y, 0] for y in [.655, .66, .70, .76, .80]], [.002, .003, .003, .003, .003], STEEL, BLACK, [.004, .009, .009, .010, .010], sides=10)
    for y in [.675, .735]:
        rivet([s*.0255, y, 0], [s, 0, 0], .005)
    # Wings: they stop whatever is on the point from coming up the shaft
    tube([[0, .872, s*.018], [0, .880, s*.038], [0, .893, s*.058], [0, .912, s*.074], [0, .926, s*.079]],
         [.0085, .0085, .0075, .0055, .001], STEEL, BLACK, [.014, .012, .010, .007, .001], sides=10)
leaf(.945, 1.50, .062, .017, BLADE)
# A strip of clay-red cloth under the head, tied off
for i in range(3):
    tube([Y*(.648+i*.007+q) for q in [-.004, 0, .004]], [.0225, .0262, .0225], LEATHER, [CLAY, 'b9503a', '8f3520'][i], sides=16)
for s, k in [(-1, .11), (1, .085)]:
    tube([[.022, .655, s*.006], [.034, .64, s*.012], [.036, .60, s*.018], [.030, .655-k, s*.024]],
         [.003, .008, .009, .006], LEATHER, CLAY, .0015, ref=Y)

# ---- Iron Cleaver: a slab of a blade with its tang riveted through the handle ----
begin('iron_cleaver')
haft = [(-.178, 0, .030), (-.160, 0, .0265), (0, .002, .0245), (.10, 0, .026), (.122, 0, .028)]
tube([[0, y, z] for y, z, r in haft], [r*.92 for y, z, r in haft], WOOD, OILED, [r*1.25 for y, z, r in haft], 20)
wrap(-.140, .096, .033, 10, True, tones=HIDE, seam=PALE)
collar(.108, .037, .024, rivets=False)
collar(-.158, .0365, .030)
t = np.linspace(0, 2*np.pi, 28)
tube(np.stack([0*t, -.196-.020*np.cos(t), .020*np.sin(t)], 1), .0042, STEEL, BLACK, sides=8)
for s, k in [(-1, .10), (1, .13)]:
    tube([[s*.004, -.212, .004], [s*.010, -.236, .010], [s*.012, -.212-k*.7, .016+s*.004], [s*.008, -.212-k, .012+s*.010]],
         [.003, .008, .009, .005], LEATHER, CLAY, .0015, ref=Y)
# Up the blade: where its back is and where its edge is
outline = [(.112, .019, -.020), (.140, .022, -.026), (.166, .024, -.046), (.188, .026, -.082), (.212, .027, -.108), (.260, .029, -.124),
           (.330, .031, -.137), (.400, .032, -.149), (.465, .031, -.158), (.512, .027, -.161), (.538, .012, -.156), (.556, -.020, -.146), (.564, -.060, -.130)]
rows = []
for i, (y, back, edge) in enumerate(outline):
    d = back-edge
    k = min(1, d/.14)
    fat = .0072 if y < .5 else .0052
    groove = .0032*np.clip((y-.20)/.05, 0, 1)*np.clip((.50-y)/.05, 0, 1)
    side = [(fat*.72, back), (fat, back-.004*k), (fat, back-.018*k), (fat-groove, back-.023*k), (fat-groove, back-.036*k), (fat, back-.041*k),
            (fat*.93, edge+.044*k), (fat*.50, edge+.017*k), (.0005, edge)]
    rows.append([[x, y, z] for x, z in side]+[[-x, y, z] for x, z in side[::-1]])
n = len(rows[0])
shade = [BLACK, BLACK, '35312f', '35312f', '35312f', BLACK, '77726d', BRIGHT]
shade = shade+['f4f1ea']+shade[::-1]+[BLACK]
for i in range(n):
    strip([[row[(i+1) % n], row[i]] for row in rows], shade[i])
mid = np.mean(rows[-1], 0)
skin([[mid]*n, rows[-1]], STEEL, GROUND, True)
for s in [-1, 1]:
    for y in [.140, .172]:
        rivet([s*.007, y, .004], [s, 0, 0], .0065, BRASS)
    # The hole it hangs by, with a punched iron ring
    tube([[s*.0062, .492+.011*np.cos(a), -.002+.011*np.sin(a)] for a in np.linspace(0, 2*np.pi, 18)], .0026, STEEL, GROUND, sides=6)
    rod([s*.0035, .492, -.002], [s*.0058, .492, -.002], .0092, '1d1b1a')

# ---- Iron Maul: a block of ironstone in iron bands ----
begin('iron_maul')
tube([Y*y for y in np.linspace(-.205, .845, 52)], .026, WOOD, OILED, sides=20)
for a, b in [(-.145, .129), (.348, .58)]:
    wrap(a, b, .032, 10, True, tones=HIDE, seam=PALE)
collar(-.185, .037, .046)
collar(.592, .040, .026)
HEAD = .730


def ring(z0, z1, w, h, lip, tone, r=.022):
    q0, q1 = rounded(w, h, r), rounded(w+lip, h+lip, r+lip)
    grid = [np.stack([q[:, 0], q[:, 1]+HEAD, np.full(len(q), z)], 1)
            for q, z in [(q0, z0), (q1*.995, z0), (q1, z0+.004), (q1, z1-.004), (q1*.995, z1), (q0, z1)]]
    skin([g[::-1] for g in grid], STEEL, tone)


grid = []
zs = [-.218, -.214, -.200, *np.linspace(-.18, .18, 15), .200, .214, .218]
for z in zs:
    k = {.218: .80, .214: .90, .200: .985}.get(round(abs(z), 3), 1.)
    q = rounded(.088*k, .118*k, .022, 9)
    # Chipped, never square: hollows struck out of each face
    chip = (np.sin(47*q[:, 0]+61*z+2)*np.sin(38*q[:, 1]-53*z)*.6+np.sin(90*q[:, 1]+77*z)*np.sin(81*q[:, 0]-31*z+1)*.4)
    q = q*(1-.05*np.clip(chip, 0, 1))[:, None]
    grid.append(np.stack([q[:, 0], q[:, 1]+HEAD, np.full(len(q), z)+np.sign(z)*0], 1)[::-1])
m = len(grid[0])
grid = [np.repeat([[0, HEAD, zs[0]+.001]], m, 0), *grid, np.repeat([[0, HEAD, zs[-1]-.001]], m, 0)]
skin(grid, STONE, '5a5f6b', True)
for z in [-.150, .150]:
    ring(z-.024, z+.024, .0865, .1165, .0075, BLACK)
    for s in [-1, 1]:
        for h in [-.078, 0, .078]:
            rivet([s*.094, HEAD+h, z], [s, 0, 0], .0075)
ring(-.036, .036, .0865, .1165, .0085, '55514e')
for s in [-1, 1]:
    # Straps along each cheek tie the three bands together
    for h in [-.060, .060]:
        tube([[s*.0925, HEAD+h, z] for z in [-.128, -.126, 0, .126, .128]], [.0005, .0045, .0045, .0045, .0005], STEEL, BLACK, [.002, .012, .012, .012, .002], sides=10)
    rivet([s*.095, HEAD, 0], [s, 0, 0], .012, BRASS)
# The haft comes through the top, wedged
tube([Y*y for y in [.846, .848, .866, .868]], [.026, .036, .034, .001], STEEL, BLACK, sides=18)
billet(-.020, .020, .005, .010, .002, GROUND, .871)

# ---- Bolt Thrower: everything about it that doesn't move ----
begin('bolt_thrower')
beam([(-.305, .021, .028, -.084), (-.29, .0235, .031, -.090), (-.24, .024, .033, -.084), (-.17, .0235, .034, -.058), (-.10, .025, .034, -.040),
      (-.03, .029, .034, -.036), (.06, .032, .034, -.035), (.15, .034, .034, -.034), (.37, .034, .034, -.034), (.415, .031, .034, -.030), (.440, .025, .030, -.022)],
     WOOD, OILED, .024)
# Butt plate, bands and the socket that holds the prod
beam([(-.314, .020, .026, -.082), (-.311, .0245, .031, -.091), (-.296, .0252, .033, -.0935), (-.294, .0225, .030, -.088)], STEEL, BLACK, .022)
for y, w, top, low in [(-.150, .0238, .034, -.054), (.140, .0338, .034, -.0342), (.352, .034, .034, -.034)]:
    beam([(y-.011, w, top-.001, low), (y-.010, w+.004, top+.0025, low-.004), (y+.010, w+.004, top+.0025, low-.004), (y+.011, w, top-.001, low)], STEEL, BLACK, .024)
beam([(.388, .033, .033, -.032), (.390, .042, .034, -.040), (.438, .040, .034, -.038), (.446, .034, .031, -.031), (.448, .020, .02, -.02)], STEEL, '55514e', .012)
for s in [-1, 1]:
    rivet([s*.042, .414, -.014], [s, 0, 0], .007, BRASS)
    # Lock plates over the nut
    beam([(-.020, .0012, .022, -.014), (-.016, .002, .026, -.018), (.118, .002, .026, -.018), (.122, .0012, .022, -.014)], STEEL, BLACK, .002)
    p, n, c, uv, f = parts['bolt_thrower'][STEEL][-1]
    parts['bolt_thrower'][STEEL][-1] = (p+X*s*.0325, n, c, uv, f)
    for y in [-.004, .104]:
        rivet([s*.0342, y, .004], [s, 0, 0], .0055)
    # The rails the bolt lies between, and the ones the claw runs on
    tube([[s*.0095, y, .0360] for y in [-.006, -.004, .436, .438]], [.001, .0030, .0030, .001], STEEL, GROUND, sides=8)
    tube([[s*.0370, y, .0290] for y in [.062, .064, .342, .344]], [.001, .0036, .0036, .001], STEEL, BLACK, sides=8)
beam([(-.004, .008, .0352, .030), (.437, .008, .0352, .030)], STEEL, '26211f', .001)
# The nut: a notched iron roller, just behind the string
rod([-.016, .086, .034], [.016, .086, .034], .0095, GROUND)
# Pistol grip, bound in hide, with a trigger ahead of it
low, high = np.array([0., -.088, -.158]), np.array([0., -.062, -.030])
tube(np.linspace(low, high, 8), np.array([1.05, 1.0, 1, 1, 1, 1, 1.05, 1.2])*.0175, WOOD, OILED, np.array([1.05, 1.0, 1, 1, 1, 1, 1.1, 1.6])*.021, 16)
for i in range(8):
    a, b = (low+(high-low)*(i+k)/9+(high-low)*.02 for k in (.1, 1.25))
    tube([a+(b-a)*q for q in [0, .1, .5, .9, 1]], np.array([.96, 1.06, 1.10, 1.06, .96])*.0178, LEATHER, HIDE[i % 4], np.array([.96, 1.06, 1.10, 1.06, .96])*.0212, 16)
d = unit(high-low)
tube([low-d*q for q in [-.010, -.009, .004, .009, .010]], [.018, .0215, .0215, .016, .001], STEEL, BLACK, [.021, .0245, .0245, .018, .001], 16)
tube([[0, -.012, -.032], [0, -.008, -.048], [0, -.010, -.064], [0, -.002, -.078]], [.0045, .0042, .0040, .0028], STEEL, GROUND, sides=8)
tube([[0, .046, -.034], [0, .049, -.058], [0, .036, -.082], [0, .0, -.090], [0, -.045, -.088], [0, -.070, -.080]], .0032, STEEL, BLACK, .006, 8)
# The stirrup you would stand in, if you were not a Titan
t = np.linspace(-.28, np.pi+.28, 24)
tube(np.stack([.040*np.cos(t), .452+.052*np.sin(t), 0*t-.004], 1), .0052, STEEL, BLACK, sides=10, ref=Z)
# Hide bound over the fore end, where the left hand goes
for i in range(9):
    y = .172+i*.0195
    beam([(y-.001, .0335, .0325, -.0335), (y+.002, .0355, .0332, -.0360), (y+.010, .0362, .0334, -.0368), (y+.018, .0355, .0332, -.0360), (y+.0205, .0335, .0325, -.0335)],
         LEATHER, HIDE[i % 4], .026)
tube([[.026, .165, -.036], [.036, .160, -.050], [.034, .150, -.085], [.028, .146, -.115]], [.003, .008, .009, .005], LEATHER, CLAY, .0015, ref=Y)

# One arm of the prod: two leaves of spring iron. +Y runs out along it and +Z back toward the string.
begin('prod')
t = np.linspace(0, 1, 26)
curve = np.stack([0*t, .305*t, .065*t**1.7], 1)
tube(curve, .0165-.0065*t, STEEL, '55514e', .0062-.0024*t, 14)
back = curve[:15]-Z*.0095
tube(back, np.linspace(.0150, .0110, 15), STEEL, BLACK, np.r_[np.linspace(.0052, .0042, 13), .003, .0006], 14)
for k in [2, 9]:
    a = curve[k]
    tube([a+Y*q-Z*.004 for q in [-.008, -.007, .007, .008]], [.014, .0195, .0195, .014], LEATHER if k == 2 else STEEL, CLAY if k == 2 else GROUND, [.008, .0135, .0135, .008], 14)
tube([curve[-1]+Y*q for q in [-.016, -.014, -.002, .008, .010]], [.008, .0115, .0125, .009, .001], STEEL, GROUND, [.004, .0068, .0072, .005, .001], 12)

# The claw that hauls the string back: a bar to pull on, over two hooks. Its origin is the middle of the string.
begin('claw')
for s in [-1, 1]:
    tube([[s*.0375, .020, -.016], [s*.0375, .004, -.012], [s*.0375, -.010, .006], [s*.0350, -.020, .030], [s*.0340, -.024, .046]],
         [.0040, .0052, .0052, .0050, .0048], STEEL, BLACK, [.007, .009, .008, .007, .006], 10)
    tube([[s*.0375, .004, -.004], [s*.026, .008, .001], [s*.0145, .010, .002]], [.0048, .0042, .0034], STEEL, GROUND, sides=8, ref=Z)
tube([[x, -.024, .048] for x in [-.066, -.064, -.055, -.052, .052, .055, .064, .066]], [.001, .012, .012, .0085, .0085, .012, .012, .001], STEEL, BLACK, sides=14, ref=Z)
tube([[x, -.024, .048] for x in [-.030, -.028, .028, .030]], [.008, .0108, .0108, .008], LEATHER, HIDE[1], sides=14, ref=Z)

# ---- Iron Bolt: short, thick, square-pointed. Its origin is its point. ----
begin('iron_bolt')
tube([Y*y for y in [-.340, -.336, -.10, -.062]], [.0055, .0068, .0072, .0062], WOOD, 'b9794a', sides=12)
square = np.array([[1, 1], [-1, 1], [-1, -1], [1, -1]])/2**.5
grid = [[[r*x, y, r*z] for x, z in square[::-1]] for y, r in [(-.080, .0001), (-.079, .0122), (-.062, .0126), (-.048, .0165), (-.030, .0125), (-.001, .0008), (0, .0001)]]
skin(grid, STEEL, GROUND, True)
collar(-.084, .0088, .010, rivets=False)
for y in [-.318, -.205]:
    collar(y, .0078, .006, rivets=False)
for a in [np.pi*.5, np.pi*1.1667, np.pi*1.8333]:
    d = X*np.cos(a)+Z*np.sin(a)
    for i in range(9):
        h = -.308+i*.011
        tube([Y*h, Y*(h-.004)+d*.011, Y*(h-.010)+d*(.026-i*.0018)], [.0065, .0065, .0055], LEATHER, PALE if i % 3 else CLAY, .0014, sides=6, ref=Y)

save(sys.argv[1])
