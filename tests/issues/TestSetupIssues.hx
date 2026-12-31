package issues;

import issues.ProgramRunner.ProgramResult;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import utest.ITest;

/**
 * parameters of the instrumentation macros and the paths of report files
 */
class TestSetupIssues implements ITest
{
  public function new()
  {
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

  public function testMissingListFile()
  {
    var result:ProgramResult = ProgramRunner.run("SlowCall", ["--macro", "instrument.Instrumentation.coverage('no-such-list.txt',['tests'],[])"]);
    Assert.notEquals(0, result.exitCode);
    Assert.stringContains("no-such-list.txt", result.output);
  }

  public function testAbsoluteReportPath()
  {
    var folder:String = FileSystem.absolutePath(ProgramRunner.OUTPUT_FOLDER).replace("\\", "/");
    var fileName:String = '$folder/absolute.info';
    if (FileSystem.exists(fileName))
    {
      FileSystem.deleteFile(fileName);
    }
    ProgramRunner.run("SlowCall", ProgramRunner.instrument("coverage", "SlowCall").concat(["-D", 'coverage-lcov-reporter=$fileName']));
    Assert.isTrue(FileSystem.exists(fileName));
  }

  public function testProfilingIncludesUnusedTypes()
  {
    for (mode in ["coverage", "profiling"])
    {
      Assert.same(["included"], ProgramRunner.run("FindPlugin", ProgramRunner.instrument(mode, "plugins")).lines, null, 'not included with $mode');
    }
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
