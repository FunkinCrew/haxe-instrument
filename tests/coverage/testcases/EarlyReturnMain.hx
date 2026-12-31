package coverage.testcases;

class EarlyReturnMain
{
  static function main()
  {
    if (Sys.time() > 0)
    {
      return;
    }
    Sys.println("not reached");
  }
}
