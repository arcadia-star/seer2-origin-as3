package com.taomee.seer2.core.cache {
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.LoadType;
import com.taomee.seer2.core.loader.QueueLoader;
import com.taomee.seer2.core.loader.resource_internal;
import flash.utils.Dictionary;

public class CacheManager {
    private static const _caches:Dictionary = new Dictionary();

    internal static function pool(type:String):ResourceCache {
        return _caches[type];
    }

    {
        _caches[CacheType.PHASOR] = new PhasorParse("item", 1000);
        _caches[CacheType.EFFECT] = new PhasorParse("effect", 100);
        _caches[CacheType.PET] = new PhasorParse("pet", 50);
        _caches[CacheType.EQUIP] = new ResourceCache(LoadType.BINARY, 100);
        _caches[CacheType.SOUND] = new ResourceCache(LoadType.SOUND, 100);
        _caches[LoadType.IMAGE] = new ResourceCache(LoadType.IMAGE, 100);
    }

    public function CacheManager() {
        super();
    }

    public static function getContent(url:String, type:String, complete:Function, error:Function = null, data:* = null, priority:int = 2, open:Function = null, progress:Function = null):void {
        if (!url) return;
        var cache:ResourceCache = _caches[type];
        var hit:ContentInfo = cache.getValue(url);
        if (hit) {
            if (complete != null) complete(cache.output(hit, data));
            return;
        }
        QueueLoader.resource_internal::loadCached(url, cache.type, complete, error, data, priority, open, progress, cache.put, cache.output);
    }

    public static function cancel(url:String, type:String, complete:Function):void {
        if (!url || complete == null) return;
        var cache:ResourceCache = _caches[type];
        QueueLoader.resource_internal::cancelCached(cache.put, cache.type, url, complete);
    }

    public static function clear(type:String):void {
        var cache:ResourceCache = _caches[type];
        cache.clear();
        QueueLoader.resource_internal::cancelCached(cache.put);
    }
}
}
