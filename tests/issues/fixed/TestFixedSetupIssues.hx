package issues.fixed;

import issues.ProgramRunner.ProgramResult;
import issues.ProgramRunner;
import issues.SetupTestCase;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

using Lambda;

class TestFixedSetupIssues extends SetupTestCase
{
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

  public function testMissingListFile()
  {
    var result:ProgramResult = ProgramRunner.run("SlowCall", ["--macro", "instrument.Instrumentation.coverage('no-such-list.txt',['tests'],[])"]);
    Assert.notEquals(0, result.exitCode);
    Assert.stringContains("no-such-list.txt", result.output);
  }

  public function testReportWithoutBuildFolder()
  {
    var folder:String = ProgramRunner.OUTPUT_FOLDER;
    var buildFolder:String = '$folder/build-machine';
    var reportFile:String = '$folder/moved.info';
    if (FileSystem.exists(reportFile))
    {
      FileSystem.deleteFile(reportFile);
    }
    FileSystem.createDirectory(buildFolder);
    var build:ProgramResult = ProgramRunner.execute([
      "npx", "haxe", "--cwd", buildFolder, "-cp", "../../../src", "-cp", "../../../tests", "-D", "instrument-quiet", "--macro",
      "instrument.Instrumentation.coverage(['issues.testcases.SlowCall'],[],[])", "-D", 'coverage-lcov-reporter=$reportFile', "-main",
      "issues.testcases.SlowCall", "-neko", "../moved.n"
    ]);
    Assert.equals(0, build.exitCode, build.output);
    FileSystem.deleteDirectory(buildFolder);

    var result:ProgramResult = ProgramRunner.execute(["npx", "neko", '$folder/moved.n']);
    Assert.equals(0, result.exitCode, result.output);
    Assert.isTrue(FileSystem.exists(reportFile));
    Assert.isFalse(FileSystem.exists(buildFolder));
  }

  public function testFolderNotation()
  {
    for (folder in ["./tests/", ".\\\\tests\\\\issues", "."])
    {
      var result:ProgramResult = runWithFilters('[\'issues.testcases.SlowCall\'],[\'$folder\'],[]');
      Assert.isTrue(result.lines.exists(line -> ~/^types +1\/1 /.match(line)), result.output);
      Assert.isFalse(result.output.contains("has no effect"), result.output);
    }
  }

  public function testFiltersWithoutEffect()
  {
    var result:ProgramResult = runWithFilters("['issues.testcases.SlowCall','issues.testcase.'],['tests','test/'],['js.Browser']");
    Assert.equals(0, result.exitCode);
    Assert.same(['"issues.testcase."', '"test/"'], [for (line in result.lines) if (line.contains("has no effect")) ~/^.*instrument: ("[^"]*").*$/.replace(line, "$1")]);
  }

  function runWithFilters(filters:String):ProgramResult
  {
    return ProgramRunner.run("SlowCall", ["--macro", 'instrument.Instrumentation.coverage($filters)', "-D", "coverage-console-summary-reporter"]);
  }

  public function testNoFilters()
  {
    var expected:ProgramResult = ProgramRunner.run("ComparisonOperators", []);
    for (params in ["", "[],[],[]"])
    {
      for (mode in ["coverage", "profiling"])
      {
        var result:ProgramResult = ProgramRunner.run("ComparisonOperators", ["--macro", 'instrument.Instrumentation.$mode($params)']);
        Assert.equals(expected.output, result.output, '$mode($params)');
      }
    }
    var summary:ProgramResult = runWithFilters("[],[],[]");
    Assert.isTrue(summary.lines.exists(line -> ~/^types +1\/1 /.match(line)), summary.output);
  }

  public function testProfilingIncludesUnusedTypes()
  {
    for (mode in ["coverage", "profiling"])
    {
      Assert.same(["included"], ProgramRunner.run("FindPlugin", ProgramRunner.instrument(mode, "plugins")).lines, null, 'not included with $mode');
    }
  }

  /**
   * instrumented code would have other types and positions than the code in the editor
   */
  public function testNoInstrumentationForCodeCompletion()
  {
    var params:Array<String> = ["-D", "display", "-D", "coverage-console-summary-reporter", "-D", "profiler-console-summary-reporter"];
    for (mode in ["coverage", "profiling"])
    {
      Assert.equals("", ProgramRunner.run("SlowCall", ProgramRunner.instrument(mode, "SlowCall").concat(params)).output, 'instrumented with $mode');
    }
  }

  public function testLogOfExecutedCode()
  {
    Assert.same([
      "tests/issues/testcases/SlowCall.hx:5 [1 - Field]",
      "tests/issues/testcases/SlowCall.hx:7 7-7 [2 - Expression]",
      "tests/issues/testcases/SlowCall.hx:10 [3 - Field]",
      "tests/issues/testcases/SlowCall.hx:12 12-12 [4 - Expression]"
    ], ProgramRunner.run("SlowCall", ProgramRunner.instrument("coverage", "SlowCall").concat(["-D", "debug-log-expression"])).lines);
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
