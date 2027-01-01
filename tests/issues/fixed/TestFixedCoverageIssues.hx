package issues.fixed;

import issues.CoverageTestCase;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import utest.Assert;

class TestFixedCoverageIssues extends CoverageTestCase
{
  public function testMacroFunctionsAreNotCounted()
  {
    Assert.notContains('${ProgramRunner.lineOf("MacroFunction", "macro")}: field makeValue not covered', ProgramRunner.getMissingCoverage("MacroFunction"));
  }

  public function testReportAfterUncaughtException()
  {
    var result:ProgramResult = runWithSummary("UncaughtException");
    Assert.notEquals(0, result.exitCode);
    Assert.stringContains("Uncaught exception", result.output);
    // position of the original exception
    Assert.stringContains("UncaughtException.hx line 7", result.output);
    Assert.stringContains(CoverageTestCase.SUMMARY_TITLE, result.output);
  }

  public function testReportAfterExitInOtherCode()
  {
    Assert.stringContains(CoverageTestCase.SUMMARY_TITLE, runWithSummary("ExitInOtherCode").output);
  }
}
