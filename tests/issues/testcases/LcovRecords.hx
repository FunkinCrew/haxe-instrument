package issues.testcases;

class LcovRecords
{
  static function main()
  {
    run(true, false);
    LcovRecordsOther.run();
  }

  static function run(a:Bool, b:Bool):Int
  {
    return a && b ? 1 : 2;
  }
}

class LcovRecordsOther
{
  public static function run()
  {
  }

  static function unused()
  {
  }
}
