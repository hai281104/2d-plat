package core;

/**
 * Named cooldown tracker (seconds, framerate-independent).
 */
class Cooldown {
	var timers:Map<String, Float> = new Map();
	var maxTimers:Map<String, Float> = new Map();

	public function new() {}

	public function setS(name:String, sec:Float, allowLower:Bool = true):Void {
		if (!allowLower && has(name) && getS(name) > sec)
			return;
		if (sec <= 0) {
			unset(name);
			return;
		}
		timers.set(name, sec);
		maxTimers.set(name, sec);
	}

	public inline function has(name:String):Bool {
		return timers.exists(name) && timers.get(name) > 0;
	}

	public inline function getS(name:String):Float {
		var v = timers.get(name);
		return v == null ? 0.0 : v;
	}

	public function getRatio(name:String):Float {
		var cur = getS(name);
		var max = maxTimers.get(name);
		if (max == null || max <= 0)
			return 0.0;
		return cur / max;
	}

	public function unset(name:String):Void {
		timers.remove(name);
		maxTimers.remove(name);
	}

	public function reset():Void {
		timers.clear();
		maxTimers.clear();
	}

	public function update(dtSec:Float):Void {
		for (k in timers.keys()) {
			var next = timers.get(k) - dtSec;
			if (next <= 0) {
				timers.remove(k);
				maxTimers.remove(k);
			} else {
				timers.set(k, next);
			}
		}
	}
}
