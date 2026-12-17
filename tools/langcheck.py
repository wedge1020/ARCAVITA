#!/usr/bin/env python3
"""Checks the string tables of the languages (src/text.lua = English, src/lang_es.lua, src/lang_fr.lua).

    python3 tools/langcheck.py [-v]

1. every language assigns the same names and every table has the same shape and length as the English one;
2. every string fits its box: the boxes are those of the screens (see the notes at the top of src/text.lua), a
   string of n characters is n * 7 pixels (an accented letter is one character; a no-break space too);
3. the help pages: the same layout as help_layout in src/screens.lua is simulated, and each page must end above the
   footer (a page that does not fit at HELP_LH[page] pixels a line is reported with the height it would need);
4. the tutorial: a title, a goal, a text of at most 3 lines and 2 lines of what to press for every lesson and device.
Exit status 1 when something is wrong. The parser reads the subset of Lua those files use: NAME = value lines with
strings (UTF-8 or \\ddd escapes), numbers, false and nested {...} tables, inside one function per language."""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = {'EN': 'src/text.lua', 'ES': 'src/lang_es.lua', 'FR': 'src/lang_fr.lua'}
VERBOSE = '-v' in sys.argv

# ------------------------------------------------------------------ a tiny reader for the Lua subset
def parse_file(path):
    src = open(os.path.join(ROOT, path), encoding='utf-8').read()
    # only the body of the lang_load_xx function
    m = re.search(r'^function lang_load_\w+\(\)\n(.*?)^end\b', src, re.M | re.S)
    body = m.group(1)
    toks = []
    i, n = 0, len(body)
    while i < n:
        c = body[i]
        if c in ' \t\r\n,':
            i += 1
        elif body.startswith('--', i):
            while i < n and body[i] != '\n': i += 1
        elif c == '"':
            j = i + 1
            buf = bytearray()
            while body[j] != '"':
                if body[j] == '\\':
                    d = body[j + 1]
                    if d.isdigit():
                        k = j + 1
                        while k < n and k < j + 4 and body[k].isdigit(): k += 1
                        buf.append(int(body[j + 1:k])); j = k; continue
                    buf += {'n': b'\n', '\\': b'\\', '"': b'"', 't': b'\t'}[d]; j += 2
                else:
                    buf += body[j].encode('utf-8'); j += 1
            toks.append(('s', bytes(buf).decode('utf-8'))); i = j + 1
        elif c in '{}=':
            toks.append((c, c)); i += 1
        else:
            j = i
            while j < n and (body[j].isalnum() or body[j] in '_.-+'): j += 1
            if j == i: raise SystemExit('%s: cannot read near %r' % (path, body[i:i + 30]))
            w = body[i:j]
            toks.append(('w', w)); i = j
    pos = 0
    def value():
        nonlocal pos
        t = toks[pos]
        if t[0] == 's': pos += 1; return t[1]
        if t[0] == '{':
            pos += 1; out = []
            while toks[pos][0] != '}': out.append(value())
            pos += 1; return out
        if t[0] == 'w':
            pos += 1
            if t[1] == 'false': return False
            try: return int(t[1])
            except ValueError: return ('word', t[1])
        raise SystemExit('%s: unexpected %r' % (path, t))
    names = {}
    while pos < len(toks):
        assert toks[pos][0] == 'w' and toks[pos + 1][0] == '=', (path, toks[pos:pos + 3])
        name = toks[pos][1]; pos += 2
        names[name] = value()
    return names

L = {k: parse_file(v) for k, v in FILES.items()}
problems = 0
def bad(lang, what, extra=''):
    global problems
    problems += 1
    print('%s: %s %s' % (lang, what, extra))

# ------------------------------------------------------------------ 1. same shape
def shape(v):
    if isinstance(v, list): return [shape(x) for x in v]
    if isinstance(v, str): return 's'
    return 'b'
def same_shape(a, b, path, lang):
    if isinstance(a, list) != isinstance(b, list):
        bad(lang, path, 'is a table in one language and not in the other'); return
    if isinstance(a, list):
        if len(a) != len(b): bad(lang, path, 'has %d entries, English has %d' % (len(b), len(a))); return
        for k, (x, y) in enumerate(zip(a, b)): same_shape(x, y, '%s[%d]' % (path, k + 1), lang)
    elif isinstance(a, str) != isinstance(b, str):
        bad(lang, path, 'is not a string where English has one (or the other way round)')
    elif isinstance(a, str) and (a == '') != (b == '') and path != 'TXT_LOCKED_PRE':
        bad(lang, path, 'empty in one language and not in the other')
