import core.Process;
import core.PixelArt;
import level.Level;

private class Particle {
	public var bmp:h2d.Bitmap;
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var gx:Float = 0;
	public var gy:Float = 0;
	public var frict:Float = 0.94;
	public var life:Float = 0;
	public var maxLife:Float = 1;
	public var fadeOut:Bool = true;
	public var scaleVel:Float = 0;
	public var bounceFloor:Bool = false;
	public var active:Bool = false;

	public function new(parent:h2d.Object) {
		bmp = new h2d.Bitmap(PixelArt.pixel, parent);
		bmp.visible = false;
	}
}

private class FloatingText {
	public var tf:h2d.Text;
	public var vy:Float = -0.9;
	public var life:Float = 0;
	public var maxLife:Float = 0.72;

	public function new(parent:h2d.Object, str:String, x:Float, y:Float, color:Int, scale:Float) {
		tf = new h2d.Text(hxd.res.DefaultFont.get(), parent);
		tf.text = str;
		tf.textAlign = Center;
		tf.textColor = color;
		tf.dropShadow = {
			dx: 1,
			dy: 1,
			color: 0x000000,
			alpha: 0.95
		};
		tf.setScale(scale);
		tf.x = x;
		tf.y = y;
		life = maxLife;
	}
}

/**
 * Pooled particle, martial-arts strike arc, dodge ghost, shockwave,
 * neon rain/sparks, and floating combat text Process.
 */
class Fx extends Process {
	var normalLayer:h2d.Object;
	var addLayer:h2d.Object;
	var textLayer:h2d.Object;
	var level:Level;

	var pool:Array<Particle> = [];
	var texts:Array<FloatingText> = [];
	var arcs:Array<{g:h2d.Graphics, life:Float, maxLife:Float}> = [];

	public function new(parent:Process, scroller:h2d.Layers, level:Level) {
		super(parent);
		this.level = level;
		normalLayer = new h2d.Object();
		addLayer = new h2d.Object();
		textLayer = new h2d.Object();

		scroller.add(normalLayer, Game.LAYER_FX_NORMAL);
		scroller.add(addLayer, Game.LAYER_FX_ADD);
		scroller.add(textLayer, Game.LAYER_FX_TEXT);

		for (_ in 0...260) {
			pool.push(new Particle(normalLayer));
		}
	}

	function alloc(tile:h2d.Tile, x:Float, y:Float, color:Int, lifeSec:Float, additive:Bool):Particle {
		var p:Particle = null;
		for (cand in pool) {
			if (!cand.active) {
				p = cand;
				break;
			}
		}
		if (p == null)
			p = pool[0];

		var targetParent = additive ? addLayer : normalLayer;
		if (p.bmp.parent != targetParent)
			targetParent.addChild(p.bmp);

		p.active = true;
		p.bmp.visible = true;
		p.bmp.tile = tile;
		p.bmp.x = x;
		p.bmp.y = y;
		p.bmp.rotation = 0;
		p.bmp.setScale(1);
		p.bmp.alpha = 1;
		p.bmp.color.setColor(0xFF000000 | (color & 0xFFFFFF));
		p.bmp.blendMode = additive ? Add : Alpha;
		p.vx = 0;
		p.vy = 0;
		p.gx = 0;
		p.gy = 0;
		p.frict = 0.94;
		p.life = lifeSec;
		p.maxLife = lifeSec;
		p.fadeOut = true;
		p.scaleVel = 0;
		p.bounceFloor = false;
		return p;
	}

