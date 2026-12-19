package com.taomee.seer2.app.arena.data {
import flash.utils.IDataInput;

public class ExtraHpBatchInfo {

    public static const PHASE_TURN:uint = 1;

    public static const PHASE_ROUND_END:uint = 2;

    public static const PHASE_ROUND_START:uint = 3;

    public var phase:uint;

    public var notifyIndex:int;

    public var entries:Vector.<ExtraHpEntryInfo>;

    public function ExtraHpBatchInfo(param1:IDataInput) {
        super();
        this.phase = param1.readUnsignedByte();
        this.notifyIndex = param1.readInt();
        this.entries = new Vector.<ExtraHpEntryInfo>();
        var _loc2_:uint = uint(param1.readUnsignedInt());
        var _loc3_:uint = 0;
        while (_loc3_ < _loc2_) {
            this.entries.push(new ExtraHpEntryInfo(param1));
            _loc3_++;
        }
    }
}
}
