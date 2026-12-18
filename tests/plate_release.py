"""Release-only scenarios using the same isolated settings and world mocks as run_native."""
from pathlib import Path
import subprocess
import tempfile


def check_release(lua, addon, langs):
    tests = Path(__file__).resolve().parent

    def run(src, lang, *args):
        script.write_bytes(src.encode('utf8'))
        test = subprocess.run([lua, script, lang, *args], cwd=addon, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT)
        output = test.stdout.decode('utf8', 'replace')
        if test.returncode:
            raise RuntimeError(output)
        return output.splitlines()

    # Stop before unrelated UI audits and bring up the actual delayed settings panel.
    ui = (addon/'tests/ui_settings.lua').read_text('utf8')
    setup = ui[:ui.index('local function auditSettings()')]
    setup += ui[ui.index('-- Open search before the delayed'):ui.index('-- Identify all four controls')]
    scenes = setup + (tests/'plate_scene_matrix.lua').read_text('utf8')
    native = (addon/'tests/plate_native.lua').read_text('utf8')
    restore = '    D.Snapshot=snapshot'
    assert native.count(restore) == 1
    crowd = native[:native.index(restore)] + (tests/'plate_crowd.lua').read_text('utf8') + '\nend\n'
    with tempfile.TemporaryDirectory(prefix='dfui-plate-cases-') as tmp:
        script = Path(tmp)/'release.lua'
        for lang in langs:
            rows = [s.split()[1:] for s in run(scenes, lang) if s.startswith('SCENE')]
            assert len(rows) == len({tuple(row[:5]) for row in rows}) == 180
            assert all(row[0] == lang for row in rows)
            print('PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals', lang)
        for lang in ('zhCN', 'enUS'):
            lines = run(crowd, lang, 'super')
            assert lines[-1].startswith('PASS: 40 identical names'), lines[-1:]
            print(lines[-1])
