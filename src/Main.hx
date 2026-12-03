import hxd.Key;
import core.Process;
import core.AnimController;
import core.SpriteAssets;
import core.PixelArt;

/**
 * Top-level Process owning pixel scaling (logical 640x360),
 * animated Title Screen showcasing the extracted martial-arts sprite,
 * and transitions into the Game Process.
 */
class Main extends Process {
	public static var ME:Main;

	public var pixelScale:Float = 2.0;
	public var game:Game;

	var titleRoot:h2d.Object;
	var titleBg:h2d.Graphics;
	var titleHeroBmp:h2d.Bitmap;
	var titleAnim:AnimController;
	var titlePrompt:h2d.Text;
	var titleShowcaseTimer:Float = 0;
	var titleShowcaseIdx:Int = 0;
	var titleGlow:h2d.Bitmap;

	static var SHOWCASE_ANIMS = ["idle", "punch_1", "punch_2", "kick_high", "kick_spin", "roll", "run"];

	public function new() {
		super();
		ME = this;
		createRoot(Boot.ME.s2d);
		showTitle();
		onResize();
	}

	public function showTitle():Void {
		if (game != null) {
			game.destroy();
			game = null;
		}
		if (titleRoot != null) {
			titleRoot.remove();
			titleRoot = null;
		}

		titleRoot = new h2d.Object(root);
		titleBg = new h2d.Graphics(titleRoot);

		// Glowing dojo pedestal aura behind showcase character
		titleGlow = new h2d.Bitmap(PixelArt.glowTile, titleRoot);
		titleGlow.blendMode = Add;
		titleGlow.color.setColor(0xFF3CE8FF);
		titleGlow.alpha = 0.55;
		titleGlow.setScale(3.0);

		titleAnim = SpriteAssets.createController();
		titleAnim.play("idle", true);
		titleHeroBmp = new h2d.Bitmap(titleAnim.curTile(), titleRoot);
		titleHeroBmp.setScale(1.65);

		var tTitle = new h2d.Text(hxd.res.DefaultFont.get(), titleRoot);
		tTitle.text = "STRIKE PROTOCOL";
		tTitle.textAlign = Center;
		tTitle.textColor = 0x3CE8FF;
		tTitle.setScale(2.4);
		tTitle.dropShadow = {
			dx: 2,
			dy: 2,
			color: 0x050812,
			alpha: 0.95
		};
		tTitle.name = "title";

		var tSub = new h2d.Text(hxd.res.DefaultFont.get(), titleRoot);
		tSub.text = "2D MARTIAL ARTS PARKOUR ACTION-PLATFORMER  //  HEAPS.IO";
		tSub.textAlign = Center;
		tSub.textColor = 0xFF77BB;
		tSub.setScale(0.85);
		tSub.name = "sub";

		var tControls = new h2d.Text(hxd.res.DefaultFont.get(), titleRoot);
		tControls.text = "MOVE: A/D or Arrows   |   JUMP / WALL-JUMP / ROPE: Space / W   |   CROUCH: S\n"
			+ "4-HIT PUNCH COMBO: J / Z / LMB   |   KICK & GUARD-BREAK SPIN: K / X / RMB\n"
			+ "DODGE ROLL (I-FRAMES): Shift / L / C   |   PULL LEVER / EXIT: E   |   FOCUS HEAL: F / Q";
		tControls.textAlign = Center;
		tControls.textColor = 0xB8CBE0;
		tControls.setScale(0.72);
		tControls.name = "controls";

		titlePrompt = new h2d.Text(hxd.res.DefaultFont.get(), titleRoot);
		titlePrompt.text = "[ PRESS ENTER OR SPACE TO START ]";
		titlePrompt.textAlign = Center;
		titlePrompt.textColor = 0xFFE855;
		titlePrompt.setScale(1.1);
		titlePrompt.dropShadow = {
			dx: 1,
			dy: 1,
			color: 0x000000,
			alpha: 0.95
		};

		layoutTitle();
	}

	function layoutTitle():Void {
		if (titleRoot == null)
			return;
		var vw = Boot.ME.s2d.width / pixelScale;
		var vh = Boot.ME.s2d.height / pixelScale;

		titleBg.clear();
		titleBg.beginFill(0x080D1B, 1.0);
		titleBg.drawRect(0, 0, vw, vh);
		titleBg.endFill();

		// Cyber horizon grid
		titleBg.lineStyle(1, 0x3CE8FF, 0.12);
		var gy = vh * 0.56;
		for (i in 0...10) {
			var y = gy + i * i * 2.2;
			titleBg.moveTo(0, y);
			titleBg.lineTo(vw, y);
		}
		for (i in -8...9) {
			titleBg.moveTo(vw * 0.5 + i * 26, gy);
			titleBg.lineTo(vw * 0.5 + i * 95, vh);
		}

		// Neon dojo platform under hero
		titleBg.lineStyle(2, 0x3CE8FF, 0.9);
		titleBg.beginFill(0x16223A, 0.95);
		titleBg.drawRect(vw * 0.5 - 88, vh * 0.62, 176, 12);
		titleBg.endFill();

		titleGlow.x = vw * 0.5;
		titleGlow.y = vh * 0.52;
		titleHeroBmp.x = vw * 0.5;
		titleHeroBmp.y = vh * 0.62;

		var tTitle = titleRoot.getObjectByName("title");
		if (tTitle != null) {
			tTitle.x = vw * 0.5;
			tTitle.y = 26;
		}
		var tSub = titleRoot.getObjectByName("sub");
		if (tSub != null) {
			tSub.x = vw * 0.5;
			tSub.y = 66;
		}
		var tControls = titleRoot.getObjectByName("controls");
		if (tControls != null) {
			tControls.x = vw * 0.5;
			tControls.y = vh - 58;
		}
		titlePrompt.x = vw * 0.5;
		titlePrompt.y = vh * 0.72;
	}

	function startGame():Void {
		if (titleRoot != null) {
			titleRoot.remove();
			titleRoot = null;
		}
		game = new Game(this);
		onResize();
	}

	override function update():Void {
		if (titleRoot != null) {
			titleAnim.update(tmod, titleHeroBmp);
			titleShowcaseTimer += tmod / 60.0;
			if (titleAnim.isFinished() || titleShowcaseTimer > 1.75) {
				titleShowcaseTimer = 0;
				titleShowcaseIdx = (titleShowcaseIdx + 1) % SHOWCASE_ANIMS.length;
				titleAnim.play(SHOWCASE_ANIMS[titleShowcaseIdx], true);
			}
			titlePrompt.alpha = 0.65 + Math.sin(ftime * 0.1) * 0.35;

			if (Key.isPressed(Key.ENTER) || Key.isPressed(Key.SPACE)) {
				startGame();
			}
		}
	}

	override public function onResize():Void {
		var w = Boot.ME.s2d.width;
		var h = Boot.ME.s2d.height;
		// Crisp integer scaling targeting ~640x360 logical viewport
		pixelScale = Math.max(1.0, Math.floor(Math.min(w / 640.0, h / 360.0)));
		if (pixelScale < 1.0)
			pixelScale = 1.0;
		root.setScale(pixelScale);
		layoutTitle();
	}
}
