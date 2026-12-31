# Mock-ups

Picture-making experiments, not game code. `art_style` redraws the real window wall in three styles so Yamen can pick one:

```
godot --path . --fixed-fps 60 --rendering-method gl_compatibility -s res://mockups/art_style/shoot.gd -- <folder> 1.6 model real toon hero close weight
python3 mockups/art_style/compose.py <folder> <out>
```
