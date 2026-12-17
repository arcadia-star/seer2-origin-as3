package com.taomee.seer2.core.cache {
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.LoadType;
import flash.system.ApplicationDomain;

// 两端只交换已完成的原生资源，不传递加载器、显示实例或业务回调。
public final class FrameResourcePool {
    private static function pool(kind:String):ResourceCache {
        return CacheManager.pool(kind == "item" ? CacheType.PHASOR : kind);
    }

    public static function get(kind:String, url:String):* {
        var hit:ContentInfo = pool(kind).getValue(url);
        return hit ? hit.content : null;
    }

    public static function put(kind:String, url:String, value:*):* {
        var cache:ResourceCache = pool(kind);
        var domain:ApplicationDomain = cache.type == LoadType.DOMAIN ? ApplicationDomain(value) : null;
        cache.put(new ContentInfo(url, cache.type, value, domain));
        // 两个调度器同时冷启动时，以最先入池的资源为准。
        return cache.getValue(url).content;
    }
}
}
