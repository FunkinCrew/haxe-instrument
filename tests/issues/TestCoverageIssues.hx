package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

/**
 * which code counts as covered, and if there is a report at all
 */
class TestCoverageIssues implements ITest
{
  static inline final SUMMARY_TITLE:String = "Coverage summary";

  public function new()
  {
  }

  public function testMacroFunctionsAreNotCounted()
  {
    Assert.notContains('${ProgramRunner.lineOf("MacroFunction", "macro")}: field makeValue not covered', ProgramRunner.getMissingCoverage("MacroFunction"));
  }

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

  public function testReportAfterUncaughtException()
  {
    var result:ProgramResult = runWithSummary("UncaughtException");
    Assert.notEquals(0, result.exitCode);
    Assert.stringContains("Uncaught exception", result.output);
    Assert.stringContains(SUMMARY_TITLE, result.output);
  }

  public function testReportAfterExitInOtherCode()
  {
    Assert.stringContains(SUMMARY_TITLE, runWithSummary("ExitInOtherCode").output);
  }

  public function testOnlyProgramEntryPointReports()
  {
    var result:ProgramResult = runWithSummary("OtherMainFunction");
    Assert.equals(1, result.lines.filter(line -> line == SUMMARY_TITLE).length);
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