for lang in ('ES', 'FR'):
    for k in L['EN']:
        if k not in L[lang]: bad(lang, k, 'is missing')
        else: same_shape(L['EN'][k], L[lang][k], k, lang)
    for k in L[lang]:
        if k not in L['EN']: bad(lang, k, 'is not in English')

# ------------------------------------------------------------------ 2. boxes
def ch(s): return len(s)
def fit(lang, what, s, limit):
    if ch(s) > limit: bad(lang, '%s: %d characters, at most %d' % (what, ch(s), limit), repr(s))
    elif VERBOSE and ch(s) > limit - 2: print('  (%s) %s: %d of %d  %r' % (lang, what, ch(s), limit, s))
def flat(v):
    if isinstance(v, list):
        for x in v:
            yield from flat(x)
    elif isinstance(v, str) and v: yield v

for lang, T in L.items():
    g = lambda k: T[k]
    # names: the build menu's column
    for k in ('TOOL_NAME', 'TYPE_NAME', 'POWER_NAME', 'AIR_NAME'):
        for s in flat(g(k)): fit(lang, k, s, 20)
    for s in flat(g('TYPE_LVL_NAME')): fit(lang, 'TYPE_LVL_NAME', s, 20)
    names = [s for s in g('TYPE_NAME') if s] + list(g('POWER_NAME')) + list(g('AIR_NAME'))
    for s in names:                                           # the info panel's first line: name + " Tier 3"
        fit(lang, 'name + tier suffix (info panel)', s + g('TXT_TIER')[2], 29)
    fit(lang, 'tool strip: upgrade hint', g('TXT_UPG_HINT') + g('TXT_TIER_SHORT')[2], 37)
    for s in flat(g('TOOL_DESC')): fit(lang, 'TOOL_DESC', s, 53)
    for s in flat(g('AIR_DESC')): fit(lang, 'AIR_DESC', s, 53)
    for s in flat(g('UPG_FX')): fit(lang, 'UPG_FX', s, 29)
    for s in flat(g('TOOL_REQ')): fit(lang, 'TOOL_REQ', s, 26)
    for k, nm in ((13, 'MISSILE'), (14, 'FLAK'), (15, 'TESLA'), (16, 'RAIL')):
        n = g('TOOL_NAME')[k]; r = g('TOOL_REQ')[k]
        if ch(n) + ch(r) + 1 > 47: bad(lang, 'build menu locked row %s' % nm, '%d + %d characters' % (ch(n), ch(r)))
        fit(lang, 'locked message', g('TXT_LOCKED_PRE') + n + g('TXT_LOCKED_IS') + g('TOOL_REQ_LONG')[k] + '.', 88)
        fit(lang, 'build menu line (locked)', g('TXT_LOCKED_NEEDS') + g('TOOL_REQ_LONG')[k], 52)
    for lv in (0, 1):
        fit(lang, 'tier locked message', g('TXT_TIER_SHORT')[lv + 1] + g('TXT_UPG_LOCKED') + g('LVL_REQ_LONG')[lv] + '.', 88)
    # messages (the bottom line holds 88 characters)
    num = '99.999 cr'
    for k in ('TXT_OUTSIDE', 'TXT_NO_CREDITS', 'TXT_HUB', 'TXT_NO_CARD_SAVE', 'TXT_NO_CARD_LOAD', 'TXT_NO_CARD_TITLE',
              'TXT_NEED_ISO', 'TXT_THREAT_FIRST', 'TXT_DOME_MAX', 'TXT_DAMAGED', 'TXT_UPG_MAX', 'TXT_UPG_NONE', 'TXT_UPG_BROKEN',
              'TXT_BROWNOUT', 'TXT_IN_DEBT', 'TXT_WAIT_HAB', 'TXT_WAIT_WORK', 'TXT_WAIT_MKT', 'MSG_LEVI', 'MSG_METEOR',
              'MSG_ERUPT', 'MSG_PIRATE', 'MSG_WORMS', 'MSG_CAVEIN', 'MSG_CRAWL', 'MSG_GAS', 'MSG_FLARE_SOFT', 'MSG_FLARE_HARD',
              'MSG_FLARE_OVER', 'MSG_THREAT_OVER', 'MSG_QUAKE', 'MSG_FIRE'):
        for s in flat(g(k)): fit(lang, k, s, 88)
    fit(lang, 'TXT_UPG_COST', g('TXT_UPG_COST') + '9.999 cr.', 88)
    fit(lang, 'TXT_DOME_COST', g('TXT_DOME_COST') + '24.000 cr.', 88)
    for s in g('TOOL_NAME'):
        if s: fit(lang, 'TXT_NO_CREDITS_FOR', g('TXT_NO_CREDITS_FOR') + s + '.', 88)
    for s in g('BIOME_DOME'): fit(lang, 'dome expanded', s + g('TXT_DOME_DONE'), 88)
    for s in g('BIOME_NAME'): fit(lang, 'welcome', g('TXT_WELCOME') + s + g('TXT_WELCOME_B'), 88)
    for s in g('AIR_NAME'): fit(lang, 'air shortage', g('TXT_AIR_SHORT') + s + '.', 88)
    for i, s in enumerate(g('MILESTONE_MSG')): fit(lang, 'milestone', s + g('TXT_BONUS') + '4.000 cr.', 88)
    for s in g('BOUNTY_NAME'):
        if s: fit(lang, 'bounty', s + g('TXT_BOUNTY') + '600 cr.', 88)
    un = sorted(g('UNLOCK_NAME'), key=len, reverse=True)
    fit(lang, 'unlocked (two at once)', g('TXT_UNLOCKED') + un[0] + ', ' + un[1], 88)
    fit(lang, 'saved', g('TXT_SAVED') + '3.', 88); fit(lang, 'loaded', g('TXT_LOADED') + '3.', 88)
    for s in g('TYPE_LVL_NAME'):
        if s:
            for t in s: fit(lang, 'upgraded to', g('TXT_UPG_TO') + t + '.', 88)
    for s in names: fit(lang, 'upgraded to', g('TXT_UPG_TO') + s + g('TXT_TIER')[2] + '.', 88)
    # hints: 69
    for k in ('HINT_PAD', 'HINT_KBD', 'HINT_MOUSE', 'HINT_UPG', 'HINT_UPG_ANY', 'HINT_OUTSIDE', 'HINT_BUSY', 'HINT_SELECT'):
        for s in flat(g(k)): fit(lang, k, s, 69)
    for s in g('BTN_LABEL'): fit(lang, 'BTN_LABEL', s, 6)
    fit(lang, 'alert', g('TXT_ALERT'), 8)
    for s in g('OV_NAME'): fit(lang, 'overlay', g('TXT_OVERLAY') + s, 30)
    # info panels: left 29 characters, right 34 (numbers: 3 digits, big ones 6)
    fit(lang, 'info', g('TXT_I_OUT'), 29); fit(lang, 'info', g('TXT_I_OUT2'), 29)
    fit(lang, 'info next', g('TXT_I_NEXT') + '24.000 cr', 29)
    for s in g('TXT_DMG'): fit(lang, 'info damage', s, 29)
    fit(lang, 'info land', g('TXT_I_LAND') + '99' + g('TXT_I_POLL') + '99', 29)
    fit(lang, 'info health', g('TXT_I_HEALTH') + '99' + g('TXT_I_SAFETY') + '99', 29)
    fit(lang, 'info repair', g('TXT_I_REPAIR') + '99' + g('TXT_I_GARDEN') + '99', 29)
    fit(lang, 'info gun', g('TXT_RANGE') + '21' + g('TXT_TILES') + '28', 29)
    fit(lang, 'info reload', g('TXT_RELOAD') + '1' + g('TXT_DEC') + '9 s', 29)
    fit(lang, 'info upgrade', g('TXT_UPG_INFO') + g('TXT_TIER_SHORT')[2] + ', ' + '1.800 cr', 29)
    fit(lang, 'info connected', g('TXT_CONNECTED'), 29); fit(lang, 'info connected', g('TXT_NOT_CONNECTED'), 29)
    fit(lang, 'info upg max', g('TXT_UPG_MAX'), 29)
    for s in g('LEVEL_NAME'): fit(lang, 'info level', s, 29)
    fit(lang, 'report title', g('TXT_I_REPORT'), 34)
    fit(lang, 'report residents', g('TXT_I_RES') + '12.345' + g('TXT_I_WORKERS') + '12.345', 34)
    fit(lang, 'report jobs', g('TXT_I_JOBS') + '5.000' + g('TXT_I_SHOPS') + '5.000', 34)
    fit(lang, 'report power', g('TXT_I_POWER') + '1500 / 1500', 34)
    fit(lang, 'report air', g('TXT_I_AIR') + '1500 / 1500', 34)
    fit(lang, 'report shield', g('TXT_I_SHIELD') + '300 / 300' + g('TXT_I_PYLONS') + '12', 34)
    fit(lang, 'report income', g('TXT_I_INCOME') + '99.999 cr' + g('TXT_I_UPKEEP') + '99.999 cr', 34)
    fit(lang, 'report tax', g('TXT_I_TAX') + '20' + g('TXT_I_DOME') + '16', 34)
    fit(lang, 'report demand', g('TXT_I_DEM')[0] + '-100' + g('TXT_I_DEM')[1] + '-100' + g('TXT_I_DEM')[2] + '-100', 34)
    # tool strip: name 37, cost line 37
    cost = '1.800 cr  -25' + g('TXT_CR_MO')
    fit(lang, 'tool strip cost line', cost, 37)
    fit(lang, 'tool strip upgrade line', g('TXT_UPG_MAXED'), 37)
    fit(lang, 'expand dome', g('TXT_EXPAND') + '24.000 cr', 38); fit(lang, 'expand dome', g('TXT_EXPAND_MAX'), 38)
    # menus: rows 38, panel titles
    fit(lang, 'menu title', g('TXT_M_TITLE'), 38)
    for k in ('TXT_M_RESUME', 'TXT_M_DISASTERS', 'TXT_M_SAVE', 'TXT_M_LOAD', 'TXT_M_QUIT'): fit(lang, k, g(k), 38)
    for k in ('TXT_M_SPEED', 'TXT_M_TAX', 'TXT_M_VIEW', 'TXT_M_LANG'):
        if ch(g(k)) != 11: bad(lang, k, 'must be padded to 11 characters, is %d' % ch(g(k)))
    for s in g('SPEED_NAME'): fit(lang, 'speed row', g('TXT_M_SPEED') + '< ' + s + ' >', 38)
    fit(lang, 'tax row', g('TXT_M_TAX') + '< 20% >', 38)
    for s in g('VIEW_NAME'): fit(lang, 'view row', g('TXT_M_VIEW') + '< ' + s + ' >', 38)
    for s in ['ENGLISH', 'ESPAÑOL', 'FRANÇAIS']: fit(lang, 'language row', g('TXT_M_LANG') + '< ' + s + ' >', 38)
    for s in g('CLICK_NAME'): fit(lang, 'click row', g('TXT_CLICK') + ' < ' + s + ' >', 38)
    for s in g('DEV_LABEL'): fit(lang, 'dev row', s, 38)
    fit(lang, 'music', g('TXT_MUSIC'), 11); fit(lang, 'sfx', g('TXT_SFX'), 11)
    fit(lang, 'build title', g('TXT_M_BUILD'), 50)
    fit(lang, 'disaster title', g('TXT_M_DISTITLE'), 27); fit(lang, 'back', g('TXT_M_BACK'), 27)
    for s in g('EV_NAME'): fit(lang, 'EV_NAME', s, 26)
    fit(lang, 'save title', g('TXT_M_SAVET'), 46); fit(lang, 'load title', g('TXT_M_LOADT'), 46)
    fit(lang, 'no card', g('TXT_NO_CARD_MENU'), 46)
    for s in g('BIOME_SHORT'):
        fit(lang, 'slot row', g('TXT_SLOT') + '12  ' + s + '  ' + g('TXT_YEAR') + '12 ' + g('TXT_MONTH') + '12  ' + g('TXT_POP') + '12.345', 46)
    fit(lang, 'slot row', g('TXT_SLOT') + '12  ' + g('TXT_SLOT_EMPTY'), 46)
    # screens
    fit(lang, 'tagline', g('TXT_TAGLINE'), 60)
    for s in g('TXT_T_ITEMS'): fit(lang, 'title item (BIOS font)', s, 20)
    # one or two players: the players screen (a box is 206 px: 28), its messages, and the tool strip's two columns (the upgrade and the names: 18)
    for k in ('TXT_V_BROKE', 'TXT_V_NOGUNS'): fit(lang, k, g(k), 88)
    for s in g('TXT_T_PL'): fit(lang, 'title item (BIOS font)', s, 20)
    for s in [g('TXT_P_TITLE')] + g('TXT_P_DESC') + list(flat(g('TXT_P_KEYS'))): fit(lang, 'players screen', s, 64)
    for s in [g('TXT_P_PRESS')] + g('TXT_P_DEV'): fit(lang, 'players screen: a box', s, 28)
    for k in ('TXT_PL_STOP', 'TXT_PL_MAX', 'TXT_PL_FAR'): fit(lang, k, g(k), 88)
    for s in g('TOOL_NAME') + [g('TXT_UPG_HINT') + t for t in g('TXT_TIER_SHORT')]: fit(lang, 'tool strip, two players in SURVIVE', s + ' 2.600 cr', 28)
    for s in g('TXT_TIER_SHORT'): fit(lang, 'tool strip, two players', g('TXT_UPG_HINT') + s, 18)
    for s in g('TOOL_NAME') + [g('TXT_D_HALF'), g('TXT_UPG_MAXED'), g('TXT_LOCKED')]: fit(lang, 'tool strip, two players', s, 18)
    for s in g('BIOME_NAME'): fit(lang, 'site name (BIOS font)', s, 40)
    for k in ('BIOME_DOME', 'BIOME_DESC1', 'BIOME_DESC2', 'BIOME_THREAT'):
        for s in g(k): fit(lang, k, s, 62)
    for s in g('TXT_S_KEYS'): fit(lang, 'site keys', s, 62)
    fit(lang, 'site title', g('TXT_S_CHOOSE'), 62)
    fit(lang, 'lost title (BIOS 20 px)', g('TXT_L_TITLE'), 17)
    fit(lang, 'lost', g('TXT_L_1'), 48)
    fit(lang, 'lost', g('TXT_L_SURV_A') + '12' + g('TXT_L_SURV_B') + '11' + g('TXT_L_SURV_C'), 48)
    fit(lang, 'lost', g('TXT_L_PEAK') + '12.345.', 48)
    for k in ('HELP_FOOT_FIRST', 'HELP_FOOT_LAST'):
        for s in g(k): fit(lang, k, s, 70)
    for s in g('HELP_TITLE'): fit(lang, 'help title', s + '  9/9', 60)

