package seer2.next.fight.auto {
import com.taomee.seer2.app.arena.Fighter;
import com.taomee.seer2.app.arena.data.FighterInfo;
import com.taomee.seer2.app.arena.data.FighterTeam;
import com.taomee.seer2.app.arena.events.OperateEvent;
import com.taomee.seer2.app.arena.util.FightPostion;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.pet.data.SkillInfo;

import seer2.next.fight.ui.data.PetData;
import seer2.next.fight.ui.data.SkillData;

public final class ScriptAction {
    // 两套原版工具栏只需要把当前背包和出战精灵的技能转成相同的选招输入。
    public static function forFighter(active:FighterInfo, team:FighterTeam):OperateEvent {
        var pets:Vector.<PetData> = new <PetData>[];
        var master:PetData;
        for each (var fighter:Fighter in team.fighterVec) {
            var info:FighterInfo = fighter.fighterInfo;
            var pet:PetData = new PetData();
            pet.pid = info.catchTime;
            pet.hp = info.hp;
            pet.position = info.position;
            pets.push(pet);
            if (info == active) master = pet;
        }
        master.skills = new <SkillData>[];
        for each (var skill:SkillInfo in active.skillInfoVec) {
            var data:SkillData = new SkillData();
            data.id = skill.id;
            master.skills.push(data);
        }
        return choose(master, pets);
    }

    public static function choose(master:PetData, pets:Vector.<PetData>, forceSwitch:Boolean = false):OperateEvent {
        var script:AutoFightScript = AutoFightPanel.instance().session.script;
        var op:int = script.current;
        var target:PetData;
        if (op >= 11 && op <= 16) {
            if (op - 11 >= pets.length) throw new ArgumentError("背包中没有第 " + (op - 10) + " 只精灵");
            target = pets[op - 11];
        }
        // 被迫补位时仅消耗明确指定的可上场精灵，留住下一招。
        if (forceSwitch || master.hp <= 0) {
            if (target && target.position == FightPostion.INACTIVE && target.hp > 0) {
                script.next();
                return change(target);
            }
            for each (var pet:PetData in pets) {
                if (pet.position == FightPostion.INACTIVE && pet.hp > 0) return change(pet);
            }
            throw new ArgumentError("没有可上场的精灵");
        }
        script.next();
        if (target) {
            if (target.position != FightPostion.INACTIVE) op = 0;
            else if (target.hp > 0) return change(target);
            else return medicine(target.pid, 200064, OperateEvent.OPERATE_RESURRECTION);
        }
        switch (op) {
            case 6:
                return new OperateEvent(OperateEvent.OPERATE_ESCAPE, 0, OperateEvent.OPERATE_END);
            case 7:
                return medicine(master.pid, 200019);
            case 8:
                return new OperateEvent(OperateEvent.OPERATE_ITEM_CATCH_PET, 200003, OperateEvent.OPERATE_END);
        }
        if (op >= 21) return medicine(master.pid, 200000 + op);
        if (op >= master.skills.length) throw new ArgumentError("当前精灵没有第 " + (op + 1) + " 个技能");
        return new OperateEvent(OperateEvent.OPERATE_SKILL, master.skills[op].id, OperateEvent.OPERATE_END);
    }

    public static function send(action:OperateEvent, submit:Function):void {
        switch (action.operateType) {
            case OperateEvent.OPERATE_SKILL:
                submit(CommandSet.FIGHT_USE_SKILL_1502, action.id);
                break;
            case OperateEvent.OPERATE_FIGHTER:
                submit(CommandSet.FIGHT_CHANGE_FIGHTER_1032, action.id);
                break;
            case OperateEvent.OPERATE_ITEM_USE_MEDICINE:
            case OperateEvent.OPERATE_RESURRECTION:
                submit(CommandSet.FIGHT_USE_MEDICINE_1048, action.fighterId, action.id, 1);
                break;
            case OperateEvent.OPERATE_ITEM_CATCH_PET:
                submit(CommandSet.FIGHT_CATCH_PET_1031, action.id);
                break;
            case OperateEvent.OPERATE_ESCAPE:
                submit(CommandSet.FIGHT_ESCAPE_1509);
                break;
        }
    }

    private static function change(pet:PetData):OperateEvent {
        return new OperateEvent(OperateEvent.OPERATE_FIGHTER, pet.pid, OperateEvent.OPERATE_END);
    }

    private static function medicine(pid:uint, id:uint, type:uint = OperateEvent.OPERATE_ITEM_USE_MEDICINE):OperateEvent {
        var action:OperateEvent = new OperateEvent(type, id, OperateEvent.OPERATE_END);
        action.fighterId = pid;
        return action;
    }
}
}
