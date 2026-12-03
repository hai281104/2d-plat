package core;

import core.AnimController.AnimDef;

/**
 * Loads all 128x128 character animation sheets from res/sprites/ (Split animations.zip).
 * Trims frame-0 export artifacts and tunes frame ranges + FPS for snappy martial-arts
 * platformer gameplay. Pivot is bottom-center of the character's feet (64, 124).
 */
class SpriteAssets {
	public static inline var CELL = 128;
	public static inline var PIVOT_X = 64;
	public static inline var PIVOT_Y = 124;

	public static var anims:Map<String, AnimDef> = new Map();
	public static var ready:Bool = false;

	public static function init():Void {
		if (ready)
			return;
		anims = new Map();

		// Core locomotion
		addSheet("idle", "sprites/Male_spritesheet_idle.png", 1, 59, 1, 26, true);
		addSheet("run", "sprites/Male_spritesheet_run.png", 0, 17, 1, 28, true);
		addSheet("jump", "sprites/Male_spritesheet_run_jump.png", 2, 18, 1, 36, false);
		addSheet("fall", "sprites/Male_spritesheet_falling_idle.png", 1, 21, 1, 28, true);
		addSheet("land", "sprites/Male_spritesheet_falling_landing.png", 1, 20, 1, 52, false);
		addSheet("crouch", "sprites/Male_spritesheet_crouch_idle.png", 2, 72, 2, 20, true);
		addSheet("crouch_walk", "sprites/Male_spritesheet_crouch_walk.png", 1, 41, 1, 32, true);

		// Parkour: dodge roll, wall hang/jump, rope climbing
		addSheet("roll", "sprites/Male_spritesheet_dodge_roll.png", 12, 58, 2, 58, false);
		addSheet("wall_hang", "sprites/Male_spritesheet_wall_hang.png", 1, 69, 2, 22, true);
		addSheet("wall_jump", "sprites/Male_spritesheet_wall_jump.png", 2, 34, 1, 46, false);
		addSheet("rope_hang", "sprites/Male_spritesheet_rope_hang.png", 1, 63, 2, 20, true);
		addSheet("climb_up", "sprites/Male_spritesheet_climb_rope.png", 1, 75, 2, 34, true);
		addSheet("climb_down", "sprites/Male_spritesheet_climb_down_rope.png", 1, 77, 2, 36, true);

		// Martial Arts 4-hit Punch Combo
		addSheet("punch_1", "sprites/Male_spritesheet_punch_1.png", 6, 22, 1, 62, false);
		addSheet("punch_2", "sprites/Male_spritesheet_punch_2.png", 5, 25, 1, 62, false);
		addSheet("punch_3", "sprites/Male_spritesheet_punch_3.png", 4, 24, 1, 60, false);
		addSheet("punch_straight", "sprites/Male_spritesheet_punch_straight.png", 6, 38, 1, 64, false);

		// Martial Arts 3-hit Kick & Guard-Breaker Combo
		addSheet("kick_low", "sprites/Male_spritesheet_kick_low.png", 6, 38, 1, 64, false);
		addSheet("kick_high", "sprites/Male_spritesheet_kick_high.png", 6, 36, 1, 62, false);
		addSheet("kick_spin", "sprites/Male_spritesheet_kick_spin_high.png", 6, 38, 1, 64, false);

		// Interaction & Death
		addSheet("pull_lever", "sprites/Male_spritesheet_pull_lever.png", 40, 120, 3, 44, false);
		addSheet("death", "sprites/Male_spritesheet_death_1.png", 1, 68, 2, 32, false);

		ready = true;
	}

	static function addSheet(name:String, path:String, startFrame:Int, endFrame:Int, step:Int, fps:Float, loop:Bool):Void {
		var base = hxd.Res.load(path).toTile();
		base.getTexture().filter = Nearest;
		var cols = Std.int(base.width / CELL);
		var rows = Std.int(base.height / CELL);
		var total = cols * rows;
		var frames:Array<h2d.Tile> = [];

		var maxF = endFrame < total ? endFrame : total - 1;
		var f = startFrame;
		while (f <= maxF) {
			var c = f % cols;
			var r = Std.int(f / cols);
			var sub = base.sub(c * CELL, r * CELL, CELL, CELL, -PIVOT_X, -PIVOT_Y);
			frames.push(sub);
			f += step;
		}
		if (frames.length == 0) {
			frames.push(base.sub(0, 0, CELL, CELL, -PIVOT_X, -PIVOT_Y));
		}

		anims.set(name, {
			frames: frames,
			fps: fps,
			loop: loop
		});
	}

	public static function createController():AnimController {
		var ctrl = new AnimController(anims);
		ctrl.play("idle", true);
		return ctrl;
	}
}