	public function strikeArc(x:Float, y:Float, dir:Int, radius:Float, color:Int, heavy:Bool, spin:Bool = false):Void {
		var g = new h2d.Graphics(addLayer);
		g.x = x;
		g.y = y;
		g.blendMode = Add;

		var startAng = spin ? 0.0 : (dir > 0 ? -1.1 : Math.PI - 1.1);
		var endAng = spin ? Math.PI * 2.0 : (dir > 0 ? 0.95 : Math.PI + 0.95);
		var thick = heavy ? 9.0 : 5.5;

		g.beginFill(color, 0.85);
		var steps = spin ? 18 : 10;
		for (i in 0...steps + 1) {
			var a = startAng + (endAng - startAng) * (i / steps);
			var px = Math.cos(a) * radius;
			var py = Math.sin(a) * (radius * (spin ? 0.45 : 0.65));
			if (i == 0)
				g.moveTo(px, py);
			else
				g.lineTo(px, py);
		}
		var i = steps;
		while (i >= 0) {
			var a = startAng + (endAng - startAng) * (i / steps);
			var taper = spin ? 0.75 : Math.sin((i / steps) * Math.PI);
			var rInner = radius - thick * taper;
			g.lineTo(Math.cos(a) * rInner, Math.sin(a) * (rInner * (spin ? 0.45 : 0.65)));
			i--;
		}
		g.endFill();

		arcs.push({g: g, life: heavy ? 0.16 : 0.11, maxLife: heavy ? 0.16 : 0.11});
	}

	public function hitSparks(x:Float, y:Float, dir:Int, color:Int, count:Int = 12, isCrit:Bool = false):Void {
		for (_ in 0...count) {
			var p = alloc(PixelArt.pixel, x, y, color, 0.22 + Math.random() * 0.24, true);
			var spd = (isCrit ? 3.2 : 2.0) + Math.random() * 3.2;
			var ang = (dir > 0 ? 0 : Math.PI) + (Math.random() - 0.5) * 1.45;
			p.vx = Math.cos(ang) * spd;
			p.vy = Math.sin(ang) * spd - 1.0;
			p.gy = 0.16;
			p.frict = 0.95;
			p.bounceFloor = true;
			p.bmp.scaleX = isCrit ? 3.4 : 2.2;
			p.bmp.scaleY = isCrit ? 1.8 : 1.4;
		}
		if (isCrit) {
			var flash = alloc(PixelArt.glowTile, x, y, 0xFFE866, 0.2, true);
			flash.bmp.setScale(1.1);
			flash.scaleVel = 0.08;
		}
	}

	public function impactBurst(x:Float, y:Float, dir:Int, color:Int, count:Int = 14):Void {
		for (_ in 0...count) {
			var p = alloc(PixelArt.pixel, x, y, color, 0.32 + Math.random() * 0.3, false);
			p.vx = dir * (0.9 + Math.random() * 2.8) + (Math.random() - 0.5) * 1.6;
			p.vy = -1.2 - Math.random() * 2.4;
			p.gy = 0.2;
			p.frict = 0.96;
			p.bounceFloor = true;
			var s = 1.6 + Math.random() * 1.8;
			p.bmp.setScale(s);
		}
	}

	public function blockSparks(x:Float, y:Float, dir:Int):Void {
		hitSparks(x, y, -dir, 0x66EEFF, 14, false);
		shockwave(x, y, 0x66EEFF, 0.45);
	}

	public function dustPuff(x:Float, y:Float, count:Int = 5):Void {
		for (_ in 0...count) {
			var p = alloc(PixelArt.pixel, x + (Math.random() - 0.5) * 10, y - 2, 0x8BA0BD, 0.22 + Math.random() * 0.18, false);
			p.vx = (Math.random() - 0.5) * 1.5;
			p.vy = -0.35 - Math.random() * 0.85;
			p.frict = 0.9;
			p.bmp.setScale(2.0 + Math.random() * 1.4);
			p.bmp.alpha = 0.65;
		}
	}

	public function wallSpark(x:Float, y:Float, wallDir:Int):Void {
		var p = alloc(PixelArt.pixel, x, y, 0x66F0FF, 0.18 + Math.random() * 0.14, true);
		p.vx = -wallDir * (0.6 + Math.random() * 1.2);
		p.vy = -0.6 - Math.random() * 0.9;
		p.gy = 0.12;
		p.bmp.setScale(1.4);
	}

	public function rollGhost(tile:h2d.Tile, x:Float, y:Float, dir:Int, color:Int = 0x3CE8FF):Void {
		var p = alloc(tile, x, y, color, 0.18, true);
		p.bmp.scaleX = dir;
		p.bmp.alpha = 0.42;
		p.frict = 1.0;
	}

	public function shockwave(x:Float, y:Float, color:Int, startScale:Float = 0.4):Void {
		var p = alloc(PixelArt.ringTile, x, y, color, 0.28, true);
		p.bmp.setScale(startScale);
		p.scaleVel = 0.16;
	}

