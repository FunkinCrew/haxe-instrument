package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;

/**
 * which code counts as covered, and if there is a report at all
 */
class TestCoverageIssues extends CoverageTestCase
{
  public function testNullCoalescingAssignment()
  {
    assertMissingBranch("never assigned");
  }

  public function testCaseGuard()
  {
    assertMissingBranch("never false");
  }

  public function testArgumentsOfInlineCall()
  {
    assertMissingBranch("never two");
  }

  public function testCodeInExitArguments()
  {
    var missing:Array<String> = ProgramRunner.getMissingCoverage("ExitArguments");
    Assert.contains('${ProgramRunner.lineOf("ExitArguments", "unused")}: field unused not covered', missing);
    Assert.notContains('${ProgramRunner.lineOf("ExitArguments", "exit code")}: field exitCode not covered', missing);
  }

  public function testCodeRunningAfterMain()
  {
    var missing:Array<String> = ProgramRunner.getMissingCoverage("AfterMain");
    Assert.contains('${ProgramRunner.lineOf("AfterMain", "unused")}: field unused not covered', missing);
    Assert.notContains('${ProgramRunner.lineOf("AfterMain", "timer")}: field onTimer not covered', missing);
  }

  public function testReportAfterExitInOtherCode()
  {
    Assert.stringContains(CoverageTestCase.SUMMARY_TITLE, runWithSummary("ExitInOtherCode").output);
  }

  public function testOnlyProgramEntryPointReports()
  {
    var result:ProgramResult = runWithSummary("OtherMainFunction");
    Assert.equals(1, result.lines.filter(line -> line == CoverageTestCase.SUMMARY_TITLE).length);
  }
}
