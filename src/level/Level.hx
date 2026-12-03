package level;

import core.PixelArt;

enum TileType {
	Empty;
	Solid;
	WallGrip;
	OneWay;
	Rope;
	Hazard;
	Gate;
}

typedef LeverData = {
	var cx:Int;
	var cy:Int;
	var activated:Bool;
	var bmp:h2d.Bitmap;
	var glow:h2d.Bitmap;
}

typedef SpawnPoint = {
	var cx:Int;
	var cy:Int;
	var kind:String; // "striker", "bruiser", "acrobat", "boss"
}

/**
 * Multi-sector level map, renderer, interactive levers/gates/ropes/portals,
 * and layered synth-cyber parallax backdrop.
 */
class Level {
	public static inline var GRID = 32;

	public var sector(default, null):Int;
	public var sectorName(default, null):String;
	public var wid(default, null):Int;
	public var hei(default, null):Int;
	public var pxWid(get, never):Int;
	public var pxHei(get, never):Int;

	public var spawnX:Int = 3;
	public var spawnY:Int = 10;
	public var exitCx:Int = 44;
	public var exitCy:Int = 10;
	public var exitOpen:Bool = false;

	public var levers:Array<LeverData> = [];
	public var mobSpawns:Array<SpawnPoint> = [];
	public var orbSpawns:Array<{cx:Int, cy:Int}> = [];

	var grid:Array<TileType> = [];
	var gateCells:Array<{cx:Int, cy:Int, bmp:h2d.Bitmap}> = [];

	public var bgRoot:h2d.Object;
	public var tileRoot:h2d.Object;
	public var propRoot:h2d.Object;

	var parallaxLayers:Array<{obj:h2d.Object, speed:Float}> = [];
	var exitBmp:h2d.Bitmap;
	var exitGlow:h2d.Bitmap;
	var exitHint:h2d.Text;
	var gateActive:Bool = true;
	var animTimer:Float = 0;

	inline function get_pxWid():Int
		return wid * GRID;

	inline function get_pxHei():Int
		return hei * GRID;

	public function new(sector:Int, bgParent:h2d.Object, scroller:h2d.Layers) {
		this.sector = sector;
		this.sectorName = switch (sector) {
			case 0: "SECTOR 01 // NEON ROOFTOPS";
			case 1: "SECTOR 02 // CYBER FOUNDRY";
			default: "SECTOR 03 // OBSIDIAN SPIRE";
		};

		bgRoot = new h2d.Object(bgParent);
		tileRoot = new h2d.Object();
		propRoot = new h2d.Object();
		scroller.add(tileRoot, Game.LAYER_TILES);
		scroller.add(propRoot, Game.LAYER_PROPS);

		loadSectorMap(sector);
		buildParallax();
		buildTileVisuals();
	}