	public function healBurst(x:Float, y:Float):Void {
		shockwave(x, y - 28, 0x44FF88, 0.4);
		for (_ in 0...18) {
			var p = alloc(PixelArt.pixel, x + (Math.random() - 0.5) * 22, y - Math.random() * 48, 0x55FF99, 0.45 + Math.random() * 0.25, true);
			p.vy = -0.8 - Math.random() * 1.5;
			p.vx = (Math.random() - 0.5) * 0.7;
			p.bmp.setScale(2.0);
		}
	}

	public function ambientMote(x:Float, y:Float, sector:Int):Void {
		switch (sector) {
			case 0:
				// Diagonal neon rain / cyber dust
				var p = alloc(PixelArt.pixel, x, y, 0x5CE8FF, 1.4 + Math.random() * 0.8, true);
				p.vx = -0.9;
				p.vy = 2.8 + Math.random() * 1.2;
				p.frict = 1.0;
				p.bmp.scaleX = 0.8;
				p.bmp.scaleY = 4.5;
				p.bmp.alpha = 0.35;
			case 1:
				// Rising foundry embers
				var p = alloc(PixelArt.pixel, x, y + 260, Math.random() < 0.5 ? 0xFF7722 : 0xFFCC44, 2.2 + Math.random() * 1.2, true);
				p.vx = (Math.random() - 0.5) * 0.6;
				p.vy = -0.5 - Math.random() * 0.8;
				p.frict = 0.99;
				p.bmp.setScale(1.4);
			default:
				// Floating violet/gold spire energy motes
				var p = alloc(PixelArt.pixel, x, y + Math.random() * 280, Math.random() < 0.5 ? 0xFFD147 : 0xB877FF, 2.4 + Math.random() * 1.4, true);
				p.vx = (Math.random() - 0.5) * 0.3;
				p.vy = -0.25 - Math.random() * 0.35;
				p.frict = 0.99;
				p.bmp.setScale(1.5);
		}
	}

	public function floatText(str:String, x:Float, y:Float, color:Int = 0xFFFFFF, scale:Float = 0.85):Void {
		texts.push(new FloatingText(textLayer, str, x + (Math.random() - 0.5) * 8, y, color, scale));
	}

	override function update():Void {
		var dt = tmod / 60.0;

		for (p in pool) {
			if (!p.active)
				continue;
			p.life -= dt;
			if (p.life <= 0) {
				p.active = false;
				p.bmp.visible = false;
				continue;
			}
			p.vx += p.gx * tmod;
			p.vy += p.gy * tmod;
			var f = Math.pow(p.frict, tmod);
			p.vx *= f;
			p.vy *= f;

			var nx = p.bmp.x + p.vx * tmod;
			var ny = p.bmp.y + p.vy * tmod;

			if (p.bounceFloor && p.vy > 0) {
				var cx = Std.int(nx / Level.GRID);
				var cy = Std.int(ny / Level.GRID);
				if (level.isSolid(cx, cy)) {
					ny = cy * Level.GRID - 1;
					p.vy = -p.vy * 0.45;
					p.vx *= 0.7;
				}
			}

			p.bmp.x = nx;
			p.bmp.y = ny;

			if (p.scaleVel != 0) {
				p.bmp.scaleX += p.scaleVel * tmod;
				p.bmp.scaleY += p.scaleVel * tmod;
			}
			if (p.fadeOut) {
				p.bmp.alpha = Math.max(0, p.life / p.maxLife);
			}
		}

		var i = 0;
		while (i < arcs.length) {
			var s = arcs[i];
			s.life -= dt;
			if (s.life <= 0) {
				s.g.remove();
				arcs.splice(i, 1);
			} else {
				s.g.alpha = s.life / s.maxLife;
				i++;
			}
		}

		i = 0;
		while (i < texts.length) {
			var ft = texts[i];
			ft.life -= dt;
			if (ft.life <= 0) {
				ft.tf.remove();
				texts.splice(i, 1);
			} else {
				ft.tf.y += ft.vy * tmod;
				ft.vy *= Math.pow(0.92, tmod);
				ft.tf.alpha = Math.min(1.0, (ft.life / ft.maxLife) * 1.8);
				i++;
			}
		}
	}
}
