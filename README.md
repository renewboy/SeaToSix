# 把海送上六楼 · 晾衣巷

Godot 4.8 可玩章节。横屏，支持鼠标和单指操作。

## 游玩

- **起风**　向上抖起左边的床单，再把中间一张往左拉。用绣鱼的手帕接起缺口。抬高或压低手帕，决定鲸的游姿。等一下，看看最后一条鱼。
- **看海**　镜头穿过晾衣巷。移动指针可以看向街道两侧，轻触画面返回原处。
- **快捷键**　V 看海或返回，M 静音，R 从头开始，Esc 松开手中的布。游完仍可继续抖动床单。

## 启动与导出

用 Godot 4.8 标准版打开 `godot/project.godot`，按 F5。命令行从仓库根目录执行，在 Mac 上可将 `godot` 换成 `/Applications/Godot.app/Contents/MacOS/Godot`。

```sh
godot --headless --editor --path godot --import
godot --path godot
```

导出需安装同版本的 Mac 与 Web 模板。Mac 预设为 Apple Silicon 本地签名。Web 使用 Compatibility 单线程模板。

```sh
mkdir -p export/web export/mac
godot --headless --path godot --export-release macOS
godot --headless --path godot --export-release Web
python3 -m http.server 18476 --bind 127.0.0.1 --directory export/web
```

浏览器访问 [本机试玩页](http://127.0.0.1:18476/)。静态托管时保留整个 Web 导出目录，服务器应当以 `application/wasm` 返回 WebAssembly 文件。

## 工程结构

- `godot/main.gd` 处理单指输入、接力、手帕搭桥、两条游动路线和看海镜头。
- `godot/world/` 生成建筑、花台、街道和海港。透视相机沿巷子向前移动。实时街景也参与布料透光计算。
- `godot/cloth/` 用网格和着色器制作棉布，CPU 计算同一表面的位置，供衣夹、接触和命中检测使用。
- `godot/cast/` 用独立相机绘制原创鲸鱼和小鱼网格。它们共用一个投影平面，布料覆盖哪里，鱼影就出现在哪里。见[模型制作工具](tools/cast/README.md)。
- `godot/ui/` 包含矢量片名、章名刺绣和窗口分辨率下绘制的交互提示。文字使用 Noto Sans SC 的 510 与 710 字重子集。更新字符时，用安装了 FontTools 的 Python 运行 `python3 tools/subset_type.py 字体所在目录`，目录内需有命名为 `NotoSansSC.ttf` 的[可变字体](https://github.com/google/fonts/tree/main/ofl/notosanssc)。
- `godot/sound/` 含 Sound 生成的环境声、物件声、鲸鸣和本章原创配乐。
- `design/` 保存[美术与字体规范](design/美术与字体.md)、六层关卡设计和概念美术。运行时不加载此目录。

## 验证

在完成首次导入后从 `godot/` 目录执行。检查日志中是否有脚本或着色器编译错误。第三条使用实际渲染器并保存各个关键状态的画面。

```sh
godot --headless --script ../tools/check_shaders.gd
godot --headless --script ../tools/playtest.gd
godot --resolution 1600x900 --audio-driver Dummy --script ../tools/playtest.gd -- --frames="$PWD/../.local/preview"
```

## 许可

[Godot 引擎](godot/GodotLicense.txt) · [Noto Sans SC](godot/ui/LetterLicense.txt)
