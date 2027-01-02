package issues.fixed;

import coverage.LcovFile;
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

  public function testCodeRunningAfterMain()
  {
    var missing:Array<String> = ProgramRunner.getMissingCoverage("AfterMain");
    Assert.contains('${ProgramRunner.lineOf("AfterMain", "unused")}: field unused not covered', missing);
    Assert.notContains('${ProgramRunner.lineOf("AfterMain", "timer")}: field onTimer not covered', missing);
  }

  public function testCodeRunningAfterMainOnNode()
  {
    var testcase:String = "AfterMain";
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/$testcase.js';
    var build:ProgramResult = ProgramRunner.compile(ProgramRunner.instrument("coverage", testcase).concat([
      "-lib",
      "hxnodejs",
      "-D",
      "coverage-console-missing-reporter",
      "-main",
      '${ProgramRunner.PACKAGE}.$testcase',
      "-js",
      fileName
    ]));
    Assert.equals(0, build.exitCode, build.output);

    var missing:Array<String> = ProgramRunner.findMissingCoverage(ProgramRunner.execute(["node", fileName]), testcase);
    Assert.same(['${ProgramRunner.lineOf(testcase, "unused")}: field unused not covered'], missing);
  }

  /**
   * macros decide what happens with their arguments, so they can't be covered
   */
  public function testArgumentsOfMacrosAreNotPartOfReport()
  {
    Assert.same(['${ProgramRunner.lineOf("MacroArguments", "never false")}: branch not covered'], ProgramRunner.getMissingCoverage("MacroArguments"));
  }

  /**
   * closing braces have to use the count of the loop's body instead of the code around the loop
   */
  public function testEndOfSkippedLoops()
  {
    var lcov:Array<LcovFile> = LcovFile.parse(ProgramRunner.getReport("SkippedLoops", "coverage", "coverage-lcov-reporter"));
    for (marker in ["end of for", "end of while"])
    {
      Assert.equals(0, lcov[0].lineHits[ProgramRunner.lineOf("SkippedLoops", marker)], marker);
    }
  }

  public function testEmptyCases()
  {
    var line:Int = ProgramRunner.lineOf("UncommonSyntax", "never ten");
    Assert.same(['$line: branch not covered'], ProgramRunner.getMissingCoverage("UncommonSyntax").filter(item -> item.startsWith('$line:') && item.contains("branch")));
  }

  public function testAttributableCoverage()
  {
    var result:ProgramResult = ProgramRunner.run("AttributableCoverage", ProgramRunner.instrument("coverage", "AttributableFunctions"));
    Assert.same(["attributable: first 0", "attributable: second 2", "all: first 1", "all: second 2"], result.lines);
  }

  public function testOnlyProgramEntryPointReports()
  {
    var result:ProgramResult = runWithSummary("OtherMainFunction");
    Assert.equals(1, result.lines.filter(line -> line == CoverageTestCase.SUMMARY_TITLE).length);
  }
}
