package coverage.testee;

import haxe.macro.Context;
import instrument.coverage.Coverage;
import instrument.coverage.reporter.LcovCoverageReporter;
import coverage.testcases.Comprehensions;
import coverage.testcases.IfBranches;
import coverage.testcases.IgnoredCoverage;
import coverage.testcases.MissingFields;
import coverage.testcases.NullComparison;
import coverage.testcases.Returns;
import coverage.testcases.SwitchBranches;
import coverage.testcases.TernaryBranches;
import coverage.testcases.TryCatch;
import coverage.testcases.WhileBranches;
import coverage.testcases.WithMacroPositions;

class CoverageTestMain
{
  final includeTestCases:Array<() -> ICoverageTestee> = [
    Comprehensions.new,
    IfBranches.new,
    IgnoredCoverage.new,
    MissingFields.new,
    NullComparison.new,
    Returns.new,
    SwitchBranches.new,
    TernaryBranches.new,
    TryCatch.new,
    WithMacroPositions.new,
    WhileBranches.new
  ];

  public static function main()
  {
    var testClassName:String = Context.definedValue("test-class");

    var reporter:CoverageTestReporter = new CoverageTestReporter();
    var lcovReporter:LcovCoverageReporter = new LcovCoverageReporter('lcov.${testClassName}.test.info');
    var clazz:Null<Class<Dynamic>> = Type.resolveClass(testClassName);
    if (clazz == null)
    {
      Coverage.endCustomCoverage([lcovReporter, reporter]);
      return;
    }
    var instance:ICoverageTestee = Type.createInstance(clazz, []);
    instance.run();
    Coverage.endCustomCoverage([lcovReporter, reporter]);
  }
}
