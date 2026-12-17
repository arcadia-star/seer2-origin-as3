package com.taomee.seer2.core.loader {
import flash.display.DisplayObject;
import flash.display.Loader;
import flash.events.Event;
import flash.events.EventDispatcher;
import flash.events.HTTPStatusEvent;
import flash.events.IOErrorEvent;
import flash.events.ProgressEvent;
import flash.events.SecurityErrorEvent;
import flash.net.URLLoader;
import flash.net.URLLoaderDataFormat;
import flash.net.URLRequest;
import flash.system.ApplicationDomain;
import flash.system.LoaderContext;
import flash.utils.ByteArray;

// 模块和普通 SWF 共用一次二进制下载和一次解析。
public class AirLoader extends EventDispatcher {
    internal static const DECODE:String = "decode";

    private var _context:LoaderContext;
    private var _bytes:URLLoader = new URLLoader();
    private var _loader:Loader;
    private var _phase:String;

    public function AirLoader() {
        _bytes.dataFormat = URLLoaderDataFormat.BINARY;
        _bytes.addEventListener(Event.OPEN, forward);
        _bytes.addEventListener(HTTPStatusEvent.HTTP_STATUS, forward);
        _bytes.addEventListener(ProgressEvent.PROGRESS, forward);
        _bytes.addEventListener(Event.COMPLETE, onBytes);
        _bytes.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
        _bytes.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
    }

    public function get content():DisplayObject {
        return _loader ? _loader.content : null;
    }

    internal function get domain():ApplicationDomain {
        return _loader.contentLoaderInfo.applicationDomain;
    }

    public function load(request:URLRequest, context:LoaderContext = null):void {
        _context = context;
        _phase = Event.OPEN;
        try {
            _bytes.load(request);
        } catch (error:Error) {
            _phase = null;
            throw error;
        }
    }

    private function forward(event:Event):void {
        dispatchEvent(event);
    }

    private function onBytes(event:Event):void {
        decode(ByteArray(_bytes.data), _context);
    }

    internal function nextInstance(context:LoaderContext):void {
        decode(ByteArray(_bytes.data), context);
    }

    internal function decode(bytes:ByteArray, context:LoaderContext):void {
        _loader = new Loader();
        _loader.contentLoaderInfo.addEventListener(Event.COMPLETE, onEnd);
        _loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
        _loader.contentLoaderInfo.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
        _phase = DECODE;
        dispatchEvent(new Event(DECODE));
        if (!context) context = new LoaderContext();
        context.allowCodeImport = true;
        try {
            _loader.loadBytes(bytes, context);
        } catch (e:Error) {
            onEnd(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, e.toString()));
        }
    }

    private function detachDecoder():void {
        _loader.contentLoaderInfo.removeEventListener(Event.COMPLETE, onEnd);
        _loader.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, onEnd);
        _loader.contentLoaderInfo.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
    }

    private function onEnd(event:Event):void {
        if (_phase == DECODE) detachDecoder();
        _phase = null;
        dispatchEvent(event);
    }

    public function close():void {
        if (_phase == Event.OPEN) _bytes.close();
        else if (_phase == DECODE) {
            detachDecoder();
            _loader.unloadAndStop(false);
        }
        _phase = null;
    }

    public function unload():void {
        if (_loader) _loader.unload();
    }

    public function unloadAndStop(gc:Boolean = true):void {
        if (_loader) _loader.unloadAndStop(gc);
    }

    public function dispose():void {
        close();
        _bytes.removeEventListener(Event.OPEN, forward);
        _bytes.removeEventListener(HTTPStatusEvent.HTTP_STATUS, forward);
        _bytes.removeEventListener(ProgressEvent.PROGRESS, forward);
        _bytes.removeEventListener(Event.COMPLETE, onBytes);
        _bytes.removeEventListener(IOErrorEvent.IO_ERROR, onEnd);
        _bytes.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
        _context = null;
        _bytes = null;
        _loader = null;
    }
}
}
