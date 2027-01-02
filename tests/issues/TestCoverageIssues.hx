package issues;

import coverage.LcovFile;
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

  /**
   * the closing brace uses the count of the code around the loop instead of the loop's body
   */
  public function testEndOfSkippedLoop()
  {
    var lcov:Array<LcovFile> = LcovFile.parse(ProgramRunner.getReport("SkippedLoops", "coverage", "coverage-lcov-reporter"));
    Assert.equals(0, lcov[0].lineHits[ProgramRunner.lineOf("SkippedLoops", "end of loop")]);
  }

  public function testCodeInExitArguments()
  {
    var missing:Array<String> = ProgramRunner.getMissingCoverage("ExitArguments");
    Assert.contains('${ProgramRunner.lineOf("ExitArguments", "unused")}: field unused not covered', missing);
    Assert.notContains('${ProgramRunner.lineOf("ExitArguments", "exit code")}: field exitCode not covered', missing);
  }
}
