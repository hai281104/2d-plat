package ui;

import core.Process;
import core.PixelArt;
import en.Mob;

/**
 * Cyber-Dojo HUD Process (pixel-crisp overlay at logical 640x360):
 * - Top-left: HP + orange Rally HP bar, Focus Surge gauge, Score
 * - Top-right: Sector banner, Lever/Boss objective, Timer, Combo counter
 * - Bottom: Boss HP bar (Sector 3), Contextual [E] interact prompt, compact controls
 * - Center: Pause / Victory / Defeat overlays
 */
class HUD extends Process {
	var game:Game;

	var hpBarBg:h2d.Graphics;
	var rallyBar:h2d.Bitmap;
	var hpBar:h2d.Bitmap;
	var focusBar:h2d.Bitmap;

	var hpText:h2d.Text;
	var focusText:h2d.Text;
	var scoreText:h2d.Text;

	var sectorText:h2d.Text;
	var objText:h2d.Text;
	var timerText:h2d.Text;
	var comboText:h2d.Text;
	var lastCombo:Int = 0;
	var comboPop:Float = 1.0;

	var promptBg:h2d.Graphics;
	var promptText:h2d.Text;
	var controlsText:h2d.Text;

	// Boss bar
	var bossRoot:h2d.Object;
	var bossBarFill:h2d.Bitmap;
	var bossLabel:h2d.Text;

	// Modal overlay (Pause / Victory / Defeat)
	var overlayRoot:h2d.Object;
	var overlayBg:h2d.Graphics;
	var overlayTitle:h2d.Text;
	var overlayBody:h2d.Text;
	var overlayHint:h2d.Text;

	public function new(game:Game) {
		super(game);
		this.game = game;
		createRoot(game.uiRoot);
		buildWidgets();
		onResize();
	}

	function makeText(x:Float, y:Float, color:Int, scale:Float = 0.85, align:h2d.Text.Align = Left, ?parent:h2d.Object):h2d.Text {
		var t = new h2d.Text(hxd.res.DefaultFont.get(), parent != null ? parent : root);
		t.x = x;
		t.y = y;
		t.textColor = color;
		t.textAlign = align;
		t.setScale(scale);
		t.dropShadow = {
			dx: 1,
			dy: 1,
			color: 0x000000,
			alpha: 0.9
		};
		return t;
	}

	function buildWidgets():Void {
		// Top-left panel frame
		hpBarBg = new h2d.Graphics(root);
		hpBarBg.beginFill(0x0B101D, 0.82);
		hpBarBg.lineStyle(1, 0x3CE8FF, 0.7);
		hpBarBg.drawRect(10, 10, 168, 46);
		hpBarBg.endFill();

		// HP slot backdrop
		hpBarBg.beginFill(0x1D111A, 1.0);
		hpBarBg.drawRect(16, 16, 156, 12);
		hpBarBg.endFill();

		// Focus slot backdrop
		hpBarBg.beginFill(0x0E1B28, 1.0);
		hpBarBg.drawRect(16, 33, 156, 8);
		hpBarBg.endFill();

		rallyBar = new h2d.Bitmap(PixelArt.pixel, root);
		rallyBar.x = 16;
		rallyBar.y = 16;
		rallyBar.scaleY = 6;
		rallyBar.color.setColor(0xFFFF9933);

		hpBar = new h2d.Bitmap(PixelArt.pixel, root);
		hpBar.x = 16;
		hpBar.y = 16;
		hpBar.scaleY = 6;
		hpBar.color.setColor(0xFFFF3358);

		focusBar = new h2d.Bitmap(PixelArt.pixel, root);
		focusBar.x = 16;
		focusBar.y = 33;
		focusBar.scaleY = 4;
		focusBar.color.setColor(0xFF3CE8FF);

		hpText = makeText(20, 16, 0xFFFFFF, 0.72);
		focusText = makeText(16, 44, 0x8CEFFF, 0.65);
		scoreText = makeText(10, 62, 0xFFE866, 0.8);

		// Top-right objective & combo
		sectorText = makeText(0, 10, 0x3CE8FF, 0.85, Right);
		objText = makeText(0, 24, 0xFFCC66, 0.72, Right);
		timerText = makeText(0, 36, 0xAABBCC, 0.7, Right);
		comboText = makeText(0, 56, 0xFFE855, 1.25, Right);

		// Contextual prompt
		promptBg = new h2d.Graphics(root);
		promptText = makeText(0, 0, 0x66FFBB, 0.85, Center);
		promptBg.visible = false;
		promptText.visible = false;

		// Bottom-left compact control bar
		controlsText = makeText(10, 0, 0x99ADC6, 0.62, Left);
		controlsText.text = "A/D Move  |  W/Space Jump & WallJump & Rope  |  S Crouch  |  J Punch  |  K Kick/Break  |  Shift Roll  |  E Interact  |  F Heal  |  Esc Pause";

		// Boss bar (hidden unless boss alive)
		bossRoot = new h2d.Object(root);
		var bFrame = new h2d.Graphics(bossRoot);
		bFrame.beginFill(0x110C1E, 0.88);
		bFrame.lineStyle(1, 0xFFD147, 0.9);
		bFrame.drawRect(-140, 0, 280, 14);
		bFrame.endFill();

		bossBarFill = new h2d.Bitmap(PixelArt.pixel, bossRoot);
		bossBarFill.x = -138;
		bossBarFill.y = 2;
		bossBarFill.scaleY = 5;
		bossBarFill.color.setColor(0xFFFFC933);

		bossLabel = makeText(0, -14, 0xFFD147, 0.85, Center, bossRoot);
		bossLabel.text = "APEX MASTER // SECTOR GUARDIAN";
		bossRoot.visible = false;

		// Modal Overlay
		overlayRoot = new h2d.Object(root);
		overlayBg = new h2d.Graphics(overlayRoot);
		overlayTitle = makeText(0, 0, 0x3CE8FF, 1.8, Center, overlayRoot);
		overlayBody = makeText(0, 0, 0xE6EEF8, 0.95, Center, overlayRoot);
		overlayHint = makeText(0, 0, 0xFFE866, 0.85, Center, overlayRoot);
		overlayRoot.visible = false;
	}