	function loadSectorMap(sec:Int):Void {
		// Legend:
		// # = Solid, W = WallGrip (wall-jump shaft), - = OneWay catwalk, R = Rope
		// ^ = Plasma spikes hazard, G = Laser Gate (opens when levers pulled)
		// P = Player spawn, E = Exit portal, L = Security lever, O = Energy orb
		// 1 = Striker, 2 = Bruiser, 3 = Acrobat, B = Apex Master Boss
		var rows:Array<String> = switch (sec) {
			case 0:
				[
					"################################################",
					"#......................................#.......#",
					"#..........................O....L...O..#.......#",
					"#.........................##############.......#",
					"#.....................R................#.......#",
					"#............O........R.....1..........#.......#",
					"#..........------.....R...------.......#.......#",
					"#.....................R................#.......#",
					"#.....................R................#.......#",
					"#......O..............R..........2.....#.......#",
					"#....-----.......-----------...------..#.......#",
					"#......................................#.......#",
					"#......................................G.......#",
					"#...P.......1.............2.......3....G...E...#",
					"#############...##################....##########",
					"#############^^^##################^^^^##########",
					"################################################"
				];
			case 1:
				[
					"########################################################",
					"#................................................#.....#",
					"#..............O.....L.....................O..L..#.....#",
					"#............#########..................##########.....#",
					"#........W...W..................R................#.....#",
					"#........W...W..................R......3.........#.....#",
					"#........W...W....O.............R....-------.....#.....#",
					"#........W...W...---............R................#.....#",
					"#........W...W..................R........O.......#.....#",
					"#........W...W........2.........R......-----.....#.....#",
					"#.....O..W...W.....-------......R................#.....#",
					"#....---.....W..................R................#.....#",
					"#............W...................................G.....#",
					"#...P.....1..W...........1..........2.......3....G..E..#",
					"##################...########...########################",
					"##################^^^########^^^########################",
					"########################################################"
				];
			default:
				[
					"##################################################",
					"#..........................................#.....#",
					"#..........................................#.....#",
					"#.........O...........O..........O.........#.....#",
					"#.......-----.......-----......-----.......#.....#",
					"#..............R.......................R...#.....#",
					"#..............R.......................R...#.....#",
					"#......W.......R.......................R...#.....#",
					"#......W..O....R.......................R...#.....#",
					"#......W.---...R.......................R...#.....#",
					"#......W.......R.......................R...#.....#",
					"#......W...................................#.....#",
					"#..........................................G.....#",
					"#..P.....1............B....................G..E..#",
					"##################..##############################",
					"##################^^##############################",
					"##################################################"
				];
		};

		hei = rows.length;
		wid = rows[0].length;
		grid = [for (_ in 0...wid * hei) Empty];

		for (y in 0...hei) {
			var line = rows[y];
			for (x in 0...wid) {
				var ch = x < line.length ? line.charAt(x) : "#";
				switch (ch) {
					case "#":
						setTile(x, y, Solid);
					case "W":
						setTile(x, y, WallGrip);
					case "-":
						setTile(x, y, OneWay);
					case "R":
						setTile(x, y, Rope);
					case "^":
						setTile(x, y, Hazard);
					case "G":
						setTile(x, y, Gate);
					case "P":
						spawnX = x;
						spawnY = y;
					case "E":
						exitCx = x;
						exitCy = y;
					case "L":
						levers.push({
							cx: x,
							cy: y,
							activated: false,
							bmp: null,
							glow: null
						});
					case "O":
						orbSpawns.push({cx: x, cy: y});
					case "1":
						mobSpawns.push({cx: x, cy: y, kind: "striker"});
					case "2":
						mobSpawns.push({cx: x, cy: y, kind: "bruiser"});
					case "3":
						mobSpawns.push({cx: x, cy: y, kind: "acrobat"});
					case "B":
						mobSpawns.push({cx: x, cy: y, kind: "boss"});
					default:
				}
			}
		}

		// Sector 2 (Boss) has no levers; gate opens when boss is defeated
		gateActive = true;
		exitOpen = false;
	}

	inline function idx(cx:Int, cy:Int):Int
		return cy * wid + cx;

	public function inBounds(cx:Int, cy:Int):Bool
		return cx >= 0 && cy >= 0 && cx < wid && cy < hei;

	public function getTile(cx:Int, cy:Int):TileType {
		if (!inBounds(cx, cy))
			return Solid;
		return grid[idx(cx, cy)];
	}

	function setTile(cx:Int, cy:Int, t:TileType):Void {
		if (inBounds(cx, cy))
			grid[idx(cx, cy)] = t;
	}

	public function isSolid(cx:Int, cy:Int):Bool {
		var t = getTile(cx, cy);
		return t == Solid || t == WallGrip || (t == Gate && gateActive);
	}

	public function isWallClimbable(cx:Int, cy:Int):Bool {
		var t = getTile(cx, cy);
		return t == Solid || t == WallGrip;
	}

	public function isOneWay(cx:Int, cy:Int):Bool
		return getTile(cx, cy) == OneWay;

	public function isRope(cx:Int, cy:Int):Bool
		return getTile(cx, cy) == Rope;

	public function isHazard(cx:Int, cy:Int):Bool
		return getTile(cx, cy) == Hazard;

	public function getThemeAccent():Int {
		return switch (sector) {
			case 0: 0x3CE8FF;
			case 1: 0xFF8833;
			default: 0xFFD147;
		};
	}

