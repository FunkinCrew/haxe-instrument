package issues.testcases;

import instrument.coverage.Coverage;
import instrument.coverage.CoverageContext;
import instrument.coverage.reporter.ICoverageReporter;

class AttributableCoverage
{
  static function main()
  {
    AttributableFunctions.first();
    Coverage.resetAttributableCoverage();
    AttributableFunctions.second();
    AttributableFunctions.second();
    Coverage.reportAttributableCoverage([new CallCountReporter("attributable")]);
    Coverage.endCustomCoverage([new CallCountReporter("all")]);
  }
}

class AttributableFunctions
{
  public static function first()
  {
  }

  public static function second()
  {
  }
}

class CallCountReporter implements ICoverageReporter
{
  final title:String;

  public function new(title:String)
  {
    this.title = title;
  }

  public function generateReport(context:CoverageContext)
  {
    for (type in context.types)
    {
      for (field in type.fields)
      {
        Sys.println('$title: ${field.name} ${field.count}');
      }
    }
  }
}
