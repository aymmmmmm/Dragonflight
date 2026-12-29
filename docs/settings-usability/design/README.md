# 配置界面减负设计稿

**2026-12-30 更新**　安装向导首页优先看[第三稿与截图](wizard-v3/README.md)、[离线交互稿](wizard-v3/index.html)和[说明收纳清单](wizard-v3/checklist.html)。本稿为设计提案，尚未接入插件。原第 04 屏保留作历史对照。

## 原版 11 屏

DFUI 设置界面减负的设计稿源文件，共 11 屏。在线画布：https://claude.ai/artifact/BUWLJgv1xuZWhgkb35AUwe

| 屏 | 文件 | 内容 |
|---|---|---|
| 01 | Main | 首页：方案与常用 |
| 02 | Page | 对象页：玩家头像 |
| 03 | Edit | 编辑模式：就地配置 |
| 04 | Preset | 首次进入：选方案 |
| 05 | Search | 搜索：直接改 |
| 06 | Triage | 分流示例：玩家头像 43 项 |
| 07 | Overview | 全量分流汇总 |
| 08 | Combo | 组合控件 |
| 09 | Plates | 姓名板页 |
| 10 | Text | 文字与缩放 |
| 11 | Frames | 编辑模式各框体面板 |

## 目录

- `preview/`：每屏一个可直接用浏览器打开的页面，贴图在 `preview/_blob/`（取自插件 `media/tex/gui`）。
- `project/`：画布工程，`canvas.json` 是画板布局，`*.dc.html` 是各屏。
- `src/`：各屏正文；`build.py <屏名…>` 以 `project/Main.dc.html` 为外壳生成对应的 `project/*.dc.html`。
- `gen_common.py`、`gen1.py`、`gen2.py`：生成 08–11 四屏正文的脚本。
- `triage.py`：生成逐键分流表的脚本，产物是上级目录的 `分流表.csv`。

## 说明

- 设计稿是示意，数值和文案以实现时的预设数据和实机效果为准。
- 窗口外框、头像和姓名板预览是 CSS 示意，不是游戏截图。
- 未在游戏内验证 1 物理像素对齐。
