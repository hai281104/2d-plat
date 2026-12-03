package en;

import hxd.Key;
import core.AnimController;
import core.SpriteAssets;
import atk.AttackData;
import level.Level;

enum HeroState {
	Normal;
	Roll;
	WallSlide;
	RopeClimb;
	Attacking;
	PullLever;
	Dead;
}

typedef MoveSpec = {
	var anim:String;
	var dmg:Int;
	var rangeX:Float;
	var rangeY:Float;
	var knockX:Float;
	var knockY:Float;
	var hitStart:Float; // animation progress [0..1]
	var hitEnd:Float;
	var breaksShield:Bool;
	var isSpin:Bool;
	var hitStop:Float;
	var lunge:Float;
	var color:Int;
	var critBonus:Bool;
}

/**
 * Player Martial-Arts Parkour Hero driven by all 22 extracted Male_spritesheet animations:
 * - Run, jump, double-jump, coyote time, jump buffer, landing recovery
 * - Wall-slide & wall-jump on vertical walls
 * - Rope grabbing & up/down climbing
 * - Crouch & crouch-walk
 * - Invincible dodge roll with holographic afterimages (cancels attacks!)
 * - 4-Hit Punch Combo (J/Z/LMB) + 3-Hit Kick & Guard-Break Spin Combo (K/X/RMB)
 * - Rally HP recovery + Focus Surge heal (F/Q) + Lever interaction (E)
 */
class Hero extends Entity {
	public var anim:AnimController;
	public var state:HeroState = Normal;

	public var rallyHp:Float = 100;
	public var focus:Float = 50;
	public var maxFocus:Float = 100;
	public var comboCount:Int = 0;
	public var maxCombo:Int = 0;
	public var comboTimer:Float = 0;

	var rallyDelay:Float = 0;
	var jumpsLeft:Int = 2;
	var wallDir:Int = 0;
	var curMove:MoveSpec = null;
	var moveHitApplied:Bool = false;
	var punchStep:Int = 0;
	var kickStep:Int = 0;
	var queuedAttack:String = ""; // "punch" or "kick"
	var targetLever:LeverData = null;
	var leverTriggered:Bool = false;
	var dustTimer:Float = 0;
	var landAnimTimer:Float = 0;

	static var PUNCH_MOVES:Array<MoveSpec> = [
		{
			anim: "punch_1",
			dmg: 18,
			rangeX: 46,
			rangeY: 42,
			knockX: 0.14,
			knockY: -0.04,
			hitStart: 0.30,
			hitEnd: 0.62,
			breaksShield: false,
			isSpin: false,
			hitStop: 0.035,
			lunge: 0.08,
			color: 0x3CE8FF,
			critBonus: false
		},
		{
			anim: "punch_2",
			dmg: 22,
			rangeX: 48,
			rangeY: 42,
			knockX: 0.18,
			knockY: -0.05,
			hitStart: 0.32,
			hitEnd: 0.65,
			breaksShield: false,
			isSpin: false,
			hitStop: 0.04,
			lunge: 0.10,
			color: 0x55F2FF,
			critBonus: false
		},
		{
			anim: "punch_3",
			dmg: 26,
			rangeX: 50,
			rangeY: 48,
			knockX: 0.20,
			knockY: -0.14,
			hitStart: 0.32,
			hitEnd: 0.66,
			breaksShield: false,
			isSpin: false,
			hitStop: 0.05,
			lunge: 0.12,
			color: 0xFF88DD,
			critBonus: false
		},
		{
			anim: "punch_straight",
			dmg: 38,
			rangeX: 56,
			rangeY: 46,
			knockX: 0.38,
			knockY: -0.12,
			hitStart: 0.34,
			hitEnd: 0.66,
			breaksShield: true,
			isSpin: false,
			hitStop: 0.08,
			lunge: 0.20,
			color: 0xFFE855,
			critBonus: true
		}
	];

