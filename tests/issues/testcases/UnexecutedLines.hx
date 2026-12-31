package issues.testcases;

class UnexecutedLines
{
  static function main()
  {
    run(true);
  }

  static function run(value:Bool)
  {
    if (value)
    {
      var first:Int = 1;
      if (!value)
      {
        var second:Int = 2; // never runs
        var third:Int = 3;
      }
      var fourth:Int = 4;
    }
  }
}
