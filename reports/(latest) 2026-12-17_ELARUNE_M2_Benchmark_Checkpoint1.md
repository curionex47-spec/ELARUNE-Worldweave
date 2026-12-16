# M2 Benchmark Checkpoint 1 — 2026-12-17
Branch muse/full-rebuild. Reference image = inspiration only, not copied.
Built: EnvironmentDirector (time/weather/wind shader globals), foliage+water
shaders, benchmark scene (terrain, river, cottage, trees, grass MultiMesh,
rocks, stepping stones, HUD journal panel, TP/FP controller, placeholder
Wayfarer tracked PLACEHOLDER_WayfarerModel). All original procedural; no
HOLD nature assets; BMW absent.
Evidence: screenshot captures/benchmark.png from running Godot (Xvfb/OpenGL3,
1280x720); foundation tests re-run.
Gates: director PASS; scene runs PASS; premium visual benchmark FAIL (yet) —
stylised but below reference quality: flat materials, cone grass, blob
canopies, placeholder Wayfarer, pale sky; playable region loop NOT RUN
(NPC/quest/crafting/restoration next); device performance NOT RUN.
Next: authored textures/materials, better vegetation silhouettes, Wayfarer
rig/animation, NPC+quest+farming+restoration loop, audio, particles.
