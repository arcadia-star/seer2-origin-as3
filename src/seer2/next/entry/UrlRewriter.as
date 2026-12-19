package seer2.next.entry {
import com.adobe.crypto.MD5;
import com.taomee.seer2.core.config.ClientConfig;
import com.taomee.seer2.core.loader.ContentInfo;
import com.taomee.seer2.core.loader.LoadType;
import com.taomee.seer2.core.loader.QueueLoader;
import com.taomee.seer2.core.loader.QueuePriority;
import com.taomee.seer2.core.utils.URLUtil;

import flash.utils.ByteArray;

import mx.utils.Base64Decoder;

public class UrlRewriter {

    public function UrlRewriter() {
        super();
    }

    /**
     * 统一从 ClientConfig.rootURL 拉取布隆版控表（经 QueueLoader 加载，不使用以前使用的UILoader是为了避免误关登录期 LoadingBar）：
     * - 返回 200（直连远端，无前置代理）：覆写 URLUtil.rewrite，命中布隆走 ClientConfig.rootURL，未命中回落官服；
     * - 返回 403 或失败（桌面套壳/安卓本地代理已接管分流与缓存）：保持 URLUtil.defaultRewrite，全部请求交由代理处理。
     */
    public static function loadConfig(onComplete:Function = null):void {
        QueueLoader.load(ClientConfig.rootURL + "config/bloom-path.data", LoadType.TEXT, function (info:ContentInfo):void {
            var mightContains:Function = parseData(String(info.content));
            var fallbackBase:String = resolveFallbackBase(DynSwitch.bloomfilterFallbackUrl);
            URLUtil.rewrite = function (relPath:String):String {
                if (mightContains("/" + getPathFromURL(relPath))) {
                    return ClientConfig.rootURL + relPath;
                }
                return fallbackBase + relPath;
            };
            if (onComplete != null) {
                onComplete();
            }
        }, function (info:ContentInfo):void {
            if (onComplete != null) {
                onComplete();
            }
        }, null, QueuePriority.HIGH);
    }

    /**
     * 当回落地址为协议相对路径（如 "//seer2.61.com/"）且 ClientConfig.rootURL 含显式协议时，
     * 继承主资源根的协议前缀（AIR 等无网页上下文环境不可直接请求 "//" 路径）。
     */
    private static function resolveFallbackBase(raw:String):String {
        var url:String = raw || "//seer2.61.com/";
        if (url.indexOf("//") == 0 && ClientConfig.rootURL.indexOf("://") != -1) {
            return ClientConfig.rootURL.substring(0, ClientConfig.rootURL.indexOf("://") + 1) + url;
        }
        return url;
    }

    public static function parseData(data:String):Function {
        var base64Decoded:ByteArray;
        var bloom:Vector.<Boolean>;
        var byte0:uint;
        var i:int;
        var mightContains:Function;
        var split:Array = data.split("\n");
        var func_num:uint = uint(split[1]);
        var base64Decoder:Base64Decoder = new Base64Decoder();
        base64Decoder.decode(split[2]);
        base64Decoded = base64Decoder.toByteArray();
        base64Decoded.position = 0;
        bloom = new Vector.<Boolean>();
        while (base64Decoded.bytesAvailable > 0) {
            byte0 = base64Decoded.readUnsignedByte();
            i = 0;
            while (i < 8) {
                bloom.push((byte0 >> i & 1) == 1);
                i++;
            }
        }
        mightContains = function (data:String):Boolean {
            var md5:String = String(MD5.hash(data));
            var hash1:uint = uint(uint("0x" + md5.substr(0, 8)) ^ uint("0x" + md5.substr(8, 8)));
            var hash2:uint = uint(uint("0x" + md5.substr(16, 8)) ^ uint("0x" + md5.substr(24, 8)));
            var combinedHash:uint = hash1;
            var j:int = 0;
            while (j < func_num) {
                if (!bloom[combinedHash % bloom.length]) {
                    return false;
                }
                combinedHash += hash2;
                j++;
            }
            return true;
        };
        return mightContains;
    }

    public static function getPathFromURL(url:String):String {
        var index:int = url.indexOf("?");
        if (index != -1) {
            url = url.substring(0, index);
        }
        return url;
    }
}
}
