package issues;

import haxe.PosInfos;
import issues.ProgramRunner.ProgramResult;
import utest.Assert;
import utest.ITest;

/**
 * valid code has to compile with instrumentation, and do the same as without it
 */
class TestCompileIssues implements ITest
{
  public function new()
  {
  }

  public function testExhaustiveSwitchInInlineAbstract()
  {
    assertSameBehavior("InlineAbstractSwitch", ["coverage", "profiling"]);
  }

  public function testVariablesNamedInstrument()
  {
    assertSameBehavior("VariableNames", ["coverage", "profiling"]);
  }

  public function testComparisonOperatorsNotReturningBool()
  {
    assertSameBehavior("ComparisonOperators", ["coverage"]);
  }

  /**
   * Polymod adds a branch with a `Dynamic` return value to functions without a return type hint
   */
  public function testVoidCallAndDynamicReturnValue()
  {
    assertSameBehavior("ScriptOverride", ["profiling"]);
  }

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