# ------------------------------------------------------------------ 2b. the modes and DEFEND (src/defend.lua)
for lang, T in L.items():
    g = lambda k: T[k]
    w, big = g('TXT_D_WAVE'), '9.999 cr.'
    plants = [s for s in g('TYPE_NAME') if s]
    for k in ('MODE_NAME', 'MODE_DIFF', 'MODE_DESC'):
        if len(g(k)) != 3: bad(lang, k, 'has %d entries, MODE_N is 3' % len(g(k)))
    for s in g('MODE_NAME'): fit(lang, 'mode (BIOS font)', s, 15)
    for s in g('MODE_DIFF'): fit(lang, 'how hard', s, 22)
    for s in g('MODE_DESC') + g('DEF_THREAT'): fit(lang, 'site screen', s, 62)
    fit(lang, 'site screen', g('TXT_S_MODE'), 62); fit(lang, 'best', g('TXT_D_BEST') + '125', 48)
    for s in g('BIOME_NAME'):
        for k in ('TXT_D_WELCOME', 'TXT_V_WELCOME'): fit(lang, 'welcome', g('TXT_WELCOME') + s + g(k), 88)
    for s in g('BOSS_NAME'):
        fit(lang, 'commander', w + '125' + g('TXT_D_BOSS') + s + '!', 88); fit(lang, 'commander', s + g('TXT_BOUNTY') + big, 88)
    fit(lang, 'TXT_D_COMES', w + '125' + g('TXT_D_COMES'), 88)
    for k in ('TXT_D_BEATEN', 'TXT_D_EARLY'): fit(lang, k, w + '125' + g(k) + big, 88)
    for s in g('BIOME_DOME'): fit(lang, 'dome grown', s + g('TXT_D_GROWN'), 88)
    for k in ('TXT_D_HERE', 'TXT_D_HIT', 'TXT_D_OWN', 'TXT_D_INSIDE', 'TXT_D_OUT', 'TXT_D_TAKEN', 'TXT_D_FULL', 'TXT_D_ENDLESS'): fit(lang, k, g(k), 88)
    fit(lang, 'top bar', w + '125', 10)
    fit(lang, 'banner', w + '125' + g('TXT_D_IN') + '45 s', 30); fit(lang, 'banner', w + '125' + g('TXT_D_LEFT') + '99', 30)
    fit(lang, 'menu row', g('TXT_D_CALL'), 38); fit(lang, 'menu title', g('TXT_D_MENU'), 50)
    fit(lang, 'sell', g('TXT_D_SELL'), 20); fit(lang, 'sell', g('TXT_D_SELL_DESC'), 53); fit(lang, 'sell', g('TXT_D_HALF'), 18)
    for s in plants: fit(lang, 'tool strip: sell', g('TXT_D_SELL') + ' ' + s + g('TXT_TIER')[2], 37)
    for s in g('HINT_D'): fit(lang, 'HINT_D', s, 69)
    fit(lang, 'tier locked message', g('TXT_TIER_SHORT')[2] + g('TXT_UPG_LOCKED') + w + '9.', 88)
    fit(lang, 'report grant', g('TXT_D_GRANT') + '999 cr' + g('TXT_D_PER_MONTH'), 34)
    fit(lang, 'report core', g('TXT_D_CORE') + '100%' + g('TXT_D_I_KILLS') + '99.999', 34)
    fit(lang, 'report wave', g('TXT_D_I_GUNS') + '60 / 60' + g('TXT_I_DOME2') + '14', 34)
    for k in ('TXT_D_L_1', 'TXT_D_W_1', 'TXT_D_W_KEYS', 'TXT_L_PRESS'):
        for s in flat([g(k)]): fit(lang, k, s, 50)
    fit(lang, 'end', g('TXT_D_E_WAVES') + '125' + g('TXT_D_E_KILLS') + '99.999', 50)
    fit(lang, 'won title (BIOS 20 px)', g('TXT_D_W_TITLE'), 17)