	static var KICK_MOVES:Array<MoveSpec> = [
		{
			anim: "kick_low",
			dmg: 22,
			rangeX: 54,
			rangeY: 36,
			knockX: 0.18,
			knockY: -0.04,
			hitStart: 0.30,
			hitEnd: 0.62,
			breaksShield: false,
			isSpin: false,
			hitStop: 0.04,
			lunge: 0.10,
			color: 0x44FFAA,
			critBonus: false
		},
		{
			anim: "kick_high",
			dmg: 30,
			rangeX: 56,
			rangeY: 52,
			knockX: 0.28,
			knockY: -0.16,
			hitStart: 0.34,
			hitEnd: 0.66,
			breaksShield: false,
			isSpin: false,
			hitStop: 0.055,
			lunge: 0.13,
			color: 0x55FFCC,
			critBonus: false
		},
		{
			anim: "kick_spin",
			dmg: 44,
			rangeX: 60,
			rangeY: 54,
			knockX: 0.42,
			knockY: -0.18,
			hitStart: 0.32,
			hitEnd: 0.72,
			breaksShield: true,
			isSpin: true,
			hitStop: 0.09,
			lunge: 0.16,
			color: 0xFFCC44,
			critBonus: true
		}
	];

	public function new(game:Game, cx:Int, cy:Int) {
		anim = SpriteAssets.createController();
		super(game, cx, cy, anim.curTile(), HeroTeam);
		maxLife = 120;
		life = maxLife;
		rallyHp = maxLife;
		hei = 56.0;
		radius = 12.0;
		frict = 0.78;
		gravity = 0.025;
	}

	override public function isInvincible():Bool {
		return state == Dead || cd.has("iframe") || state == Roll;
	}

	override function shouldDestroyOnDeath():Bool
		return false;

	override function onDamaged(atk:AttackData):Void {
		cd.setS("iframe", 0.65);
		rallyDelay = 1.6;
		comboCount = 0;
		comboTimer = 0;
		game.camera.shakeS(0.18, 5.0);
		Boot.ME.hitStop(0.05);
		game.fx.hitSparks(centerX, centerY, -dir, 0xFF4466, 14, false);
		game.fx.floatText("-" + atk.finalDmg, centerX, footY - hei - 12, 0xFF4466, 0.95);
		if (state == RopeClimb || state == WallSlide || state == PullLever) {
			state = Normal;
			hasGravity = true;
		}
	}

	override function onDie(atk:AttackData):Void {
		state = Dead;
		hasGravity = true;
		dx = 0;
		anim.play("death", true);
		Boot.ME.slowMo(0.7, 0.35);
		game.camera.shakeS(0.35, 7.0);
		game.onHeroDied();
	}

	override function onLand(impactDy:Float):Void {
		super.onLand(impactDy);
		jumpsLeft = 2;
		if (impactDy > 0.38 && state == Normal) {
			landAnimTimer = 0.18;
		}
	}

	public function registerHit(dmgDealt:Int):Void {
		comboCount++;
		if (comboCount > maxCombo)
			maxCombo = comboCount;
		comboTimer = 3.2;

		// Charge Focus meter
		focus = Math.min(maxFocus, focus + 9.0);

		// Rally HP recovery (Dead Cells mechanic)
		if (rallyHp > life) {
			var heal = Math.min(rallyHp - life, Math.max(4, dmgDealt * 0.35));
			life = Std.int(Math.min(maxLife, life + Math.round(heal)));
		}
	}

