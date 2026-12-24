"""Draws Lotte, the scientist, as three pictures: quiet, talking and blinking.
Run from the project folder: python3 tools/make_lotte.py"""

HEAD = '''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="560" viewBox="0 0 512 560">
<defs>
<linearGradient id="skin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f3cdb0"/><stop offset="1" stop-color="#d9a481"/></linearGradient>
<linearGradient id="hair" x1="0" y1="0" x2="0.7" y2="1"><stop offset="0" stop-color="#7d5232"/><stop offset="0.5" stop-color="#5b3820"/><stop offset="1" stop-color="#3a2212"/></linearGradient>
<linearGradient id="lock" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8b5d3a"/><stop offset="1" stop-color="#4c2e19"/></linearGradient>
<linearGradient id="coat" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#b9c8d4"/></linearGradient>
<linearGradient id="shirt" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2f6f94"/><stop offset="1" stop-color="#1b4560"/></linearGradient>
<radialGradient id="iris" cx="0.5" cy="0.4" r="0.6"><stop offset="0" stop-color="#8a6238"/><stop offset="1" stop-color="#3c2613"/></radialGradient>
</defs>
<path d="M150 220C130 90 210 40 262 40c70 0 132 52 122 180-4 60 22 118 8 190-40 34-86 30-86 30H206s-52 2-84-34c-12-66 34-124 28-186z" fill="url(#hair)"/>
<path d="M28 560c4-96 40-132 116-152l66-22h100l66 22c74 20 104 58 108 152z" fill="url(#coat)"/>
<path d="M204 392l54 82 56-82 26 14-46 154h-76l-42-154z" fill="url(#shirt)"/>
<path d="M216 340h86v58c-12 34-32 48-43 48s-31-14-43-48z" fill="#cf9875"/>
<path d="M216 356c26 28 60 28 86 0v22c-28 26-58 26-86 0z" fill="#b67f5e" opacity="0.6"/>
<path d="M210 384l-46 24 34 58-22 18 46 76 14-20z" fill="#eef4f8" stroke="#9fb1bf" stroke-width="3"/>
<path d="M308 384l46 24-34 58 22 18-46 76-14-20z" fill="#dfe8ee" stroke="#9fb1bf" stroke-width="3"/>
<path d="M352 486h62v50h-62z" fill="#e6eef3" stroke="#a5b6c3" stroke-width="3"/>
<path d="M366 462h7v34h-7z" fill="#2f86c1"/><path d="M382 468h7v28h-7z" fill="#d1503d"/>
<path d="M104 480h70v36h-70z" fill="#f7fafc" stroke="#7f93a3" stroke-width="2"/><path d="M104 480h70v10h-70z" fill="#2f86c1"/>
<path d="M113 496v12h6M126 496h7v12h-7zM138 496h9M142.500 496v12M151 496h9M155.500 496v12M171 496h-7v12h7M164 502h6" fill="none" stroke="#24384a" stroke-width="2.600"/>
<path d="M168 226c0-90 44-124 92-124s90 34 90 124c0 74-46 132-90 132s-92-58-92-132z" fill="url(#skin)"/>
<path d="M322 180c20 60 2 130-44 172 42-12 72-66 72-126 0-24-6-44-12-58z" fill="#c48d6b" opacity="0.4"/>
<ellipse cx="204" cy="268" rx="20" ry="11" fill="#e58f78" opacity="0.35"/><ellipse cx="314" cy="268" rx="20" ry="11" fill="#e58f78" opacity="0.35"/>
<path d="M262 228c-4 22-10 32-8 38 4 6 12 6 18 2" fill="none" stroke="#b57b59" stroke-width="4" stroke-linecap="round"/>
<path d="M186 200c12-10 30-11 44-4" fill="none" stroke="#4c2e19" stroke-width="7" stroke-linecap="round"/>
<path d="M288 196c14-7 32-6 44 4" fill="none" stroke="#4c2e19" stroke-width="7" stroke-linecap="round"/>
'''
OPEN = '''<path d="M186 230c10-16 34-16 44 0-10 13-34 13-44 0z" fill="#fff"/><circle cx="209" cy="229" r="10.5" fill="url(#iris)"/><circle cx="209" cy="229" r="5" fill="#160d06"/><circle cx="213" cy="225" r="3" fill="#fff"/>
<path d="M184 230c10-18 36-18 47-1" fill="none" stroke="#2d1a0e" stroke-width="5" stroke-linecap="round"/>
<path d="M290 230c10-16 34-16 44 0-10 13-34 13-44 0z" fill="#fff"/><circle cx="312" cy="229" r="10.5" fill="url(#iris)"/><circle cx="312" cy="229" r="5" fill="#160d06"/><circle cx="316" cy="225" r="3" fill="#fff"/>
<path d="M289 229c11-17 37-17 47 1" fill="none" stroke="#2d1a0e" stroke-width="5" stroke-linecap="round"/>
'''
SHUT = '''<path d="M186 230c12 10 32 10 44 0" fill="none" stroke="#2d1a0e" stroke-width="5" stroke-linecap="round"/>
<path d="M290 230c12 10 32 10 44 0" fill="none" stroke="#2d1a0e" stroke-width="5" stroke-linecap="round"/>
'''
SMILE = '''<path d="M232 302c16 14 42 14 58 0-14 22-44 22-58 0z" fill="#c4584f"/><path d="M230 301c18 11 44 11 62 0" fill="none" stroke="#8f3b35" stroke-width="4" stroke-linecap="round"/>
'''
TALK = '''<g transform="translate(261 312) scale(0.74 0.68) translate(-261 -314)"><path d="M234 296c14-6 40-6 54 0 2 30-14 40-27 40s-29-10-27-40z" fill="#6d211f"/><path d="M238 297c14-4 34-4 46 0l-1 8c-14 4-30 4-44 0z" fill="#fff"/><path d="M243 324c10-8 26-8 36 0-6 10-12 12-18 12s-14-3-18-12z" fill="#d97468"/><path d="M234 296c14-6 40-6 54 0 2 30-14 40-27 40s-29-10-27-40z" fill="none" stroke="#a5483f" stroke-width="4"/></g>
'''
TAIL = '''<path d="M262 74c-60 0-110 40-104 146 2 34-4 70-14 98 40-30 46-70 44-104 34-10 76-40 92-76 14 34 46 62 66 72 2 44 6 80 40 108-8-30-12-64-10-98C382 114 322 74 262 74z" fill="url(#hair)"/>
<path d="M280 138c-20 34-58 62-92 74 8-40 34-74 70-92z" fill="url(#lock)" opacity="0.75"/>
<path d="M286 132c14 32 38 58 62 72-4-36-24-64-52-82z" fill="url(#lock)" opacity="0.55"/>
<path d="M142 316c-16 40-24 70-14 102 30-10 48-44 42-92-6-40 4-70 14-96-14 24-30 50-42 86z" fill="url(#lock)"/>
<path d="M382 316c14 40 24 72 10 104-30-12-46-46-40-94 4-36-2-66-8-94 14 24 28 48 38 84z" fill="url(#hair)"/>
<path d="M186 96c30-26 90-34 134-6" fill="none" stroke="#b98556" stroke-width="7" stroke-linecap="round" opacity="0.5"/>
</svg>'''

for name, eyes, mouth in [("quiet", OPEN, SMILE), ("talk", OPEN, TALK), ("blink", SHUT, SMILE)]:
    with open(f"textures/lotte_{name}.svg", "w") as f:
        f.write(HEAD + eyes + mouth + TAIL)
