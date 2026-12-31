package profiler.testcases;

class RepeatedCalls
{
  public static inline final REPEATS:Int = 100;

  public static function run()
  {
    for (i in 0...REPEATS)
    {
      callee();
      throwAndCatch();
    }
  }

  static function callee()
  {
  }

  /**
   * its exit gets recorded by `throw`, and taken back by `catch`
   */
  static function throwAndCatch()
  {
    try
    {
      throw "error";
    }
    catch (e:String)
    {
      callee();
    }
  }
}
