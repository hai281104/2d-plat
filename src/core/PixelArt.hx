package core;

/**
 * Runtime procedural pixel-art generator for crisp cyber-dojo / neo-industrial
 * tilesets, props, particles, glows, and UI sprites.
 * Note: hxd.Pixels.setPixel() uses 0xAARRGGBB in Heaps 2.1.
 */
class PixelArt {
	public static var pixel:h2d.Tile;
	public static var glowTile:h2d.Tile;
	public static var ringTile:h2d.Tile;

	// Per-sector 32x32 tiles (0=Neon Rooftops, 1=Cyber Foundry, 2=Obsidian Spire)
	public static var floorTopTiles:Array<h2d.Tile> = [];
	public static var floorFillTiles:Array<h2d.Tile> = [];
	public static var wallGripTiles:Array<h2d.Tile> = [];
	public static var oneWayTiles:Array<h2d.Tile> = [];
	public static var hazardTiles:Array<h2d.Tile> = [];

	// Interactive & environment props
	public static var ropeTile:h2d.Tile;
	public static var ropeAnchorTile:h2d.Tile;
	public static var leverOffTile:h2d.Tile;
	public static var leverOnTile:h2d.Tile;
	public static var gateClosedTile:h2d.Tile;
	public static var portalLockedTile:h2d.Tile;
	public static var portalOpenTile:h2d.Tile;
	public static var orbTile:h2d.Tile;

	public static function init():Void {
		pixel = makeSolid(2, 2, 0xFFFFFFFF);
		pixel.dx = -1;
		pixel.dy = -1;

		glowTile = makeRadialGlow(48);
		ringTile = makeRing(40);

		// Sector 0: Neon Rooftops (deep slate + electric cyan trim)
		buildSectorTiles(0xFF192235, 0xFF25324D, 0xFF0E1523, 0xFF3CE8FF, 0xFF1A7A99);
		// Sector 1: Cyber Foundry (charcoal steel + molten amber trim)
		buildSectorTiles(0xFF261B20, 0xFF3A282D, 0xFF160E12, 0xFFFF8833, 0xFF993C1A);
		// Sector 2: Obsidian Spire (dark violet obsidian + radiant gold trim)
		buildSectorTiles(0xFF1E1730, 0xFF2F234A, 0xFF110D1D, 0xFFFFD147, 0xFF9B5DE5);

		ropeTile = makeRopeTile();
		ropeAnchorTile = makeRopeAnchorTile();
		leverOffTile = makeLeverTile(false);
		leverOnTile = makeLeverTile(true);
		gateClosedTile = makeLaserGateTile();
		portalLockedTile = makePortalTile(false);
		portalOpenTile = makePortalTile(true);
		orbTile = makeEnergyOrbTile();
	}

	static function makeTile(px:hxd.Pixels, centerX:Float = 0, centerY:Float = 0):h2d.Tile {
		var tex = h3d.mat.Texture.fromPixels(px);
		tex.filter = Nearest;
		var t = h2d.Tile.fromTexture(tex);
		t.dx = centerX;
		t.dy = centerY;
		return t;
	}

	static function makeSolid(w:Int, h:Int, col:Int):h2d.Tile {
		var px = hxd.Pixels.alloc(w, h, RGBA);
		for (y in 0...h)
			for (x in 0...w)
				px.setPixel(x, y, col);
		return makeTile(px);
	}

	static function makeRadialGlow(size:Int):h2d.Tile {
		var px = hxd.Pixels.alloc(size, size, RGBA);
		var half = size * 0.5;
		for (y in 0...size) {
			for (x in 0...size) {
				var dx = (x + 0.5 - half) / half;
				var dy = (y + 0.5 - half) / half;
				var d = Math.sqrt(dx * dx + dy * dy);
				var a = Math.max(0, 1.0 - d);
				a = a * a * a;
				var ai = Std.int(a * 255);
				px.setPixel(x, y, (ai << 24) | 0xFFFFFF);
			}
		}
		return makeTile(px, -half, -half);
	}

	static function makeRing(size:Int):h2d.Tile {
		var px = hxd.Pixels.alloc(size, size, RGBA);
		var half = size * 0.5;
		for (y in 0...size) {
			for (x in 0...size) {
				var dx = (x + 0.5 - half) / half;
				var dy = (y + 0.5 - half) / half;
				var d = Math.sqrt(dx * dx + dy * dy);
				var distFromEdge = Math.abs(d - 0.82);
				var a = Math.max(0, 1.0 - distFromEdge / 0.16);
				var ai = Std.int(a * a * 255);
				px.setPixel(x, y, (ai << 24) | 0xFFFFFF);
			}
		}
		return makeTile(px, -half, -half);
	}

