import core.Process;
import en.Entity;
import level.Level;

/**
 * Smooth camera Process with directional look-ahead, screen shake,
 * impact directional bump, and level-bound clamping.
 */
class Camera extends Process {
	public var x:Float = 0;
	public var y:Float = 0;
	public var target:Entity;

	var scroller:h2d.Layers;
	var level:Level;
	var lookAheadX:Float = 0;
	var shakePower:Float = 0;
	var shakeTime:Float = 0;
	var bumpX:Float = 0;
	var bumpY:Float = 0;

	public function new(parent:Process, scroller:h2d.Layers, level:Level) {
		super(parent);
		this.scroller = scroller;
		this.level = level;
	}

	public function track(e:Entity, snap:Bool = false):Void {
		target = e;
		if (snap && e != null) {
			x = e.footX;
			y = e.footY - 34;
			lookAheadX = e.dir * 32;
			applyScrollerPos();
		}
	}

	public function shakeS(sec:Float, power:Float = 4.0):Void {
		if (power >= shakePower || sec > shakeTime) {
			shakePower = Math.max(shakePower, power);
			shakeTime = Math.max(shakeTime, sec);
		}
	}

	public function bumpDir(dir:Int, dist:Float = 5.0):Void {
		bumpX += dir * dist;
		bumpY += (Math.random() - 0.5) * dist * 0.4;
	}

	override function update():Void {
		if (target != null && !target.destroyed) {
			var desiredLook = target.dir * 38;
			lookAheadX += (desiredLook - lookAheadX) * Math.min(1.0, 0.09 * tmod);

			var tx = target.footX + lookAheadX;
			var ty = target.footY - 36;

			var smooth = Math.min(1.0, 0.14 * tmod);
			x += (tx - x) * smooth;
			y += (ty - y) * smooth;
		}

		if (shakeTime > 0) {
			shakeTime -= tmod / 60.0;
			if (shakeTime <= 0)
				shakePower = 0;
		}

		var bumpDecay = Math.pow(0.72, tmod);
		bumpX *= bumpDecay;
		bumpY *= bumpDecay;
	}

	override function postUpdate():Void {
		applyScrollerPos();
	}

	function applyScrollerPos():Void {
		var scale = Main.ME.pixelScale;
		var vw = Boot.ME.s2d.width / scale;
		var vh = Boot.ME.s2d.height / scale;

		var sx = vw * 0.5 - x;
		var sy = vh * 0.5 - y;

		if (level.pxWid > vw) {
			sx = Math.min(0, Math.max(vw - level.pxWid, sx));
		} else {
			sx = (vw - level.pxWid) * 0.5;
		}
		if (level.pxHei > vh) {
			sy = Math.min(0, Math.max(vh - level.pxHei, sy));
		} else {
			sy = (vh - level.pxHei) * 0.5;
		}

		var ox = bumpX;
		var oy = bumpY;
		if (shakePower > 0 && shakeTime > 0) {
			ox += (Math.random() * 2 - 1) * shakePower;
			oy += (Math.random() * 2 - 1) * shakePower;
		}

		scroller.x = Math.round(sx + ox);
		scroller.y = Math.round(sy + oy);
		level.updateParallax(-sx, -sy, vw, vh);
	}
}
