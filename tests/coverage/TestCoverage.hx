package coverage;

import haxe.DynamicAccess;
import haxe.Exception;
import haxe.Json;
import haxe.PosInfos;
import haxe.io.Bytes;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import sys.net.Host;
import sys.net.Socket;
import utest.Assert;
import utest.ITest;
import coverage.testee.ExpectedCoverageData;

using Lambda;

class TestCoverage implements ITest
{
  public function new()
  {
  }

  public function testIfBranches()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    // ifBranchTrue
    data.addMissing(13, Branch);
    data.addMissing(13, Expression);

    // ifBranchFalse
    data.addMissing(23, Branch);
    data.addMissing(23, Expression);
    data.addMissing(24, Expression);

    // ifBranchReturn
    data.addMissing(31, Branch);
    data.addMissing(36, Expression);

    // ifBranchOpBoolTrueFalse
    data.addMissing(41, Branch);
    data.addMissing(41, Expression);
    data.addMissing(46, Expression);

    // ifBranchOpBoolTrueTrue
    data.addMissing(51, Branch);
    data.addMissing(51, Expression);
    data.addMissing(56, Expression);

    // opBoolOr
    data.addMissing(72, Branch);

    // ifBranchOpBool1
    data.addMissing(83, Branch);
    data.addMissing(83, Expression);
    data.addMissing(88, Expression);

    // ifBranchOpBool2
    data.addMissing(93, Branch);
    data.addMissing(93, Expression);
    data.addMissing(98, Expression);

    // ifBranchOpBool3
    data.addMissing(103, Branch);
    data.addMissing(108, Expression);

    // ifBranchOpBoolTrueTrue2
    data.addMissing(127, Branch);

    data.save();

    runTestee("coverage.testcases.IfBranches");

