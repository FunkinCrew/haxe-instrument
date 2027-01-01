package issues;

import issues.ProgramRunner.ProgramResult;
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
}
