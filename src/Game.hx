import hxd.Key;
import core.Process;
import en.Entity;
import en.Hero;
import en.Mob;
import en.EnergyOrb;
import level.Level;
import ui.HUD;

/**
 * Active gameplay coordinator Process:
 * manages sector loading, entities, camera, VFX, pause/victory/defeat flow, and HUD.
 */
class Game extends Process {
	public static inline var LAYER_TILES = 0;
	public static inline var LAYER_PROPS = 1;
	public static inline var LAYER_FX_NORMAL = 2;
	public static inline var LAYER_ENTITIES = 3;
	public static inline var LAYER_FX_ADD = 4;
	public static inline var LAYER_FX_TEXT = 5;

	public var bgRoot:h2d.Object;
	public var scroller:h2d.Layers;
	public var uiRoot:h2d.Object;

	public var level:Level;
	public var camera:Camera;
	public var fx:Fx;
	public var hud:HUD;
	public var hero:Hero;
	public var activeBoss:Mob;

	public var curSector:Int = 0;
	public var score:Int = 0;
	public var elapsedSec:Float = 0;
	public var isGameOver:Bool = false;
	public var isVictory:Bool = false;
	public var isPausedMenu:Bool = false;

	var ambientTimer:Float = 0;

	public function new(parent:Process) {
		super(parent);
		createRoot(parent.root);

		bgRoot = new h2d.Object(root);
		scroller = new h2d.Layers(root);
		uiRoot = new h2d.Object(root);

		loadSector(0, true);
		hud = new HUD(this);
	}

	public function addScore(pts:Int):Void {
		score += pts;
	}

	public function loadSector(sec:Int, resetRun:Bool = false):Void {
		clearEntities();
		if (level != null) {
			level.dispose();
			level = null;
		}
		if (camera != null) {
			camera.destroy();
			camera = null;
		}
		if (fx != null) {
			fx.destroy();
			fx = null;
		}

		curSector = sec;
		if (resetRun) {
			score = 0;
			elapsedSec = 0;
		}
		isGameOver = false;
		isVictory = false;
		isPausedMenu = false;
		activeBoss = null;

		level = new Level(sec, bgRoot, scroller);
		fx = new Fx(this, scroller, level);
		camera = new Camera(this, scroller, level);

		hero = new Hero(this, level.spawnX, level.spawnY);
		camera.track(hero, true);

		// Spawn mobs
		for (sp in level.mobSpawns) {
			var m = new Mob(this, sp.cx, sp.cy, sp.kind);
			if (sp.kind == "boss")
				activeBoss = m;
		}

		// Spawn floating collectible energy orbs
		for (op in level.orbSpawns) {
			new EnergyOrb(this, (op.cx + 0.5) * Level.GRID, (op.cy + 0.5) * Level.GRID, 0, 0, true);
		}

		if (hud != null)
			hud.hideOverlay();

		fx.floatText(level.sectorName, hero.centerX, hero.footY - 76, level.getThemeAccent(), 1.0);
	}

	public function completeSector():Void {
		addScore(500);
		if (curSector < 2) {
			loadSector(curSector + 1, false);
		} else {
			isVictory = true;
			Boot.ME.slowMo(0.4, 0.4);
			var mins = Std.int(elapsedSec / 60);
			var secs = Std.int(elapsedSec) % 60;
			var timeStr = (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
			hud.showOverlay("MISSION COMPLETE!", "FINAL SCORE: " + score + "\nCLEAR TIME: " + timeStr + "\nMAX COMBO: " + hero.maxCombo + " HITS",
				"[ENTER] PLAY AGAIN   |   [ESC] TITLE SCREEN", 0x55FFAA);
		}
	}

	public function onHeroDied():Void {
		isGameOver = true;
		hud.showOverlay("AGENT DOWN", "SECTOR: " + level.sectorName + "\nSCORE: " + score, "[R] RETRY SECTOR   |   [ENTER] NEW RUN", 0xFF4466);
	}

	function clearEntities():Void {
		for (e in Entity.ALL)
			e.destroy();
		Entity.ALL = [];
		EnergyOrb.clearAll();
	}

	override function update():Void {
		// Pause toggle
		if (Key.isPressed(Key.ESCAPE) && !isGameOver && !isVictory) {
			isPausedMenu = !isPausedMenu;
			if (isPausedMenu) {
				hud.showOverlay("PAUSED", "STRIKE PROTOCOL\n" + level.sectorName, "[ESC] RESUME   |   [R] RESTART SECTOR   |   [T] TITLE", 0x3CE8FF);
			} else {
				hud.hideOverlay();
			}
		}

		if (isPausedMenu) {
			if (Key.isPressed(Key.R))
				loadSector(curSector, false);
			else if (Key.isPressed(Key.T))
				Main.ME.showTitle();
			return;
		}

		if (isGameOver) {
			if (Key.isPressed(Key.R))
				loadSector(curSector, false);
			else if (Key.isPressed(Key.ENTER) || Key.isPressed(Key.SPACE))
				loadSector(0, true);
			updateEntitiesOnly();
			return;
		}

		if (isVictory) {
			if (Key.isPressed(Key.ENTER) || Key.isPressed(Key.SPACE))
				loadSector(0, true);
			else if (Key.isPressed(Key.ESCAPE))
				Main.ME.showTitle();
			return;
		}

		elapsedSec += tmod / 60.0;
		level.updateVisuals(tmod);

		// Ambient atmospheric particles
		ambientTimer -= tmod / 60.0;
		if (ambientTimer <= 0) {
			ambientTimer = curSector == 0 ? 0.06 : 0.14;
			var scale = Main.ME.pixelScale;
			var vw = Boot.ME.s2d.width / scale;
			var left = -scroller.x;
			var top = -scroller.y;
			fx.ambientMote(left + Math.random() * (vw + 60), top - 10, curSector);
		}

		updateEntitiesOnly();
	}

	function updateEntitiesOnly():Void {
		var i = 0;
		while (i < Entity.ALL.length) {
			var e = Entity.ALL[i];
			if (e.destroyed) {
				Entity.ALL.splice(i, 1);
			} else {
				e.update(tmod);
				i++;
			}
		}

		i = 0;
		while (i < EnergyOrb.ALL.length) {
			var o = EnergyOrb.ALL[i];
			if (o.destroyed) {
				EnergyOrb.ALL.splice(i, 1);
			} else {
				o.update(tmod);
				i++;
			}
		}
	}

	override function postUpdate():Void {
		for (e in Entity.ALL) {
			if (!e.destroyed)
				e.postUpdate(tmod);
		}
	}

	override function onDispose():Void {
		clearEntities();
		if (level != null) {
			level.dispose();
			level = null;
		}
	}
}
