package com.taomee.seer2.core.cache {
import com.taomee.seer2.core.loader.ContentInfo;
import flash.utils.Dictionary;

internal class ResourceCache {
    private var _items:Dictionary = new Dictionary();
    private var _count:int;
    private var _limit:int;
    private var _clock:Number = 0;

    public var type:String;

    public function ResourceCache(type:String, limit:int) {
        this.type = type;
        _limit = limit;
    }

    public function getValue(url:String):ContentInfo {
        var entry:CacheInfo = _items[url];
        if (!entry) return null;
        entry.lastAccess = ++_clock;
        return entry.value;
    }

    // 只保存加载结果，不持有调用方的 data、回调或显示实例。
    public function put(value:ContentInfo):void {
        if (_items[value.url]) return;
        if (_count == _limit) {
            var oldest:CacheInfo;
            for each (var entry:CacheInfo in _items) {
                if (!oldest || entry.lastAccess < oldest.lastAccess) oldest = entry;
            }
            delete _items[oldest.value.url];
            --_count;
        }
        _items[value.url] = new CacheInfo(value, ++_clock);
        ++_count;
    }

    public function output(value:ContentInfo, data:*):ContentInfo {
        return new ContentInfo(value.url, type, value.content, value.domain, data);
    }

    public function clear():void {
        _items = new Dictionary();
        _count = 0;
        _clock = 0;
    }
}
}
