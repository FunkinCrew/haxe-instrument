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
}
