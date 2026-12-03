package en;

import core.Cooldown;
import atk.AttackData;
import level.Level;

/**
 * Base 2D platformer Entity with grid+ratio coordinates (32px cells),
 * 2-cell-tall collision (standing) / 1-cell collision (crouching),
 * separate active (dx, dy) vs knockback (bdx, bdy) velocities,
 * squash & stretch, hit flash, and AttackData combat hook.
 */
class Entity {
	public static var ALL:Array<Entity> = [];

	public var game:Game;
	public var level:Level;
	public var cd:Cooldown;
	public var team:Team;
	public var destroyed:Bool = false;

	public var cx:Int = 0;
	public var cy:Int = 0;
	public var xr:Float = 0.5;
	public var yr:Float = 1.0;

	public var dx:Float = 0;
	public var dy:Float = 0;
	public var bdx:Float = 0;
	public var bdy:Float = 0;

	public var frict:Float = 0.80;
	public var bumpFrict:Float = 0.85;
	public var gravity:Float = 0.026;
	public var hasGravity:Bool = true;
	public var bumpResistance:Float = 1.0;

	public var dir:Int = 1;
	public var radius:Float = 12.0;
	public var hei:Float = 56.0;
	public var isCrouching:Bool = false;
	public var onGround:Bool = false;
	public var dropThroughTimer:Float = 0;

	public var life:Int = 100;
	public var maxLife:Int = 100;

	public var spr:h2d.Bitmap;
	public var sprScaleX:Float = 1.0;
	public var sprScaleY:Float = 1.0;
	public var baseScale:Float = 1.0;
	var hitFlashTimer:Float = 0;

	public var footX(get, never):Float;
	public var footY(get, never):Float;
	public var centerX(get, never):Float;
	public var centerY(get, never):Float;

	inline function get_footX():Float
		return (cx + xr) * Level.GRID;

	inline function get_footY():Float
		return (cy + yr) * Level.GRID;

	inline function get_centerX():Float
		return footX;

	inline function get_centerY():Float
		return footY - hei * 0.5;

	public function new(game:Game, cx:Int, cy:Int, tile:h2d.Tile, team:Team) {
		this.game = game;
		this.level = game.level;
		this.team = team;
		this.cd = new Cooldown();
		setPosGrid(cx, cy, 0.5, 1.0);

		spr = new h2d.Bitmap(tile);
		game.scroller.add(spr, Game.LAYER_ENTITIES);
		ALL.push(this);
	}

	public function setPosGrid(cx:Int, cy:Int, xr:Float = 0.5, yr:Float = 1.0):Void {
		this.cx = cx;
		this.cy = cy;
		this.xr = xr;
		this.yr = yr;
	}

	public function setSquash(sx:Float, sy:Float):Void {
		sprScaleX = sx;
		sprScaleY = sy;
	}

	public function bump(bx:Float, by:Float):Void {
		bdx += bx / bumpResistance;
		bdy += by / bumpResistance;
	}

	public inline function distPx(other:Entity):Float {
		var px = centerX - other.centerX;
		var py = centerY - other.centerY;
		return Math.sqrt(px * px + py * py);
	}

	public function isInvincible():Bool
		return false;

	public function isBlockingAttack(atk:AttackData):Bool
		return false;

	public function takeDamage(atk:AttackData):HitResult {
		if (destroyed)
			return Miss;

		atk.hitX = centerX;
		atk.hitY = centerY;

		if (isInvincible()) {
			atk.hitResult = Miss;
			return Miss;
		}

		if (isBlockingAttack(atk) && !atk.breaksShield) {
			atk.hitResult = Block;
			var pushDir = atk.source != null ? (centerX >= atk.source.centerX ? 1 : -1) : dir;
			bump(pushDir * 0.16, 0);
			game.fx.blockSparks(centerX - dir * 12, centerY, pushDir);
			game.fx.floatText("BLOCK", centerX, footY - hei - 10, 0x77EEFF, 0.78);
			game.camera.shakeS(0.08, 2.0);
			return Block;
		}

		atk.computeFinal();
		life -= atk.finalDmg;
		hitFlashTimer = 0.09;
		setSquash(1.24, 0.80);

		if (atk.knockX != 0 || atk.knockY != 0)
			bump(atk.knockX, atk.knockY);

		onDamaged(atk);

		if (life <= 0) {
			life = 0;
			onDie(atk);
			if (shouldDestroyOnDeath())
				destroy();
		}
		return atk.hitResult;
	}

	function shouldDestroyOnDeath():Bool
		return true;

	function onDamaged(atk:AttackData):Void {}

	function onDie(atk:AttackData):Void {}

	public function destroy():Void {
		if (destroyed)
			return;
		destroyed = true;
		onDispose();
		if (spr != null) {
			spr.remove();
			spr = null;
		}
	}