	override public function onResize():Void {
		var scale = Main.ME.pixelScale;
		var vw = Boot.ME.s2d.width / scale;
		var vh = Boot.ME.s2d.height / scale;

		sectorText.x = vw - 12;
		objText.x = vw - 12;
		timerText.x = vw - 12;
		comboText.x = vw - 14;

		controlsText.y = vh - 16;
		bossRoot.x = vw * 0.5;
		bossRoot.y = vh - 42;

		promptText.x = vw * 0.5;
		promptText.y = vh - 72;

		overlayBg.clear();
		overlayBg.beginFill(0x060A14, 0.78);
		overlayBg.drawRect(0, 0, vw, vh);
		overlayBg.endFill();

		overlayTitle.x = vw * 0.5;
		overlayTitle.y = vh * 0.30;
		overlayBody.x = vw * 0.5;
		overlayBody.y = vh * 0.48;
		overlayHint.x = vw * 0.5;
		overlayHint.y = vh * 0.68;
	}

	public function showOverlay(title:String, body:String, hint:String, titleColor:Int):Void {
		overlayRoot.visible = true;
		overlayTitle.text = title;
		overlayTitle.textColor = titleColor;
		overlayBody.text = body;
		overlayHint.text = hint;
	}

	public function hideOverlay():Void {
		overlayRoot.visible = false;
	}

	override function update():Void {
		var h = game.hero;
		if (h == null)
			return;

		var hpRatio = Math.max(0, h.life / h.maxLife);
		var rallyRatio = Math.max(hpRatio, h.rallyHp / h.maxLife);
		var focusRatio = Math.max(0, h.focus / h.maxFocus);

		// PixelArt.pixel is 2x2 so scaleX = pixels / 2
		hpBar.scaleX = (156 * hpRatio) * 0.5;
		rallyBar.scaleX = (156 * rallyRatio) * 0.5;
		focusBar.scaleX = (156 * focusRatio) * 0.5;

		hpText.text = "HP " + h.life + " / " + h.maxLife;
		focusText.text = h.focus >= 50 ? "FOCUS READY  [F] HEAL" : "FOCUS " + Std.int(h.focus) + "%";
		focusText.textColor = h.focus >= 50 ? 0x55FF99 : 0x77BBCC;
		scoreText.text = "SCORE: " + game.score;

		sectorText.text = game.level.sectorName;
		if (game.level.exitOpen) {
			objText.text = "EXIT PORTAL OPEN -> REACH [E]";
			objText.textColor = 0x55FFAA;
		} else if (game.level.levers.length > 0) {
			objText.text = "OBJECTIVE: PULL LEVERS (" + game.level.remainingLevers() + " LEFT)";
			objText.textColor = 0xFFCC55;
		} else {
			objText.text = "OBJECTIVE: DEFEAT APEX MASTER";
			objText.textColor = 0xFF6677;
		}

		var totalSec = Std.int(game.elapsedSec);
		var mins = Std.int(totalSec / 60);
		var secs = totalSec % 60;
		timerText.text = "TIME " + (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;

		// Combo pop effect
		if (h.comboCount != lastCombo) {
			if (h.comboCount > lastCombo)
				comboPop = 1.6;
			lastCombo = h.comboCount;
		}
		comboPop += (1.0 - comboPop) * Math.min(1.0, 0.2 * tmod);
		if (h.comboCount >= 2) {
			comboText.visible = true;
			comboText.text = h.comboCount + " HIT COMBO!";
			comboText.setScale(1.15 * comboPop);
		} else {
			comboText.visible = false;
		}

		// Contextual prompt near levers or exit
		var promptStr = "";
		if (h.state == Normal && h.onGround) {
			if (game.level.findNearestLever(h.footX, h.footY - 16) != null)
				promptStr = "[E] PULL SECURITY LEVER";
			else if (game.level.exitOpen && game.level.isNearExit(h.footX, h.footY))
				promptStr = game.level.sector >= 2 ? "[E] COMPLETE MISSION" : "[E] ENTER NEXT SECTOR";
		}
		if (promptStr != "") {
			promptText.visible = true;
			promptBg.visible = true;
			promptText.text = promptStr;
			promptBg.clear();
			promptBg.beginFill(0x0B1522, 0.85);
			promptBg.lineStyle(1, 0x55FFAA, 0.85);
			promptBg.drawRect(promptText.x - 95, promptText.y - 4, 190, 18);
			promptBg.endFill();
		} else {
			promptText.visible = false;
			promptBg.visible = false;
		}

		// Boss bar update
		var boss:Mob = game.activeBoss;
		if (boss != null && !boss.destroyed && boss.life > 0) {
			bossRoot.visible = true;
			var br = Math.max(0, boss.life / boss.maxLife);
			bossBarFill.scaleX = (276 * br) * 0.5;
		} else {
			bossRoot.visible = false;
		}
	}
}
