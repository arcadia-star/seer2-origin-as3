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

    // 7101 帧协议给出精确每段伤害列表；单点直接保留分段，多点优先按段对齐或均分。
    public static function buildHitsFromDamages(frames:Array, damages:Array, miss:int):Array {
        var safeFrames:Array = (frames && frames.length > 0) ? frames : [0];
        if (miss !== 0) {
            return [{frame: safeFrames[0], damages: [0]}];
        }
        var list:Array = [];
        if (damages && damages.length > 0) {
            for (var i:int = 0; i < damages.length; i++) {
                var d:int = int(damages[i]);
                list.push(d > 0 ? d : 0);
            }
        } else {
            list.push(0);
        }
        if (safeFrames.length === 1) {
            return [{frame: safeFrames[0], damages: list}];
        }
        if (list.length === 1) {
            return buildHits(safeFrames, int(list[0]), 1);
        }
        var points:Array = [];
        var fLen:int = safeFrames.length;
        for (i = 0; i < fLen; i++) {
            points.push({frame: safeFrames[i], damages: []});
        }
        for (i = 0; i < list.length; i++) {
            var bucket:int = i < fLen ? i : (fLen - 1);
            points[bucket].damages.push(list[i]);
        }
        for (i = points.length - 1; i >= 0; i--) {
            if (points[i].damages.length === 0) {
                points.splice(i, 1);
            }
        }
        return points.length > 0 ? points : [{frame: safeFrames[0], damages: list}];
    }
}
}
