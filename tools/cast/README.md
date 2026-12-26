# 重建鲸和鱼群

游戏直接读取 `godot/cast/` 下的资源。离线重建需要 Python 3、NumPy、SciPy 和 Godot 4.8。验证环境为 Python 3.9.6、NumPy 2.0.2、SciPy 1.13.1。

在仓库根目录运行

```sh
python3 -B tools/cast/build.py --godot /Applications/Godot.app/Contents/MacOS/Godot
```

若 `godot` 已在 PATH 中，可省略 `--godot` 参数。命令会覆盖下表中的三个文件。使用 `--output 目录` 可另存到指定目录。

| 资源 | 调整位置 |
| --- | --- |
| `humpback.res` | `geometry.py` 的 `trunk`、`pectoral`、`fluke` 和 `dorsal` 控制鲸身与各鳍的截面。体长为 1000 个单位。 |
| `minnow.res` | `geometry.py` 的 `minnow` 控制三条鱼共用的网格。体长为 100 个单位。 |
| `grain.res` | `pigment.py` 生成可平铺纹理，RGBA 通道依次表示色斑、笔触、点状斑纹和焦散光。 |

`pack.gd` 将几何数据和纹理保存为 Godot 原生资源。网格的 `UV2.x` 标识身体部位，须与 `godot/cast/skin.gdshader` 及 `godot/cast/minnow.gdshader` 的动作和上色分区一致。
