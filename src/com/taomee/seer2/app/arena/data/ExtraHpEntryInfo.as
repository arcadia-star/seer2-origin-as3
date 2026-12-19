package com.taomee.seer2.app.arena.data {
import flash.utils.IDataInput;

public class ExtraHpEntryInfo {

    public static const KIND_HEAL:uint = 0;

    public static const KIND_DIRECT_LOSS:uint = 1;

    public static const KIND_FIXED:uint = 2;

    public static const KIND_PERCENT:uint = 3;

    public static const KIND_PURE:uint = 4;

    public static const KIND_BUFF:uint = 5;

    public static const KIND_RECOIL:uint = 6;

    public static const KIND_REFLECT:uint = 7;

    public static const KIND_SPLIT:uint = 8;

    public var userId:uint;

    public var catchTime:uint;

    public var changeHp:int;

    public var hp:int;

    public var maxHp:int;

    public var kind:uint;

    public var sourceBuffId:int;

    public var label:String;

    public function ExtraHpEntryInfo(param1:IDataInput) {
        super();
        this.userId = param1.readUnsignedInt();
        this.catchTime = param1.readUnsignedInt();
        this.changeHp = param1.readInt();
        this.hp = param1.readInt();
        this.maxHp = param1.readInt();
        this.kind = param1.readUnsignedByte();
        this.sourceBuffId = param1.readInt();
        var _loc2_:uint = uint(param1.readUnsignedInt());
        this.label = _loc2_ > 0 ? param1.readUTFBytes(_loc2_) : "";
    }
}
}
