# 把海送上六楼

单人横屏互动短篇。点击 **起风** 从一楼开始，点击 **楼层** 可直接进任意一层。用鼠标或单指拖动，留意画面里浮起的圆环。停一会儿能看到文字提示。完成一层后，点击右下角继续。

| 楼层 | 玩法 |
| --- | --- |
| 一楼 · 铁皮涨潮 | 提起卷闸门下沿，送浪去车铃或雨棚，沿着选中的路把浪托到竹竿上。 |
| 二楼 · 晾衣巷 | 抖起左边床单，拉近中间的床单。用手帕搭桥，抖动手帕决定鲸的游姿。记得等一等小红鱼。 |
| 三楼 · 有人把落日夹走了 | 转动汤勺，牵船渡过青花碗，把搪瓷盆里的落日送到窗玻璃上。 |
| 四楼 · 整栋楼是一枚海螺 | 拉开扶手，听两边怎样回答。静音时看光圈。选择多回了一声的扶手，拉开送浪。 |
| 五楼 · 把墙往回翻二十年 | 来回拖墙纸，让旧竹竿与窗台对齐。牵小红鱼去橘树旁。 |
| 六楼 · 你拉好那头 | 和外婆一起抖床单。上抖可以再看一次海，横向叠好布角后，点「送浪下楼」。 |

一楼的路线和四楼的节奏保存在当前游戏里，回到封面或刷新网页会清空。直接选层时，缺少的路线取车轮，缺少的敲击取三下。

- 点击「看海」或在封面、二楼按 V 沿街观景。滚轮前后移动并定住镜头，空格暂停或继续。点击「回晾衣巷」、轻触画面或按 Esc 返回。
- 1 至 6 直接选层，L 打开或关闭楼层目录，方向键及回车选中。M 切换声音，R 重玩本层，Esc 松手或退出目录。沿楼层顺序前进时，点一下或按空格可以加快镜头移动。
- [本机网页](http://127.0.0.1:18476/) 由本机服务提供。启动与检查命令见 [AGENTS.md](AGENTS.md)。

## 运行结构

Godot 4.8 标准版打开 `godot/project.godot`。Web 预设使用 Compatibility 单线程模板。静态托管需要完整的 Web 导出目录及正确的 `application/wasm` 类型。

- `journey.tscn` 是入口。`journey.gd` 负责指针、楼层切换、跨层记忆和视口适配。二楼和封面共用晾衣巷，一楼和尾声共用街口。三至六楼按行进方向准备相邻场景，镜头接管后释放离开的房间。窄窗口里，二楼扩展垂直视野，固定构图关卡在画面外绘制水纹。
- `shared/floor.gd` 定义建场、逐帧更新、按下、拖动、松手与取消。使用 `at(world)` 从世界坐标得到逻辑像素，`hint(text, point, delta)` 标明引导，`finish()` 开启下一层。
- `shared/stage.gd` 提供光源、接触阴影、分辨率和材质。使用 `style("wood", Color("98592d"), .24)` 取得同场景内缓存的木材。可选 wood、plaster、metal、ceramic、cloth、rubber、stone。单件需要动态改参数时复制材质实例。
- `shared/interior.gd` 负责室内窗框、帘子、倒角木作、陶盆和海湾。`world/architecture/houses.gd` 的 `setup(side_filter, first_bay, last_bay)` 可截取单侧连续街区，末列不包含在内。`shared/knock.gd` 供四楼和六楼重放敲击。
- `cloth/` 与 `cast/` 把小鱼和鲸分别投到布面。布边和缝隙使用同一只鲸的实时纹理做柔化，搭桥处按手帕与两张床单的接触宽度控制透光。上跃和下潜时使用同一鲸网格延伸出布面。`sound/` 包含声音素材及混音控制，`ui/` 以原生分辨率绘制文字与线条。
- `web/shell.html` 是 Godot Web 导出模板。小鱼沿浪线标记文件下载与场景准备进度，气泡和海面独立运动。首次进入时准备晾衣巷、一楼街口、外婆和玩家的手模。如果玩家到达下一层时场景仍在准备，加载页会陪伴这段等待，镜头就绪后开始移动。
- `tools/play_journey.gd` 检查观景返回、提示、各层操作、节奏传递和两条尾声。二楼的触摸轨迹、手帕和鲸影接缝由 `tools/playtest.gd` 覆盖。两者在图形渲染器下可追加 `-- --frames="$PWD/.local/frames"` 保存实机画面。
- `travel/` 用相邻的两个实时视口完成连续运镜。实景窗口、搪瓷盆的水面和门框分别显示目标摄像机的画面。两端的环境声随镜头交接，抵达后开放操作。`tools/check_chapters.gd` 覆盖顺序上楼、回浪、返回封面、选层和重玩，可用 `-- --frames="$PWD/.local/chapters"` 检查各阶段画面。

UI 使用 Noto Sans SC 的 510 和 710 字重。更新中文时，下载 [Google Fonts 的可变字体](https://github.com/google/fonts/tree/main/ofl/notosanssc) 并命名为 `NotoSansSC.ttf`。从根目录用带 FontTools 的 Python 执行 `python3 tools/subset_type.py 字体所在目录`，再运行 Godot 导入。

## 角色与声音

外婆全身使用 `design/models/Grandmother.glb`。头部、躯干、衣袖、双手及下肢属于同一组 21 个 Tripo 部件，共用一副 Godot 骨架。手臂根据握持方向解算，实际指腹之间的点驱动布角。独立的 `Pinch.glb` 只供玩家第一视角使用。两份参考图与模型同名。模型使用项目原创参考图在 Tripo Studio H3.5 私有模式生成，贴图为 4K 档。

游戏直接加载 `godot/floors/home/models` 下已绑定的场景。需要重建时，在仓库根目录运行以下命令。Blender 负责保留分件边界和关节附近的细节，Godot 写入骨骼、权重和带多级渐远纹理的场景。左右手的皮肤细节贴图按各自网格的 UV 烘焙，脚本使用 NumPy、SciPy 和 Pillow。换模型时须按新网格校准部件编号、关节与指腹位置。

```sh
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
BLENDER="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
mkdir -p .local/actors
for name in Grandmother Pinch; do
  "$BLENDER" -b --factory-startup --python-exit-code 2 -P "$PWD/tools/actors/sculpt.py" -- "$PWD/design/models/$name.glb" "$PWD/.local/actors/$name.glb"
  "$GODOT" --headless --path godot --script "$PWD/tools/actors/pack.gd" -- "$PWD/.local/actors/$name.glb" "res://floors/home/models/$name.scn"
done
python3 tools/actors/bake_skin.py --godot "$GODOT"
"$GODOT" --headless --path godot --editor --import
"$GODOT" --headless --path godot --script "$PWD/tools/check_family.gd"
```

[声音设计](design/声音设计.md) 定义街口、海光、到家三段音乐的进出和各个动作的声音。游戏使用 Sound 生成的原创器乐与拟音，楼梯回响和竹风铃按动作合成。`godot/sound/shore.gd` 统一处理场景音乐、环境层、动作音池和切换淡出。`tools/check_sound.gd` 检查环境循环、重复触发、静音、揭纸和举布等行为。

## 许可

[Godot 引擎](godot/GodotLicense.txt) · [Noto Sans SC](godot/ui/LetterLicense.txt) · [Poly Haven 材质与作者](godot/materials/Credits.txt)
