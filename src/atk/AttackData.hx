package atk;

import en.Entity;

enum Team {
	HeroTeam;
	MobTeam;
	HazardTeam;
}

enum HitResult {
	Hit;
	Crit;
	Block;
	Miss;
}

/**
 * Pooled attack payload inspired by Dead Cells' AttackData.
 */
class AttackData {
	static var POOL:Array<AttackData> = [];

	public var source:Entity;
	public var team:Team;
	public var baseDmg:Int = 10;
	public var finalDmg:Int = 10;
	public var critMult:Float = 1.0;
	public var isCrit:Bool = false;
	public var knockX:Float = 0;
	public var knockY:Float = 0;
	public var breaksShield:Bool = false;
	public var hitStopSec:Float = 0.04;
	public var hitResult:HitResult = Hit;
	public var hitX:Float = 0;
	public var hitY:Float = 0;
	public var label:String = "";

	function new() {}

	public static function alloc(source:Entity, team:Team, dmg:Int):AttackData {
		var a = POOL.length > 0 ? POOL.pop() : new AttackData();
		a.source = source;
		a.team = team;
		a.baseDmg = dmg;
		a.finalDmg = dmg;
		a.critMult = 1.0;
		a.isCrit = false;
		a.knockX = 0;
		a.knockY = 0;
		a.breaksShield = false;
		a.hitStopSec = 0.04;
		a.hitResult = Hit;
		a.hitX = 0;
		a.hitY = 0;
		a.label = "";
		return a;
	}

	public function setCrit(mult:Float = 1.5, reason:String = "CRIT!"):AttackData {
		isCrit = true;
		critMult = mult;
		label = reason;
		return this;
	}

	public function setKnock(kx:Float, ky:Float):AttackData {
		knockX = kx;
		knockY = ky;
		return this;
	}

	public function computeFinal():Void {
		finalDmg = Math.round(baseDmg * (isCrit ? critMult : 1.0));
		hitResult = isCrit ? Crit : Hit;
	}

	public function recycle():Void {
		source = null;
		POOL.push(this);
	}
}