	override function updateAI(tmod:Float):Void {
		var dt = tmod / 60.0;

		// Rally HP decay
		if (rallyDelay > 0) {
			rallyDelay -= dt;
		} else if (rallyHp > life) {
			rallyHp = Math.max(life, rallyHp - 28.0 * dt);
		}
		if (rallyHp < life)
			rallyHp = life;

		// Combo decay
		if (comboTimer > 0) {
			comboTimer -= dt;
			if (comboTimer <= 0) {
				comboCount = 0;
				punchStep = 0;
				kickStep = 0;
			}
		}

		if (landAnimTimer > 0)
			landAnimTimer -= dt;

		if (state == Dead) {
			anim.update(tmod, spr);
			return;
		}

		// Hazard spike check
		if (!isInvincible() && (level.isHazard(cx, cy) || level.isHazard(cx, cy + 1))) {
			var hazAtk = AttackData.alloc(null, HazardTeam, 18).setKnock(-dir * 0.18, -0.45);
			takeDamage(hazAtk);
			hazAtk.recycle();
			dy = -0.44;
			jumpsLeft = 1;
		}

		// Read inputs
		var moveL = Key.isDown(Key.A) || Key.isDown(Key.LEFT);
		var moveR = Key.isDown(Key.D) || Key.isDown(Key.RIGHT);
		var holdUp = Key.isDown(Key.W) || Key.isDown(Key.UP);
		var holdDown = Key.isDown(Key.S) || Key.isDown(Key.DOWN);
		var moveX = (moveR ? 1 : 0) - (moveL ? 1 : 0);

		var jumpPressed = Key.isPressed(Key.SPACE) || Key.isPressed(Key.W) || Key.isPressed(Key.UP);
		var jumpHeld = Key.isDown(Key.SPACE) || Key.isDown(Key.W) || Key.isDown(Key.UP);
		var rollPressed = Key.isPressed(Key.SHIFT) || Key.isPressed(Key.L) || Key.isPressed(Key.C);
		var punchPressed = Key.isPressed(Key.J) || Key.isPressed(Key.Z) || Key.isPressed(Key.MOUSE_LEFT);
		var kickPressed = Key.isPressed(Key.K) || Key.isPressed(Key.X) || Key.isPressed(Key.MOUSE_RIGHT);
		var interactPressed = Key.isPressed(Key.E);
		var healPressed = Key.isPressed(Key.F) || Key.isPressed(Key.Q);

		if (jumpPressed)
			cd.setS("jumpBuf", 0.13);

		// Focus Surge heal (any non-dead state)
		if (healPressed && focus >= 50 && life < maxLife) {
			focus -= 50;
			var amt = Std.int(Math.min(maxLife - life, 42));
			life += amt;
			rallyHp = Math.max(rallyHp, life);
			game.fx.healBurst(footX, footY);
			game.fx.floatText("+" + amt + " HP", centerX, footY - hei - 14, 0x44FF88, 0.95);
			game.camera.shakeS(0.08, 2.0);
		}

		// Coyote time tracking
		if (onGround) {
			cd.setS("coyote", 0.12);
			jumpsLeft = 2;
		}

		// State machine
		switch (state) {
			case PullLever:
				dx *= 0.6;
				if (!leverTriggered && anim.progress() >= 0.45) {
					leverTriggered = true;
					var unlockedAll = level.activateLever(targetLever);
					game.camera.shakeS(0.22, 4.5);
					game.fx.shockwave(footX, footY - 26, 0x38FF88, 0.5);
					if (unlockedAll) {
						game.fx.floatText("LASER GATE DISABLED!", centerX, footY - hei - 24, 0x44FFAA, 1.0);
						game.addScore(250);
					} else {
						game.fx.floatText("SWITCH ACTIVATED (" + level.remainingLevers() + " LEFT)", centerX, footY - hei - 20, 0x66FFBB, 0.9);
						game.addScore(100);
					}
				}
				if (anim.isFinished()) {
					state = Normal;
					targetLever = null;
				}

			case Roll:
				dx = dir * 0.30;
				isCrouching = true;
				hei = 34.0;
				if (!cd.has("rollGhost")) {
					cd.setS("rollGhost", 0.045);
					game.fx.rollGhost(anim.curTile(), footX, footY, dir, 0x3CE8FF);
				}
				if (anim.isFinished()) {
					state = Normal;
					isCrouching = false;
					hei = 56.0;
				}

			case RopeClimb:
				hasGravity = false;
				dx = 0;
				dy = 0;
				xr += (0.5 - xr) * Math.min(1.0, 0.35 * tmod);
				if (moveX != 0)
					dir = moveX;

				var climbSpd = 0.13;
				if (holdUp) {
					if (level.isRope(cx, cy - 1) || yr > 0.35) {
						dy = -climbSpd;
						anim.play("climb_up");
					} else {
						anim.play("rope_hang");
					}
				} else if (holdDown) {
					if (level.isRope(cx, cy + 1) || !level.isSolid(cx, cy + 1)) {
						dy = climbSpd * 1.15;
						anim.play("climb_down");
					}
				} else {
					anim.play("rope_hang");
				}

				// Dismount rope if jumped or left rope tiles
				if (Key.isPressed(Key.SPACE) || !level.isRope(cx, cy)) {
					state = Normal;
					hasGravity = true;
					cd.setS("ropeCooldown", 0.25);
					if (Key.isPressed(Key.SPACE)) {
						dy = -0.44;
						dx = moveX * 0.22;
						jumpsLeft = 1;
						anim.play("jump", true);
						game.fx.dustPuff(footX, footY, 4);
					}
				}

			case WallSlide:
				if (onGround || !level.isWallClimbable(cx + wallDir, cy - 1)) {
					state = Normal;
				} else {
					dir = wallDir;
					if (dy > 0.08)
						dy = 0.08;
					if (!cd.has("wallSpark")) {
						cd.setS("wallSpark", 0.08);
						game.fx.wallSpark(footX + wallDir * 12, centerY, wallDir);
					}
					anim.play("wall_hang");

					// Wall jump!
					if (cd.has("jumpBuf")) {
						cd.unset("jumpBuf");
						state = Normal;
						dir = -wallDir;
						dx = -wallDir * 0.27;
						dy = -0.47;
						jumpsLeft = 1;
						cd.setS("wallJumpLock", 0.14);
						anim.play("wall_jump", true);
						game.fx.dustPuff(footX + wallDir * 10, centerY, 6);
						setSquash(0.82, 1.2);
					} else if (moveX == -wallDir && !cd.has("wallStick")) {
						state = Normal;
					}
				}

			case Attacking:
				// Roll can cancel any attack immediately for Dead Cells responsiveness!
				if (rollPressed && !cd.has("rollCd")) {
					startRoll(moveX);
				} else {
					if (punchPressed)
						queuedAttack = "punch";
					if (kickPressed)
						queuedAttack = "kick";

					if (curMove != null) {
						var p = anim.progress();
						if (!moveHitApplied && p >= curMove.hitStart && p <= curMove.hitEnd) {
							moveHitApplied = true;
							executeAttackHitbox(curMove);
						}
						// Early combo chain at 72% progress
						if (queuedAttack != "" && p >= 0.72) {
							var next = queuedAttack;
							queuedAttack = "";
							if (next == "punch")
								startPunch(moveX);
							else
								startKick(moveX);
						} else if (anim.isFinished()) {
							state = Normal;
							curMove = null;
							queuedAttack = "";
						}
					} else {
						state = Normal;
					}
				}

			case Normal:
				hasGravity = true;

				// Interact with Lever or Exit Portal
				if (interactPressed && onGround) {
					var lv = level.findNearestLever(footX, footY - 16);
					if (lv != null) {
						state = PullLever;
						targetLever = lv;
						leverTriggered = false;
						dx = 0;
						dir = ((lv.cx + 0.5) * Level.GRID >= footX) ? 1 : -1;
						anim.play("pull_lever", true);
						anim.update(tmod, spr);
						return;
					} else if (level.exitOpen && level.isNearExit(footX, footY)) {
						game.completeSector();
						return;
					}
				}

				// Grab nearby rope
				if (holdUp && !cd.has("ropeCooldown") && (level.isRope(cx, cy) || level.isRope(cx, cy - 1))) {
					state = RopeClimb;
					hasGravity = false;
					dx = 0;
					dy = 0;
					jumpsLeft = 2;
					anim.play("rope_hang", true);
					anim.update(tmod, spr);
					return;
				}

				// Dodge roll
				if (rollPressed && !cd.has("rollCd")) {
					startRoll(moveX);
					anim.update(tmod, spr);
					return;
				}

				// Martial Arts Attacks
				if (punchPressed) {
					startPunch(moveX);
					anim.update(tmod, spr);
					return;
				}
				if (kickPressed) {
					startKick(moveX);
					anim.update(tmod, spr);
					return;
				}

				// Crouching
				isCrouching = onGround && holdDown;
				hei = isCrouching ? 34.0 : 56.0;

				// Horizontal run / air control
				if (!cd.has("wallJumpLock")) {
					if (moveX != 0) {
						dir = moveX;
						var maxSpd = isCrouching ? 0.11 : (onGround ? 0.22 : 0.20);
						var accel = onGround ? 0.055 : 0.032;
						dx += moveX * accel * tmod;
						if (Math.abs(dx) > maxSpd)
							dx = moveX * maxSpd;
					}
				}

				// Drop through one-way platform (Down + Space)
				if (holdDown && Key.isPressed(Key.SPACE) && onGround && level.isOneWay(cx, cy + 1)) {
					dropThroughTimer = 0.22;
					onGround = false;
					yr = 1.05;
					dy = 0.14;
					cd.unset("jumpBuf");
				}
				// Normal jump / Double jump
				else if (cd.has("jumpBuf")) {
					if (cd.has("coyote")) {
						cd.unset("jumpBuf");
						cd.unset("coyote");
						dy = -0.49;
						onGround = false;
						jumpsLeft = 1;
						isCrouching = false;
						hei = 56.0;
						setSquash(0.84, 1.18);
						game.fx.dustPuff(footX, footY, 6);
						anim.play("jump", true);
					} else if (jumpsLeft > 0) {
						cd.unset("jumpBuf");
						dy = -0.45;
						jumpsLeft--;
						setSquash(0.86, 1.16);
						game.fx.shockwave(footX, footY - 4, 0x3CE8FF, 0.35);
						anim.play("jump", true);
					}
				}

				// Variable jump height cut
				if (!jumpHeld && dy < -0.18) {
					dy *= Math.pow(0.82, tmod);
				}

				// Check wall slide entry
				if (!onGround && dy > 0.02 && moveX != 0 && level.isWallClimbable(cx + moveX, cy - 1)) {
					if ((moveX > 0 && xr >= 0.58) || (moveX < 0 && xr <= 0.42)) {
						state = WallSlide;
						wallDir = moveX;
						cd.setS("wallStick", 0.15);
						anim.play("wall_hang", true);
					}
				}

				// Locomotion animation selection
				if (state == Normal) {
					if (!onGround) {
						if (dy < -0.04) {
							if (anim.curName != "wall_jump")
								anim.play("jump");
						} else {
							anim.play("fall");
						}
					} else if (isCrouching) {
						if (Math.abs(dx) > 0.03)
							anim.play("crouch_walk");
						else
							anim.play("crouch");
					} else if (Math.abs(dx) > 0.04) {
						anim.play("run");
						dustTimer -= dt;
						if (dustTimer <= 0) {
							dustTimer = 0.22;
							game.fx.dustPuff(footX - dir * 8, footY, 2);
						}
					} else if (landAnimTimer > 0) {
						anim.play("land");
					} else {
						anim.play("idle");
					}
				}

			case Dead:
		}

		anim.update(tmod, spr);
	}

