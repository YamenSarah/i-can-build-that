# Mock-ups

Picture-making experiments, not game code. `art_style` redraws the real window wall in three styles so Yamen can pick one:

```
godot --path . --fixed-fps 60 --rendering-method gl_compatibility -s res://mockups/art_style/shoot.gd -- <folder> 1.6 model real toon hero close weight
python3 mockups/art_style/compose.py <folder> <out>
```

`art_style2` is round two: realistic by day and by night, a living blueprint, and an architect's watercolor. Same commands, with `art_style2` in both paths and the styles `day night blueprint ink`. It reuses `art_style`'s scene. Trees, bark, leaves and ground photos come from [ez-tree](https://github.com/dgreenheck/ez-tree) 1.1.0 (MIT, licence in `assets`); the lettering is Architects Daughter (OFL). Check where the photos came from before shipping any of them.
