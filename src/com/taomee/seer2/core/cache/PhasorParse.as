package com.taomee.seer2.core.cache {
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.LoadType;
import flash.display.DisplayObject;
import org.taomee.utils.DomainUtil;

internal final class PhasorParse extends ResourceCache {
    private var _symbol:String;

    public function PhasorParse(symbol:String, limit:int) {
        super(LoadType.DOMAIN, limit);
        _symbol = symbol;
    }

    override public function output(value:ContentInfo, data:*):ContentInfo {
        var display:DisplayObject = DomainUtil.getDisplayObject(_symbol, value.domain);
        return new ContentInfo(value.url, type, display, value.domain, data);
    }
}
}
