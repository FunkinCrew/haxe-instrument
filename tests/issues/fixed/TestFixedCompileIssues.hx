package issues.fixed;

import issues.CompileTestCase;
import issues.ProgramRunner;
import utest.Assert;

class TestFixedCompileIssues extends CompileTestCase
{
  public function testVariablesNamedInstrument()
  {
    assertSameBehavior("VariableNames", ["coverage", "profiling"]);
  }

  public function testComparisonOperatorsNotReturningBool()
  {
    assertSameBehavior("ComparisonOperators", ["coverage"]);
    // the reporter only writes something if there is missing coverage
    var params:Array<String> = ProgramRunner.instrument("coverage", "ComparisonOperators").concat(["-D", "coverage-console-missing-reporter"]);
    Assert.same(ProgramRunner.run("ComparisonOperators", []).lines, ProgramRunner.run("ComparisonOperators", params).lines);
  }

  /**
   * Polymod adds a branch with a `Dynamic` return value to functions without a return type hint
   */
  public function testVoidCallAndDynamicReturnValue()
  {
    assertSameBehavior("ScriptOverride", ["profiling"]);
  }

  public function testVariablesInNestedBlocks()
  {
    assertSameBehavior("NestedScopes", ["coverage", "profiling"]);
  }

  public function testEndlessLoops()
  {
    assertSameBehavior("EndlessLoops", ["coverage", "profiling"]);
  }

  public function testDoubledReturn()
  {
    assertSameBehavior("DoubledReturn", ["profiling"]);
  }
}
