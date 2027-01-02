package issues.fixed;

import coverage.LcovFile;
import issues.CoverageTestCase;
import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import utest.Assert;

using Lambda;

class TestFixedCoverageIssues extends CoverageTestCase
{
  public function testMacroFunctionsAreNotCounted()
  {
    Assert.same(['${ProgramRunner.lineOf("MacroFunction", "unused")}: field unused not covered'], ProgramRunner.getMissingCoverage("MacroFunction"));
  }

  public function testTypesWithOnlyMacroFunctionsAreNotCounted()
  {
    var lines:Array<String> = runWithSummary("MacroFunction").lines;
    for (category in ["types", "files"])
    {
      Assert.isTrue(lines.exists(line -> new EReg('^$category +1/1 ', "").match(line)), '$category: ${lines.join("\n")}');
    }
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

  public function testStringInterpolation()
  {
    Assert.same([
      "11: branch not covered",
      "12: branch not covered",
      "16: branch not covered",
      "24: field unused not covered",
      "26: expression not covered",
      "26: branch not covered"
    ], ProgramRunner.getMissingCoverage("StringInterpolation"));
  }

  public function testCodeInExitArguments()
  {
    Assert.same(['${ProgramRunner.lineOf("ExitArguments", "unused")}: field unused not covered'], ProgramRunner.getMissingCoverage("ExitArguments"));
  }

  /**
   * Python exits with an exception that reaches the end of `main`
   */
  public function testSingleReportOnExit()
  {
    var testcase:String = "ExitArguments";
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/$testcase.py';
    var params:Array<String> = ["-D", "coverage-console-summary-reporter", "-main", '${ProgramRunner.PACKAGE}.$testcase', "--python", fileName];
    var build:ProgramResult = ProgramRunner.compile(ProgramRunner.instrument("coverage", testcase).concat(params));
    Assert.equals(0, build.exitCode, build.output);
    var result:ProgramResult = ProgramRunner.execute([Sys.systemName() == "Windows" ? "python" : "python3", fileName]);
    Assert.equals(1, result.lines.filter(line -> line == CoverageTestCase.SUMMARY_TITLE).length, result.output);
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
