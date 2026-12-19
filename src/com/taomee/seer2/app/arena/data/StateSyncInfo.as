package com.taomee.seer2.app.arena.data {
import flash.utils.IDataInput;

public class StateSyncInfo {

    public static const REASON_TURN_END:uint = 1;

    public static const REASON_ROUND_END:uint = 2;

    public static const REASON_ROUND_START:uint = 3;

    public static const REASON_SWITCH:uint = 4;

    public var reason:uint;

    public var round:uint;

    public var weather:uint;

    public var pets:Vector.<PetStateSyncInfo>;

    public function StateSyncInfo(param1:IDataInput) {
        super();
        this.reason = param1.readUnsignedByte();
        this.round = param1.readUnsignedByte();
        this.weather = param1.readUnsignedByte();
        this.pets = new Vector.<PetStateSyncInfo>();
        var _loc2_:uint = uint(param1.readUnsignedInt());
        var _loc3_:uint = 0;
        while (_loc3_ < _loc2_) {
            this.pets.push(new PetStateSyncInfo(param1));
            _loc3_++;
        }
    }
}
}
