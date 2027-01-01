package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

/**
 * helpers for tests of coverage data
 */
class CoverageTestCase implements ITest
{
  static inline final SUMMARY_TITLE:String = "Coverage summary";

  public function new()
  {
  }

  function assertMissingBranch(marker:String)
  {
    Assert.contains('${ProgramRunner.lineOf("SkippedBranches", marker)}: branch not covered', ProgramRunner.getMissingCoverage("SkippedBranches"));
  }

  function runWithSummary(testcase:String):ProgramResult
  {
    return ProgramRunner.run(testcase, ProgramRunner.instrument("coverage", testcase).concat(["-D", "coverage-console-summary-reporter"]));
  }
}
