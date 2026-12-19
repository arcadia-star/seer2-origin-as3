package com.taomee.seer2.app.arena.processor {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.controller.FightController;
import com.taomee.seer2.app.arena.data.ExtraHpBatchInfo;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.core.net.MessageEvent;

public class Processor_7101 extends ArenaProcessor {

    public function Processor_7101(param1:ArenaScene) {
        super(param1);
    }

    override public function init():void {
        Connection.addCommandListener(CommandSet.FIGHT_EXTRA_HP_NOTIFY_7101, this.processor);
        Connection.releaseCommand(CommandSet.FIGHT_EXTRA_HP_NOTIFY_7101);
    }

    override public function processor(param1:MessageEvent):void {
        var _loc2_:ExtraHpBatchInfo = new ExtraHpBatchInfo(param1.message.getRawData());
        var _loc3_:FightController = fightController as FightController;
        if (_loc3_ != null) {
            _loc3_.addExtraHpBatch(_loc2_);
        }
    }

    override public function dispose():void {
        super.dispose();
        Connection.removeCommandListener(CommandSet.FIGHT_EXTRA_HP_NOTIFY_7101, this.processor);
    }
}
}
