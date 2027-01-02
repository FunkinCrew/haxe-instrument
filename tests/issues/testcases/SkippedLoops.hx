package issues.testcases;

class SkippedLoops
{
  static function main()
  {
    repeat(0);
  }

  static function repeat(times:Int)
  {
    for (_ in 0...times)
    {
      callee();
    } // end of for
    while (times > 0)
    {
      callee();
    } // end of while
  }

  static function callee()
  {
  }
}
