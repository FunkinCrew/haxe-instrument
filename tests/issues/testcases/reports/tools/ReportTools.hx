package issues.testcases.reports.tools;

class ReportTools
{
  public static function isPositive(value:Int):String
  {
    return value > 0 ? "yes" : "no";
  }

  public static function limit(value:Int):Int
  {
    return value > 3 ? 3 : value;
  }
}
