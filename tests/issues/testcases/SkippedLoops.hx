package issues.testcases;

class SkippedLoops
{
  static function main()
  {
    repeat(0);
  }

  static function repeat(times:Int)
  {
    for (_ in 0...times) // never entered
    {
      callee();
    } // end of loop
  }

  static function callee()
  {
  }
}
