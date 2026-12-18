"""Postprocess the original quest, talent and localized spell exports, before packaging.

Usage: python tests/compact_data.py path/to/original/data path/to/output/data
The output directory must be separate. Keep the original exports for comparison.
Vendor prices are generated independently by build_native.py.
"""
import argparse
from pathlib import Path
import re

MARK = '-- Packed by tests/compact_data.py. Records remain independent Lua tables.\n'


def group(rows, pattern):
    """Reject unexpected syntax and duplicate keys before changing insertion order."""
    groups, seen = {}, set()
    for line in rows.splitlines():
        match = pattern.fullmatch(line)
        if not match or match[1] in seen:
            raise ValueError(line)
        seen.add(match[1])
        groups.setdefault(match.groups()[1:], []).append(match[1])
    if not groups:
        raise ValueError('Empty source table')
    return groups


def quests(source):
    head, rest = source.split('DFUI_QuestXPDB = {\n')
    rows, tail = rest.split('}\nDFUI_QuestXPNames = {')
    groups = group(rows, re.compile(r'\[(\d+)\]=\{(\d+),(\d+),(\d+)\},'))
    out = [head, MARK, 'local rewards={\n']
    for values, ids in groups.items():
        if len(ids) == 1:
            out.append('['+ids[0]+']={'+','.join(values)+'},\n')
    out.append("""}
local function add(xp,level,money,ids)
    for i=1,table.getn(ids) do rewards[ids[i]]={xp,level,money} end
end
""")
    for values, ids in groups.items():
        if len(ids) > 1:
            out.append('add('+','.join(values)+',{'+','.join(ids)+'})\n')
    return ''.join(out)+'DFUI_QuestXPDB = rewards\nDFUI_QuestXPNames = {'+tail


def plates(source):
    def spells(match):
        groups = group(match[1], re.compile(r"  \[('.*?')\]=\{t=(\d+),icon=('.*?')\},"))
        out = ['DFUI_Libs.spells={\n']
        for (ms, icon), names in groups.items():
            if len(names) == 1:
                out.append('  ['+names[0]+']=cast('+ms+','+icon+'),\n')
        out.append('}\n')
        for (ms, icon), names in groups.items():
            if len(names) > 1:
                out.append('batch('+ms+','+icon+',{'+','.join(names)+'})\n')
        return ''.join(out)
    header = 'local function loadLocale()'
    result, count = re.subn(r'DFUI_Libs.spells=\{\n(.*?)\}\n', spells, source, flags=re.S)
    if not count or result.count(header) != 1:
        raise ValueError('Unrecognized locale layout')
    return result.replace(header, MARK+"""local function cast(ms,icon) return {t=ms,icon=icon} end
local function batch(ms,icon,names)
    local spells=DFUI_Libs.spells
    for i=1,table.getn(names) do spells[names[i]]=cast(ms,icon) end
end
"""+header)


def talents(source):
    header = 'DFUI_TalentDescriptions = {'
    result, count = re.subn(r'^  \[(\d+)\] = \{ name = (".*?"), rank = (".*?"), desc = (".*") \},',
                            r'[\1]=talent(\2,\3,\4),', source, flags=re.M)
    if not count or count != source.count('] = { name = ') or result.count(header) != 1:
        raise ValueError('Unrecognized talent export')
    return result.replace(header, MARK+'local function talent(name,rank,desc) return {name=name,rank=rank,desc=desc} end\n'+header)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error('Use a separate output directory')
    args.output.mkdir(parents=True, exist_ok=True)
    for name, pack in [('questxp.lua', quests), ('plate_data.lua', plates), ('talents_desc.lua', talents)]:
        src = (args.source/name).read_text('utf8')
        if MARK in src:
            raise ValueError('Already packed: '+name)
        (args.output/name).write_bytes(pack(src).encode('utf8'))
