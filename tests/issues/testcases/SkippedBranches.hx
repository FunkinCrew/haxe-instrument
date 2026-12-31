package issues.testcases;

class SkippedBranches
{
  static function main()
  {
    assign(1);
    match(5);
    callInline(true);
  }

  static function assign(value:Null<Int>):Null<Int>
  {
    value ??= 5; // never assigned
    return value;
  }

  static function match(value:Int):Int
  {
    return switch (value)
    {
      case v if (v > 3): // never false
        1;
      default:
        0;
    }
  }

  static function callInline(first:Bool):Int
  {
    return inline double(first ? 1 : 2); // never two
  }

  static function double(value:Int):Int
  {
    return value * 2;
  }
}
