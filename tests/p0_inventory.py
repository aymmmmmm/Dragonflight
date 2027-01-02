"""Cross-check the reviewed dependency table against both manifests and boot traces."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
from urllib.parse import quote

ROOT = Path(__file__).resolve().parents[1]
TOCS = ("Dragonflight.toc", "Dragonflight-Fix.toc")
MODULE = re.compile(r"""DFUI:NewMod\(\s*["']([\w-]+)["']\s*,\s*(\d+)""")
FEATURE = re.compile(r'DFUI\.Assist:register\(\s*\{\s*key\s*=\s*"(\w+)"')
LINK = re.compile(r"\]\(\.\./([^\)]+\.(?:lua|xml))\)")
# These are source positions, not a count of active hooks. Loops, aliases and
# optional handlers must be interpreted alongside the corresponding traces.
RULES = {
    "事件": r"""(?::|\.)RegisterEvent\s*\(\s*["']([A-Z0-9_]+)["']""",
    "动态注册": r"""(?::|\.)(RegisterEvent)\s*\(\s*[\w_]""",
    "退订": r"[:.](Unregister(?:All)?Events?)\(",
    "生命周期": r"\b(Login|Listen|Register|AfterLogin|OnProfileChanged|OnSettingChanged)\(",
    "钩子": r"""\b(?:hooksecurefunc|After|Before|HookScript)\s*\(\s*(?:[\w\.\[\]]+\s*,\s*)?["']([\w.]+)["']""",
    "钩子调用": r"\b(hooksecurefunc|HookScript|Before|After)\s*\(",
    "脚本": r"""\bSetScript\s*\(\s*["'](\w+)["']""",
    "逐帧": r"""\b([Oo]nUpdate)\b""",
    "输入": r"\b(EnableMouse(?:Wheel)?|RegisterForClicks|RegisterForDrag|SetBinding\w*|SaveBindings)\s*\(",
    "通信": r"\b(SendAddonMessage|SendChatMessage|CHAT_MSG_ADDON|RegisterAddonMessagePrefix)\b",
    "全局写入候选": r"""(?:\b_G\.|\b_G\[\s*["'])(\w+)(?:["']\])?\s*=(?!=)|^\s*(SLASH_\w+|BINDING_\w+)\s*=""",
    "全局索引": r"\b(setglobal)\s*\(|\b(_G)\[[^\n=]+?\]\s*=(?!=)",
    "命令": r"""\bRegisterCommand\(\s*["']([^"']+)["']|\bSlashCmdList(?:\.|\[\s*["'])(\w+)""",
    "默认与回调": r"\b(NewDefaults|NewCallbacks|TriggerCallback|TriggerAllCallbacks)\s*\(",
    "配置读取": r"\b(GetTempDB|GetProfile|tempDB|GetDB|GetOption|IsEnabled|Option|GetConfig)\b",
    "配置写入": r"\b(SetTempDB(?:NoCallback)?|SaveTempDB|LoadProfile|SetEnabled|Write|SetOption|SetConfig)\s*\(",
    "直接写入候选": r"""\b(db|tempDB|cfg|config|profile|owner)(?:\.[\w]+|\[[^]\n]+\])+\s*=(?!=)""",
    "公共能力": r"\b(?:DFUI_Libs|DFUI)\.(\w+)",
    "库": r"\b(lib(?:guid|events|absorb|cast|debuff|nameplate|spell|health|predict|unitscan|tipscan))\b",
    "外部探测": r"\b(pfQuest\w*|pfUI|ShaguPlates|ShaguTweaks|Clique|NotGrid|Bagshui|TWThreat|SuperWoW|SUPERWOW_VERSION|SpellInfo|UnitGUID|Nampower|HealComm\w*|AceLibrary|AIO|Outfitter\w*|ChatMOD|OmniCC|MobHealth\w*)\b",
}
RULES = {k: re.compile(v) for k, v in RULES.items()}


def read(path):
    return path.read_text(encoding="utf-8-sig")


def manifest():
    order, saved = {}, set()
    for toc in TOCS:
        paths = []
        for line in read(ROOT / toc).splitlines():
            if line.startswith("## SavedVariables"):
                saved.update(line.split(":", 1)[1].replace(",", " ").split())
            if line.strip() and not line.lstrip().startswith("#"):
                paths.append(line.strip().replace("\\", "/"))
        if not paths or len(set(paths)) != len(paths) or not all(p.endswith(".lua") for p in paths):
            raise ValueError(f"Invalid entries in {toc}")
        # Bindings are part of the inventory but use the client's binding loader.
        order[toc] = paths + ["Bindings.xml"]
    if [p for p in order[TOCS[1]] if p != "core/fix.lua"] != order[TOCS[0]]:
        raise ValueError("Unexpected manifest difference")
    return order, sorted(saved)


def reviewed():
    owners, modules = {}, {}
    for line in read(ROOT / "docs/p0-modules.md").splitlines():
        if not line.startswith("|"):
            continue
        cells = [s.strip() for s in line.split("|")[1:-1]]
        for path in LINK.findall(line):
            key = cells[0]
            if path in owners:
                raise ValueError(f"Duplicate source mapping for {path}")
            owners[path] = key
            if len(cells) == 5:
                if key in modules:
                    raise ValueError(f"Duplicate module {key}")
                modules[key] = dict(path=path, priority=int(cells[2]), dependencies=cells[3], risks=cells[4])
    return owners, modules


def scan(source, saved):
    hits = {}
    # Do not report examples in commented-out Lua as active calls.
    code = re.sub(r"--\[\[.*?\]\]", lambda m: "\n" * m[0].count("\n"), source, flags=re.S)
    for line, text in enumerate(code.splitlines(), 1):
        text = text.split("--", 1)[0]
        if not text.strip():
            continue
        for label, pattern in RULES.items():
            for match in pattern.finditer(text):
                tag = next(x for x in match.groups() if x)
                hits.setdefault(label, {}).setdefault(tag, set()).add(line)
        for group in re.findall(r"\bRegisterCommand\(\s*\{([^}]*)\}", text):
            for alias in re.findall(r"""["'](/[^"']+)["']""", group):
                hits.setdefault("命令", {}).setdefault(alias, set()).add(line)
        for variable in re.findall(r"\bDFUI_\w+\b", text):
            if variable in saved:
                hits.setdefault("存档引用", {}).setdefault(variable, set()).add(line)
                if re.search(rf"\b{variable}(?:\.\w+|\[[^]]+\])*\s*=(?!=)", text):
                    hits.setdefault("存档写入候选", {}).setdefault(variable, set()).add(line)
    return {label: {key: sorted(lines) for key, lines in data.items()} for label, data in hits.items()}


def same(expected, actual, label):
    if expected != actual:
        raise ValueError(f"{label}: missing {sorted(expected-actual)}, extra {sorted(actual-expected)}")


def load_trace(path):
    frames, features, globals_ = {}, {}, {}
    lines = read(path).splitlines()
    if not lines or not lines[-1].startswith("PASS: profile startup"):
        raise ValueError(f"Missing completed boot trace in {path}")
    for line in lines:
        cells = line.split("\t")
        if cells[0] == "AFTER":
            frames[cells[1]] = {k: int(n) for k, n in (v.split("=") for v in cells[2].split())}
        elif cells[0] == "FEATURE":
            features[cells[1]] = dict(events=cells[2].split(), methods=cells[3].split())
        elif cells[0] == "GLOBAL":
            globals_[cells[1]] = cells[2:]
    return dict(frames=frames, features=features, globals=globals_)


def build(logs):
    order, saved = manifest()
    owners, modules = reviewed()
    files, features, traces = {}, {}, {}
    same(set(order[TOCS[1]]), set(owners), "file mapping")
    for path in order[TOCS[1]]:
        f = ROOT / path
        source = read(f)
        files[path] = dict(owner=owners[path], sha256=hashlib.sha256(f.read_bytes()).hexdigest(),
                           hits=scan(source, saved))
        for m in MODULE.finditer(source):
            meta = modules[m[1]]
            if meta["path"] != path or meta["priority"] != int(m[2]) or "line" in meta:
                raise ValueError(f"Review registration for {m[1]} in {path}")
            meta["line"] = source.count("\n", 0, m.start()) + 1
        for m in FEATURE.finditer(source):
            if m[1] in features:
                raise ValueError("Duplicate Assist feature " + m[1])
            features[m[1]] = dict(path=path, line=source.count("\n", 0, m.start()) + 1)
    same(set(modules), {k for k, v in modules.items() if "line" in v}, "registration")
    players = [k for k in modules if not k.lower().startswith("gui-")]
    if (len(modules), len(players), len(features)) != (75, 65, 28):
        raise ValueError("Review changed module or feature count")
    if logs:
        # Keep the machine-readable event and hook deltas for both TOCs.
        for toc in TOCS:
            for mode, names in (("all", ["-"]), ("off", ["-"]), ("only", players), ("except", players)):
                for key in names:
                    name = f"p0_boot-zhCN-{mode}-{key}-{toc}"
                    traces[name] = load_trace(logs / (name + ".log"))
            active = traces[f"p0_boot-zhCN-all---{toc}"]["features"]
            same(set(features), set(active), "Assist feature list")
            for key in features:
                if "methods" in features[key] and any(features[key][item] != v for item, v in active[key].items()):
                    raise ValueError("Inconsistent Assist declaration " + key)
                features[key].update(active[key])
    return dict(order=order, saved=saved, modules=modules, features=features, files=files, traces=traces)


def render(data, target, out, logs):
    def link(folder, name, label=None, line=None):
        f = folder / name
        try:
            url = quote(Path(os.path.relpath(f, out)).as_posix())
        except ValueError:
            url = f.as_uri()
        return f"[{label or name}]({url}" + (f"#L{line}" if line else "") + ")"

    def tags(name, *kinds):
        fields = data["files"][name]["hits"]
        parts = []
        for k in kinds:
            found = fields.get(k, {})
            if not found:
                continue
            labels = [link(target, name, n + (f"×{len(found[n])}" if len(found[n]) > 1 else ""), found[n][0])
                      for n in sorted(found)]
            parts.append(k + " " + "、".join(labels))
        return "<br>".join(parts) or "—"

    def trace(mode, key="-"):
        name = f"p0_boot-zhCN-{mode}-{key}-{TOCS[0]}"
        return data["traces"][name], link(logs, name + ".log", mode)

    def stats(t, k):
        row = t["frames"].get(k, {})
        fields = ("frames", "update", "mouse")
        counters = [str(row.get(n, 0)) for n in fields]
        events = [name + (f"×{count}" if count > 1 else "") for name, count in row.items() if name not in fields]
        return " / ".join(counters) + ("<br>" + "、".join(sorted(events)) if events else "")

    lines = ["# DFUI 源码与启动记录", "",
             "本表来自同一份 Lua 5.0.3 离线副本。文件指纹、每个命中的完整行号与两份清单的观测明细见 [inventory.json](inventory.json)。",
             "模块关系和复核点由人工维护在 " + link(target, "docs/p0-modules.md", "依赖表") + "。点击各项可跳转到对应源码。",
             "", "## 模块入口", "",
             "全开、单开、单关指 65 个玩家模块，设置入口一直可用。关模块按重载后的新进程验收。"]
    if logs:
        full, active = trace("all")
        off, disabled = trace("off")
        lines.extend([
            f"下表摘录 zhCN 主清单。{active} 与 {disabled} 分别记录全开与全关。数字依次为创建对象、可见 OnUpdate、可见且显式开启鼠标的对象数。末尾列出持有的事件。",
            "按创建时的执行来源归属。延迟初始化、原生对象上的包装、隐藏控件和共享库须对照下方文件表与 GLOBAL 记录。鼠标统计不能代替实际点击命中。", ""])
    else:
        lines.extend(["此次未选择启动测试，动态观测留空。", ""])
    lines += ["| 模块与顺序 | 依赖与联动 | 全开 | 单开与单关 | 复核点 |", "|---|---|---|---|---|"]
    for key, info in data["modules"].items():
        entry = link(target, info["path"], key, info["line"])
        modes = "—"
        if logs and not key.lower().startswith("gui-"):
            one, a = trace("only", key)
            rest, b = trace("except", key)
            modes = f'{a} {stats(one, key)}<br>{b} {stats(rest, key)}'
        current = stats(full, key) if logs else "—"
        lines.append(f'| {entry} · {info["priority"]} | {info["dependencies"]} | {current} | {modes} | {info["risks"]} |')
    if logs:
        lines += ["", "## 公共对象", "",
                  "包含在文件顶层、公共层或测试原生环境中创建的对象。事件经由代理框体分发时，观察数归代理所有。",
                  "", "| 创建来源 | 全开 | 全关 |", "|---|---|---|"]
        for key in sorted((full["frames"].keys() | off["frames"].keys()) - data["modules"].keys()):
            label = link(target, key) if key in data["files"] else key
            lines.append(f"| {label} | {stats(full, key)} | {stats(off, key)} |")
        lines += ["", "## 全局变化", "",
                  "仅统计回放环境里出现的非框体变量变化。added 也可能是原生桩未定义该接口。event 与 arg1 是驱动模拟的原生事件参数。",
                  "", "| 变量 | 全开 | 全关 |", "|---|---|---|"]
        for k in sorted(full["globals"].keys() | off["globals"].keys()):
            a = " ".join(full["globals"].get(k, [])) or "—"
            b = " ".join(off["globals"].get(k, [])) or "—"
            lines.append(f"| {k} | {a} | {b} |")
    lines += ["", "## Assist 子功能", "",
              "声明事件和方法取自运行时注册表。是否启用还受 Assist.enabled、masterOn 和子项控制。独立驱动和共享观察另见文件表。", "",
              "| 配置键 | 文件 | 声明事件 | 方法 |", "|---|---|---|---|"]
    for k, info in data["features"].items():
        file = link(target, info["path"], line=info["line"])
        events = "、".join(info.get("events", [])) or "—"
        actions = "、".join(info.get("methods", [])) or "—"
        lines.append(f"| {k} | {file} | {events} | {actions} |")
    lines += ["", "## 逐文件复核", "",
              "按 Fix 清单加载顺序。仅 core/fix.lua 为 Fix 专有。下列源码匹配用于定位，次数为源代码行数。箭头、局部别名、循环构造的名称、注释和字符串可能造成漏计或多计，空栏不能证明未执行。配置写入候选还需沿局部引用追踪。",
              "运行时事件见上表及每组原始日志。存档引用来自 TOC 声明。", "",
              "| 源码与归属 | 事件与生命周期 | 包装与全局 | 刷新、输入与通信 | 配置读写 | 公共能力与外部探测 |",
              "|---|---|---|---|---|---|"]
    for name, info in data["files"].items():
        row = [
            link(target, name) + "<br>" + info["owner"],
            tags(name, "事件", "动态注册", "退订", "生命周期"),
            tags(name, "钩子", "钩子调用", "全局写入候选", "全局索引", "命令"),
            tags(name, "脚本", "逐帧", "输入", "通信"),
            tags(name, "默认与回调", "配置读取", "配置写入", "直接写入候选", "存档引用", "存档写入候选"),
            tags(name, "公共能力", "库", "外部探测"),
        ]
        lines.append("| " + " | ".join(row) + " |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--logs", type=Path)
    parser.add_argument("--link-root", type=Path, default=ROOT)
    args = parser.parse_args()
    data = build(args.logs)
    doc = render(data, args.link_root.resolve(), args.out.resolve(), args.logs)
    args.out.mkdir(parents=True, exist_ok=True)
    for name, content in (("inventory.json", json.dumps(data, ensure_ascii=False, indent=2)),
                          ("inventory.md", doc)):
        with (args.out / name).open("x", encoding="utf-8", newline="\n") as file:
            file.write(content)
    print("PASS inventory", len(data["files"]), "files,", len(data["modules"]), "registrations,",
          len(data["features"]), "Assist features,", len(data["traces"]), "profiles")


if __name__ == "__main__":
    main()