# ------------------------------------------------------------------ 3. the help pages
HELP_COLS = 77
LABEL_COLS = 18
Y0 = 42
FOOT_TOP = 320
def src_const(name, default):
    s = open(os.path.join(ROOT, 'src/screens.lua'), encoding='utf-8').read()
    m = re.search(r'^%s\s*=\s*(\d+)' % name, s, re.M)
    return int(m.group(1)) if m else default
HELP_COLS = src_const('HELP_COLS', HELP_COLS)
LABEL_COLS = src_const('HELP_LABEL_COLS', LABEL_COLS)
Y0 = src_const('HELP_Y0', Y0)
FOOT_TOP = src_const('HELP_FOOT_Y', FOOT_TOP)

def wrap(s, cols):
    """the lines of a paragraph, like help_para: words are split at spaces only (a no-break space stays inside)"""
    words = s.split(' ')
    words = [w for w in words if w]
    lines = []; cur = None; n = 0
    for w in words:
        if cur is None: cur = [w]; n = len(w)
        elif n + 1 + len(w) > cols: lines.append(cur); cur = [w]; n = len(w)
        else: cur.append(w); n += 1 + len(w)
    if cur: lines.append(cur)
    return lines

def page_height(page, lh):
    y = Y0; last_bottom = Y0
    for s in page:
        sep = s.find('|')
        if s == '': y += 7
        elif s[0] == '#': y += 2; last_bottom = y + 12; y += lh
        elif sep >= 0:
            lines = wrap(s[sep + 1:], HELP_COLS - LABEL_COLS)
            if len(s[:sep]) > LABEL_COLS - 1: bad('help', 'label too wide', s[:sep])
            y0 = y; y += lh * max(1, len(lines)); last_bottom = y - lh + 12; y += 3
        else:
            lines = wrap(s, HELP_COLS); y += lh * len(lines); last_bottom = y - lh + 12; y += 5
    return last_bottom