	function startRoll(moveX:Int):Void {
		if (moveX != 0)
			dir = moveX;
		state = Roll;
		hasGravity = true;
		curMove = null;
		queuedAttack = "";
		cd.setS("rollCd", 0.55);
		cd.setS("iframe", 0.38);
		dx = dir * 0.30;
		anim.play("roll", true);
		game.fx.dustPuff(footX, footY, 6);
	}

	function startPunch(moveX:Int):Void {
		if (moveX != 0)
			dir = moveX;
		if (!cd.has("comboWindow"))
			punchStep = 0;
		var spec = PUNCH_MOVES[punchStep % PUNCH_MOVES.length];
		punchStep = (punchStep + 1) % PUNCH_MOVES.length;
		kickStep = 0;
		beginMove(spec);
	}

	function startKick(moveX:Int):Void {
		if (moveX != 0)
			dir = moveX;
		var spec:MoveSpec;
		if (!onGround) {
			// Aerial tornado spin kick!
			spec = KICK_MOVES[2];
			dy = Math.min(dy, -0.08);
		} else {
			if (!cd.has("comboWindow"))
				kickStep = 0;
			spec = KICK_MOVES[kickStep % KICK_MOVES.length];
			kickStep = (kickStep + 1) % KICK_MOVES.length;
		}
		punchStep = 0;
		beginMove(spec);
	}