    // `a || b` has four branches: both values of `a`, and both values of `b` if `a` is false
    var lcov:Array<LcovFile> = LcovFile.parse(File.getContent("lcov.coverage.testcases.IfBranches.test.info"));
    Assert.same([
      "103: - 1 1 2", "113: 1 1 2 2", "41: - - - 1", "51: - - - 1", "61: 1 1 2 2", "71: - 1 2 2", "71: 1 1 1 2", "83: - - - 1", "93: - - - 2"
    ], lcov[0].describeBranches().filter(block -> block.split(" ").length == 5));
  }

  public function testIgnored()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.save();
    runTestee("coverage.testcases.IgnoredCoverage");
  }

  public function testMissingFields()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(9, Expression);
    data.addMissing(15, Field("doNothing"));
    data.addMissing(19, Field("doNothing2"));
    data.addMissing(23, Field("doNothing3"));
    data.save();
    runTestee("coverage.testcases.MissingFields");
  }

  public function testAbsolutePath()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(9, Expression);
    data.addMissing(15, Field("doNothing"));
    data.addMissing(19, Field("doNothing2"));
    data.addMissing(23, Field("doNothing3"));
    data.save();
    // on Windows this path has a colon after the drive letter
    runTestee("coverage.testcases.MissingFields", Path.normalize(Path.join([Sys.getCwd(), "tests"])));
  }

  public function testNullComparison()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(29, Branch);
    data.addMissing(30, Branch);
    data.addMissing(30, Expression);
    data.addMissing(31, Expression);
    data.addMissing(33, Branch);
    data.addMissing(34, Branch);
    data.addMissing(34, Expression);
    data.addMissing(35, Expression);
    data.save();
    runTestee("coverage.testcases.NullComparison");
  }

  public function testReturns()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(13, Branch);
    data.addMissing(13, Expression);
    data.addMissing(28, Expression);
    data.save();
    runTestee("coverage.testcases.Returns");
  }

  public function testSwitchBranches()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(15, Branch);
    data.addMissing(16, Expression);

    data.addMissing(21, Branch);
    data.addMissing(22, Expression);
    data.save();
    runTestee("coverage.testcases.SwitchBranches");
  }

  public function testWhileBranches()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(13, Branch);
    data.addMissing(18, Expression);

    data.addMissing(24, Branch);
    data.addMissing(25, Expression);
    data.addMissing(26, Expression);

    data.addMissing(41, Branch);
    data.addMissing(42, Branch);
    data.addMissing(42, Expression);
    data.addMissing(43, Expression);

    data.addMissing(55, Branch);
    data.addMissing(56, Branch);
    data.addMissing(56, Expression);
    data.addMissing(57, Expression);
    data.addMissing(59, Branch);
    data.addMissing(59, Expression);
    data.save();
    runTestee("coverage.testcases.WhileBranches");
  }

  public function testTryCatch()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();

    // tryMissedCatch
    data.addMissing(19, Branch);
    data.addMissing(20, Expression);

    // tryCatched
    data.addMissing(30, Expression);

    // tryCatched2
    data.addMissing(53, Expression);
    data.addMissing(60, Branch);
    data.addMissing(61, Expression);

    // tryCatched3
    data.addMissing(71, Expression);
    data.addMissing(78, Branch);

    // tryCatched4
    data.addMissing(91, Branch);
    data.addMissing(95, Branch);

    data.save();
    runTestee("coverage.testcases.TryCatch");
  }

  public function testTernaryBranches()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(29, Branch);
    data.addMissing(30, Branch);
    data.addMissing(32, Branch);
    data.addMissing(33, Branch);
    data.addMissing(34, Branch);

    data.addMissing(42, Branch);
    data.addMissing(43, Branch);
    data.addMissing(43, Expression);
    data.addMissing(45, Branch);
    data.addMissing(45, Expression);
    data.addMissing(46, Branch);
    data.addMissing(46, Expression);
    data.addMissing(47, Branch);
    data.addMissing(47, Expression);

    data.addMissing(58, Branch);
    data.addMissing(59, Branch);
    data.addMissing(60, Branch);

    data.addMissing(81, Branch);
    data.addMissing(81, Expression);

    data.save();
    runTestee("coverage.testcases.TernaryBranches");
  }

  public function testWithMacroPositions()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.addMissing(17, Field("appendMacroCode"));
    data.addMissing(19, Expression);
    data.addMissing("tests/coverage/testcases/macro/BuildMacro.hx", 17, Field("tests/coverage/testcases/macro/BuildMacro.hx"));
    data.addMissing("tests/coverage/testcases/macro/BuildMacro.hx", 17, Expression);
    data.addMissing("tests/coverage/testcases/macro/BuildMacro.hx", 18, Expression);
    data.addMissing("tests/coverage/testcases/macro/BuildMacro.hx", 44, Field("macroFieldNotCovered"));
    data.addMissing("tests/coverage/testcases/macro/BuildMacro.hx", 46, Expression);
    data.save();
    runTestee("coverage.testcases.WithMacroPositions");
  }

  public function testComprehensions()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.save();
    runTestee("coverage.testcases.Comprehensions");
  }

  public function testNestedBranches()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    // nested
    data.addMissing(13, Branch);
    data.addMissing(13, Expression);
    data.addMissing(17, Branch);
    data.addMissing(17, Expression);
    data.addMissing(18, Expression);

    // notCalled
    data.addMissing(32, Field("notCalled"));
    data.addMissing(34, Expression);
    data.save();
    runTestee("coverage.testcases.NestedBranches");

    var nestedLines:String = "14:1 15:1 16:1 17:0 18:0 19:0 20:1 21:1";
    var otherLines:String = "26:1 27:3 28:3 29:3 32:0 33:0 34:0 35:0 43:1 44:1";
    var lcov:String = File.getContent("lcov.coverage.testcases.NestedBranches.test.info");
    var lcovLines:Array<String> = [
      for (line in lcov.split("\n")) if (line.startsWith("DA:")) line.substr(3).replace(",", ":")
    ];
    Assert.equals('13:1 $nestedLines $otherLines', lcovLines.join(" "));
    Assert.stringContains("LF:19\nLH:12\n", lcov);

    var codecov:{coverage:DynamicAccess<DynamicAccess<Any>>} = Json.parse(File.getContent("codecov.coverage.testcases.NestedBranches.test.json"));
    var hits:Null<DynamicAccess<Any>> = codecov.coverage.get("tests/coverage/testcases/NestedBranches.hx");
    var codecovLines:Array<String> = [for (line => hit in hits) '$line:$hit'];
    codecovLines.sort(Reflect.compare);
    Assert.equals('13:1/2 $nestedLines $otherLines'.replace("16:1", "16:1/2"), codecovLines.join(" "));
  }

  public function testNestedOperands()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    // ternary
    data.addMissing(14, Branch);
    data.addMissing(15, Branch);

    // nullCoalescing
    data.addMissing(21, Branch);

    // callback, creates a function without calling it
    data.addMissing(27, Expression);
    data.addMissing(31, Field("doNothing"));
    data.save();
    runTestee("coverage.testcases.NestedOperands");
  }

  public function testNullCoalescing()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    // notNullable
    data.addMissing(18, Branch);
    data.addMissing(18, Expression);
    data.save();
    runTestee("coverage.testcases.NullCoalescing");
  }

  public function testNullCoalescingOnStaticTarget()
  {
    // only static targets reject comparing basic types with null
    var params:Array<String> = [
      "haxe",
      "-cp",
      "src",
      "-cp",
      "tests",
      "--macro",
      "instrument.Instrumentation.coverage(['coverage.testcases.NullCoalescing'],['tests'],[])",
      "--hl",
      "unused.hl",
      "--no-output",
      "coverage.testcases.NullCoalescing"
    ];
    Assert.equals(0, Sys.command("npx", params));
  }

  public function testNullSafety()
  {
    var data:ExpectedCoverageData = new ExpectedCoverageData();
    data.save();
    // every type name starts with the one of the test case, so its abstracts get instrumented too
    runTestee("coverage.testcases.NullSafety");
  }

  public function testNullSafetyOfInlinedCode()
  {
    for (mode in ["coverage", "profiling"])
    {
      // the caller has null safety enabled, but no instrumentation
      Assert.equals(0, Sys.command("npx", [
        "haxe",
        "-cp",
        "src",
        "-cp",
        "tests",
        "--macro",
        'instrument.Instrumentation.$mode([\'coverage.testcases.NullSafetyInlined\'],[\'tests\'],[])',
        "--interp",
        "coverage.testcases.NullSafetyCaller"
      ]));
    }
  }

  public function testEarlyReturnFromMain()
  {
    var reportFile:String = "lcov.earlyReturn.test.info";
    var params:Array<String> = ["haxe"].concat(earlyReturnParams(reportFile));

    Assert.equals(0, Sys.command("npx", params));
    Assert.isTrue(FileSystem.exists(reportFile));
  }

  public function testCompilationServer()
  {
    var reportFile:String = "lcov.compilationServer.test.info";
    var request:Bytes = Bytes.ofString(earlyReturnParams(reportFile).join("\n"));
    var listener:Socket = new Socket();
    listener.bind(new Host("127.0.0.1"), 0);
    listener.listen(1);
    var server:Process = new Process('npx haxe --server-connect 127.0.0.1:${listener.host().port}');
    if (Socket.select([listener], [], [], 60).read.length <= 0)
    {
      server.kill();
      Assert.fail("compilation server does not connect");
      return;
    }
    var connection:Socket = listener.accept();

    for (build in ["first", "cached"])
    {
      connection.output.writeInt32(request.length);
      connection.output.write(request);
      connection.output.flush();
      connection.input.read(connection.input.readInt32());

      Assert.stringContains("SF:tests/coverage/testcases/EarlyReturnMain.hx", File.getContent(reportFile), '$build build has no coverage data');
      FileSystem.deleteFile(reportFile);
    }

    // the server exits when its connection ends
    connection.close();
    listener.close();
    server.exitCode();
    server.close();
  }

  function earlyReturnParams(reportFile:String):Array<String>
  {
    return [
      "-cp",
      "src",
      "-cp",
      "tests",
      "-D",
      'coverage-lcov-reporter=$reportFile',
      "--macro",
      "instrument.Instrumentation.coverage(['coverage.testcases.EarlyReturnMain'],['tests'],[])",
      "-main",
      "coverage.testcases.EarlyReturnMain",
      "--interp"
    ];
  }

  function runTestee(testeeClass:String, testsFolder:String = "tests", ?pos:PosInfos)
  {
    var params:Array<String> = [
      "haxe",
      "-cp",
      "src",
      "-cp",
      testsFolder,
      "-D",
      "test-class=" + testeeClass,
      "--macro",
      'instrument.Instrumentation.coverage([\'$testeeClass\'],[\'$testsFolder\'],[])',
      "--run",
      "coverage.testee.CoverageTestMain"
    ];

    Sys.println(params.join(" "));
    try
    {
      var exitCode:Int = Sys.command("npx", params);
      Assert.equals(0, exitCode, pos);
      assertConsistentReports('lcov.$testeeClass.test.info', 'codecov.$testeeClass.test.json', pos);
    }
    catch (e:Exception)
    {
      Assert.fail(e.details());
    };
  }

  /**
   * totals have to match the records they belong to, and both formats have to agree about every line
   */
  function assertConsistentReports(lcovFile:String, codecovFile:String, pos:PosInfos)
  {
    var codecov:{coverage:DynamicAccess<DynamicAccess<Any>>} = Json.parse(File.getContent(codecovFile));
    var files:Array<LcovFile> = LcovFile.parse(File.getContent(lcovFile));
    Assert.equals(codecov.coverage.keys().length, files.length, pos);
    for (file in files)
    {
      Assert.same([
        "FNF" => file.functionLines.count(),
        "FNH" => file.functionHits.count(hits -> hits > 0),
        "BRF" => file.branches.length,
        "BRH" => file.branches.count(branch -> branch.taken != "-"),
        "LF" => file.lineHits.count(),
        "LH" => file.lineHits.count(hits -> hits > 0)
      ], file.totals, null, 'wrong totals for ${file.name}: ${file.totals}', pos);

      Assert.same([], file.findInconsistentBranches(), null, '${file.name}: branches do not match lines ${file.findInconsistentBranches()}', pos);

      var codecovLines:DynamicAccess<Any> = codecov.coverage[file.name] ?? throw 'no Codecov data for ${file.name}';
      Assert.equals(file.lineHits.count(), codecovLines.keys().length, pos);
      for (line => hits in codecovLines)
      {
        // lines with missed branches have a fraction instead
        if (!~/^\d+\/\d+$/.match('$hits'))
        {
          Assert.equals('${file.lineHits[Std.parseInt(line) ?? -1]}', '$hits', '${file.name}:$line has different hits', pos);
        }
      }
    }
  }
}
