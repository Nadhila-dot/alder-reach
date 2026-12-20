# In-game review of the returnees

[Latest Finch assessment](#flatbed-and-stride) · [Approved portrait](#finch-precision-pass) · [Local comparison viewer](../../previews/characters/bellwether/index.html)

The target is the credibility of a late PS4 character in ordinary play. Review in neutral light and in motion at the same scale. Keep both playable adults and their own features and clothes from [the design studies](README.md). Never put comparison artwork in the asset library.

## Flatbed and stride

[Jump at Bellwether](../../previews/characters/bellwether/body/flatbed/jump.mp4) · [Walk and run](../../previews/characters/bellwether/body/flatbed/stride.mp4) · [Jacket before and after](../../previews/characters/bellwether/body/flatbed/jacket.jpg)

The top row shows the previous jacket. The lower row uses the new cut. The two studio camera logs match. Finch’s armholes now turn back into the ribcage and the lower front curves under the cross-body strap. The mesh and bind check passed for all 49 protected entries. The local recovery set is `body/refit`. The stride clip loops one cycle per speed. The jump uses the live camera and movement solver with scripted direction. The sandbox fixture separately drives physical-key events on both the wagon and a case. The [railway traverse](../../previews/characters/bellwether/body/flatbed/steps.csv) covers 420 ticks.

The [Metal profile](../../previews/characters/bellwether/body/flatbed/profile.log) measured four-actor pose P95 at 0.304 ms alone and 1.922 ms under rendering load, over the 0.5 ms target. The empty route averaged 29.52 ms per frame. GPU timer data was unavailable.

Five details to watch in further animation work

1. The bag-side arm still passes close to the buckle. Check the thumb during a pivot with a full reach.
2. The strap passes under the hood at the shoulder. Check the seam on a longer overhead reach.
3. The simulated sole extends the deck plane near its edge. Inspect overhanging toes at the corner posts.
4. The side panels keep their folds as the chest twists. Check a bend-driven fold under the strap at sprint speed.
5. The jump uses the same leading knee from both strides. Test a mirrored takeoff keyed to the last supporting foot.

## Finch body and motion

[Five views](../../previews/characters/bellwether/body/fit.jpg) · [Joint overlay](../../previews/characters/bellwether/body/joints.jpg) · [Motion](../../previews/characters/bellwether/body/movement.jpg) · [Railway comparison](../../previews/characters/bellwether/body/railway.jpg)

Finch's paired bind lengths and axes matched. The root was centred with unit scale. Godot used local poses directly. The large standing lean persisted with leg IK disabled. The idle offset, satchel bias and two spine rotations compounded the lean. At 1.5 seconds, measured from the actor origin, the lateral hip displacement fell from 62.64 to 13.34 mm, the difference in shoulder height from 42.37 to 7.73 mm and wrist height from 13.85 to 3.81 mm. Rest differences were zero before and after. Only the arm and hand pivots needed relocation. The sleeve cap, wrist, waist, seat, thigh and lower leg panels now follow the fitted form. The hood and belt retain their own attachments.

The [approved checkpoint](../../previews/characters/bellwether/body/locked) contains 52 files. The portrait lock covers the six face and groom meshes, the hair tie island inside Outfit, and the non-arm joint and inverse bind data. The reference torso has an opening beneath the donor's old hair. The clay view fills this area with a temporary fitting surface. The garment views in Blender show simplified colours. Review actual fibres, skin and materials in Godot. Studio cameras match across 17 captures. Walk and run stills differ in phase after the cadence change. The field column uses an elevated inspection view to show the sleeper. The two chase-camera shots approximate the supplied views from landmarks and clock readings. The scenery, walking collision envelope and gameplay lens remain unchanged.

[Walk](../../previews/characters/bellwether/body/walk.mp4) · [Run](../../previews/characters/bellwether/body/run.mp4) · [Uphill and downhill](../../previews/characters/bellwether/body/traverse.mp4) · [Contact samples](../../previews/characters/bellwether/body/station/steps.csv)

The flat-ground stride fixture found under 0.01 mm of locked tread drift and 45.8 mm minimum clearance at the sampled wrist and knuckle. The moving grade fixture covered 420 ticks, including acceleration, running and stopping. The maximum consecutive hip height change fell from 87 mm to 22 mm. No tested frame exceeded the 12 mm penetration limit. At speeds up to 1.65 m/s, at least one of the ten sole samples was within 15 mm of its support. These are comparisons with the sampled surface. The rail geometry, five tread samples and simplified ballast do not resolve individual stones.

The [installed export](../../previews/characters/bellwether/body/refit) and [hashes](../../previews/characters/bellwether/body/refit.sha256) form a second local checkpoint. The [final 1440 × 810 profile](../../previews/characters/bellwether/body/benchmark.log) measured four-actor pose P95 of 1.255 ms in isolation and 10.341 ms under rendering load on Apple M3. The empty control averaged 47.26 ms per frame and the four-actor case averaged 46.64 ms. Timing varied enough that these captures cannot isolate the cost of adding actors. GPU timing was unavailable. A previous overlapping run hit Metal fence timeouts and was discarded.

### Five visual limits to check next

1. The strap slips out of sight beneath the hood. Check the exit seam and clearance through a full overhead reach.
2. The pouch crowds the cuff in front projection. Compare a swept palm volume against the buckle when carrying props.
3. The outer elbows have repeated fold spacing. Sculpt a second compression pattern at deep flexion.
4. The diagonal crease across the high thigh stays strong while the leg straightens. Use a bend-driven reduction in the crease depth.
5. A toe can bridge the edge of a sleeper. Check individual outer tread blocks against the bevel before tuning the ankle further.

## Sources and bounds

Both wearers were derived from the [credited 00amza model](../../CREDITS.md). The mouth, lid, iris and face islands are in that asset. Its forehead stops under its original hairstyle, the neck is open, the ears lack depth and the portrait texture includes cosmetics. The body is a standing bind adapted to lowered arms. The game uses cut clothing over the body and omits covered skin. Rowan has different measurements and proportions but inherited the same head loops. The warrior file is a fit reference only.

I considered the [Blender Studio human base](https://studio.blender.org/training/realistic-human-research/use-of-base-meshes/) and [MakeHuman](https://static.makehumancommunity.org/about/license.html). A generic retopology alone would still need individual tissue forms, expression correctives, a groom, and a registered material set. The supplied bind has useful blink and mouth loops, so the new head pass moves anatomical landmarks and the attached structures together. Neither head is a scan. Compare the source workflow in [Tzeng’s character breakdown](https://frank_tzeng.artstation.com/projects/18ndRZ).

## Review sources

Use the uploaded front, profile, shoulder and equipment boards in the local review folder. Compare the travel of light over a lid and the shadow under a collar before looking at fibres. The portfolio pages returned descriptions but the browser stopped at a security check for the high resolution galleries.

- [Head and arm](https://frank_tzeng.artstation.com/projects/L3gJr), [skin](https://yibingjiang.artstation.com/projects/nYDQ4), [island fabric](https://yibingjiang.artstation.com/projects/Poqmn), [Days Gone](https://dustinbrown.artstation.com/projects/A9XeWW)
- [Outfit construction](https://mengguan.artstation.com/projects/kDXdZn), [casual clothing](https://chloechew.artstation.com/projects/682x05), [costume design](https://alexneonakis.artstation.com/projects/oAOnqq), [gameplay](https://frank_tzeng.artstation.com/projects/k0GeA)

## Evidence log

The ignored folder `previews/characters/live` holds the frozen inputs in `backup`, the first working sight lines in `before`, and each subsequent pass. Review strips are previous, current and user-supplied comparison. The supplied female reference ends at the hips. The full-length comparison therefore uses the supplied male equipment board to judge general weight and drape only.

1. **Before.** The raised brow and flat iris give a fixed stare. The lower face tapers to a long point. Hair forms a straight V. The scarf forms a tube. Both actors hold the elbows out in a similar arc. The first cut of the camera test also went below the shore. Move the medium camera above the rise and check both players and the ground are visible.
2. **Cage.** See `cage/review/finch-day.jpg` and `finch-cloud.jpg`. The shorter chin and fuller lip are visible, but the eye looks dry in shade, the nose still casts a block of shadow, the new pores disappear, the front of the hair is rigid and there is a gap at the scarf. The material sample imported without mipmaps. Its local average and detail samples cancel. Enable the mip chain, restore an environmental reflection, soften the nasal transition, rebuild the leading hair curves, then recut the collar.
3. **Feather.** Compare `feather/review/finch-cloud.jpg` to the preceding pass and the user board. The freckles survive and a wave crosses the temple. Five visible problems remain. A straight wisp cuts the brow, the rear jacket has no readable construction, the scarf stands up like a collar, shoulder fabric bulges and the idle arms bow away from both bodies. Shape the wisp, cut the hood and casing, fold the scarf into the neckline, redistribute sleeve ease and change elbow carriage. The P95 pose cost under load rose to 0.509 ms on this run.
4. **Cloth.** The rear hood now has a turned rim with a shadow under it. In `cloth/finch-cloud-waist.jpg` the scarf on the near side sinks right through the green neck edge. In `cloth/rowan-cloud-waist.jpg` the shoulder strap becomes a solid tab. Compared with the supplied portrait, eye reflections are absent under cloud, the nostril disappears and the long hair has an isolated arc off the crown. Recut the cloth opening, connect both edges of the strap, shade the cornea from the reflection direction, deepen the alar recess and constrain the loose hairs. The wardrobe run measured 0.505 ms for four animated bodies at P95 and 82.0 fps.
5. **Stride.** The new shoulder carriage and the two CMU cycles help the walk. From behind, one elbow crowds the jacket, the shadow splits the eyes, and the ear lock looks detached. The reduced groom brightens. The hill camera intersects the rise. Check which strips survive import, retake the original from a clear sight line and check the bag at mid-swing.
6. **Tide.** The corrected route exposes the loose hair behind the ear, the blunt edge above the nape, the unsupported strap end, a light seam under the jaw and a brightness jump in the reduced hair. The imported V coordinate is flipped. Recover the layer number before choosing a threshold, restore the root tint and anchor the strap.
7. **Coast.** This is the saved starting point of the latest revision. Compare the stiff V, the detached ends, Rowan’s curls sitting on the brows, the dark horizontal eye shadow and the slab-shaped boot from the side. Keep these inputs in `coast/source`. Replace the long guides as a set and check them on the moving skull before changing the shoe.
8. **Swell.** The new fan follows Finch’s ear, but the roots form black teeth, the curl nearest the jaw looks like a cord, sky shows next to the neck, the nape ends in a straight cut and Rowan’s crown still reflects like a single cap. Separate the ends from the depth-writing layers and register short roots to the surface of the head.
9. **Eddy.** The fine layer breaks the hard edge. A vertical opening still runs above the forehead. The sky tints the hair purple, the neck shows through, Rowan’s curls reflect as one piece and the lower lip lacks volume. Start the short groom from a whorl on the scalp, fill under the waves and check the mouth in profile.
10. **Coil.** The curls now end above Rowan’s brows. Highlights still connect across neighbouring curls. The temples stop abruptly, the brow shadow cuts across the bridge of the nose, both eyes lose reflections, and the lips appear pressed together. Soften the brow plane, use the corneal reflection vector and give the two lip margins separate support.
11. **Linen.** The softer lighting exposes orange cheeks, a flat upper lid, an extended point at the chin, a broad shiny mouth on Rowan and a narrow line of uncovered forehead on Finch. Refit the underlying planes in three dimensions, then check the lid, globe and lower rim together.
12. **Relief.** The jaw, cheeks and lip margins have more depth. The toes are still square, a horizontal split crosses the heel, the stitching passes through the quarters, the laces bend in straight segments and Finch’s part is a sharp triangle. Recut the footwear around a curved last with separate heel counters and welt.
13. **Welt.** The last now has a clear arch and toe. The tread has collapsed from a metre conversion error, the cuff cuts into the ankle, the side still lacks heel lift, the gaze stays too still and a chevron remains at the part. Correct the scale before tuning contact, then stagger the hair roots and review the eyes in daylight.
14. **Reed.** The tread and cuff read in side view. A crescent of sky separates the hair from the cheek, UV stretching leaves lines on Rowan’s forehead, the back panels look empty, the bag is rectangular and the cuffs are heavy. Extend the chart, introduce the hood casing, adjust the satchel gusset and distribute the sleeve ease.
15. **Tidepool.** The pad, hand and panel details are visible. Rowan still has a hairline discontinuity and a notch at the centre of his mouth. The eyes aim down, a gap remains beside Finch’s cheek and several hair sections catch light together. Ease the signed displacement through the centre of the lip, turn the gaze and bridge the forehead fade.
16. **Harbor.** The mouth no longer jumps across the centre. Five visible problems remain in the sun and cloud views. The split is knife sharp, Rowan’s curls take on a blue sheen, both eyes lose the sky under the lid, the nose reads as one plane and the lips lack contact. Change the root fan and short curl normals, lower the reflected horizon and trace short visibility rays on the subdivided face.
17. **Cove.** Check `cove/review/finch-day.jpg` and the two sun views. At full resolution fine roots turn into dots. The front lock is a little straight, a bright line crosses Rowan’s inner lip, the corners hook up and the inner brow is still abrupt. A section through the sculpt located a 3 mm dip between the centre and corner of the mouth. Correct the shared tissue field and widen the raster footprint of isolated fibres with a compensating coverage change.
18. **Quayfinal, rejected.** The first coverage calculation used a signed projection scale. White roots, dotted black arcs, shining strands over Rowan’s curls, bright breaks at the temple and a bright rim in profile exposed the mistake. Use the absolute projection scale and homogeneous W, then repeat the checks on Metal. This folder records the failed attempt.
19. **Landing, installed on v1.1.** The [daylight pair](../../previews/characters/live/day.jpg) and [cloud pair](../../previews/characters/live/compare.jpg) put the starting build on the left and the new one on the right. The white arcs are gone. Finch has a broken part, fine hairs over the brow and a darker, more continuous sweep above her stud. Rowan’s curls start higher, leaving his temples visible. The hard band across both eyes has receded. Check the [follow camera](../../previews/characters/live/gameplay.jpg) and [footwear](../../previews/characters/live/boots.jpg) alongside the faces. The stronger arch and separate heel are most apparent from the side.

## Landing visual assessment

The [local comparison viewer](../../previews/characters/live/index.html) includes reference strips, normal play, close inspection and paired motion. All 103 before and after sandbox camera records match byte for byte. The two final travel passes also have matching camera logs. Play footage is rendered by the sandbox at 1440 × 810 with scripted movement and the HUD hidden. The studio turn and bell clips use the same character controller in a separate scene. The submitted reference boards have different poses, focal lengths and lights. The daylight comparison still falls short of the requested late PS4 benchmark.

For the groom I used [Johan Lithvall’s hair work](https://lithvall.artstation.com/projects/EDbk4) to assess the change from dense roots to transparent tips and [DreamWorks’ grooming research](https://research.dreamworks.com/wp-content/uploads/2018/07/26-0269-missey-Edited.pdf) for the separation of guide curves and the visible fibres. The game uses skinned cards for the layered volume and narrower ribbons at the silhouette. The six long chains remain independent. Judge these five remaining issues in motion as well as in the stills.

1. In the [three-quarter view](../../previews/characters/live/landing/review/finch-day.jpg) the diagonal edge over the ear is still straight and a sliver of sky shows beside the cheek. Hand-comb the roots into smaller overlapping directions and place the loose low locks against the moving cheek and hood.
2. [Rowan’s fringe](../../previews/characters/live/landing/review/rowan-day.jpg) breaks into separate reflective hooks in direct light. Give the front curls individually authored tips, and transfer tangents from their guide arcs. Compare that change against the present short-fibre normals in backlight.
3. The neutral eyes can hold their gaze too long between blinks. Rowan also retains a narrow bright line at the lip contact. The heads share underlying loops and lack individually sculpted combinations of eyelid, cheek, lip and jaw shapes. Sculpt those contact shapes against the rotating eye and teeth, then drive them with a recorded facial performance. Check with the [bell reaction](../../previews/characters/live/Returnees.mp4).
4. The [hood](../../previews/characters/live/landing/finch.mp4) and [satchel](../../previews/characters/live/landing/rowan.mp4) move more rigidly than the layered cloth in the boards. Capture or simulate compression around the shoulders, elbow and bag load points, then bake phase-dependent folds into corrective shapes.
5. The two pairs of boots share a similar silhouette and a regular crease pattern. A scan or a measured worn pair for each survivor would give better reference for shaft collapse and an individual toe bend. Check the [full stride](../../previews/characters/live/Motion.mp4) again after flexing the toe box and fitting the tread.

## Landing M3 timing and mesh audit

Godot 4.6.2, Forward+, 1440 × 810 at full scale. The captures use Metal. GPU timestamps on native Metal returned zero, so [timings](../../previews/characters/live/landingcost/profile.log) use Vulkan through MoltenVK. Each row covers 120 frames of the same camera route. The frame time is wall time, with the GPU figure reported separately. Primitives and draw calls are whole-viewport averages.

| Actors | Mean frame (ms) | FPS | Median GPU (ms) | Pose P95 (ms) | Visible primitives | Draws |
|---|---:|---:|---:|---:|---:|---:|
| None | 9.42 | 106.19 | 9.259 | — | 1,056,062 | 500.75 |
| Finch | 11.37 | 87.95 | 11.266 | 0.145 | 1,242,552 | 508.75 |
| Rowan | 10.96 | 91.24 | 10.937 | 0.126 | 1,212,847 | 508.75 |
| Two of each | 13.13 | 76.16 | 12.921 | 0.442 | 1,739,448 | 532.75 |

The four-actor pose loop alone measured 0.177 ms P95. The [starting pass](../../previews/characters/live/coastcost/profile.log) measured 0.434 ms P95 under load. Harbor and Cove measured 0.548 and 0.509 ms. The final run clears the 0.5 ms target with limited headroom. Median per-frame differences with the near groom enabled were +0.645 ms for Finch and +0.257 ms for Rowan, within 1 ms. Earlier values were +0.445 and +0.085 ms. Compare paired samples at the same route index. Subtracting two independent medians gives a different statistic.

At full detail Finch has 226,780 triangles including 102,546 for hair. Rowan has 195,645 including 77,454 for hair. Both exceed the proposed 60,000–120,000 range. Each GLB contains eight meshes, one skin and at most four normalized influences per vertex. Finch has 78 joints and Rowan has 66. Preserve the visible outer guides while simplifying the underside of the groom, hidden panels and the repeated boot details. The frame timings above apply to this route on this machine.

The [overdraw check](../../previews/characters/live/landingcost/coverage/coverage3.log) matched all ten daylight marks with filtering disabled. An earlier measurement mixed pixels through FXAA and saturated at 32. The revised 64-step counter passed the black control and stayed below saturation.

| Wisp layer | Pixels touched | Fragments passing depth | Mean per touched pixel | Peak |
|---|---:|---:|---:|---:|
| Finch, follow | 4,414 | 12,011 | 2.72 | 22 |
| Rowan, follow | 949 | 1,201 | 1.27 | 7 |
| Finch, face | 118,662 | 361,672 | 3.05 | 27 |
| Rowan, face | 31,410 | 49,530 | 1.58 | 11 |

Compare [Finch’s coverage](../../previews/characters/live/landingcost/coverage/finch-day-face.png) and [Rowan’s coverage](../../previews/characters/live/landingcost/coverage/rowan-day-face.png). Red intensity records overlap. Finch’s front sweep has many more stacked filaments than the tips. Thin the high-overlap interior first and retain the ends against bright sky. The highest single pixel across all poses was 41 at Finch’s waist-up distance.

## Bellwether review

[Matched before and after](../../previews/characters/bellwether/comparison.jpg) · [Train bank](../../previews/characters/bellwether/bank.jpg) · [Inspection viewer](../../previews/characters/bellwether/watch-view.html)

The earlier column shows the local Landing assets at the start of this pass. The right column shows the installed GLBs running in Godot 4.6.2. The two rows use identical crops across each pair. The bank recreates the direction of the supplied train views at a known mark on the slope. The portraits use inspection lenses. Keep the original screenshots separate from these comparisons.

Finch’s loose bob used to merge with the hood. The tied fall now moves separately across the collar. The brass slide on the strap, belt and different sleeve folds help locate the rib cage and waist from behind. In profile the fitted shoulder falls into the upper arm, the jacket clears the seat and the wrist hangs below the hem. The front silhouette has a distinct waist and a more relaxed grip. The rigid profile of the lower coat still shows in a full stride. Rowan keeps the broader work shirt, shorter curls and his own posture and timing. Check the [turn](../../previews/characters/bellwether/watch/portrait/finch.mp4), [two-person reaction](../../previews/characters/bellwether/watch/acting/bell.mp4) and the moving routes for [Finch](../../previews/characters/bellwether/watch/travel/finch.mp4) and [Rowan](../../previews/characters/bellwether/watch/travel/rowan.mp4).

### Five remaining visual gaps

The benchmark remains convincing human performance at normal viewing size. The close-ups still fall short. These are the five clearest differences from the supplied reference boards.

1. **Eye contact.** The blink closes over the globe, but the lower edge of the eye looks drawn on in the [reopening frame](../../previews/characters/bellwether/watch/railway/finch-lid2.jpg). Sculpt a wet inner rim, vary the contact shadow along it and fit the lower lid to the moving iris at extreme gaze. Recheck both eyes on the return from the bell.
2. **Face and expression.** The skin colour breaks up the cheek in sun. Under [forest shade](../../previews/characters/bellwether/watch/lighting/finch-shade-face.jpg) the cheek, nose wing and lip still move as broad surfaces. Rowan shares some of the mouth shape. Individual expression sculpts for lip compression, cheek lift and jaw opening would allow the corners to fold and the chin to bunch independently. A neutral head and matched expression scans with redistribution rights would give stronger anatomical targets than another generic base mesh.
3. **Hair.** At frame 186 the first comb gave a ladder of bright slivers above Finch’s temple. [Before the last adjustment](../../previews/characters/bellwether/watch_1/portrait/finch-0186.jpg) and [after](../../previews/characters/bellwether/watch/portrait/finch-0186.jpg) show what changed when the outer sweep followed longer arcs. There is still a broad dark strip high on the crown. Vary the parting density and split that strip into smaller staggered locks while thinning the hidden cards underneath. Watch Rowan’s curls in shade for loss of separation.
4. **Garment weight.** Compare the [side view](../../previews/characters/bellwether/watch/studio/finch-side.jpg) to the [run](../../previews/characters/bellwether/watch/studio/finch-run.jpg). The belt, strap and hood show where the layers meet. The hood retains nearly the same shape on impact. Add pose-driven compression where the strap crosses the shoulder, draw folds toward the loaded hip and check hair clearance again on a head turn.
5. **Hands and foot loading.** The grip and wrist are less rigid, and the boots plant accurately. In the [jog](../../previews/characters/bellwether/watch/studio/rowan-jog.jpg) the sole and toe box still roll as a single block and the free fingers curl together. Add a forefoot flex pose at toe-off and stagger the little and ring fingers through release. Preserve the heel and toe contact pads and test on rock as well as flat ground.

### Integration and performance

Sandbox, railway and menu tests each reported zero failures. The sandbox included the reach and grasp transfer, blink, full strides and flat, inclined, step and irregular ground fixtures on both actors. Maximum flat-ground drift was 0.0058 mm or less. Mean single pose cost including ground queries was 53.58 µs on the last sandbox run.

| Playable GLB | Joints | Full-detail triangles | Hair triangles |
|---|---:|---:|---:|
| Finch | 78 | 191,666 | 60,044 |
| Rowan | 66 | 196,605 | 77,454 |

Both GLBs use eight meshes, one skin and at most four influences per vertex. Maximum weight sum error was under 0.00000012. Finch lost 42,502 hair triangles compared with Landing. Both full meshes remain above the proposed 120,000-triangle ceiling. The coat interiors, hidden boot detail and overlapping cards are the next places to simplify.

The [visual reference study](../../previews/characters/bellwether/watch-reference.html) places the supplied images beside both Godot revisions. Compare apparent heights, allowing for the change in projection. All four Godot camera logs matched Landing byte for byte across 29 bank and detail marks, 103 lighting views, 240 turn frames and 1,050 moving camera frames. The studio adds 21 views per survivor. In the viewer choose Studio inspection for full bodies, hands, feet and three groom detail levels.

The Apple M3 test ran at 1440 × 810, scale 1, Vulkan through MoltenVK. The columns below show four actors, with pose times in milliseconds and median paired GPU differences in milliseconds per character.

| Pass | Pose P95 alone | Pose P95 under rendering load | Finch hair | Rowan hair | Route FPS |
|---|---:|---:|---:|---:|---:|
| [Landing](../../previews/characters/live/landingcost/profile.log) | 0.177 | 0.442 | 0.645 | 0.257 | 76 |
| [Revised groom and performance](../../previews/characters/bellwether/watch/cost/run.log) | 0.212 | 0.594 | 0.412 | 0.340 | 83.6 |
| [Mirrored hand calculation](../../previews/characters/bellwether/hands/cost/run.log) | 0.195 | 0.485 | 0.315 | 0.265 | 79.3 |

The hands now share a reflected rotation calculation outside a pickup. A 21 × 21 grid of grip and reach values gave identical quaternions on all 30 finger joints, including full contact. The last run clears the 0.5 ms pose goal narrowly. Loaded P95 is still above Landing. GPU and wall times vary between runs. The hand change only affects CPU work. These measurements apply to this machine and route.

The [overdraw run](../../previews/characters/bellwether/watch/overhead/run.log) measured 2.68 passing wisp fragments per touched pixel behind Finch and 2.69 at face distance, peaking at 20 and 22. Rowan measured 1.28 and 1.58, peaking at 7 and 11. One intermediate Metal capture crashed in shader cache cleanup after writing all its stills. A separate overlapping Vulkan benchmark warned during pipeline cache writing. Both repeated cleanly in isolation. The cause of the Metal exit crash remains unconfirmed.

## Finch face review

[Three matched portraits](../../previews/characters/bellwether/focus/three.jpg) · [Comparison viewer](../../previews/characters/bellwether/index.html) · [Reference study](../../previews/characters/bellwether/reference.html) · [Turn](../../previews/characters/bellwether/focus/portrait/finch.mp4) · [Blink](../../previews/characters/bellwether/focus/blink.jpg)

From left to right the three portraits show Landing, Watch and Focus on the same quay mark. The previous pass lost the original expression. Both pupils appeared to settle low in the openings. The near brow all but disappeared and the tilted mouth let a line of teeth through at rest. The loose and tied hairstyles make that comparison harder. Use the middle and right columns to check the face with the current tied hair.

I tested the changes in stages. [Pose and brow alone](../../previews/characters/bellwether/clear/field/finch-day-face.jpg) left a pinched mouth. [Restoring the original orbit](../../previews/characters/bellwether/wake/field/finch-day-face.jpg) opened the eyes. [The revised profile](../../previews/characters/bellwether/ember/field/finch-arc2.jpg) has a stronger chin and a shorter nose. [The first pigment fit](../../previews/characters/bellwether/patina/field/finch-day-face.jpg) looked too flushed. The [current pass](../../previews/characters/bellwether/focus/railway/finch-day-face.jpg) softens that colour and holds the jaw closed between reactions. The hair guides, clothing design, camera and world lighting stay in place. The scalp fit runs again on export, accounting for a small difference in hair triangles.

[Pejsa’s directed gaze study](https://graphics.cs.wisc.edu/Papers/2016/Pej16/) describes coordinated changes of attention across eyes and head. Finch now has smaller eye movements at rest, less head roll and a distinct lift of the brow as the head catches up. [Epic’s digital human study](https://dev.epicgames.com/documentation/en-us/unreal-engine/digital-humans?application_version=4.27) discusses soft tissue contact around the eye. [Reallusion’s tear line guide](https://manual.reallusion.com/character-creator-4/content/enu/4.0/15_digital_human_shader/eyes/Digital-Human-Tearline-Shader.htm) separates that contact from moisture on the lid. Finch uses an approximation of the socket in millimetres. A per-instance uniform carries gaze and closure to the cornea shader so the shadow slides over the moving iris. The quay test checks it against the rig on four blink frames.

### Five differences still visible

1. The outer edge of the lower lid looks more like a dark stroke than the fine, wet rim in the Saga study. Fit the margin to the lower lid vertices along its full length and taper it into the duct.
2. Finch looks more attentive at rest, but her upper cheek and nose move very little when the mouth opens in the [bell reaction](../../previews/characters/bellwether/focus/acting/bell.mp4). Sculpt a coupled cheek and upper-lip corrective on this topology and drive it from jaw and cheek lift together.
3. The brow fibres sparkle at close range when the head turns against the sky. Bake the shortest hairs into the underlying arch, keeping only the longer guard hairs in geometry.
4. [Forest shade](../../previews/characters/bellwether/focus/lighting/finch-shade-face.jpg) still flattens the plane between the cheek and upper lip. Compare a sharper local relief map with the current one under the same forest and torch lighting.
5. The gaze settles into a repeating pattern in long idle holds. Retain the eye lead, but choose focus targets from nearby visible activity and test a moving target crossing the player's view.

The Blender and runtime files are [Finch.blend](../Finch.blend) and [finch.glb](../../assets/characters/finch.glb). Finch has 193,521 triangles including 60,050 in the three hair layers, 78 joints and one skin. The maximum weight sum error was below 0.00000012. The sandbox suite passed on both survivors. It measured 53.51 µs per pose including ground sampling. Maximum flat-ground drift was below 0.006 mm.

The 29 quay, 103 lighting, 240 turn and 1,050 travel records match the Watch camera files byte for byte. The [Focus profile](../../previews/characters/bellwether/focus/cost/run.log) on the same M3 route at 1440 × 810 recorded 84.1 FPS with four actors. Pose P95 for all four was 0.198 ms alone and 0.563 ms under rendering load. The [preceding run](../../previews/characters/bellwether/hands/cost/run.log) recorded 0.195 and 0.485 ms. This run exceeds the 0.5 ms loaded goal by 0.063 ms. The paired median GPU cost for Finch’s hair was 0.360 ms. The figures apply only to this route and machine.

## Finch mouth review

Compare [the previous and current daylight portraits](../../previews/characters/bellwether/repose/before-after.jpg) from left to right. The [angle sheet](../../previews/characters/bellwether/repose/angles.jpg) includes the profile. The [paired reaction](../../previews/characters/bellwether/repose/reaction-pair.mp4) uses the same bell cue on both sides. The [supplied Resident Evil portraits](../../previews/characters/bellwether/reference/re-faces.png) informed the taper at the corners and the transition onto the chin. They remain outside the game.

The previous jaw position rolled the lower lip over the seam at rest. The old pigment extended towards the cheek even when the lip turned inward. Finch now has less jaw compression and sideways pull, a shallow double peak, a rounder lower lip and a softer return onto the chin. The fold reflects less sky. In the bell study the upper teeth stay visible behind the lip as the jaw drops. Check the [material notes](../finch-material.md) when revisiting those loops.

### Five remaining observations

1. At the widest opening the corners still pivot too abruptly. Fit a jaw-driven corrective to the fold inside each corner. Check frames 15 through 23.
2. The upper cheek barely follows the opening mouth. Couple a little of the upper lip lift into the cheek and the base of the nose.
3. The exposed incisors have fairly even, dark gaps in studio light. Refine the contact faces and vary the edge translucency before increasing their brightness.
4. The central crease stays heavy in forest shade. Compare the existing visibility bake against a shorter sampling distance inside the lip fold.
5. The transition from the lower lip into the chin looks smooth in profile but loses subtle texture at close range. Fit the fine creases to the direction of the lower lip and check highlight stability during the turn.

Both rigs passed the sandbox suite. The 29 quay, 103 lighting, 240 turn and 1,050 route records match the previous Focus camera logs byte for byte. The [M3 profile at 1440 × 810](../../previews/characters/bellwether/repose/cost/run.log) measured 85.4 FPS with four actors. Their combined pose P95 was 0.197 ms alone and 0.558 ms under rendering load. The loaded result remains above the 0.5 ms goal. Finch’s paired median GPU hair cost was 0.361 ms.

## Finch portrait review

The [front and three-quarter views](../../previews/characters/bellwether/ridge/faces.jpg) and [profiles](../../previews/characters/bellwether/ridge/profile.jpg) show the preceding mouth pass on the left and the new sculpt on the right. Use the supplied [portrait sheet](../../previews/characters/bellwether/reference/re-faces.png) and [directional light example](../../previews/characters/bellwether/reference/re-light.png) to judge the eye line, cheek, nose and jaw together. No reference pixels enter the game.

The first trial hollowed the cheeks in direct sun. This version fills the lower cheek, narrows the jaw near its angle, brings the chin forwards and reduces projection at the nasal tip. Finch carries her head slightly higher in both comparisons. The matched [bell reaction](../../previews/characters/bellwether/ridge/reaction-pair.mp4) shows how the gaze leads the head and the cheeks follow the jaw. The new [lid path](../../previews/characters/bellwether/ridge/blink.jpg) clears the cornea at closure. Most brow coverage now comes from the existing pigment map. Finch has 190,392 triangles and 78 joints. Both survivors passed the sandbox tests, including reach, stride and slope checks.

### Five remaining observations

1. The lower lash line catches tiny bright points in daylight. Blend the shortest lashes into the lid texture and retain the outer silhouette hairs.
2. The upper lid crease stays strong throughout closure. Use the blink weight to relax the crease as the lid stretches.
3. The sides of the nose look angular in the three-quarter view. Refine the transition from each wing into the cheek on the subdivided surface.
4. In the bell reaction, the jaw moves farther than the upper lip. Add an independent upper lip lift and check the amount of enamel visible from both sides.
5. The eyes sometimes hold the same distant focus through a change of head direction. Test near and far focus targets and vary convergence by distance.

Camera logs match the preceding version for all 29 quay, 103 lighting, 240 portrait and 1,050 route frames. On the [1440 × 810 M3 route](../../previews/characters/bellwether/ridge/cost/run.log), four actors measured 75.5 FPS. Four-actor pose P95 was 0.199 ms alone and 0.564 ms during rendering, above the 0.5 ms goal. Finch’s paired median GPU hair cost was 0.334 ms. The [previous pass](../../previews/characters/bellwether/repose/cost/run.log) recorded 85.4 FPS with four actors. The empty route also dropped from 113.0 to 100.6 FPS, so those two runs do not isolate the cost of the facial changes.

## Finch three-view fit

Open [the local viewer](../../previews/characters/bellwether/index.html) or [all three angles](../../previews/characters/bellwether/oak/fit/pairs.jpg). The supplied sheet is on the left and the installed Godot asset is on the right. The [before and after captures](../../previews/characters/bellwether/oak/fit/change.jpg) use matching head-relative cameras. The [soft light study](../../previews/characters/bellwether/oak/fit/diffuse.jpg) uses an extra fill light and higher sampling for inspection only.

The source loops could support the new profile and keep a full blink. The sculpt changes the orbital depth, brow, malar and jaw contours, nose, lip pads, ear folds and back of the skull. The upper teeth sit behind the lip roll. Finch now parts her lips slightly at rest and releases this offset as the jaw opens. The ponytail follows a shorter path to its two moving chains. A signed detail bake carries local pigment, skin relief and lip texture in the moving surface coordinates. The hair part, studs and collar remain separate from the facial shading.

### Landmark comparison

Each panel spans 724 pixels. The [48 hand picks](../../previews/characters/bellwether/oak/fit/marks.csv) include the part, studs and tie. The [plot](../../previews/characters/bellwether/oak/fit/points.jpg) uses cyan rings for the supplied design and gold crosses for the installed model. The [50% blend](../../previews/characters/bellwether/oak/fit/game-overlay.jpg) exposes silhouette differences. [Offsets](../../previews/characters/bellwether/oak/fit/errors.csv) are measured before any retouching or warping. Small differences of a few pixels are sensitive to camera calibration and where an observer marks a soft edge.

| View | Picks | Original mean distance | Intermediate | Installed |
|---|---:|---:|---:|---:|
| Front | 23 | 6.2 px | 4.1 px | 3.1 px |
| Three-quarter | 12 | 8.2 px | 7.8 px | 7.3 px |
| Profile | 13 | 18.9 px | 8.7 px | 4.9 px |

The profile average benefits from moving the tie. The nose tip also moved from 16 pixels off to 2 pixels off. The near brow peak in the three-quarter view remains about 14 pixels from the mark. These distances measure projected landmarks only. The individual eyelid folds, light response and expression still need visual judgement.

### Five visible gaps

1. The [three-quarter](../../previews/characters/bellwether/oak/fit/final/finch-oblique.jpg) brow peak sits too close to the bridge. Compare the tail and the medial end separately before moving more of the orbital rim.
2. The iris and outer lid meet in a sharper wedge than the reference. Roll the outer lid surface over the globe and check the lash roots through [closure](../../previews/characters/bellwether/oak/blink.jpg).
3. The nose wing blends into the cheek in shadow. Check the rim thickness and the airway opening from below before deepening this fold.
4. The chin has a shorter rounded transition underneath and a flatter floor. Revisit the underside from a low camera during [jaw movement](../../previews/characters/bellwether/oak/acting/bell.mp4).
5. Some ribbons read as wide streaks at the crown. Split the most visible edges near the knot and compare the coarse levels in the [studio series](../../previews/characters/bellwether/oak/heads.jpg).

### Verification in the sandbox

The [29 quay](../../previews/characters/bellwether/oak/railway/lenses.csv), [103 lighting](../../previews/characters/bellwether/oak/lighting/lenses.csv), [240 turn](../../previews/characters/bellwether/oak/portrait/lenses.csv) and [1,050 travel](../../previews/characters/bellwether/oak/travel/lenses.csv) camera rows matched Ridge byte for byte. Inspect [the turn](../../previews/characters/bellwether/oak/portrait/finch.mp4), [the follow camera](../../previews/characters/bellwether/oak/travel/finch.mp4), [lighting](../../previews/characters/bellwether/oak/play.jpg) and [stride and body](../../previews/characters/bellwether/oak/form.jpg). Both rigs passed the [sandbox fixtures](../../previews/characters/bellwether/oak/sandbox.log). The exported Finch mesh has 78 joints and 196,042 triangles.

The [M3 run at 1440 × 810](../../previews/characters/bellwether/oak/cost/run.log) measured 0.206 ms four-actor pose P95 alone and 0.610 ms under rendering load. The latter exceeds the 0.5 ms goal. Four actors averaged 76.2 FPS. Median paired hair GPU deltas were 0.246 ms for Finch and 0.263 ms for Rowan.

## Finch facial geometry

[Reference and Godot](../../previews/characters/bellwether/elm/fit/pairs.jpg) · [Previous and updated clay](../../previews/characters/bellwether/elm/fit/shape.jpg) · [Daylight before and after](../../previews/characters/bellwether/elm/fit/change.jpg) · [Interactive comparison](../../previews/characters/bellwether/index.html)

The earlier daylight comparison above is the baseline for this pass. The new [surface pass](sculpt.py) works on the subdivided Blender head, moving the attached brow and lash fibres and the upper incisors with the face. It relaxes connected loops across the lower face, rounds the chin and jaw, reshapes the orbital rim and lip rolls, and defines the bridge and nostril wings with transverse and side sections. The same surface drives the cavity bake and game mesh. Texture files, shaders, cameras and rest bones are unchanged.

The [Blender comparison](../../previews/characters/bellwether/elm/mesh.log) found 11,883 of 16,861 Features vertices moved by more than 0.1 mm. Median movement was 2.81 mm in the sampled jaw region, 1.83 mm around the nose, 1.10 mm around the mouth and 0.62 mm at the eyelids. The eyeballs, three hair meshes, outfit and hands retained their positions. The rig still has 78 joints and 196,042 exported triangles.

### Three matched views

The [48 landmarks](../../previews/characters/bellwether/elm/fit/marks.csv) are estimates in pixels on three 724-pixel panels. The [rings and crosses](../../previews/characters/bellwether/elm/fit/points.jpg) show the target and game locations. The intermediate pass had a good profile but placed the brow arch too far inward. Moving the arch outward and lifting the lateral tip cartilage brought the three-quarter view closer. Small differences are within the uncertainty of hand-picking. The [overlay](../../previews/characters/bellwether/elm/fit/game-overlay.jpg) uses the camera output without warping.

| Mean distance | Previous | Intermediate | Installed |
|---|---:|---:|---:|
| Front | 3.1 px | 3.1 px | 2.9 px |
| Three-quarter | 7.3 px | 7.6 px | 6.0 px |
| Profile | 4.9 px | 2.6 px | 2.7 px |

The [profile trace](../../previews/characters/bellwether/elm/fit/contour.jpg) measures the horizontal silhouette error across [310 rows](../../previews/characters/bellwether/elm/fit/contour.csv) from the brow to the chin. The mean fell from 3.91 to 1.33 px. The bridge accounts for most of the improvement. The upper 55 rows around the brow went from 1.55 to 1.76 px. These are image-plane distances. They do not measure how well the eyes, expression or hidden surfaces match.

### Five remaining differences

1. The outer eyelid still ends in a sharper wedge than the reference, and the [blink](../../previews/characters/bellwether/elm/blink.jpg) shows a pinched fold near the inner corner. Give the upper and lower rims separate support loops at the corner.
2. The nostril opening still looks triangular from the front. The far wing catches too much light in the three-quarter view. Rebuild the short loop inside the opening and inspect the sill from below.
3. The lip opening is wider towards the corners and the lower lip reads flatter. Move the contact loops independently from the incisor edges and check the [animated jaw](../../previews/characters/bellwether/elm/acting/bell.mp4).
4. A hard turn remains where the chin pad meets the underside of the jaw. Check the contour from below and shift the edge flow around the mental crease.
5. A seam across the back of the scalp is visible with the groom hidden. Check the welded boundary under the hair and smooth the normals there while preserving the hairline and nape weights.

### Runtime checks

The [quay](../../previews/characters/bellwether/elm/railway/lenses.csv), [lighting](../../previews/characters/bellwether/elm/lighting/lenses.csv), [turn](../../previews/characters/bellwether/elm/portrait/lenses.csv) and [travel](../../previews/characters/bellwether/elm/travel/lenses.csv) logs use the same cameras as the previous sculpt. Review [lighting and gameplay](../../previews/characters/bellwether/elm/play.jpg), [the turn](../../previews/characters/bellwether/elm/portrait/finch.mp4), [the walking route](../../previews/characters/bellwether/elm/travel/finch.mp4), [body poses](../../previews/characters/bellwether/elm/form.jpg) and [head and groom views](../../previews/characters/bellwether/elm/heads.jpg). Both rigs passed the [sandbox fixtures](../../previews/characters/bellwether/elm/sandbox.log).

The [M3 run](../../previews/characters/bellwether/elm/cost/run.log) at 1440 × 810 measured four-actor pose P95 of 0.203 ms alone and 0.857 ms under rendering load, over the 0.5 ms target. Four actors averaged 68.2 FPS. The paired hair GPU deltas were −0.495 ms for Finch and +0.472 ms for Rowan. The negative result makes that cost estimate inconclusive.

## Finch cheek and jaw study

[Reference, previous and current](../../previews/characters/bellwether/willow/fit/sculpt.jpg) · [Full frames](../../previews/characters/bellwether/willow/fit/pairs.jpg) · [Clay](../../previews/characters/bellwether/willow/fit/shape.jpg) · [Turn](../../previews/characters/bellwether/willow/portrait/finch.mp4)

Finch’s cheek was almost flat from the lower lid down to mouth height. In a [vertical section](../../previews/characters/bellwether/willow/depth.csv) 35 mm from centre, the front surface now projects 4.0 mm farther at 30 mm below the eye and sits 5.7 mm farther back at 60 mm below it. This puts the fullness higher on the cheek, with a continuous turn into the lower jaw. I recessed the lateral teeth where they broke through during fitting. The lip corners, chin pad, nostril rims and outer lid also moved. The [Blender comparison](../../previews/characters/bellwether/willow/mesh.log) shows 11,086 facial vertices moved by over 0.1 mm. The eyes, groom, hands and outfit retain their vertex positions. Materials and texture files are unchanged.

### Matched views

Mean absolute horizontal distance from the reference, measured in pixels on 724 × 724 panels with the same cameras as the previous pass. These distances describe visible edges. They cannot recover depth inside the silhouette.

| Edge | Rows | Previous | Current |
| --- | --- | ---: | ---: |
| [Front cheek below the ear](../../previews/characters/bellwether/willow/fit/cheeks.jpg) | 431–510 | 7.89 | 1.90 |
| [Far cheek at three quarters](../../previews/characters/bellwether/willow/fit/cheeks.csv) | 330–520 | 7.77 | 0.74 |
| [Brow through chin in profile](../../previews/characters/bellwether/willow/fit/contour.jpg) | 245–554 | 1.33 | 1.23 |
| [Chin in profile](../../previews/characters/bellwether/willow/fit/contour.csv) | 500–554 | 1.20 | 0.65 |

I excluded row 430 from both front traces after a strand interrupted the reference edge. The [48 manually marked points](finch_marks.csv) give a separate check. The mean point distance went from 2.9 to 3.2 px in front, 6.0 to 6.4 px at three quarters and 2.7 to 2.4 px in profile. Differences under one pixel are within picking uncertainty. See the [overlay](../../previews/characters/bellwether/willow/fit/points.jpg) and [individual distances](../../previews/characters/bellwether/willow/fit/errors.csv). The second set is an intermediate fit on the previous export’s surface data.

### Five remaining differences

1. The lower lid has a dark, straight edge and pinches at the inner corner during the [blink](../../previews/characters/bellwether/willow/blink.jpg). Refit the wet edge and the blink weights together.
2. The nostril openings are angular. The three-quarter tip pick sits 12 px low. Check the underside of the alar rim and separate the tip highlight from its silhouette before shifting the cartilage.
3. The mouth seam remains straighter than the reference. Shorten the lateral opening at rest and follow the corners through the [jaw motion](../../previews/characters/bellwether/willow/acting/bell.mp4).
4. The cheek next to the visible ear falls into a broad dark plane in [shade](../../previews/characters/bellwether/willow/conditions.jpg). Inspect the surface normals and the depth between the cheekbone and the ear under a moving light.
5. The back edge of the jaw blends into the neck too early in the [profile](../../previews/characters/bellwether/willow/fit/diffuse.jpg). Check the jaw angle against an upward camera before moving the throat or chin.

### Runtime observations

The [sandbox tests](../../previews/characters/bellwether/willow/sandbox.log) passed for both rigs, including stride and reach. One early staged Godot preview terminated with signal 11 after writing the three shots. Subsequent previews and the installed model ran through those shots without another crash.

The [M3 run](../../previews/characters/bellwether/willow/cost/run.log) at 1440 × 810 measured four-actor pose P95 of 0.224 ms alone and 1.391 ms under rendering load. The latter exceeds 0.5 ms. The four-actor GPU median was 22.10 ms. Paired median hair deltas were 1.84 ms for Finch and 1.15 ms for Rowan. These timings varied significantly between captures on this machine.

The camera logs match the previous pass for the three head views, the [quay turn](../../previews/characters/bellwether/willow/turn.jpg), [lighting and gameplay](../../previews/characters/bellwether/willow/play.jpg), the portrait and the [moving route](../../previews/characters/bellwether/willow/travel/finch.mp4). The local comparison viewer includes both meshes and the supplied reference.

## Finch lids, jaw and teeth

The [three-angle comparison](../../previews/characters/bellwether/birch/fit/comparison.jpg) uses the supplied target followed by the two Blender meshes. Both use the same Cycles preview materials, lights and Godot rest pose. The preview approximates the complexion, eyes and fibres. Use the [neutral surfaces](../../previews/characters/bellwether/birch/fit/shape.jpg) to judge geometry. The [Godot daylight comparison](../../previews/characters/bellwether/birch/fit/daylight.jpg) records an intermediate version before the final mouth, nose and jaw edits. Its lens log matched the previous quay capture.

The [overlay](../../previews/characters/bellwether/birch/fit/fit.jpg) plots target points and contours in orange and the new silhouette in blue. The [measurements](../../previews/characters/bellwether/birch/fit/contours.csv) reuse the previous reference traces. Each number is the average absolute horizontal distance in pixels at 724 × 724 per angle, sampled on the visible left outline of the neutral Blender renders. Interior points are visual guides and are excluded from these numbers.

| Region | Sample rows | Previous | Updated |
| --- | --- | ---: | ---: |
| Front lower cheek | 431–510 | 1.75 | 0.49 |
| Far cheek at three quarters | 330–520 | 0.77 | 0.54 |
| Profile from brow to chin | 245–554 | 1.32 | 1.05 |

[Jaw and blink poses](../../previews/characters/bellwether/birch/fit/movement.jpg) use skin transforms from the headless game. The [two arches](../../previews/characters/bellwether/birch/fit/teeth.png) show 16 individual crowns. The [export check](../../previews/characters/bellwether/birch/rig.log) found 78 joints, eight surfaces and 198,723 triangles on Finch. The [headless sandbox](../../previews/characters/bellwether/birch/sandbox.log) passed both rigs. Final daylight, shade, travelling camera and four-actor GPU timings remain unverified. Keep the graphical test session separate from foreground desktop work.

Five differences remain visible.

1. The inner lid tapers to a point, especially during a blink. Carry more thickness through the tear duct and retest closure.
2. The orbital pad catches light as a continuous band. Break the outer third into a shorter, softer fold and inspect it in shade.
3. The underside of the nose still turns abruptly at the outer nostril. Check the transition between the rim and cheek under light from the side.
4. The central mouth opening has a deeper dip than the target. The profile error peaks at 8 px at the lip gap. Refine the contact between the upper lip and incisors and check lower crown visibility as the jaw opens.
5. The jaw now separates from the neck, but the forward corner is more angular than the target. Preserve the frontal width while rounding the transition into the chin.

## Finch facial planes and blink

The [colour comparison](../../previews/characters/bellwether/cedar/fit/comparison.jpg) and [neutral study](../../previews/characters/bellwether/cedar/fit/shape.jpg) show the supplied design, the previous Blender mesh and this revision from left to right. Both models use the same three lenses, lighting and saved Godot skeletal poses. Cycles approximates the materials. The actual Godot shaders, daylight, shade, moving camera, reach, stride and four-actor frame times still need a graphical session. All Godot work for this revision ran headless to preserve foreground playback.

The [overlay](../../previews/characters/bellwether/cedar/fit/fit.jpg) carries the same orange reference points and outlines across the three columns. Blue traces the revised silhouette in the last column. The extra points under the chin are manually placed for visual review. [Sampled contour distances](../../previews/characters/bellwether/cedar/fit/contours.csv) measure horizontal differences in pixels at a 724 px view height. They cover only the indicated outlines. They cannot evaluate expression, internal facial planes or shading.

| Outline | Previous mean absolute error | Revised mean absolute error | Previous peak | Revised peak |
| --- | ---: | ---: | ---: | ---: |
| Frontal lower cheek | 0.49 | 0.50 | 3 | 2 |
| Far cheek at three quarters | 0.54 | 0.46 | 3 | 2 |
| Brow to chin in profile | 1.05 | 0.90 | 8 | 7 |

The [pose comparison](../../previews/characters/bellwether/cedar/fit/motion.jpg) tests lash attachment and lip contact. Both [dental arches](../../previews/characters/bellwether/cedar/fit/teeth.png) moved 2.36 mm back. The oral lining crossed a central incisor in the first trial. Recessing the lining cleared that spot. The [rig audit](../../previews/characters/bellwether/cedar/rig.log) found eight surfaces, 78 joints and 198,958 triangles. Godot imported the new GLB and [both rigs passed the sandbox test](../../previews/characters/bellwether/cedar/sandbox-final.log). The mean of 65.77 µs covers CPU pose work with terrain queries.

Five visible differences guide the next review.

1. The inner eyelids meet too sharply. Check the tear duct thickness and the contact shadow as the eyes turn.
2. The lower lid fold reads as one band. Break up its outer third and check the transition into the cheek in diffuse shade.
3. The nostril rims still lose definition from the front. Check the alar curve under side lighting before adjusting the occlusion.
4. The lip opening has an angular outer edge. The profile misses the deepest point at row 467 by 7 px. Check the wet edge and the cheek-side return of the lower lip in motion.
5. The jaw turns more abruptly into the chin than in the reference. Review the forward jaw corners against the extra guide points and preserve the far cheek silhouette.

## Finch independent clay reconstruction

**Hold at clay review.** The original has a steep narrowing under the cheeks and a sharply defined brow ridge. The new head carries more volume below the eye and through the jaw. The inner eye corners, lower lid fold and nostril rims still give a different expression from the reference. Keep the playable Finch and both previous Blender files.

[Source and workflow](atlas/README.md) · [Clay comparison](../../previews/characters/bellwether/atlas/bust/compare.jpg) · [Seven angles](../../previews/characters/bellwether/atlas/bust/seven.jpg) · [Gaze inspection](../../previews/characters/bellwether/atlas/clearance/compare.jpg) · [Overlay](../../previews/characters/bellwether/atlas/bust/fit.jpg) · [Measurements](../../previews/characters/bellwether/atlas/bust/proportions.csv)

The local atlas folder keeps the starting assets in base and the earlier model in previous. Both Blender columns use the same area lights, 724 px square views, 11.78 degree field of view and 1.445 m orbit. The three reference yaws are estimated at −0.014, 0.601 and 1.46 radians. The source has no calibrated camera data. The last view is near profile. The clay and grey gaze studies have identical skin coordinates.

[Landmarks](../../previews/characters/bellwether/atlas/bust/landmarks.csv) distinguish projected eyes and ray-cast openings from hand picks. Manual readings can differ by several pixels in soft shadow. Spans are normalized by the 262.5 px reference distance from the mean pupil line to the chin. The frontal pupil span measures 154.8 px against 156, both central openings measure 27 against 27, and the mouth measures about 111 against 112. Neither aperture nor pupil spacing establishes lid curvature.

| Mean absolute horizontal error on traced rows | Original clay | Rebuild |
| --- | ---: | ---: |
| Frontal lower cheek | 0.75 px | 0.61 px |
| Three-quarter far cheek | 0.53 px | 0.61 px |
| Profile from forehead to chin | 1.14 px | 1.29 px |

These partial contours are fit inputs. They do not measure the entire head or establish independent likeness. The frontal jaw-to-chin slope is approximately 46° against 47°. Hair covers the actual jaw hinge and cranium. The profile only supports a projected eye depth estimate. The foreground eyelids and nose conceal important surface returns.

### Five remaining corrections

1. Round the inner lid corner and refine the transition from the lower rim into the cheek. Maintain iris overlap while checking lid contact in a blink.
2. Break up the uniform arch and inner density of the brow guides. Check the resting gaze from both diagonals.
3. Rebuild the nostril rim and its attachment to the cheek with local loops. The side wing pick is roughly 12 px forward. Narrowing alone pinched the opening in a rejected study.
4. Preserve the separated incisors and the continuous lower lip edge. Define the Cupid’s bow and soften the corners without reopening a dark gap.
5. Check the chin pad from below. Its frontal span is roughly 144 px against 153. Balance this with the cheek width and avoid making the jaw wider at mouth level.

The static skin has 62,489 vertices, 62,330 faces and 316 boundary edges. The inspection found zero degenerate faces, non-manifold interior edges or intersecting nonadjacent skin triangle pairs. The earlier isolated fit put lid tissue up to 1.66 mm into one globe. Both globes and the crowns now clear the skin in the rest pose. The two stationary eye corner surfaces deliberately overlap the socket lining. Check these joins again during deformation.

Godot 4.6.2 loaded six static meshes with zero reported failures in the [headless check](../../previews/characters/bellwether/atlas/bust/godot.txt). This head lacks the production skin binding, facial rig and material pass. There is no in-game column or motion, lighting, LOD or frame time result for it. The previous playtest results below or elsewhere apply only to their own assets.

## Finch playable reconstruction

The later request to implement the head in-game supersedes the clay hold above. Playable Finch now uses the bust in [atlas](atlas/README.md), adapted at the scalp and neck. The original sleeve, shoulder, collar, hair and body rig remain. The archived pre-integration source and GLB are in the local atlas/base directory. No save or character-selection changes are needed.

[Four-column review](../../previews/characters/bellwether/atlas/live/comparison.jpg) · [Live overlay](../../previews/characters/bellwether/atlas/live/overlay.png) · [Sun, shade, blink and mouth](../../previews/characters/bellwether/atlas/live/gameplay.jpg) · [Camera log](../../previews/characters/bellwether/atlas/live/take-5SxoKB/lenses.csv)

The reference and two Blender columns use the original archived plates. The fourth column uses real Godot 4.6.2 Metal frames taken in the sandbox at Bellwether Quay. The same head-relative camera positions, rolls and field of view were used. The 1448 px game views are reduced to 724 px before taking the same crop in each column. Studio and quay illumination differ. Orange on the live overlay shows the supplied landmarks only. The numeric clay measurements above describe the neutral bust. The game adds an idle pose and moves the gaze.

The [face test](../../tests/character_face.gd) checked 60,059 imported skin vertices, 15,364 eyes and rim vertices and 15,175 facial detail vertices. The four-influence weights and named binds passed. The [sandbox](../../previews/characters/bellwether/atlas/live/sandbox.log) passed for both actors. The [studio inspection](../../previews/characters/bellwether/atlas/live/audit-EKAwSd/finch-face.jpg) covers both rigs, the crown levels, profile, clothing, crouch and gait. The first Metal capture reported signal 11 after saving the images. Subsequent captures, studio and profiling completed without repeating that error. The cause remains unresolved.

On the [M3 route at 1440 × 810](../../previews/characters/bellwether/atlas/live/profile-qtDlrf/profile.log), four actors measured 0.202 ms pose P95 alone and 0.767 ms under load. This exceeds the 0.5 ms budget under load. The four-actor run averaged 79.7 FPS. GPU timing was unavailable, so there is no isolated GPU hair measurement.

### Five visible differences to retain for review

1. In three-quarter view the upper lid still has a bright lash edge. Check the lash root direction and corneal reflection together.
2. The under-eye fold is shorter and more abrupt than the target. Extend the lower lid into the cheek with a wider transition.
3. The nostril wing still blends into the cheek earlier in profile. Define the back edge of the wing in the local loops.
4. The lower lip has less volume at the sides and the incisors catch light unevenly. Check the lip return through the complete jaw range.
5. The centre part has a sharper hairline and the outer brow tapers too uniformly. Break up the last few strands in a close turn.

## Finch portrait refinement

[Six columns](../../previews/characters/bellwether/atlas/portrait/cornea/comparison.png) · [Before and after](../../previews/characters/bellwether/atlas/portrait/cornea/front.jpg) · [Overlay](../../previews/characters/bellwether/atlas/portrait/cornea/marked.png) · [Landmarks](../../previews/characters/bellwether/atlas/portrait/cornea/landmarks.csv) · [Gameplay](../../previews/characters/bellwether/atlas/portrait/cornea/gameplay.jpg)

The approved bust is unchanged. Its [checkpoint](../../previews/characters/bellwether/atlas/portrait/locked/SHA256SUMS) also preserves the former dressed source and playable mesh. The binding pass adjusts the canthi, lower lid roll, nasal wings, lip returns and jaw underside. The game uses the same globe diameters and pivots. The active skin shader reconstructs the relief frame from UV2. The first chart carries lid and depth data. A separate shader now lights the paired brow and lash strips on FinchDetail. The effective resolution of a lash in the quay shot is often below one pixel.

The [comparison procedure](atlas/README.md#matched-playable-portraits) uses the same 11.78° vertical field of view, pose and framing for the two engines. The neutral environment differs from the quay. The profile and frontal outlines agree across the two clay renders. Godot produces lighter brows, lip contact and nostril floors on the neutral stage. The [import check](../../previews/characters/bellwether/atlas/portrait/cornea/import-check.txt) found equal triangle counts and zero nearest-vertex error in the three rest surfaces. It does not measure the deformed normals. The rendered Cycles materials approximate the game shaders. The shading difference is most visible in the iris, temple and jaw.

At 724 pixels per view, the mean Euclidean error on ten projected front eye points went from 1.77 to 1.08 px. Left and right lid spans at the pupils are 26 and 27 px against 27 and 27 px. The two oblique pupil errors averaged 3.47 px before and 4.34 px after. The seven profile samples including the pupil went from 1.73 to 1.36 px. These small sets cannot establish whole-face likeness. The CSV also records manual picks, which are approximate. Horizontal and vertical residuals use the 319 px reference cheek width and the approximately 430 px hairline-to-chin height. The original oblique brow peak is ambiguous under a temple lock.

Five gaps remain, in order of visibility.

1. The oblique eyes look more forward and round than the target. Check a shared physical fixation point across the full turn before translating either eye.
2. The upper crease is too clean in daylight and the lower lashes can break up. Compare temporal coverage while blinking and turning.
3. The cheek loses fine pigment in shade. Compare indirect light and pore contrast at full resolution before changing its volume.
4. The lip corners are still firm, especially on the near side of the oblique view. Check a small corner corrective over the jaw range.
5. The nape still forms a dark ledge and the ponytail clears the neck by more than in the reference. Adjust the individual rear guides with the hood moving.

The integrated run covered the quay, sun, shade, blink and jaw. The face, sandbox and rail fixtures passed. Two early capture sessions failed during Metal teardown after recording the frames. The portrait fixture now allows compiler callbacks to drain on macOS. Subsequent captures and the integrated run exited cleanly. On the [Apple M3 route](../../previews/characters/bellwether/atlas/portrait/cornea/profile.log), four actors took 0.230 ms P95 for the pose loop alone and 0.681 ms under rendering load. GPU timings were unavailable. This profile preceded the last adjustment to corneal shading.


## Finch precision pass

[Before and after](../../previews/characters/bellwether/atlas/precision/trim/front.jpg) · [Three cameras, Blender and Godot](../../previews/characters/bellwether/atlas/precision/trim/comparison.png) · [Sun, shade, blink and speech](../../previews/characters/bellwether/atlas/precision/trim/gameplay.jpg) · [Feature pairs](../../previews/characters/bellwether/atlas/precision/trim/crops/) · [Overlay](../../previews/characters/bellwether/atlas/precision/trim/marked.jpg) · [Measurements](../../previews/characters/bellwether/atlas/precision/trim/landmarks.csv)

The local recovery set is `previews/characters/bellwether/atlas/precision/accepted`. Check SHA256SUMS in that folder. Restore Finch.blend to art, finch.glb and its import file to assets/characters, playable.py and brows.py to art/characters/atlas, and the shaders to shaders. The corresponding new set is `trim-src`. The study and Rowan are unchanged. The checkouts of the reference, recovery sets and comparison plates are local to this machine.

In the matched 724 px front plate the reference upper and lower lid margins span about 27 px through each pupil. Local mesh spans went from 26 and 27 px to 26 and 26 px. The globe buffers stayed identical. Orange circles show reference marks, cyan shows the posed mesh. Mean screen distance across ten front eye marks went from 1.08 to 0.64 px. Across seven profile marks it stayed at 1.36 px. The two oblique pupil centres averaged 4.34 px both times. These small samples do not measure overall likeness. The lens and pose files match byte for byte. The lower resolution of the live daylight viewport still affects strand coverage. The Blender material preview and Godot lighting differ. Use clay to judge the silhouette.

Five visible gaps remain at portrait scale.

1. The lower lid rolls into a more prominent ridge and the iris reads rounder than the reference. Check the tear film and upper lid in an oblique blink before changing the aperture again.
2. The alar rim has a harder crease and the columella casts a longer shadow at the quay. Compare soft key, overhead sun and clay at the same yaw before touching projection.
3. The cleft above the lip is more diffuse, and the two central teeth remain unevenly lit in direct light. Check the inner lip return against the upper arch through jaw travel.
4. The cheek grain appears coarser and the smallest freckles lose contrast with distance. Compare a native-resolution pass to the game mip levels before raising pigment contrast.
5. The brow heads are still dense, and the brighter half of the part shows several broad diagonal ribbons. Thin individual inner tufts and inspect isolated root cards against the sky and in motion.

The face, sandbox and rail fixtures passed. Godot's resting Features, Eyes and FinchDetail positions all had a maximum nearest-source error of 0 mm. An intermediate portrait run failed at shutdown, and a separate partial capture was discarded. The final portrait and integrated game runs wrote all frames with no errors on stderr.

The M3 timing run immediately before the last corner and lip corrections used 1440 × 810 at scale 1.0. The first sample hit two Metal fence timeouts. The [isolated retry](../../previews/characters/bellwether/atlas/precision/diffuse/profile.log) returned 662 μs four-actor pose P95 without rendering and 12,042 μs with rendering. Its 42.31 ms mean four-actor wall time and 29.62 ms empty-route time indicate a slow session. GPU timing was unavailable. Memory pressure and the spread between runs make this unsuitable for estimating a change in shader cost. There is no confirmed performance improvement.
