# igem-drylab-2027-<拼音名>-task1

对牛胰蛋白酶（PDB **3PTB**）的苯甲脒（**BEN**）配体做重新对接（re-docking），检验 AutoDock Vina
能否复现晶体结构中的实验结合构象，并用 PyMOL 输出三张发表级插图。

---

## 结果一览

| 项目 | 结果 |
|---|---|
| 体系 | 3PTB，牛胰蛋白酶 / 配体 BEN（benzamidine） |
| 预处理后受体 | **1629 个重原子**（原始 1701 原子，去除 62 个水 + 1 个 Ca²⁺） |
| 配体 | 9 个重原子（+3 个极性氢） |
| 对接盒 | 边长 22 Å 的立方体，中心 `(-1.856, 14.366, 16.748)` = 晶体配体的几何中心 |
| exhaustiveness / seed | 32 / 42（固定 seed，结果可复现） |
| 最优打分 | **−6.203 kcal/mol** |
| **RMSD（重原子、按原子名配对、不平移不旋转）** | **1.13 Å** |
| 结论 | **成功复现**（< 2 Å 惯例） |
| 若允许脒基两个等价氮互换 | 0.36 Å |

---

## 环境

```
conda env create -f environment.yml
conda activate igem-drylab-2027
```

需要 PyMOL 3.1.0、Open Babel 3.2.1、AutoDock Vina 1.2.7 三个免费工具，普通笔记本即可，无需 GPU。

---

## 复现步骤

所有命令都在仓库根目录下执行。

### 1. 下载结构

```bash
curl -L -o prep/raw/3PTB.pdb https://files.rcsb.org/download/3PTB.pdb
```

### 2. 拆成受体与配体，并去除水与钙离子

```bash
python prep/prepare.py prep/raw/3PTB.pdb
```

输出 `docking/receptor.pdb`（1629 原子）与 `docking/ligand.pdb`（9 原子，残基名 BEN）。
脚本按列号切 PDB（第 18–20 列残基名、第 22 列链标识），不依赖任何字符串匹配。

### 3. 转成 Vina 的 pdbqt（补氢 + Gasteiger 电荷 + 原子类型）

```bash
obabel docking/receptor.pdb -O docking/receptor.pdbqt -xr -h --partialcharge gasteiger
obabel docking/ligand.pdb   -O docking/ligand.pdbqt     -h --partialcharge gasteiger
```

- `-xr`：受体作为刚性受体（Vina 不移动它）
- `-h`：**必须加**。不加的话晶体结构里的氢原子一个都没有，N/O 无法被正确判为
  氢键供体/受体，打分就是错的。加完后受体从 1629 原子变成 1999 原子（370 个极性氢）

检查：`receptor.pdbqt` 里应出现 `HD`（氢键供体氢）、`NA`/`OA` 等类型。

### 4. 生成对接盒

```bash
python prep/make_vina_config.py docking/ligand.pdb
```

盒子中心取晶体配体的几何中心，边长 = 配体最长跨度 + 两侧各 8 Å，落在 [22, 26] Å。
3PTB 的 BEN 跨度 1.9 × 4.0 × 4.5 Å，故边长 22 Å。

### 5. 对接

```bash
cd docking
vina --config config.txt > poses/vina.log 2>&1
cd ..
```

> **注意**：Vina 1.2.7 的配置解析器**不认 `log` 键**（写了会静默打印帮助文本并退出），
> 所以日志用 shell 重定向写，不要写进 `config.txt`。

### 6. 计算 RMSD

```bash
pymol -cq pymol/02_superposition.pml
cat figures/rmsd.txt
```

RMSD 的定义：Vina 排名第一的构象与晶体构象**在原始坐标系中直接比较**
（`rms_cur`，不叠加、不平移、不旋转）。受体全程没有移动，两个配体本来就共享同一坐标系，
用 `align` 会把误差"吃掉"，得到偏小且无意义的数字。

### 7. 出图

```bash
pymol -cq pymol/01_overview.pml
pymol -cq pymol/02_superposition.pml
pymol -cq pymol/03_pocket.pml
```

`pymol/00_style.pml` 被三个脚本共同引用，统一配色与光照。所有渲染均为 ray tracing，
2000 × 1500 px，白色背景。

> **注意**：PyMOL 不接受行内 `#` 注释。`hide cartoon, pocket   # 说明` 这种写法会把注释
> 当成参数传给命令，报 `too many positional arguments`。注释必须单独占一行。

---

## 三问回答

### Q1. 用三到五句话说明重新对接实际在验证什么

重新对接检验的是"**从晶体结构中取出配体、再用程序把它放回去，能不能放回原来的位置**"。
晶体结构给出的是实验测定的真实结合构象，相当于一份标准答案；把配体取出来、清掉它留下的位置信息，
让对接程序在一片空白中重新搜索，就能检验这套流程（预处理、质子化、盒子、打分函数）在这个体系上是否可靠。
它同时验证两件事：软件流程没有出错，以及打分函数对这个配体的偏好与实验一致。
如果连已知答案都复现不出来，那么用它去预测未知配体的结合模式就不可信。
这也是为什么 RMSD < 2 Å 被当作领域内公认的流程可用性判据。

### Q2. RMSD 是多少？是否成功复现？

**RMSD = 1.13 Å，按 2 Å 惯例属于成功复现。**

这个数字是重原子、按原子名一一配对、在原始晶体坐标系中直接比较（`rms_cur`）得到的。
9 个重原子里，苯环 6 个碳和脒基碳全部在 **0.2–0.5 Å** 以内，说明环的位置和取向几乎完全吻合。

