package com.taomee.seer2.core.loader {
import flash.events.ProgressEvent;

// 任务拥有一次下载；QueueInfo 只描述一次订阅。
internal final class LoadTask {
    public var url:String;
    public var type:String;
    public var key:String;
    public var requests:Vector.<QueueInfo> = new Vector.<QueueInfo>();
    public var loader:IntegrateLoader;
    public var retries:int;

    public function LoadTask(info:QueueInfo, key:String) {
        url = info.url;
        type = info.type;
        this.key = key;
        requests.push(info);
    }

    public function get priority():int {
        var best:int = requests[0].priority;
        for each (var info:QueueInfo in requests) {
            if (info.priority < best) best = info.priority;
        }
        return best;
    }

    public function subscribe(info:QueueInfo):Boolean {
        for each (var q:QueueInfo in requests) {
            if (q.completeHandler == info.completeHandler && q.store == info.store &&
                q.data === info.data && q.errorHandler == info.errorHandler &&
                q.openHandler == info.openHandler && q.progressHandler == info.progressHandler) {
                if (info.priority < q.priority) q.priority = info.priority;
                return false;
            }
        }
        requests.push(info);
        return true;
    }

    public function open(info:QueueInfo):void {
        if (info.openHandler != null) {
            info.openHandler(new ContentInfo(url, type, null, null, info.data));
        }
    }

    public function progress(event:ProgressEvent):void {
        for each (var q:QueueInfo in requests.concat()) {
            if (q.progressHandler != null) q.progressHandler(event);
        }
    }

    public function finish(results:Vector.<ContentInfo>, failure:String):void {
        var q:QueueInfo;
        // 先写入所有相关缓存，外部回调里立即再次请求时可同步命中。
        if (results) {
            for each (q in requests) {
                if (q.store != null) q.store(results[0]);
            }
        }
        var firstError:Error;
        for (var i:int = 0; i < requests.length; ++i) {
            q = requests[i];
            try {
                if (!results) {
                    if (q.errorHandler != null) {
                        var info:ContentInfo = new ContentInfo(url, type, null, null, q.data);
                        info.resource_internal::failureReason = failure;
                        q.errorHandler(info);
                    }
                } else if (q.completeHandler != null) {
                    var value:ContentInfo = results.length == 1 ? results[0] : results[i];
                    var result:ContentInfo = q.output != null ? q.output(value, q.data) :
                        new ContentInfo(url, type, value.content, value.domain, q.data);
                    q.completeHandler(result);
                }
            } catch (error:Error) {
                // 一个面板的异常不能吞掉其余订阅的通知；分发后原样抛出。
                if (!firstError) firstError = error;
            } finally {
                q.dispose();
            }
        }
        requests.length = 0;
        if (firstError) throw firstError;
    }
}
}
