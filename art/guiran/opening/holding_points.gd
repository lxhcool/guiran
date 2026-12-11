extends RefCounted

# Each pair is the near grip and its counterpart, measured on the matching torso pose.
# Rows start at east and turn clockwise. The bob is in unscaled atlas pixels.
const BOB := [0, 1, 1, 0, -1, 0, 1, 1, 0, -1, 0]
const BROTHER := [
	[Vector2(-11, 26), Vector2(7, 22)],
	[Vector2(-18, 25), Vector2(16, 19)],
	[Vector2(22, 26), Vector2(-22, 26)],
	[Vector2(16, 25), Vector2(-15, 20)],
	[Vector2(10, 27), Vector2(-6, 24)],
	[Vector2(-16, 24), Vector2(16, 20)],
	[Vector2(19, 24), Vector2(-19, 24)],
	[Vector2(15, 24), Vector2(-17, 20)],
]
const SISTER := [
	[Vector2(-9, 28), Vector2(8, 22)],
	[Vector2(-18, 25), Vector2(18, 17)],
	[Vector2(23, 24), Vector2(-24, 24)],
	[Vector2(17, 26), Vector2(-16, 19)],
	[Vector2(9, 27), Vector2(-10, 22)],
	[Vector2(-17, 26), Vector2(20, 22)],
	[Vector2(22, 25), Vector2(-23, 25)],
	[Vector2(17, 26), Vector2(-20, 22)],
]
