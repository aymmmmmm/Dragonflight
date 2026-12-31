"""Exercise the runtime consumers using a Lua 5.0 test-only read proxy."""
import re
import subprocess


def trace_plates(addon, lua):
    catalog = (addon/'data/plate_settings.lua').read_text('utf8')
    fields = re.findall(r'^field\((\d+),\d+,"([^"]+)","(?:Cooldowns\.)?([^"]+)"', catalog, re.M)
    colors = re.findall(r'^field\(\d+,\d+,"[^"]+","([^"]+)",\{', catalog, re.M)
    assert len(colors) == 13 and len(fields) == 107
    required = {key for _, _, key in fields} | {key+'Alpha' for key in colors}
    required.update(['useSharedTimers', 'rightAttack', 'plateLayout', 'enabled', 'classColor', 'matchScale', 'renderMode'])
    required.update(['importantCasts', 'prioritizeDebuffs', 'debuffSpacing', 'friendlyNameOnly', 'nameOnlyThrough', 'attackMarker','controlMarker'])
    seen = {}
    for name in ('plate_combat', 'plate_render', 'plate_native', 'native', 'ui_settings'):
        result = subprocess.run([lua, 'tests/'+name+'.lua', 'zhCN', 'trace'], cwd=addon,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        output = result.stdout.decode('utf8', errors='replace')
        if result.returncode or 'PASS' not in output:
            raise RuntimeError(output)
        for line in output.splitlines():
            if line.startswith('PLATE_READ '):
                _, key, file, number = line.split()
                seen.setdefault(key, (name, file, number))
    assert not required - seen.keys(), sorted(required - seen.keys())
    print('PASS: runtime reads for 107 imported settings, 9 extensions, 13 alpha channels and 4 main controls')
    return fields, seen
