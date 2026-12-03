package en;

import core.PixelArt;
import level.Level;

/**
 * Collectible cyber-energy orb that floats or bounces, magnetizes toward the Hero,
 * and awards Score + Focus energy for Focus Surge healing.
 */
class EnergyOrb {
	public static var ALL:Array<EnergyOrb> = [];

	var game:Game;
	var bmp:h2d.Bitmap;
	var glow:h2d.Bitmap;
	public var x:Float;
	public var y:Float;
	var vx:Float;
	var vy:Float;
	var floating:Bool;
	var phase:Float;
	public var destroyed:Bool = false;

	public function new(game:Game, x:Float, y:Float, vx:Float = 0, vy:Float = 0, floating:Bool = false) {
		this.game = game;
		this.x = x;
		this.y = y;
		this.vx = vx;
		this.vy = vy;
		this.floating = floating;
		this.phase = Math.random() * 6.28;

		glow = new h2d.Bitmap(PixelArt.glowTile);
		glow.blendMode = Add;
		glow.color.setColor(0xFF3CE8FF);
		glow.alpha = 0.45;
		glow.setScale(0.55);
		game.scroller.add(glow, Game.LAYER_FX_ADD);

		bmp = new h2d.Bitmap(PixelArt.orbTile);
		game.scroller.add(bmp, Game.LAYER_PROPS);

		ALL.push(this);
	}

	public function update(tmod:Float):Void {
		if (destroyed)
			return;
		phase += 0.1 * tmod;

		var hero = game.hero;
		if (hero != null && !hero.destroyed && hero.state != Dead) {
			var dx = hero.centerX - x;
			var dy = hero.centerY - y;
			var distSq = dx * dx + dy * dy;

			// Magnet pull when close
			if (distSq < 78 * 78) {
				var dist = Math.sqrt(distSq);
				if (dist < 18) {
					collect(hero);
					return;
				}
				x += (dx / dist) * 3.2 * tmod;
				y += (dy / dist) * 3.2 * tmod;
				floating = true;
			}
		}

		if (!floating) {
			vy += 0.14 * tmod;
			vx *= Math.pow(0.95, tmod);
			x += vx * tmod;
			y += vy * tmod;
			var cx = Std.int(x / Level.GRID);
			var cy = Std.int((y + 6) / Level.GRID);
			if (vy > 0 && (game.level.isSolid(cx, cy) || game.level.isOneWay(cx, cy))) {
				y = cy * Level.GRID - 8;
				vy = -vy * 0.45;
				if (Math.abs(vy) < 0.4) {
					vy = 0;
					floating = true;
				}
			}
		}

		var bob = floating ? Math.sin(phase) * 3.0 : 0.0;
		bmp.x = x;
		bmp.y = y + bob;
		glow.x = x;
		glow.y = y + bob;
	}

	function collect(hero:Hero):Void {
		hero.focus = Math.min(hero.maxFocus, hero.focus + 15);
		game.addScore(50);
		game.fx.hitSparks(x, y, 1, 0x44FFEE, 6, false);
		game.fx.floatText("+50", x, y - 10, 0x66FFEE, 0.72);
		destroy();
	}

	public function destroy():Void {
		if (destroyed)
			return;
		destroyed = true;
		if (bmp != null)
			bmp.remove();
		if (glow != null)
			glow.remove();
	}

	public static function clearAll():Void {
		for (o in ALL)
			o.destroy();
		ALL = [];
	}
}
