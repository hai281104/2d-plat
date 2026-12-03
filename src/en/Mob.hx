package en;

import core.AnimController;
import core.PixelArt;
import core.SpriteAssets;
import atk.AttackData;
import level.Level;

enum MobKind {
	Striker;
	Bruiser;
	Acrobat;
	ApexBoss;
}

enum MobAIState {
	Patrol;
	Chase;
	Telegraph;
	Attack;
	Dodge;
	Stunned;
	Dying;
}

/**
 * Enemy Martial Artists & Sector Boss using the same high-FPS spritesheet pack
 * with distinct color palettes, energy shields, '!' telegraphs, overhead HP bars,
 * and archetype-specific behaviors.
 */
class Mob extends Entity {
	public var kind:MobKind;
	public var anim:AnimController;
	public var aiState:MobAIState = Patrol;

	var tintColor:Int = 0xFF4466;
	var moveSpeed:Float = 0.12;
	var detectRange:Float = 240;
	var attackRange:Float = 52;
	var attackDmg:Int = 14;
	var hasFrontShield:Bool = false;
	var shieldBroken:Bool = false;

	var curAttackAnim:String = "punch_1";
	var attackHitDone:Bool = false;
	var attackSpin:Bool = false;
	var attackKnock:Float = 0.22;
	var patrolDir:Int = 1;
	var phase2:Bool = false;

	// Visual widgets attached to entity
	var uiRoot:h2d.Object;
	var hpBg:h2d.Bitmap;
	var hpFill:h2d.Bitmap;
	var telegraphText:h2d.Text;
	var shieldGraphic:h2d.Graphics;

	public function new(game:Game, cx:Int, cy:Int, kindStr:String) {
		this.kind = switch (kindStr) {
			case "bruiser": Bruiser;
			case "acrobat": Acrobat;
			case "boss": ApexBoss;
			default: Striker;
		};
		anim = SpriteAssets.createController();
		super(game, cx, cy, anim.curTile(), MobTeam);

		switch (kind) {
			case Striker:
				maxLife = 75;
				moveSpeed = 0.13;
				attackDmg = 14;
				attackRange = 50;
				tintColor = 0xFF5566;
				baseScale = 1.0;
				hei = 56.0;
			case Bruiser:
				maxLife = 135;
				moveSpeed = 0.09;
				attackDmg = 22;
				attackRange = 54;
				tintColor = 0xFFAA33;
				hasFrontShield = true;
				bumpResistance = 1.6;
				baseScale = 1.12;
				hei = 62.0;
			case Acrobat:
				maxLife = 90;
				moveSpeed = 0.16;
				attackDmg = 18;
				attackRange = 56;
				tintColor = 0xCC66FF;
				baseScale = 1.0;
				hei = 56.0;
			case ApexBoss:
				maxLife = 360;
				moveSpeed = 0.16;
				attackDmg = 24;
				attackRange = 64;
				tintColor = 0xFFD84D;
				bumpResistance = 2.0;
				detectRange = 420;
				baseScale = 1.24;
				hei = 68.0;
		}
		life = maxLife;
		spr.color.setColor(0xFF000000 | tintColor);

		// Overhead HP bar, telegraph '!', and optional energy shield
		uiRoot = new h2d.Object();
		game.scroller.add(uiRoot, Game.LAYER_FX_TEXT);

		if (kind != ApexBoss) {
			hpBg = new h2d.Bitmap(PixelArt.pixel, uiRoot);
			hpBg.scaleX = 16;
			hpBg.scaleY = 2.5;
			hpBg.color.setColor(0xCC0D121E);
			hpBg.x = -16;
			hpBg.y = -hei - 12;

			hpFill = new h2d.Bitmap(PixelArt.pixel, uiRoot);
			hpFill.scaleX = 15;
			hpFill.scaleY = 1.5;
			hpFill.color.setColor(0xFF000000 | tintColor);
			hpFill.x = -15;
			hpFill.y = -hei - 11;
		}

		telegraphText = new h2d.Text(hxd.res.DefaultFont.get(), uiRoot);
		telegraphText.text = "!";
		telegraphText.textAlign = Center;
		telegraphText.textColor = 0xFF3344;
		telegraphText.setScale(1.3);
		telegraphText.y = -hei - 32;
		telegraphText.visible = false;

		if (hasFrontShield) {
			shieldGraphic = new h2d.Graphics(uiRoot);
			redrawShield();
		}
	}

