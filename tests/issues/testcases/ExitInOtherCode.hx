package issues.testcases;

class ExitInOtherCode
{
  static function main()
  {
    Library.close();
  }
}

/**
 * does not get instrumented, because its name doesn't start with the one of the test case
 */
class Library
{
  public static function close()
  {
    Sys.exit(0);
  }
}
