package issues.testcases;

class EndlessLoops
{
  static function main()
  {
    var local = function():String
    {
      while (true)
      {
        return "local";
      }
    };
    trace(local());
    trace(withoutHint(3));
    trace(withHint(3));
    trace(doWhile(3));
    withBreak(3);
  }

  static function withoutHint(value:Int)
  {
    while (true)
    {
      value--;
      if (value < 0) return "without hint";
    }
  }

  static function withHint(value:Int):String
  {
    while (true)
    {
      for (i in 0...5)
      {
        // only ends the inner loop
        if (i > value) break;
      }
      value--;
      if (value < 0) return "with hint";
    }
  }

  static function doWhile(value:Int)
  {
    do
    {
      value--;
      if (value < 0) return "do while";
    }
    while (true);
  }

  static function withBreak(value:Int):Void
  {
    while (true)
    {
      value--;
      if (value < 0) break;
    }
    trace("after loop");
  }
}
