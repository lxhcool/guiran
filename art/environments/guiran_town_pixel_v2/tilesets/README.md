# guiran_town_pixel_v2 / tilesets

本目录用于放置归岚镇正式 TileSet 资产。

当前规则：

- `buildings/`、`props/`、`tiles/` 下的素材板是已确认通过的源资产
- 本目录只放真正网格对齐、可拼接、可进 TileMapLayer 的正式资源
- 不把展示素材板直接复制进本目录冒充 TileSet

计划结构：

```
tilesets/
├── ground/
├── water/
├── structures/
└── collisions/
```

当前开发顺序：

1. stone road
2. dirt road
3. water + river edge
4. stairs + bridge connection
5. structure helper tiles

当前已完成：

- `ground/env_guiran_tileset_ground_stone_v1.png`
- `ground/env_guiran_tileset_ground_dirt_v1.png`
- `water/env_guiran_tileset_water_river_v1.png`
- `ground/variants/env_guiran_tile_ground_stone_base_a_v1.png`
- `ground/variants/env_guiran_tile_ground_stone_base_b_v1.png`
- `ground/variants/env_guiran_tile_ground_stone_circle_v1.png`
- `ground/variants/env_guiran_tile_ground_stone_edge_v1.png`
- `ground/variants/env_guiran_tile_ground_dirt_base_v1.png`
- `ground/variants/env_guiran_tile_ground_dirt_stone_cap_v1.png`
- `ground/variants/env_guiran_tile_ground_dirt_end_cap_v1.png`
- `ground/variants/env_guiran_tile_ground_dirt_lane_v1.png`
- `water/variants/env_guiran_tile_water_water_base_v1.png`
- `water/variants/env_guiran_tile_water_water_bank_straight_v1.png`
- `water/variants/env_guiran_tile_water_water_bank_cove_v1.png`
- `water/variants/env_guiran_tile_water_river_rock_v1.png`
- `water/variants/env_guiran_tile_water_river_rock_cluster_v1.png`
- `water/variants/env_guiran_tile_water_lily_pad_v1.png`

说明：

- 这组是从已确认的 `guiran_town_pixel_v2` 源资产中提取并对齐出的第一批正式 ground tiles
- 当前先作为正式 TileSet 基础文件保存
- 当前已完成 stone + dirt + water 三组基础输出
- 下一步再进入 stairs / bridge connection