	function buildParallax():Void {
		var skyTop = switch (sector) {
			case 0: 0x070B1A;
			case 1: 0x16090D;
			default: 0x0E081D;
		};
		var skyBot = switch (sector) {
			case 0: 0x132242;
			case 1: 0x35141C;
			default: 0x261445;
		};
		var bldgFar = switch (sector) {
			case 0: 0x0D162B;
			case 1: 0x220E14;
			default: 0x180F2E;
		};
		var bldgMid = switch (sector) {
			case 0: 0x13203A;
			case 1: 0x2D151C;
			default: 0x21153D;
		};
		var neonA = getThemeAccent();
		var neonB = switch (sector) {
			case 0: 0xFF42A8;
			case 1: 0xFFCC44;
			default: 0x9B5DE5;
		};

		// Layer 0: Gradient sky + moon/sun emblem (static)
		var sky = new h2d.Graphics(bgRoot);
		var strips = 18;
		var sh = 380.0 / strips;
		for (i in 0...strips) {
			var t = i / (strips - 1);
			var col = lerpColor(skyTop, skyBot, t);
			sky.beginFill(col, 1.0);
			sky.drawRect(0, i * sh, 720, sh + 1);
			sky.endFill();
		}
		// Distant cyber moon / reactor sun
		sky.beginFill(neonA, 0.14);
		sky.drawCircle(520, 92, 58);
		sky.endFill();
		sky.beginFill(neonA, 0.25);
		sky.drawCircle(520, 92, 36);
		sky.endFill();
		// Subtle stars / embers
		var seed = 1337 + sector * 91;
		for (i in 0...45) {
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var sx = seed % 660;
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var sy = seed % 190;
			sky.beginFill(0xFFFFFF, 0.25 + (i % 4) * 0.15);
			sky.drawRect(sx, sy, (i % 3 == 0) ? 2 : 1, 1);
			sky.endFill();
		}
		parallaxLayers.push({obj: sky, speed: 0.0});

		// Layer 1: Far skyscraper silhouettes
		var farObj = new h2d.Graphics(bgRoot);
		var bx = 0.0;
		for (i in 0...32) {
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var bw = 28 + (seed % 42);
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var bh = 95 + (seed % 155);
			var by = 370 - bh;
			farObj.beginFill(bldgFar, 1.0);
			farObj.drawRect(bx, by, bw, bh);
			farObj.endFill();
			// Roof beacon
			if (i % 3 == 0) {
				farObj.beginFill(neonB, 0.7);
				farObj.drawRect(bx + bw * 0.5 - 1, by - 14, 2, 14);
				farObj.drawRect(bx + bw * 0.5 - 2, by - 16, 4, 3);
				farObj.endFill();
			}
			// Lit window rows
			var wy = by + 10;
			while (wy < 340) {
				if (((Std.int(wy) + i * 7) % 5) != 0) {
					farObj.beginFill(i % 2 == 0 ? neonA : neonB, 0.16);
					farObj.drawRect(bx + 5, wy, bw - 10, 2);
					farObj.endFill();
				}
				wy += 10;
			}
			bx += bw + 4;
		}
		parallaxLayers.push({obj: farObj, speed: 0.14});

		// Layer 2: Midground industrial towers & neon billboards
		var midObj = new h2d.Graphics(bgRoot);
		bx = -20.0;
		for (i in 0...24) {
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var bw = 46 + (seed % 52);
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
			var bh = 70 + (seed % 120);
			var by = 375 - bh;
			midObj.beginFill(bldgMid, 0.95);
			midObj.drawRect(bx, by, bw, bh);
			midObj.endFill();
			// Glowing neon sign stripe
			var signCol = (i % 2 == 0) ? neonA : neonB;
			midObj.beginFill(signCol, 0.42);
			midObj.drawRect(bx + 4, by + 12, 4, Math.min(44, bh - 24));
			midObj.endFill();
			midObj.beginFill(signCol, 0.2);
			midObj.drawRect(bx, by, bw, 2);
			midObj.endFill();
			bx += bw + 18;
		}
		parallaxLayers.push({obj: midObj, speed: 0.30});
	}

