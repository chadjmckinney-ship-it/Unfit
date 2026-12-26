# Collision standard for Unfit for Habitation

Players, tools, projectiles and loose objects should touch the visible solid surfaces. Keep gaps open, follow slopes and tapers, and test the low side of each angled piece. Use the same rules for future biomes and building sets.

## Choosing a shape

- Use a fitted primitive for a simple solid. A convex hull works for a compact, roughly convex stone. For a moving body use a primitive, convex hull or compound of convex parts.
- For intricate static geometry, use `surface_collision.gd`. The default in `build.gd` captures the assembled model in local space once per piece ID. In the world, reuse shapes by mesh and give the body the same transform as the visible instance. Keep the shape cache local to the world or builder.
- Give changing geometry its own lifetime. For example, the rack frame is permanent but its contents get rebuilt when the visible count changes. Keep previews, particles, windblown foliage, holograms and decorative light effects out of collision.
- Keep solid floors smooth and stairs walkable with ramps. Glazed windows stop projectiles. Document other gameplay exceptions where the collider is created.

## Interaction and placement

World solids use layer mask 1, construction uses 2 and cut wood uses 16. An enlarged interaction target belongs on a separate query layer. The rack target uses mask 32 for selection, dismantling and spacing. Movement, projectiles, falling logs and placement height ignore it.

Keep navigation and placement footprints independent from physics. Preserve their order and dimensions when changing a model so saved resource IDs and seeded generation remain stable.

## Verification

Run Godot with `--headless --path . -- --verify`. The collision checks in `test_collision.gd` run in a disposable landing. Extend them for new shapes with at least one hit on a solid and one clear path through a visible gap. Check rotated and scaled instances, removal, storage changes and reloads where relevant. Recheck load time and memory for frequently repeated scenery.