唯一的偏差来自脒基的两个氮：N1 和 N2 各偏了约 2.3 Å，且方向相反——这是脒基绕
C1–C 轴 **180° 翻转**造成的。由于苯甲脒的脒基是对称的（−C(=NH)NH₂ 两个氮化学等价），
翻转前后其实是同一个结合模式，只是原子编号对调了。把 N1/N2 配对互换后重算，
RMSD 降到 **0.36 Å**。

也就是说：严格标准下 1.13 Å 已达标；若做对称性校正，真实偏差只有 0.36 Å。
逐原子偏差明细见 `figures/rmsd.txt`。

### Q3. 哪一步耗时最长？最终如何克服？

**耗时最长的是把 RMSD 算对——不是算出来，而是"算出来的数字是可信的"这一步。**

第一版脚本里写的是 `create predicted, vina_raw and state 1`，看起来完全合理：只保留
Vina 输出的第一个构象。但它没有生效——`state` 不是合法的原子选择符，这句话被当成了空条件，
于是 9 个构象全部作为 9 个状态被复制进新对象。`rms_cur` 随后在这 9 个状态上取平均，
报出 **2.49 Å**，一个"失败"的结论。

这个 2.49 Å 一度被当成"复现失败"的结论（题目也说失败可以接受，可以直接这么报）。
最终没有采信它，是因为两个交叉验证：

1. 用 Python 按原子名独立算了一遍，得 1.13 Å，与 PyMOL 差了一倍，必有一方错；
2. 检查对象属性时发现 `predicted` 有 **9 个状态**，而不是预期的 1 个。

改成 `create predicted, vina_raw, 1, 1`（显式指定 source_state 与 target_state）后，
结果回到 1.13 Å，与独立计算一致。教训是：**RMSD 这类"一个数字"的指标，
一定要用第二条独立路径复核**，否则一个静默失效的语法会把成功报成失败。

（第二个坑：Vina 配置里写 `log = poses/vina.log` 会让 vina 直接打印帮助文本退出；
第三个坑：PyMOL 的行内 `#` 注释会被当作参数。两者都不报错、只表现为"结果不对"，
已写进上面的复现步骤。）

---

## 图

| 文件 | 内容 |
|---|---|
| `figures/figure1_overview.png` | 总览：配体在蛋白上的结合位置（口袋区域加半透明表面） |
| `figures/figure2_superposition.png` | 叠合：Vina 预测（橙）vs 晶体构象（青），图上标注 RMSD |
| `figures/figure3_pocket.png` | 特写：结合口袋残基、残基标签、氢键虚线 |

图注见 `figures/captions.md`。

配色刻意避开了 PyMOL 默认的绿色与彩虹配色：蛋白为低饱和蓝灰，配体为暖橙，
两者色相相差约 180°，在灰度打印下也能区分。

### 已知局限

`figure3_pocket.png` 中 `ASP189` 与 `GLY226` 两个残基标签发生重叠，`VAL213` 靠近画面下边缘
被轻微裁切。原因是 `03_pocket.pml` 对所有标签使用同一个 `label_position` 偏移方向，遇到侧链
密集区即会碰撞。更稳妥的做法是为每个标签单独指定位置，或启用 `label_connector` 加引线。
未在提交前修复，如实记录于此。

---

## 仓库结构

```
igem-drylab-2027-<拼音名>-task1/
├── README.md                本文件：复现步骤 + 三问回答
├── AI_USAGE.md              AI 使用详情
├── environment.yml          conda 环境
├── figures/                 三张图 + 图注 + rmsd.txt
├── pymol/
│   ├── 00_style.pml         共用配色与渲染设置
│   ├── 01_overview.pml      图 1
│   ├── 02_superposition.pml 图 2（同时计算 RMSD 并写入 figures/rmsd.txt）
│   └── 03_pocket.pml        图 3
├── docking/
│   ├── receptor.pdb/.pdbqt  受体
│   ├── ligand.pdb/.pdbqt    配体
│   ├── config.txt           Vina 配置
│   └── poses/               out.pdbqt（9 个构象）+ vina.log
└── prep/
    ├── prepare.py           拆分受体/配体、去水去离子
    ├── make_vina_config.py  从配体坐标算对接盒
    └── raw/3PTB.pdb         原始下载文件（保留溯源）
```

---

## 常见故障

| 现象 | 原因 | 处理 |
|---|---|---|
| `Vina 打印一大段帮助文本然后退出` | `config.txt` 里有 `log = ...` 这类不被识别的键 | 删掉该行，改用 `> log` 重定向 |
| `receptor.pdbqt` 里没有 `HD` 类型 | obabel 漏了 `-h` | 加上 `-h --partialcharge gasteiger` 重转 |
| `Selector-Error: Invalid selection name "pocket"` | 不在仓库根目录执行 | `cd` 到根目录再跑 `pymol -cq pymol/xx.pml` |
| `too many positional arguments for hide` | 命令行尾写了 `#` 注释 | 注释单独占一行 |
| RMSD 明显偏大（如 2.5 Å 而非 1.1 Å） | `predicted` 对象有多个状态，`rms_cur` 在取平均 | 用 `create name, obj, 1, 1`；先打印 `count_states` |
| PNG 全白或空白 | `ray` 之前没有 `viewport` | 先 `viewport 2000,1500` 再 `ray 2000,1500` |
