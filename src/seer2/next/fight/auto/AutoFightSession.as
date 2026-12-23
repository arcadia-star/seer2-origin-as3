package seer2.next.fight.auto {
import com.taomee.seer2.app.actor.ActorManager;
import com.taomee.seer2.app.arena.FightManager;
import com.taomee.seer2.app.arena.events.FightStartEvent;
import com.taomee.seer2.app.arena.util.FightEndReason;
import com.taomee.seer2.app.net.Command;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.app.net.ErrorMap;
import com.taomee.seer2.app.pet.data.PetInfo;
import com.taomee.seer2.app.pet.data.PetInfoManager;
import com.taomee.seer2.app.pet.events.PetInfoEvent;
import com.taomee.seer2.core.net.MessageEvent;
import com.taomee.seer2.core.scene.SceneManager;
import com.taomee.seer2.core.scene.SceneType;
import com.taomee.seer2.core.scene.events.SceneEvent;

import flash.events.Event;
import flash.utils.clearTimeout;
import flash.utils.getTimer;
import flash.utils.setTimeout;

public final class AutoFightSession {
    internal static const DEFAULT_INTERVAL_SECONDS:int = 10;
    private static const MIN_INTERVAL_SECONDS:int = DEFAULT_INTERVAL_SECONDS;
    private static const IDLE:String = "待机";
    private static const WAITING:String = "等待开战";
    private static const HEALING:String = "恢复体力";
    private static const STARTING:String = "请求开战";
    private static const FIGHTING:String = "战斗中";
    private static const RETURNING:String = "返回地图";

    private static var lastStartAt:Number = NaN;

    // 收到开战通知时记账，完整界面、简报和手动开战共用这一时点。
    public static function arenaStarted():void {
        lastStartAt = getTimer();
    }

    public static function arenaExited():void {
        AutoFightPanel.FightOverEvent.dispatchEvent(new Event(AutoFightPanel.FIGHT_OVER));
    }

    public static function commandFor(id:uint):Command {
        switch (id) {
            case 1500:
                return CommandSet.FIGHT_START_WILD_1500;
            case 1046:
                return CommandSet.BOSS_START_FIGHT_1046;
            case 1511:
                return CommandSet.FIGHT_NPC_1511;
        }
        throw new ArgumentError("支持野怪 1500、SPT 1046、NPC 1511");
    }

    public function AutoFightSession(output:Function) {
        report = output;
    }

    private var state:String = IDLE;
    private var command:Command;
    private var target:uint;
    private var total:uint;
    private var completed:uint;
    private var heal:Boolean;
    private var compact:Boolean;
    private var intervalMs:int;
    private var timer:uint;
    private var report:Function;
    private var program:AutoFightScript;

    public function get active():Boolean {
        return state != IDLE;
    }

    public function get simpleView():Boolean {
        return compact && (state == STARTING || state == FIGHTING);
    }

    public function get progress():String {
        return "第 " + (completed + 1) + " / " + (total ? total : "∞") + " 局";
    }

    public function get script():AutoFightScript {
        return program;
    }

    public function start(cmd:Command, id:uint, times:uint, sequence:String, cure:Boolean, simple:Boolean,
                          intervalSeconds:uint = DEFAULT_INTERVAL_SECONDS):void {
        if (active) return;
        if (SceneManager.isSwitching || SceneManager.currentSceneType == SceneType.ARENA) {
            throw new ArgumentError("请回到地图后再开始");
        }
        if (cmd == CommandSet.FIGHT_NPC_1511 && id > 255) throw new ArgumentError("NPC 编号应在 1 到 255 之间");
        if (intervalSeconds < MIN_INTERVAL_SECONDS) {
            throw new ArgumentError("开战间隔至少为 " + MIN_INTERVAL_SECONDS + " 秒");
        }
        if (intervalSeconds > int.MAX_VALUE / 1000) {
            throw new ArgumentError("开战间隔超出可设置范围");
        }
        program = new AutoFightScript(sequence);
        intervalMs = intervalSeconds * 1000;
        command = cmd;
        target = id;
        total = times;
        completed = 0;
        heal = cure;
        compact = simple;
        SceneManager.addEventListener(SceneEvent.SWITCH_ERROR, onSwitchError);
        Connection.addEventListener(Event.CLOSE, onDisconnect);
        Connection.addCommandListener(CommandSet.FIGHT_LOAD_MAP_4, onEnter);
        schedule();
    }

    public function stop():void {
        if (!active) return;
        if (state == FIGHTING && compact) {
            total = completed + 1;
            report("本局结束后停止连战");
        } else {
            finish("已停止，完成 " + completed + " 局");
        }
    }

    public function finish(message:String):void {
        clearTimeout(timer);
        if (state == STARTING) clearStart();
        if (state == HEALING) clearHeal();
        FightManager.removeEventListener(FightStartEvent.FIGHT_OVER, onReturned);
        SceneManager.removeEventListener(SceneEvent.SWITCH_ERROR, onSwitchError);
        Connection.removeEventListener(Event.CLOSE, onDisconnect);
        Connection.removeCommandListener(CommandSet.FIGHT_LOAD_MAP_4, onEnter);
        AutoFightPanel.FightOverEvent.removeEventListener(AutoFightPanel.FIGHT_OVER, onExit);
        state = IDLE;
        report(message);
    }

    private function schedule(result:String = ""):void {
        state = WAITING;
        var remaining:Number = isNaN(lastStartAt) ? 0 : intervalMs - uint(getTimer() - lastStartAt);
        if (remaining > 0) {
            timer = setTimeout(schedule, remaining);
            report((result ? result + " · " : "") + Math.ceil(remaining / 1000) + " 秒后开战");
            return;
        }
        if (result) report(result);
        if (state == WAITING) requestBattle();
    }

    private function recoverPets(result:String):void {
        state = HEALING;
        Connection.addCommandListener(CommandSet.TREAT_ALL_PET_1215, onHealed);
        Connection.addErrorHandler(CommandSet.TREAT_ALL_PET_1215, onRejected);
        timer = setTimeout(onTimeout, 15000);
        report(result + " · 正在恢复体力");
        if (state == HEALING) Connection.send(CommandSet.TREAT_ALL_PET_1215);
    }

    private function requestBattle():void {
        if (SceneManager.isSwitching || SceneManager.currentSceneType == SceneType.ARENA) {
            finish("场景已改变，连战停止");
            return;
        }
        state = STARTING;
        if (completed > 0) program.reset();
        FightManager.addEventListener(FightStartEvent.START_ERROR, onStartError);
        Connection.addErrorHandler(command, onRejected);
        timer = setTimeout(onTimeout, 30000);
        report(progress + " · 等待开战");
        if (state != STARTING) return;
        // 未收到开战确认就停止再开时，也不能连续发出请求。
        lastStartAt = getTimer();
        switch (command.id) {
            case 1500:
                FightManager.startFightWithWild(target);
                break;
            case 1046:
                FightManager.startFightWithSPTBoss(target);
                break;
            case 1511:
                FightManager.startFightWithNPC(target);
                break;
        }
    }

    private function clearStart():void {
        clearTimeout(timer);
        FightManager.removeEventListener(FightStartEvent.START_ERROR, onStartError);
        Connection.removeErrorHandler(command, onRejected);
    }

    private function clearHeal():void {
        clearTimeout(timer);
        Connection.removeCommandListener(CommandSet.TREAT_ALL_PET_1215, onHealed);
        Connection.removeErrorHandler(CommandSet.TREAT_ALL_PET_1215, onRejected);
    }

    private function onTimeout():void {
        finish(state + "超时，已停止");
    }

    private function onHealed(event:MessageEvent):void {
        clearHeal();
        for each (var pet:PetInfo in PetInfoManager.getAllBagPetInfo()) {
            pet.hp = pet.maxHp;
            PetInfoManager.dispatchEvent(PetInfoEvent.PET_PROPERTIES_CHANGE, pet);
        }
        ActorManager.actorInfo.coins = event.message.getRawDataCopy().readUnsignedInt();
        if (state == HEALING) schedule();
    }

    private function onEnter(event:MessageEvent):void {
        if (state != STARTING) {
            if (state != FIGHTING) finish("已进入其他对战，停止连战");
            return;
        }
        clearStart();
        state = FIGHTING;
        AutoFightPanel.FightOverEvent.addEventListener(AutoFightPanel.FIGHT_OVER, onExit);
        report(progress + (compact ? " · 脚本模式" : " · 完整模式"));
    }

    private function onExit(event:Event):void {
        AutoFightPanel.FightOverEvent.removeEventListener(AutoFightPanel.FIGHT_OVER, onExit);
        state = RETURNING;
        FightManager.addEventListener(FightStartEvent.FIGHT_OVER, onReturned);
        timer = setTimeout(onTimeout, 30000);
    }

    // 战斗场景退出时还没完成切图。只在正式结算并返回地图后计一次。
    private function onReturned(event:FightStartEvent):void {
        FightManager.removeEventListener(FightStartEvent.FIGHT_OVER, onReturned);
        clearTimeout(timer);
        completed++;
        var result:String = FightManager.isWinWar() ? "胜利" : "战败";
        switch (FightManager.endReason) {
            case FightEndReason.TIME_OUT_END:
                result = "超时";
                break;
            case FightEndReason.CATCH_END:
                result = "捕捉结束";
                break;
            case FightEndReason.ESCAPE_END:
                result = "逃跑";
                break;
        }
        result += " · 已完成 " + completed + " 局";
        if (completed == total) {
            finish(result);
        } else if (heal) {
            recoverPets(result);
        } else {
            schedule(result);
        }
    }

    private function onSwitchError(event:SceneEvent):void {
        finish("切换地图失败，连战停止");
    }

    private function onDisconnect(event:Event):void {
        finish("连接已断开");
    }

    private function onRejected(event:MessageEvent):void {
        finish(state + "失败：" + ErrorMap.findErrorMessage(event.message.statusCode));
    }

    private function onStartError(event:FightStartEvent):void {
        finish("开战失败，请检查首发精灵和挑战条件");
    }
}
}