	function redrawShield():Void {
		if (shieldGraphic == null)
			return;
		shieldGraphic.clear();
		if (!hasFrontShield || shieldBroken || aiState == Dying || aiState == Stunned)
			return;
		shieldGraphic.lineStyle(2.5, 0x55EEFF, 0.9);
		shieldGraphic.beginFill(0x33CCFF, 0.22);
		shieldGraphic.drawRect(dir > 0 ? 12 : -20, -hei + 6, 8, hei - 12);
		shieldGraphic.endFill();
	}

	override public function isBlockingAttack(atk:AttackData):Bool {
		if (!hasFrontShield || shieldBroken || aiState == Stunned || aiState == Dying)
			return false;
		if (atk.source == null)
			return false;
		// Only blocks frontal attacks! Backstabs bypass shield!
		var attackerInFront = (atk.source.centerX - centerX) * dir > 0;
		return attackerInFront;
	}

	override function shouldDestroyOnDeath():Bool
		return false;

	override function onDamaged(atk:AttackData):Void {
		if (aiState == Dying)
			return;

		// Guard break!
		if (hasFrontShield && !shieldBroken && atk.breaksShield) {
			shieldBroken = true;
			aiState = Stunned;
			cd.setS("stun", 1.5);
			redrawShield();
			game.fx.shockwave(centerX, centerY, 0x66EEFF, 0.6);
			game.fx.floatText("GUARD BREAK!", centerX, footY - hei - 22, 0x66EEFF, 0.95);
			Boot.ME.hitStop(0.08);
		} else if (kind != ApexBoss && aiState != Attack && aiState != Telegraph) {
			cd.setS("hurtPause", 0.14);
		}

		// Boss Phase 2 transition at 50% HP
		if (kind == ApexBoss && !phase2 && life <= maxLife * 0.5) {
			phase2 = true;
			moveSpeed = 0.20;
			tintColor = 0xFF5522;
			spr.color.setColor(0xFFFF5522);
			game.fx.shockwave(centerX, centerY, 0xFF5522, 0.7);
			game.fx.floatText("APEX OVERDRIVE!", centerX, footY - hei - 28, 0xFFCC44, 1.1);
			game.camera.shakeS(0.3, 6.0);
			Boot.ME.hitStop(0.08);
		}

		// Face attacker when hit
		if (atk.source != null && aiState != Stunned) {
			dir = atk.source.centerX >= centerX ? 1 : -1;
		}
	}

	override function onDie(atk:AttackData):Void {
		aiState = Dying;
		telegraphText.visible = false;
		if (shieldGraphic != null)
			shieldGraphic.clear();
		if (hpBg != null)
			hpBg.visible = false;
		if (hpFill != null)
			hpFill.visible = false;
		dx = 0;
		anim.play("death", true);
		game.fx.impactBurst(centerX, centerY, atk.source != null ? atk.source.dir : dir, tintColor, 20);
		game.fx.shockwave(centerX, centerY, tintColor, 0.45);

		// Spawn collectible energy orbs
		var orbCount = kind == ApexBoss ? 8 : (kind == Bruiser ? 3 : 2);
		for (i in 0...orbCount) {
			new EnergyOrb(game, centerX + (Math.random() - 0.5) * 20, centerY - 10, (Math.random() - 0.5) * 2.4, -2.0 - Math.random() * 1.8);
		}

		var pts = switch (kind) {
			case Striker: 150;
			case Bruiser: 250;
			case Acrobat: 220;
			case ApexBoss: 1500;
		};
		game.addScore(pts);

		if (kind == ApexBoss) {
			Boot.ME.slowMo(0.85, 0.3);
			game.camera.shakeS(0.4, 7.0);
			game.fx.floatText("APEX MASTER DEFEATED!", centerX, footY - hei - 26, 0xFFD147, 1.15);
			level.unlockGateAndExit();
		}
	}

