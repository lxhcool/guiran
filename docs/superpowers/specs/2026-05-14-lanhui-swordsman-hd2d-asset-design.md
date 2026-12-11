# 岚辉剑士 HD-2D 角色素材设计规格

## 背景

本规格用于《归岚镇的守护者》的男性传承者角色素材前期设计。用户提供的参考图只用于提取“明亮、可靠、轻甲剑士、披风、腰间佩剑”的气质方向，最终角色必须是原创设计，不复刻参考图的角色身份、服装结构、发型轮廓或构图。

## 推荐方案

采用 Godot HD-2D 角色素材方向。

当前项目方向已调整为：
- Godot 4.x
- HD-2D / 2.5D JRPG
- 像素角色 + 3D 场景
- 独立界面手动回合制战斗

因此传承者资产应优先制作像素角色帧、战斗动作帧和可用于 Sprite3D / AnimatedSprite3D 的图集。

## 角色定义

- 暂名：岚辉剑士
- 类型：男性传承者
- 战斗定位：高速近战剑士，风属性或光风混合倾向
- 性格关键词：明亮、可靠、温和、守护欲、战斗时沉着
- 视觉关键词：原创金发轮廓、深红头带、白色轻甲、赭色内甲、酒红披风、腰间单手剑

## 交付物

建议目录：

`art/characters/inheritors/lanhui_swordsman/`

建议包含：
- `README.md`：素材包总览
- `asset_spec.md`：角色视觉设定与制作规格
- `action_expression_sheet.md`：动作与表情规划
- `sprite_sheet_plan.md`：像素帧、图集、Godot 导入建议
- `image_prompts.md`：概念图、动作表、表情表、像素化参考提示词

## 动作范围

基础动作：

1. 探索待机
2. 探索行走（4 方向）
3. 战斗待机
4. 战斗移动
5. 拔剑
6. 横斩
7. 突刺
8. 受击
9. 重伤
10. 胜利收剑

后续可扩展技能动作：
- 岚步：快速突进
- 辉刃：浅金色剑气横斩
- 护誓：短暂防御或减伤
- 归风连斩：二连斩接突刺

## 表情范围

基础表情可用于头像或对话框：

1. 普通
2. 微笑
3. 认真
4. 怒意
5. 受伤
6. 惊讶
7. 低落
8. 战斗专注

## Godot 技术方向

- 探索角色使用 AnimatedSprite3D 或 Sprite3D + AnimationPlayer
- 战斗角色可使用更大尺寸的 AnimatedSprite3D
- 像素贴图导入时关闭 Filter 和 Mipmaps
- 角色脚底原点统一
- 披风、头带、发梢通过少量序列帧表现动态
- 武器需要支持手持与入鞘两种状态
- 战斗动作需要支持确认指令后的普攻、技能、受击和收招反馈
- 头像可使用高清绘制图，不必像素化

## 后续执行

后续可先生成或绘制：
- `lanhui_swordsman_fullbody_concept.png`
- `lanhui_swordsman_sprite_sheet.png`
- `lanhui_swordsman_battle_sheet.png`
- `lanhui_swordsman_portraits.png`

生成后再进入人工整理、像素化、图集切分、Godot 导入与场景验证流程。
