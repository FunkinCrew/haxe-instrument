package issues.testcases;

import haxe.PosInfos;

class MultiLinePositions
{
  static function main()
  {
    returnValue();
    var returnFromArrow:() -> Int = () -> printLine("arrow")
      + printLine("arrow end");
    returnFromArrow();
    try
    {
      throwValue();
    }
    catch (e:Int)
    {
    }
  }

  static function returnValue():Int
  {
    return printLine("first")
      + printLine("second");
  }

  static function throwValue()
  {
    throw printLine("third")
      + printLine("fourth");
  }

  static function printLine(name:String, ?pos:PosInfos):Int
  {
    Sys.println('$name ${pos?.lineNumber}');
    return 1;
  }
}
