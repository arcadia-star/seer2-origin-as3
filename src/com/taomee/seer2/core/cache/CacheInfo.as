package com.taomee.seer2.core.cache {
import com.taomee.seer2.core.loader.ContentInfo;

internal final class CacheInfo {
    public var value:ContentInfo;
    public var lastAccess:Number;

    public function CacheInfo(value:ContentInfo, access:Number) {
        this.value = value;
        this.lastAccess = access;
    }
}
}
