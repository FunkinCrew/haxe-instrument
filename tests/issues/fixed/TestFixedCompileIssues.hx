package issues.fixed;

import issues.CompileTestCase;
import issues.ProgramRunner.ProgramResult;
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

  /**
   * only these targets lose the object of a call
   */
  public function testMethodCallsOnDynamicObjects()
  {
    for (target => command in ["js" => ["node"], "neko" => ["npx", "neko"]])
    {
      var expected:ProgramResult = buildAndRun("DynamicMethodCalls", target, command, []);
      Assert.equals(0, expected.exitCode, expected.output);
      for (modes in [["coverage"], ["profiling"], ["coverage", "profiling"]])
      {
        var params:Array<String> = [for (mode in modes) for (param in ProgramRunner.instrument(mode, "DynamicMethodCalls")) param];
        Assert.equals(expected.output, buildAndRun("DynamicMethodCalls", target, command, params).output, '$target with ${modes.join(" and ")}');
      }
    }
  }

  function buildAndRun(testcase:String, target:String, command:Array<String>, params:Array<String>):ProgramResult
  {
    var fileName:String = '${ProgramRunner.OUTPUT_FOLDER}/$testcase.$target.${target == "js" ? "js" : "n"}';
    var build:ProgramResult = ProgramRunner.compile(params.concat(["-main", '${ProgramRunner.PACKAGE}.$testcase', '--$target', fileName]));
    Assert.equals(0, build.exitCode, build.output);
    return ProgramRunner.execute(command.concat([fileName]));
  }

  /**
   * values of inline variables have to be constant
   */
  public function testInlineVariablesUsingInlineFunctions()
  {
    assertSameBehavior("InlineConstants", ["coverage", "profiling"]);
  }

  public function testOperatorsInInlineVariables()
  {
    assertSameBehavior("InlineOperators", ["coverage", "profiling"]);
  }

  public function testUncommonSyntax()
  {
    assertSameBehavior("UncommonSyntax", ["coverage", "profiling"]);
  }

  public function testAssignmentsAndGuards()
  {
    assertSameBehavior("AssignmentsAndGuards", ["coverage", "profiling"]);
  }

  public function testStringInterpolation()
  {
    assertSameBehavior("StringInterpolation", ["coverage", "profiling"]);
  }

  public function testCallbacksWithExpectedReturnTypes()
  {
    assertSameBehavior("ExpectedReturnTypes", ["profiling"]);
  }

  public function testMacrosGetOriginalArguments()
  {
    assertSameBehavior("MacroArguments", ["coverage", "profiling"]);
  }

  public function testPositionsInMultiLineReturnAndThrow()
  {
    assertSameBehavior("MultiLinePositions", ["coverage", "profiling"]);
  }

  public function testDeeplyNestedCallbacks()
  {
    assertSameBehavior("DeeplyNestedCallbacks", ["coverage", "profiling"]);
  }

  /**
   * Neko can't load functions that use too many variables at once
   */
  public function testNestedConditionsOnNeko()
  {
    for (params in [[], ProgramRunner.instrument("coverage", "NestedConditions")])
    {
      Assert.equals("true\nnot set\n", buildAndRun("NestedConditions", "neko", ["npx", "neko"], params).output);
    }
  }
}
