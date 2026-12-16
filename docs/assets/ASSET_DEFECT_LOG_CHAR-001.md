# CHAR-001 Defect Log
## Iteration 1 (Godot captures front/back/side/3-4/close/top)
- D1 CRITICAL skinning distortion: limbs/coat stretched wing-like; bind/IBM wrong.
- D2 CRITICAL colours washed cyan/cream: baseColorFactor treated linear; author in sRGB->linear.
- D3 MAJOR coat skirt hides legs/boots; shorten + split front.
- D4 MAJOR hair side locks hang as pillars; shorten/thin, move back.
- D5 MAJOR face: eyes oversized, nose crescent shadow, mouth invisible.
- D6 MINOR pauldrons read as balls; flatten + rim.
Status: NOT APPROVED. Fix loop iteration 2.
## Iteration 2-3
- D1 root cause: cylinder axis Z vs Y + bind-relative verts; FIXED, re-captured.
- D2 colours: sRGB->linear conversion; FIXED.
- D3 coat skirt shortened; legs/boots visible. FIXED.
- Remaining MAJOR: flat untextured materials (no fabric/leather/skin texture
  detail), simple face, T-pose arms stiff, no cloth folds. NOT APPROVED.
- Rubric now: silhouette 3, proportion 3, geometry 3, UV 1 (placeholder UVs),
  texture 1, PBR 2, style 3, import 4, readability 4, licence 5. <90 gate.
Next: procedural PBR texture set (fabric weave, leather grain, skin subtle),
face refinement, pose/animation QA in Godot, runtime LOD.
## v2 redesign iteration
Improved: 7-head proportions, fingers/thumb, fitted guards, embedded fabric/
leather/hair/skin PBR textures, real UVs, refined face parts.
Remaining MAJOR: face still primitive-assembled, clothing folds/seams minimal,
hair locks stiff, materials bright. Rubric ~55/100. NOT APPROVED.
Capability note: part-assembly procedural modelling has a quality ceiling;
next step is licensed CC0 base-mesh research (e.g. MakeHuman/MPFB CC0) or
Blender sculpt workflow, per directive section 5.
