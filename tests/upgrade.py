"""Exercise the actual Windows migration script in disposable synthetic game roots."""
from pathlib import Path
import shutil, subprocess, tempfile

source = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='dfui-upgrade-test-') as tmp:
    print(tmp, flush=True)
    root = Path(tmp)/'game [test]'
    addon = root/'Interface/AddOns/Dragonflight'
    addon.mkdir(parents=True)
    (root/'WoW.exe').touch()
    (addon/'Dragonflight.toc').touch()
    script = addon/'Upgrade.ps1'
    shutil.copyfile(source/script.name, script)
    def run(path=script, *args, fail=False):
        # The real client may be running elsewhere. Mock only the process list.
        command = "function Get-Process { return }; & '" + str(path).replace("'","''") + "' " + ' '.join(args)
        result = subprocess.run(['powershell.exe','-NoProfile','-Command',command])
        assert (result.returncode != 0) == fail
    def save(directory, name, text):
        p = root/'WTF/Account'/directory/'SavedVariables'/name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(text.encode('utf8'))
        return p
    old = 'Dragonflight-Fix.lua'
    new = 'Dragonflight.lua'
    run()
    a = save('A',old,'DFUI_PROFILES = {["Main"]={Chat={enabled=false}}}')
    b = save("A/C'Thun/One",old,'DFUI_CUR_PROFILE = {One="Main"}')
    c = save('A/Realm/Two',old,'DFUI_FRAMEPOS = {Frame={ox=15}}')
    x = save('B',new,'DFUI_PROFILES = {Default={}}')
    y = save('B',old,'DFUI_PROFILES = {Legacy={}}')
    z = save('B/Realm/Two',old,'DFUI_CUR_PROFILE = {Two="Legacy"}')
    bak = save('B',new+'.bak','previous')
    other = save('A','Other.lua','unrelated')
    original = {f:f.read_bytes() for f in (a,b,c,x,y,z,bak,other)}
    bad = save('C',old,'invalid')
    run(script, fail=True)
    assert not a.with_name(new).exists()
    bad.write_bytes(a.read_bytes())
    legacy = addon.parent/'Dragonflight-Fix/Dragonflight-Fix.toc'
    legacy.parent.mkdir()
    legacy.touch()
    run(script, fail=True)
    legacy.unlink()
    run()
    backup, = root.glob('DFUI-backup-*')
    assert (backup/'Restore.cmd').exists()
    for f in (a,b,c,bad):
        assert f.read_bytes()==f.with_name(new).read_bytes()
    assert not z.with_name(new).exists()
    assert all(f.read_bytes()==data for f,data in original.items())
    a.with_name(new).write_bytes(b'edited')
    x.write_bytes(b'newer')
    bak.write_bytes(b'changed')
    run()
    assert a.with_name(new).read_bytes()==b'edited' and x.read_bytes()==b'newer'
    archived = backup/x.relative_to(root)
    archived.write_bytes(b'broken')
    run(backup/'Upgrade.ps1','-Restore', fail=True)
    assert x.read_bytes()==b'newer' and a.with_name(new).read_bytes()==b'edited'
    archived.write_bytes(original[x])
    run(backup/'Upgrade.ps1','-Restore')
    assert all(f.read_bytes()==data for f,data in original.items())
    assert all(not f.with_name(new).exists() for f in (a,b,c,bad))
    safety, = root.glob('DFUI-before-restore-*')
    assert (safety/a.with_name(new).relative_to(root)).read_bytes()==b'edited'
    # Inject a publish conflict after the account file, before character files.
    c.with_name(new).mkdir()
    run(script,fail=True)
    assert not a.with_name(new).exists() and not b.with_name(new).exists()
    assert all(f.read_bytes()==data for f,data in original.items())
assert not Path(tmp).exists()
print('PASS Windows migration, conflicts, repeat, rollback, cleanup')
