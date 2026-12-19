package com.taomee.seer2.app.arena.data {
import flash.utils.IDataInput;

public class PetStateSyncInfo {

    private static const CENTER_VALUE:int = 6;

    public var userId:uint;

    public var catchTime:uint;

    public var position:uint;

    public var hp:int;

    public var maxHp:int;

    public var anger:int;

    public var alive:Boolean;

    private var _atk:int;

    private var _defence:int;

    private var _specialAtk:int;

    private var _specialDefence:int;

    private var _speed:int;

    public var buffInfoVec:Vector.<FighterBuffInfo>;

    public function PetStateSyncInfo(param1:IDataInput) {
        super();
        this.userId = param1.readUnsignedInt();
        this.catchTime = param1.readUnsignedInt();
        this.position = param1.readUnsignedByte();
        this.hp = param1.readInt();
        this.maxHp = param1.readInt();
        this.anger = param1.readShort();
        this.alive = param1.readUnsignedByte() != 0;
        this._atk = param1.readUnsignedByte();
        this._defence = param1.readUnsignedByte();
        this._specialAtk = param1.readUnsignedByte();
        this._specialDefence = param1.readUnsignedByte();
        this._speed = param1.readUnsignedByte();
        this.buffInfoVec = new Vector.<FighterBuffInfo>();
        var _loc2_:uint = uint(param1.readUnsignedInt());
        var _loc3_:uint = 0;
        while (_loc3_ < _loc2_) {
            this.buffInfoVec.push(new FighterBuffInfo(param1));
            _loc3_++;
        }
    }

    public function get changedAtk():int {
        return this._atk - CENTER_VALUE;
    }

    public function get changedDefence():int {
        return this._defence - CENTER_VALUE;
    }

    public function get changedSpecialAtk():int {
        return this._specialAtk - CENTER_VALUE;
    }

    public function get changedSpecialDefence():int {
        return this._specialDefence - CENTER_VALUE;
    }

    public function get changedSpeed():int {
        return this._speed - CENTER_VALUE;
    }
}
}