	override function onDispose():Void {
		if (uiRoot != null) {
			uiRoot.remove();
			uiRoot = null;
		}
	}

	override function updateAI(tmod:Float):Void {
		if (aiState == Dying) {
			anim.update(tmod, spr);
			if (anim.isFinished()) {
				if (!cd.has("corpseFade"))
					cd.setS("corpseFade", 0.65);
				spr.alpha = Math.max(0, cd.getS("corpseFade") / 0.65);
				if (cd.getS("corpseFade") <= 0.02)
					destroy();
			}
			return;
		}

		var hero = game.hero;
		if (hero == null || hero.destroyed || hero.state == Dead) {
			anim.play("idle");
			anim.update(tmod, spr);
			return;
		}

		var dxToHero = hero.centerX - centerX;
		var dyToHero = hero.centerY - centerY;
		var absDx = Math.abs(dxToHero);
		var absDy = Math.abs(dyToHero);

		telegraphText.visible = (aiState == Telegraph);
		redrawShield();

		switch (aiState) {
			case Stunned:
				dx *= 0.7;
				anim.play("crouch");
				if (!cd.has("stun")) {
					aiState = Chase;
					shieldBroken = false;
					redrawShield();
				}

			case Dodge:
				dx = dir * 0.28;
				if (!cd.has("mobGhost")) {
					cd.setS("mobGhost", 0.06);
					game.fx.rollGhost(anim.curTile(), footX, footY, dir, tintColor);
				}
				if (anim.isFinished()) {
					aiState = Chase;
					dir = dxToHero >= 0 ? 1 : -1;
				}

			case Telegraph:
				dx *= 0.65;
				dir = dxToHero >= 0 ? 1 : -1;
				anim.play("idle");
				if (!cd.has("telegraph")) {
					aiState = Attack;
					attackHitDone = false;
					dx = dir * (kind == ApexBoss ? 0.22 : 0.14);
					anim.play(curAttackAnim, true);
				}

			case Attack:
				var p = anim.progress();
				if (!attackHitDone && p >= 0.34 && p <= 0.66) {
					attackHitDone = true;
					performMobStrike();
				}
				if (anim.isFinished()) {
					aiState = Chase;
					cd.setS("atkCd", kind == ApexBoss ? (phase2 ? 0.45 : 0.7) : (kind == Bruiser ? 1.15 : 0.85));
				}

			case Patrol:
				if (absDx < detectRange && absDy < 120) {
					aiState = Chase;
				} else {
					dir = patrolDir;
					var nextCx = cx + patrolDir;
					var hasWallAhead = isBodyBlockedX(nextCx);
					var hasFloorAhead = level.isSolid(nextCx, cy + 1) || level.isOneWay(nextCx, cy + 1);
					if (hasWallAhead || !hasFloorAhead || level.isHazard(nextCx, cy + 1)) {
						patrolDir = -patrolDir;
					} else {
						dx = patrolDir * (moveSpeed * 0.55);
					}
					anim.play(Math.abs(dx) > 0.02 ? "run" : "idle");
				}

			case Chase:
				if (cd.has("hurtPause")) {
					anim.play("idle");
					anim.update(tmod, spr);
					return;
				}
				dir = dxToHero >= 0 ? 1 : -1;

				// Acrobat / Boss evasive dodge roll
				if ((kind == Acrobat || kind == ApexBoss) && !cd.has("dodgeCd") && absDx < 95 && hero.state == Attacking && onGround) {
					cd.setS("dodgeCd", kind == ApexBoss ? 2.4 : 3.2);
					aiState = Dodge;
					dir = dxToHero >= 0 ? -1 : 1;
					anim.play("roll", true);
					anim.update(tmod, spr);
					return;
				}

				// Start attack if in range
				if (absDx <= attackRange && absDy < 54 && !cd.has("atkCd")) {
					chooseAttack();
					aiState = Telegraph;
					cd.setS("telegraph", kind == ApexBoss ? (phase2 ? 0.24 : 0.32) : (kind == Bruiser ? 0.42 : 0.30));
					anim.update(tmod, spr);
					return;
				}

				// Move toward hero without walking into pits
				var stepCx = cx + dir;
				var safeAhead = !isBodyBlockedX(stepCx) && (level.isSolid(stepCx, cy + 1) || level.isOneWay(stepCx, cy + 1)) && !level.isHazard(stepCx, cy + 1);
				if (absDx > attackRange * 0.72 && safeAhead) {
					dx = dir * moveSpeed;
					anim.play("run");
				} else if ((kind == Acrobat || kind == ApexBoss) && onGround && dyToHero < -48 && absDx < 140 && !cd.has("jumpCd")) {
					dy = -0.45;
					cd.setS("jumpCd", 1.8);
					anim.play("jump", true);
				} else {
					anim.play("idle");
				}

			case Dying:
		}

		anim.update(tmod, spr);
	}

