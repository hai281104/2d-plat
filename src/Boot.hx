import core.Process;
import core.PixelArt;
import core.SpriteAssets;

/**
 * Heaps hxd.App entry point driving normalized 60fps tmod,
 * crisp nearest-neighbor rendering, hitstop, and slow-mo effects.
 */
class Boot extends hxd.App {
	public static var ME:Boot;

	public var speed:Float = 1.0;
	var hitStopTimer:Float = 0.0;
	var slowMoTimer:Float = 0.0;
	var slowMoSpeed:Float = 1.0;

	public static function main() {
		new Boot();
	}

	override function init() {
		ME = this;
		hxd.Window.getInstance().title = "STRIKE PROTOCOL (Heaps.io)";
		engine.backgroundColor = 0xFF080D1B;
		hxd.Timer.wantedFPS = 60.0;
		hxd.Timer.maxDeltaTime = 0.05;

		s2d.defaultSmooth = false;

		hxd.Res.initLocal();
		PixelArt.init();
		SpriteAssets.init();
		new Main();
		onResize();
	}

	public function hitStop(sec:Float):Void {
		if (sec > hitStopTimer)
			hitStopTimer = sec;
	}

	public function slowMo(sec:Float, spd:Float):Void {
		slowMoTimer = sec;
		slowMoSpeed = spd;
	}

	override function onResize() {
		super.onResize();
		Process.resizeAll();
	}

	override function update(dt:Float) {
		if (dt > 0.05)
			dt = 0.05;

		if (hitStopTimer > 0) {
			hitStopTimer -= dt;
			return;
		}

		var curSpeed = speed;
		if (slowMoTimer > 0) {
			slowMoTimer -= dt;
			curSpeed *= slowMoSpeed;
		}

		var tmod = dt * 60.0 * curSpeed;
		Process.updateAll(tmod);
	}
}
