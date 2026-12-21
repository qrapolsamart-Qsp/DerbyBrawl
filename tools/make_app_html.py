"""Build android/app/src/main/assets/index.html from web/index.html.
Swaps Google Fonts for the bundled fonts.css, hides the fullscreen button,
and exposes pause hooks that MainActivity calls. Run from the repo root:
    python3 tools/make_app_html.py
"""
from pathlib import Path
src = Path('web/index.html').read_text(encoding='utf-8')
fonts = ('<link rel="preconnect" href="https://fonts.googleapis.com">\n'
         '<link href="https://fonts.googleapis.com/css2?family=Kanit:wght@500;700;800&family=Sarabun:wght@400;600&display=swap" rel="stylesheet">')
assert fonts in src, 'font link not found'
src = src.replace(fonts, '<link href="fonts.css" rel="stylesheet">')
src = src.replace('</style>\n</head>', '.fsb{display:none!important}\n</style>\n</head>', 1)
hooks = ("window.__appPause=()=>{if(mode==='play'&&!paused){paused=true;pauseI=0}};"
         "window.__appBack=()=>{if(mode==='play'){paused=!paused;pauseI=0}else if(mode!=='title'){mode='title'}};\n")
src = src.replace('function startGame(){', hooks + 'function startGame(){', 1)
Path('android/app/src/main/assets/index.html').write_text(src, encoding='utf-8')
print('wrote android/app/src/main/assets/index.html')
