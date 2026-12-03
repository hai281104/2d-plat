package core;

/**
 * Hierarchical Process tree with normalized 60fps tmod, cooldowns, pause, and speedMod.
 */
class Process {
	public static var ROOTS:Array<Process> = [];
	static var NEXT_UID = 1;

	public var uid(default, null):Int;
	public var parent(default, null):Process;
	public var children:Array<Process> = [];
	public var root:h2d.Layers;
	public var cd:Cooldown;

	public var paused:Bool = false;
	public var destroyed:Bool = false;
	public var speedMod:Float = 1.0;
	public var tmod:Float = 1.0;
	public var ftime:Float = 0.0;

	public function new(?parent:Process) {
		this.uid = NEXT_UID++;
		this.cd = new Cooldown();
		this.parent = parent;
		if (parent == null) {
			ROOTS.push(this);
		} else {
			parent.children.push(this);
		}
	}

	public function createRoot(?ctx:h2d.Object):Void {
		if (root != null)
			throw "Root already created for " + Type.getClassName(Type.getClass(this));
		root = new h2d.Layers(ctx);
	}

	public function createRootInLayers(ctx:h2d.Layers, layer:Int):Void {
		if (root != null)
			throw "Root already created for " + Type.getClassName(Type.getClass(this));
		root = new h2d.Layers();
		ctx.add(root, layer);
	}

	public function pause():Void {
		paused = true;
	}

	public function resume():Void {
		paused = false;
	}

	public function destroy():Void {
		destroyed = true;
	}

	public function isPaused():Bool {
		if (paused)
			return true;
		return parent != null ? parent.isPaused() : false;
	}

	public function update():Void {}

	public function postUpdate():Void {}

	public function onResize():Void {}

	public function onDispose():Void {}

	public static function updateAll(baseTmod:Float):Void {
		var i = 0;
		while (i < ROOTS.length) {
			_update(ROOTS[i], baseTmod);
			i++;
		}
		i = 0;
		while (i < ROOTS.length) {
			_postUpdate(ROOTS[i]);
			i++;
		}
		_garbageCollect(ROOTS);
	}

	public static function resizeAll():Void {
		for (p in ROOTS)
			_resize(p);
	}

	static function _update(p:Process, parentTmod:Float):Void {
		if (p.destroyed || p.paused)
			return;
		p.tmod = parentTmod * p.speedMod;
		p.ftime += p.tmod;
		p.cd.update(p.tmod / 60.0);
		p.update();
		var i = 0;
		while (i < p.children.length) {
			_update(p.children[i], p.tmod);
			i++;
		}
	}

	static function _postUpdate(p:Process):Void {
		if (p.destroyed || p.paused)
			return;
		p.postUpdate();
		var i = 0;
		while (i < p.children.length) {
			_postUpdate(p.children[i]);
			i++;
		}
	}

	static function _resize(p:Process):Void {
		if (p.destroyed)
			return;
		p.onResize();
		for (c in p.children)
			_resize(c);
	}

	static function _garbageCollect(list:Array<Process>):Void {
		var i = 0;
		while (i < list.length) {
			var p = list[i];
			if (p.destroyed) {
				_dispose(p);
				list.splice(i, 1);
			} else {
				_garbageCollect(p.children);
				i++;
			}
		}
	}

	static function _dispose(p:Process):Void {
		for (c in p.children) {
			c.destroyed = true;
			_dispose(c);
		}
		p.children = [];
		p.onDispose();
		if (p.root != null) {
			p.root.remove();
			p.root = null;
		}
		p.parent = null;
	}
}
