package issues.testcases.reports;

import issues.testcases.reports.tools.ReportTools;

class ReportMain
{
  static function main()
  {
    ReportTools.isPositive(1);
    ReportTools.isPositive(2);
    ReportTools.isPositive(0);
    ReportTools.limit(5);
  }

  static function unused()
  {
    ReportTools.limit(1);
  }
}

class ReportUnused
{
  static function choose(first:Bool):Int
  {
    return first ? 1 : 2;
  }
}
