# 把海送上六楼

Godot 4.8 标准版，GDScript，Compatibility，单线程 Web。目标是让玩家用鼠标或单指把一朵浪送到六楼。保留当前工作树里的用户修改。

## 从仓库根目录运行

```sh
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$GODOT" --headless --path godot --editor --import
"$GODOT" --path godot
```

修改脚本、材质或资源后，运行相关检查。出现脚本或着色器错误时查日志，即使退出码为零也要处理。

```sh
"$GODOT" --headless --path godot --script "$PWD/tools/check_shaders.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/playtest.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/play_journey.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/check_chapters.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/check_current.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/check_route.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/check_family.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/check_sound.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/inspect_street.gd"
"$GODOT" --headless --path godot --script "$PWD/tools/inspect_garden.gd"
"$GODOT" --path godot --resolution 2560x1440 --audio-driver Dummy --script "$PWD/tools/inspect_views.gd" -- "$PWD/.local/street"
```

## 阅读与改动范围

- 先读 [关卡设计](design/六层关卡设计.md) 的本层和相邻两层，再读 [美术与字体](design/美术与字体.md) 的建模、重复物件、远景、Tripo 和审图要求。设计稿描述创意，实际可操作内容以代码和试玩为准。
- `godot/floors/` 按楼层放交互、道具与专属着色器。`godot/shared/` 放多个楼层使用的舞台和材质。`godot/world/` 的街区、植被、海湾可独立组装。`godot/cloth/`、`cast/`、`sound/` 和 `ui/` 分别负责布料、游鱼、声音与界面。
- 加道具前先找现有网格、贴图和材质。批量几何参考 `world/details/surface.gd`，回转体参考 `world/details/quay_mesh.gd`，海面和远岛从 `world/horizon/coast.gd` 组装。复用时传入位置、比例、颜色、风力和种子。共用逻辑修在源头，避免整层复制或依赖另一关的私有状态。
- GDScript 使用制表符、明确类型、snake_case 和 `res://` 资源路径。世界尺寸以米为单位，输入使用 1600 × 900 逻辑画面，随相机投影计算命中区域。每个实景视口按实际窗口比例绘制。主镜头在 `shared/lens.gd` 中用 `angle` 控制构图，用 `logical` 和 `pixel` 做投影与反投影，转场采样使用 `frame_uv`。可动部件按真实轴心、接触和受力关系驱动。拖动能停、能退，取消后可重试。
- 并行制作时按楼层划分文件归属，主集成者负责公共代码、字体、跨层状态和导出。子代理使用 xhigh 或 max 思考强度，核心画面任务使用 6.3 或更高版本。独立审图放在各自的 `.local/` 子目录。
- 涉及配乐、拟音或动作节奏先读 [声音设计](design/声音设计.md)。声音事件取自实际动作，测试静音、打断、停手、重复触发和切层。四楼敲击间隔由六楼回应，须区分单敲和直接选层。修改六楼对白后，运行 `python3 tools/voice_curves.py` 从配音生成嘴型曲线，复查字幕、呼吸停顿、打断和重玩。
- 顺序上楼使用 `godot/travel/` 的实景镜头。交接从本层完成机位出发，落在下一层可操作机位。核对门窗遮挡、视角、光源方向、角色动作和两端时钟。进入前确保目标视图就绪，等待时沿用网页小鱼加载页。保留游戏内题字，不插独立章节页。

## Tripo 3D

1. **只用用户已登录 Tripo 的 Google Chrome 浏览器配置。** 通过 Chrome 扩展连接对应的用户窗口，优先复用已有的 Tripo Studio 标签页。没有打开的标签页时在同一 Chrome 配置内打开。先从页面确认工作区可用。不要转到内置浏览器、无痕窗口或新建的自动化配置，不读取、复制或导出 Cookie。
2. 若登录失效，请用户在该 Chrome 窗口完成登录，其他工作继续。保持用户的登录状态，保留原标签页。
3. 先做整件模型的参考图，可直接使用 Tripo 生图。高精度或可动模型进入 [Tripo Studio](https://www.tripo3d.ai/blog/tripo-studio-tutorial-english) 的 `Build & Refine`，在生成前开启内置的 **Generate in Parts（分部件生成）**。检查部件分层，校正分区并补全几何，再贴图导出。
4. 人形角色使用一张包含头、躯干、四肢和完整双手的全身参考图，一次生成整个人并在 Tripo 内分件。同一角色共用骨架和连续蒙皮，禁止用另一轮生成的手或前臂拼接到角色上。第一人称独立手模仅用于玩家视角。
5. 导入 Godot 保留部件层级、相对位置和材质，校准转轴、绑定动画并实测全行程。

## 交付条件

1. 以二楼晾衣巷实机的精度为准。全景和远景都用真实三维几何及有层次的贴图。控制老化强度、实例差异、光影和边缘清晰度。禁止用概念图铺背景或全屏模糊遮盖低模。发现一处悬空、穿模、串色或重复纹理时，主动查同类实例和相邻结构。
2. 保持现代几何字形、透明线条控件和各层独有的场景题字。禁用毛笔字和实心按钮。改文案后按 README 更新字体子集，并检查实际字号和缺字。
3. 在真实渲染器复查全景、特写、镜头移动及手势极值。验证成功、失败、取消、重玩和跨层衔接，重测使用同一资源的楼层。静音时仍能看懂反馈。用 Chrome 打开导出的页面，检查实际交互和控制台。
4. 工程和文档只在本仓库维护，禁止将 AGENTS.md 或设计文档另存为交付副本。只交付可玩的网页链接。默认使用本机服务，复用已运行的端口。无需制作或附送 Mac 包、Web 压缩包、图册或视频。未经授权不发布到公网。
5. 外部资源记录作者和许可。保留源资产、导入设置与 Godot UID。提交前检查 `git status -sb` 和 `git diff --cached --check`，只提交本次相关文件，排除 `.godot/`、`.local/`、导出目录和凭据。

```sh
mkdir -p export/web
"$GODOT" --headless --path godot --export-release Web
python3 -m http.server 18476 --bind 127.0.0.1 --directory export/web
```
