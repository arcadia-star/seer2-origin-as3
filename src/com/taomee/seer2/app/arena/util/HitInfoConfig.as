package com.taomee.seer2.app.arena.util {
import com.taomee.seer2.app.arena.data.AnimiationHitInfo;
import com.taomee.seer2.app.config.PetConfig;
import seer2.next.entry.DynConfig;

public class HitInfoConfig {
    private static var fighters:Object;

    public static function initialize():void {
        var data:XML = DynConfig.hitInfoConfigXML || XML(new HitInfoConfig__hitData());
        fighters = {};
        for each (var node:XML in data.fighter) {
            fighters[uint(node.@id)] = new AnimiationHitInfo(node);
        }
    }

    public static function getHitData(resourceId:uint):AnimiationHitInfo {
        if (!fighters) initialize();
        var id:uint = PetConfig.getPetDefinition(resourceId).realId;
        var info:AnimiationHitInfo = fighters[id];
        if (!info) throw new Error("精灵 " + id + " 未配置打击帧");
        return info;
    }
}
}