for lang, T in L.items():
    for pg, page in enumerate(T['HELP_PAGE']):
        lh = T['HELP_LH'][pg]
        # (the label of a row also has to be shorter than the label column)
        for s in page:
            if '|' in s:
                lab = s[:s.find('|')]
                if len(lab) >= LABEL_COLS: bad(lang, 'help page %d: label %r is %d characters (column: %d)' % (pg + 1, lab, len(lab), LABEL_COLS - 1))
        h = page_height(page, lh)
        need = [x for x in (14, 13, 12) if page_height(page, x) <= FOOT_TOP - 8]
        status = 'ok' if h <= FOOT_TOP - 8 else 'TOO TALL (fits at %s)' % (need[0] if need else 'no line height')
        if h > FOOT_TOP - 8: bad(lang, 'help page %d at %d px a line ends at y=%d, footer at %d' % (pg + 1, lh, h, FOOT_TOP), status)
        if VERBOSE or h > FOOT_TOP - 8:
            print('  %s help page %d: bottom y at 14/13/12 px a line: %d / %d / %d (limit %d)' % (lang, pg + 1, page_height(page, 14), page_height(page, 13), page_height(page, 12), FOOT_TOP - 8))

# ------------------------------------------------------------------ 4. the tutorial (src/tutorial.lua)
def tut_const(name):
    s = open(os.path.join(ROOT, 'src/tutorial.lua'), encoding='utf-8').read()
    return int(re.search(r'^%s\s*=\s*(\d+)' % name, s, re.M).group(1))