	function beginMove(spec:MoveSpec):Void {
		state = Attacking;
		isCrouching = false;
		hei = 56.0;
		curMove = spec;
		moveHitApplied = false;
		queuedAttack = "";
		cd.setS("comboWindow", 0.85);
		dx = dir * spec.lunge;
		anim.play(spec.anim, true);
	}

	function executeAttackHitbox(spec:MoveSpec):Void {
		var hx = centerX + (spec.isSpin ? 0 : dir * (spec.rangeX * 0.45));
		var hy = centerY;
		game.fx.strikeArc(centerX + dir * (spec.isSpin ? 0 : 14), centerY - 2, dir, spec.rangeX * 0.72, spec.color, spec.breaksShield, spec.isSpin);

		var hitAny = false;
		for (e in Entity.ALL) {
			if (e.destroyed || e.team != MobTeam)
				continue;
			var dxPx = e.centerX - hx;
			var dyPx = Math.abs(e.centerY - hy);
			var inReachX = spec.isSpin ? (Math.abs(dxPx) <= spec.rangeX) : (dxPx * dir >= -16 && Math.abs(dxPx) <= spec.rangeX);
			if (inReachX && dyPx <= spec.rangeY) {
				var atk = AttackData.alloc(this, HeroTeam, spec.dmg);
				atk.breaksShield = spec.breaksShield;
				atk.hitStopSec = spec.hitStop;
				var knockDir = spec.isSpin ? (e.centerX >= centerX ? 1 : -1) : dir;
				atk.setKnock(knockDir * spec.knockX, spec.knockY);

				// Backstab CRIT or Combo Finisher CRIT!
				var isBackstab = (e.dir == dir) && ((e.centerX - centerX) * dir > 0);
				if (isBackstab) {
					atk.setCrit(1.5, "BACKSTAB!");
				} else if (spec.critBonus || comboCount >= 5) {
					atk.setCrit(1.35, "CRIT!");
				}

				var res = e.takeDamage(atk);
				if (res == Hit || res == Crit) {
					hitAny = true;
					registerHit(atk.finalDmg);
					game.fx.hitSparks(e.centerX, e.centerY, knockDir, atk.isCrit ? 0xFFE855 : spec.color, atk.isCrit ? 16 : 10, atk.isCrit);
					game.fx.floatText((atk.isCrit ? atk.label + " " : "") + atk.finalDmg, e.centerX, e.footY - e.hei - 10,
						atk.isCrit ? 0xFFE855 : 0xFFFFFF, atk.isCrit ? 0.95 : 0.8);
					if (spec.isSpin)
						game.fx.shockwave(centerX, centerY, spec.color, 0.45);
				}
				atk.recycle();
			}
		}

		if (hitAny) {
			Boot.ME.hitStop(spec.hitStop);
			game.camera.shakeS(spec.breaksShield ? 0.14 : 0.08, spec.breaksShield ? 4.2 : 2.2);
			game.camera.bumpDir(dir, spec.breaksShield ? 5.0 : 2.8);
		}
	}

	override public function postUpdate(tmod:Float):Void {
		super.postUpdate(tmod);
		if (spr != null && cd.has("iframe") && state != Roll && state != Dead) {
			spr.alpha = (Std.int(cd.getS("iframe") * 24) % 2 == 0) ? 0.55 : 1.0;
		} else if (spr != null) {
			spr.alpha = 1.0;
		}
	}
}
