# 归岚镇 TileSet 制作计划

# 目标

本文件定义归岚镇的 TileSet / TileMap 生产流程。建筑、招牌、街灯和配色以 [美术方向](14_美术方向.md) 与 [归岚镇场景规格](26_归岚镇生活感像素场景规格.md) 为准。

核心原则：

- 将现行设计绘制成可复用的独立模块，再对齐网格、成组补齐并接入 TileMapLayer。
- 地面、水边、台阶等旧模块先核对像素密度、配色和衔接，符合现行规格的可以复用。
- TileSet 服务正式地图的行走、碰撞、遮挡和交互。

---

# 一、既有素材目录

上一版源资产目录记录：

- `res://art/environments/guiran_town_pixel_v2/buildings/`
- `res://art/environments/guiran_town_pixel_v2/props/`
- `res://art/environments/guiran_town_pixel_v2/tiles/`
- `res://art/environments/guiran_town_pixel_v2/refs/`

这些目录保留旧版生产记录。建筑门脸和道具进入正式地图前须按现行场景规格复核。

---

# 二、正式做法

归岚镇后续采用：

## TileMap / TileSet 正式管线

分为四层：

1. 地面层
2. 水边层
3. 建筑与道具层
4. 碰撞 / 阻挡 / 交互层

其中：

- 地面和水边优先进入 `TileMapLayer`
- 建筑门脸与大型道具先以独立 Sprite 资产接入
- 碰撞不再靠猜测，而是跟 TileMap / 独立阻挡层同步建立

补充要求：

- `TileSet` 不是为了“更方便摆图”，而是为了正式地图生产
- `TileMapLayer` 不是最终地图本体的全部，还需要地图对象层与碰撞层
- 后续不能再用脚本硬写大量坐标去拼出“像地图的画面”

---

# 三、第一阶段顺序

严格按这个顺序推进：

1. 石板主路 tile 组
2. 土路 tile 组
3. 河水与河岸 tile 组
4. 台阶与桥头衔接 tile
5. 小桥模块
6. 主角家门脸
7. 服装店门脸
8. 村长家、铁匠铺、小饭馆和杂货铺门脸
9. 围栏、铁艺街灯、井、公告板、摊位
10. 植物点缀
11. 按结构稿把主街、六处建筑入口和东侧河岸搭进正式地图

---

# 四、当前阶段目标

当前阶段不是快速出图，而是慢慢把下面四件事做扎实：

1. 建立 TileMapLayer 场景骨架
2. 建立 TileSet 资产目录与命名
3. 先完成第一组真正可拼接的地面 tile
4. 明确 TileSet 要接入的正式地图结构

只要这一步没做好，就不要急着铺整张归岚镇地图。

---

# 五、验收标准

TileSet 管线成立的标准：

1. 已确认源资产不再反复推翻
2. TileSet 目录结构清楚
3. 第一组石板路 tile 是网格对齐、可拼接、可反复使用的
4. 场景开始使用 TileMapLayer，而不是乱摆大贴块
5. 后续扩做时不会再次回到“看起来像但不能生产”的状态
6. TileSet 能稳定服务正式地图层，而不是一次性预览脚本

---

# 六、既有制作记录

上一版已完成：

1. `TileMapLayer` 工作场景骨架
2. TileSet 目录结构
3. 第一组石板主路 ground tile 正式输出
4. 第二组土路 ground tile 正式输出
5. 第三组河水与河岸 water tile 正式输出
6. 台阶与桥头衔接 helper tile 正式输出

当前文件：

- `res://art/environments/guiran_town_pixel_v2/tilesets/ground/env_guiran_tileset_ground_stone_v1.png`
- `res://art/environments/guiran_town_pixel_v2/tilesets/ground/env_guiran_tileset_ground_dirt_v1.png`
- `res://art/environments/guiran_town_pixel_v2/tilesets/water/env_guiran_tileset_water_river_v1.png`
- `res://art/environments/guiran_town_pixel_v2/tilesets/ground/variants/`

下一步：

- 先整理归岚镇聚焦区的正式地图结构稿
- 明确 `Ground / Water / Objects / Collision / Interaction / Spawn`
- 然后让第一组 ground / water / structure tile 接进正式地图层

说明：

- 从这一刻开始，不再以“脚本拼一张场景图”为目标
- 后续 TileSet 工作必须挂靠正式地图制作顺序
