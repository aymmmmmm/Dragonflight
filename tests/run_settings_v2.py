"""Lua 5.0.3 offline checks in a disposable addon copy. No live client or WTF."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import argparse
import itertools
import shutil
import subprocess
import tempfile
import json
import csv
from run_help import snapshot, ROOT, SIZES, LANGS, FONTS


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    project = ROOT.parents[2]
    parser.add_argument('lua', nargs='?', type=Path, default=project / '_tmp/dfui-native-tests/lua50.exe')
    parser.add_argument('out', nargs='?', type=Path, default=project / 'outputs/DFUI-v2-offline')
    parser.add_argument('--matrix', action='store_true')
    parser.add_argument('--regression', action='store_true')
    args = parser.parse_args()
    lua = args.lua.resolve(strict=True)
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    failed = []
    root = Path(tempfile.mkdtemp(dir=out, prefix='isolated-v2-'))
    log = out / 'runs.jsonl'
    try:
        addon = root / 'Interface/AddOns/Dragonflight'
        digest = snapshot(addon)
        for name in ('Dragonflight-Fix.toc', 'core/fix.lua'):
            shutil.copyfile(ROOT / name, addon / name)
        counts = {}
        for manifest in ('Dragonflight.toc','Dragonflight-Fix.toc'):
            names = [name.strip().replace('\\', '/') for name in
                     (addon / manifest).read_text('utf-8-sig').splitlines()
                     if name.strip() and not name.startswith('#')]
            assert all((addon / name).is_file() for name in names)
            assert names.count('modules/gui/workspace_v2.lua') == 1
            for header, key in [('SavedVariables', 'DFUI_PlatesAccount'),
                                ('SavedVariablesPerCharacter', 'DFUI_PlatesCharacter')]:
                line = next(line for line in (addon / manifest).read_text('utf-8-sig').splitlines()
                            if line.startswith('## ' + header + ':'))
                assert key in [name.strip() for name in line.split(':', 1)[1].split(',')]
            counts[manifest] = len(names)
        (addon / 'docs').mkdir()
        shutil.copyfile(ROOT / 'docs/native-acceptance.md', addon / 'docs/native-acceptance.md')
        for src in (ROOT / 'tests').glob('*.lua'):
            shutil.copyfile(src, addon / 'tests' / src.name)
        cases = [('ui_settings_v2', lang, font, 'all')
                 for lang, font in (itertools.product(LANGS, FONTS) if args.matrix else [('zhCN', '1.0')])]
        cases.extend(('ui_extensions', lang, font, 'all')
                     for lang, font in (itertools.product(LANGS, FONTS) if args.matrix else [('zhCN', '1.0')]))
        cases.extend(('ui_v2_journey', lang, font, 'all')
                     for lang, font in (itertools.product(LANGS, FONTS) if args.matrix else [('zhCN', '1.0')]))
        if args.regression:
            cases.extend(('ui_extensions_reload','zhCN','1.0',missing) for missing in ('module','catalog','both'))
            cases.append(('ui_settings_v2','zhCN','1.0','all','fix'))
            cases.extend(('ui_settings_sequences','zhCN','1.0','all',toc) for toc in ('main','fix'))
            cases.extend(('ui_release_settings', lang, font, 'all', 'fix' if font == '1.5' else 'main')
                         for lang, font in (itertools.product(LANGS, FONTS) if args.matrix else [('zhCN', '1.0'), ('enUS', '1.5')]))
            cases.extend(('ui_v2_reload', 'zhCN', '1.0', 'all', toc) for toc in ('main', 'fix'))
            for lang in ('zhCN','enUS'):
                cases.extend([('plate_integration', lang, 'fixture'), ('plate_native', lang),
                              ('plate_native', lang, 'super'), ('plate_render', lang),
                              ('plate_combat', lang, 'retention'), ('plate_combat', lang, 'finisher'),
                              ('plate_combat', lang, 'judgement'), ('plate_combat', lang, 'logs')])
            cases.extend((test, 'zhCN', '1.0', 'all') for test in
                         ('ui_settings', 'ui_edit_modes', 'ui_roster', 'ui_interaction', 'native', 'ui_tiers', 'ui_delivery'))

            cases.extend((test, lang, font, 'all', toc)
                         for test in ('ui_delivery_guards','ui_task_paths','ui_view_modes')
                         for lang in LANGS for font, toc in (('0.7','main'),('1.5','fix')))
            cases.extend(('ui_combos', lang, '1.0', 'all') for lang in LANGS)
            cases.extend(('ui_plate_tiers', lang, '1.0', 'all') for lang in LANGS)
            cases.append(('ui_edit_panels','zhCN','1.0','all'))
            for test in ('ui_hud_parts','ui_hud_settings','ui_hud_migration','ui_hud_unified','ui_hud_loot','ui_tooltip_hud'):
                cases.extend((test,lang,font,'all') for lang,font in
                             (itertools.product(LANGS,FONTS) if args.matrix else [('zhCN','1.0')]))
            cases.extend(('ui_installer_cards', lang, '1.0', 'all') for lang in LANGS)
            cases.extend(('ui_home_search', lang, '1.0', 'all') for lang in LANGS)
            cases.extend(('ui_search_intents', lang, '1.0', 'all') for lang in LANGS)
            for name in ('ui_control_polish','ui_page_polish'):
                cases.extend((name, lang, '1.0', 'all') for lang in LANGS)
            cases.extend(('ui_setting_hints', lang, font, 'all')
                         for lang in LANGS for font in (FONTS if args.matrix else ('1.0',)))
            cases.extend(('ui_live_fixes', lang, font, 'all')
                         for lang in LANGS for font in (FONTS if args.matrix else ('1.0',)))
            cases.extend(('ui_global_look', lang, '1.0', 'all') for lang in LANGS)
            cases.append(('ui_layout','zhCN'))
            # Other feature suites may be present in the integrated workspace.
            for name in ('raid_indicators', 'ui_recipetracker'):
                if (addon / 'tests' / (name + '.lua')).is_file():
                    cases.append((name, 'zhCN'))
            for toc in counts:
                if (addon / 'tests/raid_settings.lua').is_file():
                    cases.append(('raid_settings', 'zhCN', '1.5', toc))
                if (addon / 'tests/raid_dragon.lua').is_file():
                    cases.append(('raid_dragon', 'zhCN', toc))

        def run_process(case):
            proc = subprocess.run([lua, 'tests/' + case[0] + '.lua', *case[1:]], cwd=addon,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=100)
            text = proc.stdout.decode('utf-8', errors='replace')
            ok = not proc.returncode and (case[0] != 'ui_settings_v2' or 'PASS V2' in text)
            if case[0] == 'ui_v2_reload':
                ok = ok and 'PASS reload' in text
            if case[0] == 'ui_live_fixes':
                ok = ok and 'PASS settings first visit, dialogs, 8 preview views' in text
            if case[0] == 'ui_v2_journey':
                ok = ok and 'PASS journey' in text and 'PASS V4.1 navigation, quick links, resize, restore, HUD bounds\t8' in text
                if case[1:3] == ('zhCN', '1.0'):
                    (out / 'journey.txt').write_text(text.replace('\r', ''), encoding='utf-8')
            return dict(case=case, ok=ok, output=text if not ok else text[-1600:])

        def run(case):
            if case[0] != 'ui_v2_reload':
                return run_process(case)
            steps = []
            for n in range(1, 6):
                result = run_process((*case, str(n)))
                steps.append(result['output'])
                if not result['ok']:
                    break
            return dict(case=case, ok=result['ok'], output=''.join(steps))

        with ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(run, cases))
        with log.open('a', encoding='utf-8') as f:
            f.write(json.dumps(dict(root=str(root), digest=digest, results=results, manifests=counts,
                                    sizes=SIZES, game='untested'), ensure_ascii=False) + '\n')
        if args.matrix:
            covered = set()
            with (out / 'matrix.csv').open('w', encoding='utf-8-sig', newline='') as f:
                writer = csv.writer(f)
                writer.writerow(['width','height','locale','font','ui_scale','frame_scale','effective_scale',
                                 'offline','game','digest'])
                for row in results[:len(LANGS)*len(FONTS)]:
                    for line in row['output'].splitlines():
                        fields = line.split('\t')
                        if len(fields)==7 and fields[0].isdigit():
                            covered.add(((int(fields[0]), int(fields[1])), fields[2], fields[3], float(fields[4])))
                            writer.writerow(fields + ['PASS' if row['ok'] else 'FAIL','待验',digest])
            expected = set(itertools.product(SIZES, LANGS, FONTS, (1.0, .8)))
            if covered != expected:
                raise ValueError(f'Matrix mismatch: {len(expected-covered)} missing, {len(covered-expected)} unexpected')
        failed = [r for r in results if not r['ok']]
        for result in failed[:4] or results[:1]:
            print(result['case'], result['output'][-850:])
        print(digest, counts, len(results), 'cases, failed', len(failed))
    finally:
        assert root.resolve().parent == out and not root.is_symlink()
        assert not any(p.is_symlink() or getattr(p, 'is_junction', lambda: False)() or
                       p.name in {'.git', 'WTF'} for p in root.rglob('*'))
        shutil.rmtree(root)
        print(root, 'removed:', not root.exists())
    if failed:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
