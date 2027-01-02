package issues.testcases;

class UntakenBranches
{
  static function main()
  {
    loop([]);
    match(3);
    try
    {
      check();
    }
    catch (e:String)
    {
    }
  }

  static function loop(values:Array<Int>)
  {
    for (_ in values) callee(); // short loop
    for (_ in values) // long loop
    {
      callee();
    }
    var copies:Array<Int> = [for (value in values) value]; // comprehension
  }

  static function match(value:Int)
  {
    switch (value) // no matching case
    {
      case 1:
        callee();
      case 2:
        callee();
    }
  }

  static function check()
  {
    if (fail()) // exception
    {
      callee();
    }
  }

  static function fail():Bool
  {
    throw "expected";
  }

  static function callee()
  {
  }
}