	static function buildSectorTiles(base:Int, hi:Int, dark:Int, accent:Int, accentDim:Int):Void {
		// 1. Floor Top Tile (32x32) with glowing top neon trim & paneled concrete/metal texture
		var top = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				var c = base;
				if (y == 0)
					c = accent;
				else if (y == 1)
					c = accentDim;
				else if (y == 2 || y == 3)
					c = hi;
				else if (y == 4 || y == 31 || x == 0 || x == 31)
					c = dark;
				else if ((x == 15 || x == 16) && y > 6 && y < 28)
					c = dark;
				else if (y == 16 && x > 2 && x < 29)
					c = dark;
				else if ((x == 4 || x == 27) && (y == 8 || y == 23))
					c = hi;
				else if (((x * 7 + y * 13) % 19) == 0)
					c = hi;
				top.setPixel(x, y, c);
			}
		}
		floorTopTiles.push(makeTile(top));

		// 2. Solid Interior Fill Tile (32x32)
		var fill = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				var c = dark;
				if (x > 1 && x < 30 && y > 1 && y < 30)
					c = base;
				if ((x == 15 || y == 15) && x > 2 && x < 29 && y > 2 && y < 29)
					c = dark;
				if ((x == 5 || x == 26) && (y == 5 || y == 26))
					c = hi;
				if (x == 15 && y == 15)
					c = accentDim;
				fill.setPixel(x, y, c);
			}
		}
		floorFillTiles.push(makeTile(fill));

		// 3. Wall-Grip Tile (vertical grip strips indicating wall-jumpable surfaces)
		var grip = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				var c = base;
				if (x == 0 || x == 31)
					c = (y % 6 < 3) ? accent : accentDim;
				else if (x == 1 || x == 30)
					c = dark;
				else if (y == 0 || y == 31)
					c = dark;
				else if ((y % 8 == 3) && x > 4 && x < 27)
					c = hi;
				grip.setPixel(x, y, c);
			}
		}
		wallGripTiles.push(makeTile(grip));

		// 4. One-Way Catwalk Grating (32x32, solid visual in top 10px)
		var ow = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				if (y == 0)
					ow.setPixel(x, y, accent);
				else if (y == 1)
					ow.setPixel(x, y, hi);
				else if (y >= 2 && y <= 7) {
					if (y == 7 || x == 0 || x == 31 || ((x + y) % 6 == 0) || ((x - y + 32) % 6 == 0))
						ow.setPixel(x, y, hi);
					else
						ow.setPixel(x, y, dark);
				} else if (y == 8 || y == 9) {
					if (x < 4 || x > 27)
						ow.setPixel(x, y, dark);
					else
						ow.setPixel(x, y, 0x00000000);
				} else {
					ow.setPixel(x, y, 0x00000000);
				}
			}
		}
		oneWayTiles.push(makeTile(ow));

		// 5. Laser / Plasma Spike Hazard Tile (32x32, bottom half spikes)
		var haz = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				var localX = x % 8;
				var distFromMid = Math.abs(localX - 3.5);
				var spikeTop = 14 + Std.int(distFromMid * 4.5);
				if (y >= 28) {
					haz.setPixel(x, y, dark);
				} else if (y >= spikeTop) {
					if (y <= spikeTop + 2)
						haz.setPixel(x, y, 0xFFFFEEAA);
					else if (y <= spikeTop + 6)
						haz.setPixel(x, y, 0xFFFF3355);
					else
						haz.setPixel(x, y, 0xFFAA1133);
				} else {
					haz.setPixel(x, y, 0x00000000);
				}
			}
		}
		hazardTiles.push(makeTile(haz));
	}

	static function makeRopeTile():h2d.Tile {
		var px = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				if (x >= 14 && x <= 17) {
					var twist = ((y + x) % 4 == 0);
					if (x == 14 || x == 17)
						px.setPixel(x, y, 0xFF3E4B5E);
					else
						px.setPixel(x, y, twist ? 0xFF66EEFF : 0xFF8CA0B8);
				} else {
					px.setPixel(x, y, 0x00000000);
				}
			}
		}
		return makeTile(px);
	}

	static function makeRopeAnchorTile():h2d.Tile {
		var px = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				if (y < 6 && x >= 8 && x <= 23) {
					px.setPixel(x, y, (y == 0 || y == 5 || x == 8 || x == 23) ? 0xFF151C29 : 0xFF566882);
				} else if (y >= 6 && y < 10 && x >= 12 && x <= 19) {
					px.setPixel(x, y, 0xFF3CE8FF);
				} else if (y >= 10 && x >= 14 && x <= 17) {
					px.setPixel(x, y, ((y + x) % 4 == 0) ? 0xFF66EEFF : 0xFF8CA0B8);
				} else {
					px.setPixel(x, y, 0x00000000);
				}
			}
		}
		return makeTile(px);
	}

	static function makeLeverTile(active:Bool):h2d.Tile {
		var px = hxd.Pixels.alloc(32, 32, RGBA);
		var glow = active ? 0xFF38FF88 : 0xFFFF3858;
		var handleTilt = active ? 1 : -1;
		for (y in 0...32) {
			for (x in 0...32) {
				px.setPixel(x, y, 0x00000000);
				// Pedestal base
				if (y >= 24 && x >= 6 && x <= 25) {
					px.setPixel(x, y, (y == 24 || x == 6 || x == 25) ? 0xFF101622 : 0xFF3A4960);
				}
				// Status LED strip
				if (y >= 26 && y <= 28 && x >= 11 && x <= 20) {
					px.setPixel(x, y, glow);
				}
			}
		}
		// Lever arm
		for (i in 0...16) {
			var lx = Std.int(16 + handleTilt * (i * 0.55));
			var ly = 24 - i;
			for (ox in -1...2) {
				if (lx + ox >= 0 && lx + ox < 32 && ly >= 0 && ly < 32)
					px.setPixel(lx + ox, ly, 0xFFD0DCEB);
			}
		}
		// Lever knob
		var kx = Std.int(16 + handleTilt * 9);
		var ky = 8;
		for (dy in -3...4) {
			for (dx in -3...4) {
				if (dx * dx + dy * dy <= 9 && kx + dx >= 0 && kx + dx < 32 && ky + dy >= 0 && ky + dy < 32)
					px.setPixel(kx + dx, ky + dy, glow);
			}
		}
		return makeTile(px, -16, -32);
	}

	static function makeLaserGateTile():h2d.Tile {
		var px = hxd.Pixels.alloc(32, 32, RGBA);
		for (y in 0...32) {
			for (x in 0...32) {
				if (x >= 11 && x <= 20) {
					if (x == 11 || x == 20)
						px.setPixel(x, y, 0x88FF2244);
					else if (x >= 14 && x <= 17)
						px.setPixel(x, y, 0xFFFFCCDD);
					else
						px.setPixel(x, y, 0xEEFF3355);
				} else {
					px.setPixel(x, y, 0x00000000);
				}
			}
		}
		return makeTile(px);
	}

	static function makePortalTile(open:Bool):h2d.Tile {
		var px = hxd.Pixels.alloc(48, 64, RGBA);
		var core = open ? 0xFF44FFAA : 0xFFFF3355;
		var inner = open ? 0xCC11AA88 : 0x99661122;
		for (y in 0...64) {
			for (x in 0...48) {
				var c = 0x00000000;
				var isFrame = (y < 6 || y >= 58 || x < 6 || x >= 42);
				if (isFrame) {
					c = ((x + y) % 8 < 4) ? 0xFF28354B : 0xFF1A2233;
					if (y == 6 || x == 6 || x == 41)
						c = core;
				} else {
					var dx = (x - 24) / 18.0;
					var dy = (y - 32) / 26.0;
					var d = Math.sqrt(dx * dx + dy * dy);
					if (d < 0.85)
						c = (d < 0.45) ? core : inner;
				}
				px.setPixel(x, y, c);
			}
		}
		return makeTile(px, -24, -64);
	}

	static function makeEnergyOrbTile():h2d.Tile {
		var px = hxd.Pixels.alloc(12, 12, RGBA);
		for (y in 0...12) {
			for (x in 0...12) {
				var dx = x - 5.5;
				var dy = y - 5.5;
				var d = Math.sqrt(dx * dx + dy * dy);
				if (d <= 2.5)
					px.setPixel(x, y, 0xFFFFFFFF);
				else if (d <= 4.5)
					px.setPixel(x, y, 0xFF44FFEE);
				else if (d <= 5.5)
					px.setPixel(x, y, 0x881188CC);
				else
					px.setPixel(x, y, 0x00000000);
			}
		}
		return makeTile(px, -6, -6);
	}
}