	function chooseAttack():Void {
		attackSpin = false;
		attackKnock = 0.22;
		switch (kind) {
			case Striker:
				curAttackAnim = Math.random() < 0.5 ? "punch_1" : "punch_2";
			case Bruiser:
				curAttackAnim = Math.random() < 0.5 ? "punch_straight" : "kick_low";
				attackKnock = 0.34;
			case Acrobat:
				curAttackAnim = Math.random() < 0.5 ? "kick_high" : "kick_spin";
				attackSpin = (curAttackAnim == "kick_spin");
			case ApexBoss:
				var r = Math.random();
				if (r < 0.34) {
					curAttackAnim = "kick_spin";
					attackSpin = true;
					attackKnock = 0.38;
				} else if (r < 0.67) {
					curAttackAnim = "punch_straight";
					attackKnock = 0.36;
				} else {
					curAttackAnim = "punch_3";
					attackKnock = 0.26;
				}
		}
	}

	function performMobStrike():Void {
		var hero = game.hero;
		if (hero == null || hero.destroyed || hero.state == Dead)
			return;

		var reach = attackRange + 10;
		game.fx.strikeArc(centerX + (attackSpin ? 0 : dir * 16), centerY - 2, dir, reach * 0.68, tintColor, attackSpin || kind == Bruiser, attackSpin);

		var dxPx = hero.centerX - centerX;
		var dyPx = Math.abs(hero.centerY - centerY);
		var inReachX = attackSpin ? (Math.abs(dxPx) <= reach) : (dxPx * dir >= -12 && Math.abs(dxPx) <= reach);
		if (inReachX && dyPx <= 48) {
			var dmg = phase2 ? Std.int(attackDmg * 1.25) : attackDmg;
			var atk = AttackData.alloc(this, MobTeam, dmg);
			var kDir = attackSpin ? (hero.centerX >= centerX ? 1 : -1) : dir;
			atk.setKnock(kDir * attackKnock, -0.10);
			hero.takeDamage(atk);
			atk.recycle();
		}
	}

	override public function postUpdate(tmod:Float):Void {
		super.postUpdate(tmod);
		if (uiRoot != null) {
			uiRoot.x = Math.round(footX);
			uiRoot.y = Math.round(footY);
		}
		if (hpFill != null) {
			var ratio = Math.max(0, life / maxLife);
			hpFill.scaleX = 15.0 * ratio;
		}
	}
}
