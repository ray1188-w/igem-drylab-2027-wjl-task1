# AI 使用说明

## 使用的环境与模型

| 项目 | 内容 |
|---|---|
| AI 工具 | WorkBuddy 桌面客户端（Agent 模式，可直接读写本地文件、执行命令） |
| 模型 | **DeepSeek-V4.1-Flash** |
| 操作系统 | Windows 11，x64 |
| 运行环境 | Miniconda（`D:\miniconda`），conda 环境 `docking`，Python 3.11.18 |
| 关键工具版本 | PyMOL 3.1.0 / Open Babel 3.2.1 / AutoDock Vina 1.2.7 |

---

## 哪些部分由 AI 生成

| 部分 | AI 参与程度 | 说明 |
|---|---|---|
| `prep/prepare.py`、`prep/make_vina_config.py` | **AI 生成**（本人逐行核对） | 按 PDB 定宽列号切分；本人用 `wc -l`、原子计数、去重残基名核对了输出（1629 + 72 = 1701） |
| `pymol/00~03.pml` | **AI 生成初稿**，本人调试与调整 | 配色、镜头、标签密度由本人依据实际渲染效果反复修改 |
| 对接参数（盒中心、边长、exhaustiveness） | AI 计算，本人核对 | 盒中心由晶体配体坐标实算，本人核对了跨度 1.9×4.0×4.5 Å 与 22 Å 的推导 |
| `README.md` 三问回答 | **本人撰写**，AI 润色 | 结论与数字来自本人实际运行 |
| `AI_USAGE.md` | 本人撰写 | — |
| 故障排查（Vina 的 `log` 键、PyMOL 的 `state` 与行内注释） | 本人发现，AI 协助定位 | 见下节"踩过的坑" |

**没有 AI 参与的部分**：所有命令的实际执行、所有数字的产生、对结果的判断（例如是否接受 1.13 Å）。

---

## 最有效的 prompt

### 1. 让它先算，不要说"大概"

> "往下翻 `docking/ligand.pdb`，把 BEN 每一行的第 31–38 / 39–46 / 47–54 列读出来，
> 算出 x、y、z 的最小值和最大值，再给出几何中心和最长跨度。不要估，给数字。"

效果：直接得到 `span 1.9 × 4.0 × 4.5 Å`、`centre (-1.856, 14.366, 16.748)`，
这两个值后面全部要用（定盒子、判 RMSD 量级），而且可以复核。

### 2. 要求给出"如何验证"，而不只是"怎么做"

> "给出计算 RMSD 的 PyMOL 命令，并说明我怎样能确认这个数字是对的。"

效果：拿到了 `rms_cur` 而不是 `align` 的理由，以及"用第二条独立路径复核"的方法——
后者正是发现 2.49 Å 是假结果的关键。

### 3. 让它解释报错，而不是绕过报错

> "`hide cartoon, pocket   # sticks only` 报 `too many positional arguments for hide`。
> 这是语法问题还是对象问题？把 PyMOL 解析这一行的过程讲清楚。"

效果：明白 PyMOL 的 `#` 注释只在一行开头有效，行内注释会被当参数——而不是简单地
"把注释删了能跑就行"。

---

## 踩过的坑

| # | 现象 | 根因 | 解决 |
|---|---|---|---|
| 1 | `conda activate docking` 退出码 1 | 环境还没建；且 conda 26.x 要求先接受官方源 ToS，`-y` 无法弹窗 | 加 `--override-channels -c conda-forge`，完全绕开官方源 |
| 2 | AutoDock Vina 在 conda 上装不到 | 官方只发布了 linux / mac 包，无 Windows 版 | 从 GitHub Releases 取 `vina_1.2.7_win.exe`（仓库已迁至 forlilab），放入环境 `Scripts\` |
| 3 | 双击 `.pdb` 打不开 | Windows 未给该扩展名关联程序 | 用 VS Code 打开；读图前先关掉自动换行，否则定宽列号会错位 |
| 4 | `receptor.pdbqt` 只有 1629 个原子、无 `HD` 类型 | obabel 漏了 `-h`，晶体结构本身不含氢 | 加 `-h --partialcharge gasteiger`，受体变 1999 原子（370 个极性氢） |
| 5 | vina 打印一大段帮助文本就退出 | `config.txt` 里写了 `log = poses/vina.log`，1.2.7 不认这个键 | 删掉，用 `> poses/vina.log 2>&1` 重定向 |
| 6 | **RMSD 报 2.49 Å（"失败"）** | `create predicted, vina_raw and state 1` 没生效，9 个构象全被复制成 9 个状态，`rms_cur` 取平均 | 改 `create predicted, vina_raw, 1, 1`；并用 Python 独立复算交叉验证 |
| 7 | 图上标签报 `Label-Error: failed to compile expression` | PyMOL 的 label 参数按 Python 表达式编译 | 用 `repr()` 把文本包成字符串字面量 |
| 8 | `hide ...` 报参数过多 | 命令行尾写了 `#` 注释 | 注释单独占一行 |
| 9 | 出图后配体被表面遮住、整体发白 | 全身 78% 透明表面把 9 原子配体埋掉 | 只给口袋残基（5 Å 内）加表面，蛋白本体用双色卡通 |

---

## 一次判断失误的记录（保留，供面试说明）

第 6 条坑出现时，第一反应是"3PTB 这么简单都复现不了，可能是质子化状态不对"，
准备按"失败"提交并分析原因。真正的问题不在化学，在脚本的一行语法。
教训：**对接和可视化里大多数"结果不对"是工具链的静默失效，不是科学结论。**
现在遇到异常数字，我会先做三件事：
(1) 打印对象的 `count_states` / `count_atoms` 等元信息；
(2) 用另一条独立路径复算同一个量；
(3) 只有在两者一致之后，才把它当成科学结论去解释。