TU_N, TU_COLS = tut_const('TU_N'), tut_const('TU_COLS')
TU_TOOL = [int(v.strip().replace('TOOL_BULLDOZE', '1')) for v in re.search(r'^TU_TOOL = \{(.*?)\}', open(os.path.join(ROOT, 'src/tutorial.lua'), encoding='utf-8').read(), re.M | re.S).group(1).split(',')]
for lang, T in L.items():
    fit(lang, 'TXT_M_TUTOR', T['TXT_M_TUTOR'], 38)
    for k in ('TXT_TU_MTITLE', 'TXT_TU_SKIP', 'TXT_TU_END'): fit(lang, k, T[k], 40)
    for s in T['TXT_TU_PICK'] + T['TXT_TU_ROW'] + [T['TXT_TU_GRANT'], T['TXT_TU_BYE']]: fit(lang, 'message line', s, 88)
    for k in ('TU_TITLE', 'TU_GOAL', 'TU_TEXT', 'TU_DO'):
        if len(T[k]) != TU_N: bad(lang, k, 'has %d entries, TU_N is %d' % (len(T[k]), TU_N))
    for k in range(TU_N):
        head = '%d/%d  %s' % (k + 1, TU_N, T['TU_TITLE'][k])
        for right in [T['TU_GOAL'][k] + '  40/40', T['TXT_TU_PAUSED']] + [T['TXT_TU_DONE'] + '  ' + s for s in T['TXT_TU_NEXT']]:
            fit(lang, 'lesson %d: title and goal' % (k + 1), head + '  ' + right, TU_COLS)
        tl = TU_TOOL[k]
        if tl: fit(lang, 'lesson %d: title and tool' % (k + 1), head + '  ' + T['TXT_TU_TOOL'] + (T['TOOL_NAME'][tl - 1] or (T['POWER_NAME'] if tl == 6 else T['AIR_NAME'])[0]), TU_COLS)
        n = len(wrap(T['TU_TEXT'][k], TU_COLS))
        if n > 3: bad(lang, 'lesson %d: the text takes %d lines, at most 3' % (k + 1, n))
        for d, s in enumerate(T['TU_DO'][k]):
            n = len(wrap(s, TU_COLS))
            if n > 2: bad(lang, 'lesson %d, device %d: what to press takes %d lines, at most 2' % (k + 1, d + 1, n))

print('langcheck: %d problems' % problems)
sys.exit(1 if problems else 0)
