package seer2.next.fight.ui {
import com.taomee.seer2.app.arena.util.HitInfoConfig;
import com.taomee.seer2.app.config.PetSkinConfig;
import seer2.next.entry.DynSwitch;

public class FightUIUtil {
    public static function skinnedMonster(side:int, monster:int):int {
        //皮肤系统
        if (side === 1) {
            var skinId:uint = PetSkinConfig.getSkinId(monster);
            if (skinId > 0) {
                return skinId;
            }
        }
        return monster;
    }

    public static function hitArray(side:int, monster:int, category:String):Array {
        var id:int = skinnedMonster(side, monster);
        return HitInfoConfig.getHitData(id).getHitArray(category, DynSwitch.hitDmgMode);
    }

    // 官服只给总伤害。单点按实际连击数分段，多点则每帧一段。
    public static function buildHits(frames:Array, damage:int, atkTimes:int):Array {
        if (atkTimes == 0) return [{frame: frames[0], damages: [0]}];

        var count:int = frames.length == 1 ? atkTimes : frames.length;
        var eachDamage:int = int(damage / count);
        var amounts:Array = [];
        for (var i:int = 0; i < count; i++) amounts.push(eachDamage);
        amounts[count - 1] += damage % count;

        if (frames.length == 1) return [{frame: frames[0], damages: amounts}];

        var points:Array = [];
        for (i = 0; i < frames.length; i++) {
            points.push({frame: frames[i], damages: [amounts[i]]});
        }
        return points;
    }
}
}
