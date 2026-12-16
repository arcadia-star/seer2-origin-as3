package com.taomee.seer2.app.arena.data {
import com.taomee.seer2.app.arena.util.FighterActionType;
import com.taomee.seer2.app.arena.util.SkillCategoryName;

public class AnimiationHitInfo {
    private const single:Object = {};
    private const multiple:Object = {};

    public function AnimiationHitInfo(node:XML) {
        parse(SkillCategoryName.PHY, FighterActionType.ATK_PHY, node.@physics);
        parse(SkillCategoryName.SPE, FighterActionType.ATK_SPE, node.@special);
        parse(SkillCategoryName.BUF, FighterActionType.ATK_BUF, node.@attribute);
        parse(SkillCategoryName.POW, FighterActionType.ATK_POW, node.@critical);
        parse(SkillCategoryName.POW_INTERCOURSE_VALUE, FighterActionType.INTERCOURSE, node.@fit);
    }

    // 39 或 39(21,29,39)。括号外的单段帧不参与多段列表。
    private function parse(category:String, label:String, value:String):void {
        var match:Array = /^([1-9]\d*)(?:\(([1-9]\d*(?:,[1-9]\d*)*)\))?$/.exec(value);
        if (!match) throw new ArgumentError(label + "打击帧格式错误：" + value);
        single[category] = single[label] = int(match[1]);
        if (!match[2]) return;

        var points:Array = match[2].split(",");
        for (var i:int = 0; i < points.length; i++) points[i] = int(points[i]);
        multiple[category] = multiple[label] = points.sort(Array.NUMERIC);
    }

    public function getHitArray(action:String, multi:Boolean = true):Array {
        if (multi && multiple[action]) return multiple[action];
        return [single[action]];
    }
}
}
