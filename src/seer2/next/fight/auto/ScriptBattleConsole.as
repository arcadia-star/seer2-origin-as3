package seer2.next.fight.auto {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.FightManager;
import com.taomee.seer2.app.arena.controller.FightController;
import com.taomee.seer2.app.arena.data.ArenaDataInfo;
import com.taomee.seer2.app.arena.data.BuffResultInfo;
import com.taomee.seer2.app.arena.data.BuffResultInfoRoundData;
import com.taomee.seer2.app.arena.data.FightResultInfo;
import com.taomee.seer2.app.arena.data.FighterInfo;
import com.taomee.seer2.app.arena.data.FighterTurnResultInfo;
import com.taomee.seer2.app.arena.data.ItemUseResultInfo;
import com.taomee.seer2.app.arena.data.TeamInfo;
import com.taomee.seer2.app.arena.data.TurnResultInfo;
import com.taomee.seer2.app.arena.events.OperateEvent;
import com.taomee.seer2.app.arena.processor.ChangeFighterInfo;
import com.taomee.seer2.app.arena.processor.Parser_8;
import com.taomee.seer2.app.arena.processor.Processor_15;
import com.taomee.seer2.app.arena.processor.Processor_9;
import com.taomee.seer2.app.config.FitConfig;
import com.taomee.seer2.app.config.pet.PetFitDefinition;
import com.taomee.seer2.app.inventory.ItemManager;
import com.taomee.seer2.app.net.Command;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.app.net.ErrorMap;
import com.taomee.seer2.app.pet.data.SkillInfo;
import com.taomee.seer2.core.net.MessageEvent;
import com.taomee.seer2.core.scene.LayerManager;

import flash.display.SimpleButton;
import flash.display.Sprite;
import flash.events.Event;
import flash.events.MouseEvent;
import flash.text.TextField;
import flash.utils.ByteArray;
import flash.utils.IDataInput;

import seer2.next.fight.ui.data.PetData;
import seer2.next.fight.ui.data.SkillData;
import seer2.next.fight.ui.data.TeamData;

public final class ScriptBattleConsole extends Sprite {
    private const lines:Vector.<String> = new <String>[];
    private const listeners:Array = [];
    private const actions:Array = [CommandSet.FIGHT_USE_SKILL_1502, CommandSet.FIGHT_CHANGE_FIGHTER_1032,
        CommandSet.FIGHT_USE_MEDICINE_1048, CommandSet.FIGHT_CATCH_PET_1031, CommandSet.FIGHT_ESCAPE_1509];

    private static function applyPatch(team:TeamData, rows:Array):void {
        for each (var row:Object in rows) {
            if (!row) continue;
            var pid:uint = uint(row.pid);
            var pet:PetData = null;
            for each (var candidate:PetData in team.pets) {
                if (candidate.pid == pid) {
                    pet = candidate;
                    break;
                }
            }
            if (!pet) {
                pet = new PetData();
                pet.pid = pid;
                pet.skills = new <SkillData>[];
                team.pets.push(pet);
            }
            if (row.hp !== undefined) pet.hp = int(row.hp);
            if (row.position !== undefined) pet.position = int(row.position);
            if (row.skills is Array) {
                pet.skills = new <SkillData>[];
                for each (var skill:Object in row.skills) {
                    if (skill) pet.skills.push(skillOf(skill.id));
                }
            }
        }
        team.init();
    }

    private static function find(team:TeamData, id:uint):PetData {
        for each (var pet:PetData in team.pets) if (pet.pid == id) return pet;
        throw new Error("找不到参战精灵：" + id);
    }

    private static function move(team:TeamData, pet:PetData, position:uint):void {
        if (position == 1) team.master.position = pet.position;
        if (position == 2 && team.slave) team.slave.position = pet.position;
        pet.position = position;
        team.init();
    }

    private static function readTeam(info:TeamInfo):TeamData {
        var team:TeamData = new TeamData();
        team.pets = new <PetData>[];
        var fighters:Vector.<FighterInfo> = info.fightUserInfoVec[0].fighterInfoVec.concat(info.fightUserInfoVec[0].changeFighterInfoVec);
        for each (var fighter:FighterInfo in fighters) {
            var pet:PetData = new PetData();
            pet.pid = fighter.catchTime;
            pet.position = fighter.position;
            pet.hp = fighter.hp;
            pet.maxHp = fighter.maxHp;
            pet.skills = new <SkillData>[];
            for each (var skill:SkillInfo in fighter.skillInfoVec) pet.skills.push(skillOf(skill.id));
            team.pets.push(pet);
        }
        team.init();
        return team;
    }

    private static function skillOf(id:uint):SkillData {
        var skill:SkillData = new SkillData();
        skill.id = id;
        return skill;
    }

    public function ScriptBattleConsole(scene:ArenaScene, data:ArenaDataInfo, framed:Boolean) {
        this.scene = scene;
        this.data = data;
        this.framed = framed;
        session = AutoFightPanel.instance().session;
        left = readTeam(data.leftTeam.teamInfo);
        right = readTeam(data.rightTeam.teamInfo);

        x = (LayerManager.stage.stageWidth - 444) / 2;
        y = (LayerManager.stage.stageHeight - 172) / 2;
        graphics.lineStyle(1, 0x267491);
        graphics.beginFill(0x030B1B, 0.94);
        graphics.drawRect(0, 0, 444, 172);
        graphics.endFill();
        title = AutoFightPanel.label(12, 12, 310, "", 15, 0x66F0FF, true);
        output = AutoFightPanel.label(12, 48, 420, "", 13);
        output.multiline = output.wordWrap = true;
        output.height = 112;
        addChild(title);
        addChild(output);
        stop = AutoFightPanel.button(this, 316, 9, 116, "本局后停止", onStop);
        updateTitle();
    }

    private var scene:ArenaScene;
    private var data:ArenaDataInfo;
    private var session:AutoFightSession;
    private var left:TeamData;
    private var right:TeamData;
    private var framed:Boolean;
    private var batchSequence:uint;
    private var round:uint;
    private var operationCount:int;
    private var pending:Command;
    private var item:uint;
    private var replacing:Boolean;
    private var fitActor:Object;
    private var fitResult:Object;
    private var fitChangePending:Boolean;
    private var title:TextField;
    private var output:TextField;
    private var stop:SimpleButton;

    public function start():void {
        listen(CommandSet.FIGHT_TURN_START_2, onFirstTurn);
        listen(CommandSet.FIGHT_NEXT_TURN_7, onNextTurn);
        listen(CommandSet.FIGHT_HURT_NOTIFY_3, onTurnResult);
        listen(CommandSet.FIGHT_CHANGED_NOTIFY_8, onPetChanged);
        listen(CommandSet.FIGHT_BUFF_RESULT_NOTIFY_9, onBuff);
        listen(CommandSet.FIGHT_USE_ITEM_NOTIFY_10, onItem);
        listen(CommandSet.FIGHT_NOTIFY_MON_POS_15, onPositions);
        listen(CommandSet.FIT_CHANGE_HP_POS_18, onFitResult);
        listen(CommandSet.FIGHT_CHANGE_PET_19, onMorph);
        listen(CommandSet.FIGHT_FRAME_BATCH_NOTIFY_7101, onBatch);
        listen(CommandSet.FIGHT_END_1507, onEnd);
        listen(CommandSet.FIGHT_RES_READY_1501, onReady);
        for each (var cmd:Command in actions) {
            listen(cmd, onAck);
            Connection.addErrorHandler(cmd, onError);
        }
        Connection.addEventListener(Event.CLOSE, dispose);
        addEventListener(Event.REMOVED_FROM_STAGE, dispose);
        var index:uint = uint(FightManager.currentFightRecord.initData.positionIndex);
        log("> 1501  就绪");
        Connection.send(CommandSet.FIGHT_RES_READY_1501, index);
    }

    private function listen(cmd:Command, callback:Function):void {
        listeners.push([cmd, callback]);
        Connection.addCommandListener(cmd, callback);
        Connection.releaseCommand(cmd);
    }

    private function beginTurn(number:uint, forceSwitch:Boolean = false):void {
        round = number;
        operationCount = 0;
        updateTitle();
        operate(forceSwitch);
    }

    private function operate(forceSwitch:Boolean = false):void {
        if (pending || !session.active) return;
        var action:OperateEvent;
        try {
            action = ScriptAction.choose(left.master, left.pets, forceSwitch);
        } catch (error:ArgumentError) {
            fail(error.message);
            return;
        }
        ScriptAction.send(action, send);
    }

    private function send(cmd:Command, ...args):void {
        pending = cmd;
        if (cmd == CommandSet.FIGHT_USE_MEDICINE_1048) item = uint(args[1]);
        if (cmd == CommandSet.FIGHT_CATCH_PET_1031) item = uint(args[0]);
        log("> " + cmd.id + (args.length ? "  " + args.join(" ") : ""));
        Connection.send.apply(null, [cmd].concat(args));
    }

    private function fail(message:String):void {
        if (session.active) session.finish(message);
        log(message);
        AutoFightPanel.paint(stop, 116, "停止对战", 0xFF7777);
        stop.mouseEnabled = true;
    }

    private function completeFit():void {
        if (!fitActor || !fitActor.continues || !fitResult) return;
        for each (var patch:Array in fitResult.pets) find(teamFor(patch[0]), patch[1]).hp = patch[2];
        var definition:PetFitDefinition = FitConfig.formSkillIdGetPetFitDefinition(fitActor.skillId);
        var team:TeamData = teamFor(fitActor.uid);
        for each (var pet:PetData in team.pets) {
            if (data.fighterInfo(fitActor.uid, pet.pid).bunchId != definition.id) continue;
            move(team, pet, 1);
            if (fitResult.skills.length) pet.skills = fitResult.skills;
            fitActor = fitResult = null;
            if (team == left) {
                fitChangePending = true;
                log("> 1032  " + pet.pid + "  合体确认");
                Connection.send(CommandSet.FIGHT_CHANGE_FIGHTER_1032, pet.pid);
            }
            return;
        }
        fail("合体精灵不在开场阵容中");
    }

    private function teamFor(uid:uint):TeamData {
        return uid == data.leftTeam.teamInfo.leaderId ? left : right;
    }

    private function log(line:String):void {
        lines.push(line);
        if (lines.length > 40) lines.shift();
        output.text = lines.join("\n");
        output.scrollV = output.maxScrollV;
    }

    private function updateTitle():void {
        title.text = "脚本指令台  ·  " + session.progress + (round ? "  ·  回合 " + round : "");
    }

    private function dispose(event:Event = null):void {
        removeEventListener(Event.REMOVED_FROM_STAGE, dispose);
        Connection.removeEventListener(Event.CLOSE, dispose);
        for each (var listener:Array in listeners) Connection.removeCommandListener(listener[0], listener[1]);
        for each (var cmd:Command in actions) Connection.removeErrorHandler(cmd, onError);
        if ((!event || event.type != Event.REMOVED_FROM_STAGE) && parent) parent.removeChild(this);
    }

    private function onEnd(event:MessageEvent):void {
        var result:FightResultInfo = new FightResultInfo(event.message.getRawDataCopy());
        result.updateWinnerSider(data.fightMode, data.leftTeam, data.rightTeam);
        FightManager.currentFightRecord.endReason = result.endReason;
        FightManager.currentFightRecord.fightResult = result.showWinnerSider;
        dispose();
        FightController.exitFight0(result, scene);
    }

    private function onReady(event:MessageEvent):void {
        log("< 1501  已确认");
    }

    private function onFirstTurn(event:MessageEvent):void {
        if (!framed) beginTurn(1);
    }

    private function onNextTurn(event:MessageEvent):void {
        if (framed) return;
        if (fitActor) {
            fitActor.continues = true;
            completeFit();
        }
        beginTurn(event.message.getRawData().readUnsignedByte());
    }

    private function onAck(event:MessageEvent):void {
        var id:uint = event.message.commandId;
        if (id == 1032 && fitChangePending) {
            fitChangePending = false;
            return;
        }
        if (!pending || pending.id != id) return;
        pending = null;
        log("< " + id + "  已确认");
        if (item) {
            ItemManager.reduceItemQuantity(item, 1);
            item = 0;
        }
        if (id == 1509) return;
        if (!framed && id == 1032 && event.message.getRawData().readUnsignedByte() == 0) {
            replacing = true;
            return;
        }
        if (++operationCount == 1 && left.slave) {
            move(left, left.slave, 1);
            operate();
        }
    }

    private function onError(event:MessageEvent):void {
        var id:uint = event.message.commandId;
        if (id == 1032 && fitChangePending) fitChangePending = false;
        else if (!pending || pending.id != id) return;
        pending = null;
        item = 0;
        fail("< " + id + "  " + ErrorMap.findErrorMessage(event.message.statusCode));
    }

    private function onStop(event:MouseEvent):void {
        if (pending && !session.active) return;
        stop.mouseEnabled = false;
        if (session.active) {
            session.stop();
            log("本局结束后停止");
        } else {
            send(CommandSet.FIGHT_ESCAPE_1509);
        }
    }

    private function onTurnResult(event:MessageEvent):void {
        if (framed) return;
        var result:TurnResultInfo = new TurnResultInfo(event.message.getRawData());
        for each (var info:FighterTurnResultInfo in result.fighterTurnResultInfoVec) {
            var team:TeamData = teamFor(info.userId);
            var pet:PetData = find(team, info.catchTime);
            move(team, pet, info.position);
            pet.hp = info.hp;
            pet.maxHp = info.maxHp;
            if (info.isAtker && info.skillId && new SkillInfo(info.skillId).isIntercourse) {
                fitActor = {uid: info.userId, skillId: info.skillId, continues: false};
            }
        }
    }

    private function onPetChanged(event:MessageEvent):void {
        if (framed) return;
        var change:Parser_8 = new Parser_8(event.message.getRawData());
        var team:TeamData = teamFor(change.userId);
        if (fitActor && change.userId != fitActor.uid && team.master.hp <= 0 && team.master.pid != change.fighterId) {
            fitActor.continues = true;
            completeFit();
        }
        move(team, find(team, change.fighterId), 1);
        if (replacing && team == left) {
            replacing = false;
            operate();
        }
    }

    private function onBuff(event:MessageEvent):void {
        if (framed) return;
        var result:BuffResultInfo = Processor_9.parse(event);
        var pet:PetData = find(teamFor(result.userId), result.fighterId);
        for each (var buff:BuffResultInfoRoundData in result.buffResultInfoRoundDatas) {
            pet.hp = Math.max(0, Math.min(pet.maxHp, pet.hp + buff.changeHp));
        }
    }

    private function onItem(event:MessageEvent):void {
        if (framed) return;
        var result:ItemUseResultInfo = new ItemUseResultInfo(event.message.getRawData());
        var pet:PetData = find(teamFor(result.userId), result.fighterId);
        pet.hp = result.hp;
        pet.maxHp = result._maxHp;
    }

    private function onPositions(event:MessageEvent):void {
        if (framed) return;
        var raw:IDataInput = event.message.getRawDataCopy();
        for (var side:int = 0; side < 2; side++) {
            for each (var row:ChangeFighterInfo in Processor_15.parserTeamData(raw)) {
                var team:TeamData = teamFor(row.userId);
                move(team, find(team, row.petCatchTime), row.position);
            }
        }
    }

    private function onFitResult(event:MessageEvent):void {
        if (framed) return;
        var raw:IDataInput = event.message.getRawData();
        var pets:Array = [];
        var skills:Vector.<SkillData> = new <SkillData>[];
        var count:uint = raw.readUnsignedInt();
        while (count--) pets.push([raw.readUnsignedInt(), raw.readUnsignedInt(), raw.readUnsignedInt()]);
        count = raw.readUnsignedInt();
        while (count--) skills.push(skillOf(raw.readUnsignedInt()));
        fitResult = {pets: pets, skills: skills};
        completeFit();
    }

    private function onMorph(event:MessageEvent):void {
        if (framed) return;
        var raw:IDataInput = event.message.getRawData();
        var count:uint = raw.readUnsignedInt();
        while (count--) {
            var team:TeamData = teamFor(raw.readUnsignedInt());
            var type:uint = raw.readUnsignedByte();
            var source:PetData = find(team, raw.readUnsignedInt());
            var target:PetData = find(team, raw.readUnsignedInt());
            target.hp = type == 0 ? target.maxHp : 0;
            source.hp = 0;
            move(team, target, source.position);
            var slot:int = team.pets.indexOf(target);
            team.pets[team.pets.indexOf(source)] = target;
            team.pets[slot] = source;
        }
    }

    private function onBatch(event:MessageEvent):void {
        var raw:IDataInput = event.message.getRawData();
        var sequence:uint = raw.readUnsignedInt();
        if (sequence && sequence <= batchSequence) return;
        batchSequence = sequence;
        framed = true;
        var compressed:Boolean = raw.readUnsignedByte() == 1;
        var size:uint = raw.readUnsignedInt();
        var payload:ByteArray = new ByteArray();
        if (size) raw.readBytes(payload, 0, size);
        if (compressed) payload.uncompress();
        payload.position = 0;
        var batch:Object = JSON.parse(payload.readUTFBytes(payload.length));
        pending = null;
        item = 0;
        for each (var frame:Object in batch.frames) {
            if (!frame || !frame.patch) continue;
            var patch:Object = frame.patch;
            if (patch.round !== undefined) round = uint(patch.round);
            if (patch.left is Array) applyPatch(left, patch.left);
        }
        updateTitle();
        if (batch.next == "operate" || batch.next == "forceSwitch") {
            beginTurn(round, batch.next == "forceSwitch");
        }
    }
}
}
