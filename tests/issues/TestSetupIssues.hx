package issues;

import issues.ProgramRunner.ProgramResult;
import sys.io.File;
import utest.Assert;

/**
 * parameters of the instrumentation macros and the paths of report files
 */
class TestSetupIssues extends SetupTestCase
{
  public function testExcludeFieldOfTypeWithoutPackage()
  {
    var result:ProgramResult = ProgramRunner.compile([
      "-cp",
      "tests/issues/nopackage",
      "--macro",
      "instrument.Instrumentation.coverage(['NoPackageMain'],[],['NoPackageMain.excluded'])",
      "-D",
      "coverage-console-missing-reporter",
      "-main",
      "NoPackageMain",
      "--interp"
    ]);
    Assert.stringContains("field included not covered", result.output);
    Assert.isFalse(result.output.contains("field excluded not covered"));
  }

  public function testPythonUsesRealLocks()
  {
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/locks.py';
    var result:ProgramResult = ProgramRunner.compile(ProgramRunner.instrument("coverage", "SlowCall").concat([
      "-main",
      '${ProgramRunner.PACKAGE}.SlowCall',
      "--python",
      fileName
    ]));
    Assert.equals(0, result.exitCode, result.output);
    Assert.isFalse(File.getContent(fileName).contains("DummyMutex"));
  }
}