	function onDispose():Void {}

	public function update(tmod:Float):Void {
		if (destroyed)
			return;
		cd.update(tmod / 60.0);

		if (dropThroughTimer > 0)
			dropThroughTimer -= tmod / 60.0;
		if (hitFlashTimer > 0)
			hitFlashTimer -= tmod / 60.0;

		updateAI(tmod);
		updatePhysics(tmod);
	}

	function updateAI(tmod:Float):Void {}

	function isBodyBlockedX(targetCx:Int):Bool {
		if (level.isSolid(targetCx, cy))
			return true;
		if (!isCrouching && level.isSolid(targetCx, cy - 1))
			return true;
		return false;
	}

	function updatePhysics(tmod:Float):Void {
		var wasOnGround = onGround;

		if (hasGravity && !onGround) {
			dy += gravity * tmod;
			if (dy > 0.68)
				dy = 0.68;
		}

		// Sub-step horizontal movement
		var totalDx = (dx + bdx) * tmod;
		var xSteps = Std.int(Math.max(1, Math.ceil(Math.abs(totalDx) / 0.25)));
		var stepX = totalDx / xSteps;
		for (_ in 0...xSteps) {
			xr += stepX;
			if (xr > 0.68 && isBodyBlockedX(cx + 1)) {
				xr = 0.68;
				dx = 0;
				bdx = 0;
			}
			if (xr < 0.32 && isBodyBlockedX(cx - 1)) {
				xr = 0.32;
				dx = 0;
				bdx = 0;
			}
			while (xr > 1.0) {
				xr -= 1.0;
				cx++;
			}
			while (xr < 0.0) {
				xr += 1.0;
				cx--;
			}
		}

		// Sub-step vertical movement
		onGround = false;
		var totalDy = (dy + bdy) * tmod;
		var ySteps = Std.int(Math.max(1, Math.ceil(Math.abs(totalDy) / 0.25)));
		var stepY = totalDy / ySteps;
		for (_ in 0...ySteps) {
			var prevYr = yr;
			yr += stepY;

			// Ceiling check (head occupies cy-1 when standing, or cy when crouching)
			var headOffset = isCrouching ? 1 : 2;
			if (dy + bdy < 0 && yr < 0.85 && level.isSolid(cx, cy - headOffset)) {
				yr = 0.85;
				dy = 0;
				bdy = 0;
			}

			// Solid floor
			if (yr >= 1.0 && level.isSolid(cx, cy + 1)) {
				yr = 1.0;
				if (!wasOnGround && dy > 0.22)
					onLand(dy);
				dy = 0;
				bdy = 0;
				onGround = true;
			}
			// One-way catwalk
			else if (dropThroughTimer <= 0 && (dy + bdy) >= 0 && prevYr <= 1.0 && yr >= 1.0 && level.isOneWay(cx, cy + 1)) {
				yr = 1.0;
				if (!wasOnGround && dy > 0.22)
					onLand(dy);
				dy = 0;
				bdy = 0;
				onGround = true;
			}

			while (yr > 1.0) {
				yr -= 1.0;
				cy++;
			}
			while (yr < 0.0) {
				yr += 1.0;
				cy--;
			}
		}

		if (!onGround && yr >= 0.99 && (level.isSolid(cx, cy + 1) || (dropThroughTimer <= 0 && level.isOneWay(cx, cy + 1)))) {
			yr = 1.0;
			onGround = true;
		}

		// Friction decay
		dx *= Math.pow(frict, tmod);
		bdx *= Math.pow(bumpFrict, tmod);
		bdy *= Math.pow(bumpFrict, tmod);
		if (Math.abs(dx) < 0.002)
			dx = 0;
		if (Math.abs(bdx) < 0.002)
			bdx = 0;
		if (Math.abs(bdy) < 0.002)
			bdy = 0;
	}

	function onLand(impactDy:Float):Void {
		setSquash(1.18, 0.84);
		game.fx.dustPuff(footX, footY, 5);
	}

	public function postUpdate(tmod:Float):Void {
		if (destroyed || spr == null)
			return;
		sprScaleX += (1.0 - sprScaleX) * Math.min(1.0, 0.22 * tmod);
		sprScaleY += (1.0 - sprScaleY) * Math.min(1.0, 0.22 * tmod);

		spr.x = Math.round(footX);
		spr.y = Math.round(footY);
		spr.scaleX = dir * baseScale * sprScaleX;
		spr.scaleY = baseScale * sprScaleY;

		if (hitFlashTimer > 0) {
			spr.colorAdd = new h3d.Vector(0.85, 0.85, 0.85);
		} else {
			spr.colorAdd = null;
		}
	}
}
