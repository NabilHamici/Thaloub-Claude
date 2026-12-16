#!/usr/bin/env python3
"""Builds dist/thaloub-studio.html (standalone, double-click to open) and dist/page.html (for hosting)."""
import pathlib
root = pathlib.Path(__file__).parent; src = root / 'src'; dist = root / 'dist'; dist.mkdir(exist_ok=True)
read = lambda n: (src / n).read_text(encoding='utf-8')
core = "const ORIG_CORE = (() => {\n" + read('original-core.js') + "\nreturn { U, VW, POSE, base, S0, blend, render };\n})();"
js = '\n'.join([read('art-front.js'), read('art-side.js'), read('rig.js'), read('actor.js'), read('loco.js'), read('acts.js'), read('fx.js'), core, read('original.js'), read('app.js')])
body = read('page.html') + '<script>\n"use strict";\n' + js + '\n</script>\n'
(dist / 'page.html').write_text(body, encoding='utf-8')
head = '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"></head><body>\n'
(dist / 'thaloub-studio.html').write_text(head + body + '</body></html>\n', encoding='utf-8')
print('built', len(body), 'bytes')
# separate run scene: only the character code, no studio panel
sjs = '\n'.join([read('art-front.js'), read('art-side.js'), read('rig.js'), read('actor.js'), read('loco.js'), read('fx.js'), read('scene.js')])
sbody = read('scene.html') + '<script>\n"use strict";\n' + sjs + '\n</script>\n'
(dist / 'thaloub-run.html').write_text(head.replace('<body>', '').replace('</head>', '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cairo:wght@600;700;800&display=swap"></head><body>') + sbody + '</body></html>\n', encoding='utf-8')
print('built run scene', len(sbody), 'bytes')