	function buildTileVisuals():Void {
		var secIdx = sector < PixelArt.floorTopTiles.length ? sector : 0;
		var topTile = PixelArt.floorTopTiles[secIdx];
		var fillTile = PixelArt.floorFillTiles[secIdx];
		var gripTile = PixelArt.wallGripTiles[secIdx];
		var oneWayTile = PixelArt.oneWayTiles[secIdx];
		var hazardTile = PixelArt.hazardTiles[secIdx];

		// Subtle architectural backdrop grid inside interior
		var gridBg = new h2d.Graphics(tileRoot);
		gridBg.beginFill(0x090D18, 0.45);
		gridBg.drawRect(GRID, GRID, (wid - 2) * GRID, (hei - 2) * GRID);
		gridBg.endFill();
		gridBg.lineStyle(1, getThemeAccent(), 0.05);
		for (x in 1...wid) {
			gridBg.moveTo(x * GRID, GRID);
			gridBg.lineTo(x * GRID, (hei - 1) * GRID);
		}
		for (y in 1...hei) {
			gridBg.moveTo(GRID, y * GRID);
			gridBg.lineTo((wid - 1) * GRID, y * GRID);
		}

		for (y in 0...hei) {
			for (x in 0...wid) {
				var t = getTile(x, y);
				var px = x * GRID;
				var py = y * GRID;
				switch (t) {
					case Solid:
						var aboveOpen = !isSolid(x, y - 1);
						var b = new h2d.Bitmap(aboveOpen ? topTile : fillTile, tileRoot);
						b.x = px;
						b.y = py;
					case WallGrip:
						var b = new h2d.Bitmap(gripTile, tileRoot);
						b.x = px;
						b.y = py;
					case OneWay:
						var b = new h2d.Bitmap(oneWayTile, tileRoot);
						b.x = px;
						b.y = py;
					case Rope:
						var isTop = getTile(x, y - 1) != Rope;
						var b = new h2d.Bitmap(isTop ? PixelArt.ropeAnchorTile : PixelArt.ropeTile, propRoot);
						b.x = px;
						b.y = py;
					case Hazard:
						var b = new h2d.Bitmap(hazardTile, propRoot);
						b.x = px;
						b.y = py;
					case Gate:
						var b = new h2d.Bitmap(PixelArt.gateClosedTile, propRoot);
						b.x = px;
						b.y = py;
						gateCells.push({cx: x, cy: y, bmp: b});
					case Empty:
				}
			}
		}

		// Security levers
		for (lv in levers) {
			var px = (lv.cx + 0.5) * GRID;
			var py = (lv.cy + 1.0) * GRID;
			lv.glow = new h2d.Bitmap(PixelArt.glowTile, propRoot);
			lv.glow.x = px;
			lv.glow.y = py - 14;
			lv.glow.blendMode = Add;
			lv.glow.color.setColor(0xFFFF3858);
			lv.glow.alpha = 0.45;
			lv.glow.setScale(1.1);

			lv.bmp = new h2d.Bitmap(PixelArt.leverOffTile, propRoot);
			lv.bmp.x = px;
			lv.bmp.y = py;
		}

		// Exit Portal
		var epx = (exitCx + 0.5) * GRID;
		var epy = (exitCy + 1.0) * GRID;
		exitGlow = new h2d.Bitmap(PixelArt.glowTile, propRoot);
		exitGlow.x = epx;
		exitGlow.y = epy - 32;
		exitGlow.blendMode = Add;
		exitGlow.color.setColor(0xFFFF3355);
		exitGlow.alpha = 0.55;
		exitGlow.setScale(1.9);

		exitBmp = new h2d.Bitmap(PixelArt.portalLockedTile, propRoot);
		exitBmp.x = epx;
		exitBmp.y = epy;

		exitHint = new h2d.Text(hxd.res.DefaultFont.get(), propRoot);
		exitHint.text = levers.length > 0 ? "LOCKED" : "DEFEAT BOSS";
		exitHint.textAlign = Center;
		exitHint.textColor = 0xFF6677;
		exitHint.setScale(0.75);
		exitHint.x = epx;
		exitHint.y = epy - 76;
	}

