package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;

/**
 * parameters of the instrumentation macros and the paths of report files
 */
class TestSetupIssues extends SetupTestCase
{
  /**
   * static initializers of types without a package run before the names of executed code can be looked up
   */
  public function testLogOfStaticInitializer()
  {
    var result:ProgramResult = ProgramRunner.compile([
      "-cp",
      "tests/issues/nopackage",
      "--macro",
      "instrument.Instrumentation.coverage(['NoPackageInitializer'],[],[])",
      "-D",
      "debug-log-expression",
      "-main",
      "NoPackageInitializer",
      "--interp"
    ]);
    Assert.equals(0, result.exitCode, result.output);
  }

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
}
