package core;

typedef AnimDef = {
	var frames:Array<h2d.Tile>;
	var fps:Float;
	var loop:Bool;
}

/**
 * Frame-based animation controller supporting normalized 60fps tmod timing,
 * progress queries for attack hit-windows, and crisp pixel-art spritesheets.
 */
class AnimController {
	public var curName(default, null):String = "";
	public var curFrame(default, null):Int = 0;
	public var speedScale:Float = 1.0;

	var anims:Map<String, AnimDef>;
	var timer:Float = 0.0;
	var finished:Bool = false;

	public function new(anims:Map<String, AnimDef>) {
		this.anims = anims;
	}

	public function play(name:String, restart:Bool = false, speed:Float = 1.0):Void {
		if (!anims.exists(name))
			return;
		if (curName == name && !restart) {
			speedScale = speed;
			return;
		}
		curName = name;
		curFrame = 0;
		timer = 0.0;
		finished = false;
		speedScale = speed;
	}

	public inline function isFinished():Bool {
		return finished;
	}

	public function progress():Float {
		var a = anims.get(curName);
		if (a == null || a.frames.length <= 1)
			return 1.0;
		return curFrame / (a.frames.length - 1);
	}

	public function frameCount():Int {
		var a = anims.get(curName);
		return a == null ? 0 : a.frames.length;
	}

	public function curTile():h2d.Tile {
		var a = anims.get(curName);
		if (a == null || a.frames.length == 0)
			return PixelArt.pixel;
		var idx = curFrame;
		if (idx < 0)
			idx = 0;
		if (idx >= a.frames.length)
			idx = a.frames.length - 1;
		return a.frames[idx];
	}

	public function update(tmod:Float, target:h2d.Bitmap):Void {
		var a = anims.get(curName);
		if (a == null || a.frames.length == 0)
			return;

		if (!finished && a.fps > 0) {
			timer += (tmod / 60.0) * a.fps * speedScale;
			while (timer >= 1.0) {
				timer -= 1.0;
				curFrame++;
				if (curFrame >= a.frames.length) {
					if (a.loop) {
						curFrame = 0;
					} else {
						curFrame = a.frames.length - 1;
						finished = true;
						break;
					}
				}
			}
		}

		if (target != null) {
			var t = a.frames[curFrame];
			if (target.tile != t)
				target.tile = t;
		}
	}
}