	public function findNearestLever(px:Float, py:Float, maxDist:Float = 46):LeverData {
		for (lv in levers) {
			if (lv.activated)
				continue;
			var lx = (lv.cx + 0.5) * GRID;
			var ly = (lv.cy + 0.5) * GRID;
			var dx = px - lx;
			var dy = py - ly;
			if (dx * dx + dy * dy <= maxDist * maxDist)
				return lv;
		}
		return null;
	}

	public function activateLever(lv:LeverData):Bool {
		if (lv == null || lv.activated)
			return false;
		lv.activated = true;
		if (lv.bmp != null)
			lv.bmp.tile = PixelArt.leverOnTile;
		if (lv.glow != null)
			lv.glow.color.setColor(0xFF38FF88);

		// Check if all levers are now activated
		var allDone = true;
		for (item in levers) {
			if (!item.activated) {
				allDone = false;
				break;
			}
		}
		if (allDone) {
			unlockGateAndExit();
			return true;
		}
		return false;
	}

	public function unlockGateAndExit():Void {
		if (!gateActive && exitOpen)
			return;
		gateActive = false;
		exitOpen = true;
		for (g in gateCells) {
			if (g.bmp != null)
				g.bmp.visible = false;
		}
		if (exitBmp != null)
			exitBmp.tile = PixelArt.portalOpenTile;
		if (exitGlow != null)
			exitGlow.color.setColor(0xFF44FFAA);
		if (exitHint != null) {
			exitHint.text = "[E] NEXT SECTOR";
			exitHint.textColor = 0x66FFBB;
		}
	}

	public function remainingLevers():Int {
		var c = 0;
		for (lv in levers)
			if (!lv.activated)
				c++;
		return c;
	}

	public function isNearExit(px:Float, py:Float):Bool {
		var epx = (exitCx + 0.5) * GRID;
		var epy = (exitCy + 0.5) * GRID;
		return Math.abs(px - epx) < 34 && Math.abs(py - epy) < 48;
	}

	public function updateVisuals(tmod:Float):Void {
		animTimer += tmod / 60.0;
		var pulse = 0.85 + Math.sin(animTimer * 4.5) * 0.15;
		if (exitGlow != null)
			exitGlow.alpha = (exitOpen ? 0.65 : 0.4) * pulse;
		for (lv in levers) {
			if (lv.glow != null)
				lv.glow.alpha = (lv.activated ? 0.55 : 0.4) * pulse;
		}
		if (gateActive) {
			var gAlpha = 0.78 + Math.sin(animTimer * 18.0) * 0.22;
			for (g in gateCells)
				if (g.bmp != null)
					g.bmp.alpha = gAlpha;
		}
	}

	public function updateParallax(camLeft:Float, camTop:Float, vw:Float, vh:Float):Void {
		for (pl in parallaxLayers) {
			if (pl.speed == 0) {
				pl.obj.x = 0;
				pl.obj.y = 0;
			} else {
				pl.obj.x = -camLeft * pl.speed;
				pl.obj.y = -camTop * (pl.speed * 0.25);
			}
		}
	}

	public function dispose():Void {
		if (bgRoot != null)
			bgRoot.remove();
		if (tileRoot != null)
			tileRoot.remove();
		if (propRoot != null)
			propRoot.remove();
	}

	static function lerpColor(a:Int, b:Int, t:Float):Int {
		var ar = (a >> 16) & 0xFF;
		var ag = (a >> 8) & 0xFF;
		var ab = a & 0xFF;
		var br = (b >> 16) & 0xFF;
		var bg = (b >> 8) & 0xFF;
		var bb = b & 0xFF;
		var r = Std.int(ar + (br - ar) * t);
		var g = Std.int(ag + (bg - ag) * t);
		var bl = Std.int(ab + (bb - ab) * t);
		return (r << 16) | (g << 8) | bl;
	}
}
