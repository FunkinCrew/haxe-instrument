package issues;

import utest.Assert;

/**
 * valid code has to compile with instrumentation, and do the same as without it
 */
class TestCompileIssues extends CompileTestCase
{
  public function testDoubledReturn()
  {
    assertSameBehavior("DoubledReturn", ["profiling"]);
  }

  public function testPositionsInMultiLineReturnAndThrow()
  {
    assertSameBehavior("MultiLinePositions", ["profiling"]);
  }

  public function testInvalidConditionStaysAnError()
  {
    var error:String = "Int should be Bool";
    Assert.stringContains(error, ProgramRunner.run("InvalidCondition", []).output);
    Assert.stringContains(error, ProgramRunner.run("InvalidCondition", ProgramRunner.instrument("coverage", "InvalidCondition")).output);
  }
}
