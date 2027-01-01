package issues;

import haxe.PosInfos;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

/**
 * helpers for tests that compare a program with and without instrumentation
 */
class CompileTestCase implements ITest
{
  public function new()
  {
  }

  function assertSameBehavior(testcase:String, modes:Array<String>, ?pos:PosInfos)
  {
    var expected:ProgramResult = ProgramRunner.run(testcase, []);
    Assert.equals(0, expected.exitCode, expected.output, pos);
    for (mode in modes)
    {
      Assert.equals(expected.output, ProgramRunner.run(testcase, ProgramRunner.instrument(mode, testcase)).output, null, pos);
    }
  }
}
