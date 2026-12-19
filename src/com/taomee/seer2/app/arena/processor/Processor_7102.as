package com.taomee.seer2.app.arena.processor {
import com.taomee.seer2.app.arena.ArenaScene;
import com.taomee.seer2.app.arena.controller.FightController;
import com.taomee.seer2.app.arena.data.StateSyncInfo;
import com.taomee.seer2.app.net.CommandSet;
import com.taomee.seer2.app.net.Connection;
import com.taomee.seer2.core.net.MessageEvent;

public class Processor_7102 extends ArenaProcessor {

    public function Processor_7102(param1:ArenaScene) {
        super(param1);
    }

    override public function init():void {
        Connection.addCommandListener(CommandSet.FIGHT_STATE_SYNC_7102, this.processor);
        Connection.releaseCommand(CommandSet.FIGHT_STATE_SYNC_7102);
    }

    override public function processor(param1:MessageEvent):void {
        var _loc2_:StateSyncInfo = new StateSyncInfo(param1.message.getRawData());
        var _loc3_:FightController = fightController as FightController;
        if (_loc3_ != null) {
            _loc3_.addStateSync(_loc2_);
        }
    }

    override public function dispose():void {
        super.dispose();
        Connection.removeCommandListener(CommandSet.FIGHT_STATE_SYNC_7102, this.processor);
    }
}
}
