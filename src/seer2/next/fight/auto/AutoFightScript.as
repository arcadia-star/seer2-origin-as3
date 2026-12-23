package seer2.next.fight.auto {

// 位置按动作计数，括号不占位置。循环只记录回跳点，不展开动作。
public final class AutoFightScript {
    private static const SYMBOLS:String = "12345RTSABCDEFabcde";
    private static const OPS:Vector.<int> = new <int>[0, 1, 2, 3, 4, 6, 7, 8, 11, 12, 13, 14, 15, 16, 21, 22, 23, 24, 25];

    public function AutoFightScript(source:String) {
        source = source.replace(/\s+/g, "").replace(/（/g, "(").replace(/）/g, ")").replace(/，/g, ",");
        if (!source) source = "1";
        var loop:RegExp = /\((\d+),(-1|\d+)\)/g;
        var i:int = 0;
        while (i < source.length) {
            var key:int = SYMBOLS.indexOf(source.charAt(i));
            if (key < 0) throw new ArgumentError("第 " + (i + 1) + " 个字符无效：" + source.charAt(i));
            steps.push(OPS[key]);
            i++;
            var start:int = 0;
            var count:int = 0;
            if (source.charAt(i) == "(") {
                loop.lastIndex = i;
                var match:Array = loop.exec(source);
                if (!match || match.index != i) throw new ArgumentError("第 " + (i + 1) + " 位应为 (起点,次数)");
                if (Number(match[1]) < 1 || Number(match[1]) > steps.length) {
                    throw new ArgumentError("循环起点应在 1 到 " + steps.length + " 之间");
                }
                if (Number(match[2]) > int.MAX_VALUE) throw new ArgumentError("循环次数过大");
                start = int(match[1]) - 1;
                count = int(match[2]);
                i = loop.lastIndex;
                if (count == -1 && i < source.length) throw new ArgumentError("无限循环后的动作无法执行");
            }
            jumps.push(start);
            repeats.push(count);
        }
        reset();
    }

    private var steps:Vector.<int> = new <int>[];
    private var jumps:Vector.<int> = new <int>[];
    private var repeats:Vector.<int> = new <int>[];
    private var remaining:Vector.<int> = new <int>[];
    private var cursor:int;

    public function get current():int {
        return steps[cursor];
    }

    public function reset():void {
        cursor = 0;
        for (var i:int = 0; i < repeats.length; i++) remaining[i] = repeats[i];
    }

    public function next():int {
        var op:int = steps[cursor];
        if (remaining[cursor] != 0) {
            if (remaining[cursor] > 0) remaining[cursor]--;
            cursor = jumps[cursor];
        } else if (++cursor == steps.length) {
            reset();
        }
        return op;
    }
}
}
